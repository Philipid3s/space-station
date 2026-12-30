"""Outils communs à la fabrication des personnages : images, bruit, mélanges et liste des modèles."""
import glob
import os
import sys

import bpy
import numpy as np

RACINE = os.getcwd()
SORTIE = os.path.join(RACINE, "prototype-godot", "assets", "personnages")
N = 2048
CLARTE = np.array([0.3, 0.6, 0.1], np.float32)

# Nom -> dossier Rocketbox. Dans un même sexe, squelette et patron des textures de tête sont les mêmes.
MODELES = {
    "homme": {
        "massif": "Construction_Male_02", "sombre": "Construction_Male_03", "jeune": "Construction_Male_04",
        "ancien": "Male_Adult_05", "creuse": "Delivery_Male_01", "mat": "Wood_Male_01", "lisse": "Pilot_Male_01",
        "jardin": "Gardener_Male_01",
    },
    "femme": {
        "ronde": "Construction_Female_01", "nette": "Female_Adult_04", "fine": "Female_Adult_08",
        "franche": "Medical_Female_03", "douce": "Sports_Female_02",
    },
}


def arguments():
    return sys.argv[sys.argv.index("--") + 1:]


def lire_image(source, modele, motif):
    """Tableau (hauteur, largeur, 4), première ligne en haut."""
    fichier = sorted(glob.glob(os.path.join(source, modele, "Textures", motif)))[0]
    image = bpy.data.images.load(fichier)
    image.alpha_mode = "CHANNEL_PACKED"
    points = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(points)
    points = points.reshape(image.size[1], image.size[0], -1)[::-1].copy()
    bpy.data.images.remove(image)
    return points


def ecrire_image(tableau, chemin, taille, qualite=88):
    """Écrit un JPEG de « taille » points de côté."""
    while tableau.shape[0] > taille:
        tableau = moitie(tableau)
    h, l = tableau.shape[:2]
    points = np.ones((h, l, 4), np.float32)
    points[:, :, :3] = np.clip(tableau[..., :3], 0, 1)[::-1]
    image = bpy.data.images.new("sortie", l, h)
    image.pixels.foreach_set(points.ravel())
    image.file_format = "JPEG"
    image.filepath_raw = chemin
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    image.save(quality=qualite)
    bpy.data.images.remove(image)
    print("ÉCRIT", os.path.basename(chemin), round(os.path.getsize(chemin) / 1000), "ko", flush=True)


def marche(x, bas, haut):
    t = np.clip((x - bas) / (haut - bas), 0, 1)
    return t * t * (3 - 2 * t)


def clarte(c):
    return c[..., :3] @ CLARTE


def teinte(c):
    """Teinte en degrés, saturation et clarté de chaque point."""
    haut, bas = c.max(2), c.min(2)
    e = np.maximum(haut - bas, 1e-5)
    r, v, b = c[..., 0], c[..., 1], c[..., 2]
    t = np.where(haut == r, (v - b) / e % 6, np.where(haut == v, (b - r) / e + 2, (r - v) / e + 4)) * 60
    return t, (haut - bas) / np.maximum(haut, 1e-5), clarte(c)


def zone(x0, y0, x1, y1):
    """Rectangle, en 1024èmes de la texture."""
    m = np.zeros((N, N), bool)
    m[y0 * 2:y1 * 2, x0 * 2:x1 * 2] = True
    return m


def polygone(points):
    """Intérieur d'un contour donné en 1024èmes."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / 2
    dedans = np.zeros((N, N), bool)
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        if ay != by:
            dedans ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
    return dedans


def miroir(points):
    """Complète un contour dessiné sur la moitié gauche du visage, axe vertical à 512."""
    return points + [(1024 - x, y) for x, y in reversed(points)]


def des_deux_cotes(points):
    """Un contour fermé et son reflet de l'autre côté du visage."""
    return polygone(points) | polygone([(1024 - x, y) for x, y in points])


# --- Flou et mélange par pyramide

def moitie(c):
    return (c[::2, ::2] + c[1::2, ::2] + c[::2, 1::2] + c[1::2, 1::2]) / 4


def double(c):
    grand = np.repeat(np.repeat(c, 2, 0), 2, 1)
    for axe in (0, 1):
        avant, apres = np.roll(grand, 1, axe), np.roll(grand, -1, axe)
        coupe = [slice(None)] * grand.ndim
        coupe[axe] = slice(0, 1)
        avant[tuple(coupe)] = grand[tuple(coupe)]
        coupe[axe] = slice(-1, None)
        apres[tuple(coupe)] = grand[tuple(coupe)]
        grand = (avant + 2 * grand + apres) / 4
    return grand


def flou(c, niveaux):
    """Flou d'environ 2 puissance « niveaux » points."""
    c = c.astype(np.float32)
    for _ in range(niveaux):
        c = moitie(c)
    for _ in range(niveaux):
        c = double(c)
    return c


def flou_dans(c, masque, niveaux):
    """Flou qui ignore ce qui est hors du masque."""
    m = masque.astype(np.float32)
    poids = flou(m, niveaux)
    if c.ndim == 3:
        return flou(c * m[..., None], niveaux) / np.maximum(poids, 1e-4)[..., None]
    return flou(c * m, niveaux) / np.maximum(poids, 1e-4)


def fondre(a, b, masque, niveaux=7):
    """Pose b sur a là où le masque vaut 1, sans couture : chaque échelle de détail a son propre fondu."""
    a, b, m = a.astype(np.float32), b.astype(np.float32), masque.astype(np.float32)
    couches = []
    for _ in range(niveaux):
        pa, pb = moitie(a), moitie(b)
        couches.append(((a - double(pa)) * (1 - m[..., None]) + (b - double(pb)) * m[..., None]))
        a, b, m = pa, pb, moitie(m)
    total = a * (1 - m[..., None]) + b * m[..., None]
    for couche in reversed(couches):
        total = double(total) + couche
    return total


def bruit(hasard, taches, taille=N):
    """Bruit doux entre 0 et 1, avec environ « taches » taches par côté."""
    total = np.zeros((taille, taille), np.float32)
    for octave in range(4):
        n = taches * 2 ** octave + 1
        grille = hasard.random((n + 1, n + 1), np.float32)
        x = np.linspace(0, n - 0.001, taille)
        i = x.astype(int)
        f = (x - i).astype(np.float32)
        f = f * f * (3 - 2 * f)
        haut = grille[i][:, i] * (1 - f) + grille[i][:, i + 1] * f
        bas = grille[i + 1][:, i] * (1 - f) + grille[i + 1][:, i + 1] * f
        total += (haut * (1 - f[:, None]) + bas * f[:, None]) / 2 ** octave
    return (total - total.min()) / (total.max() - total.min())
