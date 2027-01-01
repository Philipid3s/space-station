"""Kit des couloirs, des passages et des sas : assets/objets/couloirs.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/couloirs.py

À lancer depuis la racine du dépôt, puis « --import » et reconstruire les scènes. Unité : le mètre.
Couloir : X en travers, Y dans la longueur (-Z dans le jeu), Z vers le haut, sol à z = 0.
Pièces de paroi (niche, coffre, machine, gorge, panneau, bouche) : décrites pour la paroi de droite, origine au pied du mur,
X vers l'extérieur ; le jeu les tourne d'un demi-tour pour la paroi de gauche.
Pièces de passage (cadre, porte, bouchon) : X le long du mur, -Y vers la pièce.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import Forme, acier, matiere, rouille, sombre, tole

RACINE = os.getcwd()
# Tire dans la longueur un profil donné en (x, z).
LONG = Matrix.Rotation(math.pi / 2, 4, "Z")
# Dresse un contour donné en (x, z) ; son épaisseur suit -Y.
DEBOUT = Matrix.Rotation(math.pi / 2, 4, "X")
# Contour donné en (y, z), épaisseur suivant X.
PAROI = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def jaune():
    return matiere("jaune", (0.55, 0.36, 0.05), 0.1, 0.65)


def coque():
    return matiere("coque", (0.16, 0.15, 0.12), 0.4, 0.45)


def bronze():
    return matiere("bronze", (0.30, 0.23, 0.13), 0.8, 0.4)


def gomme():
    return matiere("gomme", (0.02, 0.02, 0.02), 0.0, 0.4)


def oxyde():
    return matiere("oxyde", (0.24, 0.08, 0.04), 0.4, 0.6)


def tuyau():
    return matiere("tuyau", (0.33, 0.22, 0.15), 0.7, 0.5)


def lueur():
    return matiere("lueur", (1.0, 0.36, 0.08), 0.0, 0.5, 2.0)


def ambre():
    return matiere("ambre", (1.0, 0.5, 0.1), 0.0, 0.3, 4.0)


def lampe():
    return matiere("lampe", (0.9, 0.95, 1.0), 0.0, 0.3, 3.0)


def etiquette():
    return matiere("etiquette", (0.7, 0.68, 0.58), 0.0, 0.7)


def long(f, points, y0, y1, mat, moule=0.0):
    f.profil([(-x, z) for x, z in points], y0, y1, mat, pose=LONG, moule=moule)


def arche(f, dehors, dedans, y0, y1, mat, moule=0.0):
    f.cadre(dehors, dedans, -y1, -y0, mat, pose=DEBOUT, moule=moule, ouvert=True)


def octogone(cy, cz, dy, dz, coupe):
    return [(cy - dy, cz - dz + coupe), (cy - dy, cz + dz - coupe), (cy - dy + coupe, cz + dz), (cy + dy - coupe, cz + dz),
        (cy + dy, cz + dz - coupe), (cy + dy, cz - dz + coupe), (cy + dy - coupe, cz - dz), (cy - dy + coupe, cz - dz)]


def voyant(f, x, y, z, sens=-1):
    """Petit feu ambre sur une face tournée vers -Y (ou +Y)."""
    f.rond(0.050, (x, y, z), (x, y + sens * 0.016, z), sombre(), 14)
    f.rond(0.036, (x, y + sens * 0.014, z), (x, y + sens * 0.040, z), ambre(), 14, 0.022)


def caillebotis(nom, large, longueur):
    f = Forme(nom)
    d, l, h = large / 2, longueur / 2, 0.032
    acier_use = matiere("caillebotis", (0.17, 0.12, 0.09), 0.6, 0.5)
    for s in (-1, 1):
        f.boite((0.028, longueur - 0.006, h), (s * (d - 0.014), 0, -h / 2), acier_use)
        f.boite((large - 0.056, 0.022, h), (0, s * (l - 0.014), -h / 2), acier_use)
        for t in (-1, 1):
            f.rond(0.011, (s * (d - 0.055), t * (l - 0.06), -0.004), (s * (d - 0.055), t * (l - 0.06), 0.003), acier(), 6)
    nombre = round((large - 0.056) / 0.036)
    pas = (large - 0.056) / nombre
    for k in range(1, nombre):
        f.boite((0.0055, longueur - 0.044, h - 0.002), (-d + 0.028 + k * pas, 0, -h / 2 - 0.001), acier_use)
    traverses = round(longueur / 0.125)
    for k in range(1, traverses):
        f.boite((large - 0.056, 0.007, 0.014), (0, -l + k * longueur / traverses, -0.010), acier_use)
    f.finir()


def tranchee(nom, large, graine):
    """Un mètre de fosse sous le caillebotis : tuyaux, câbles, et une lueur sur les bords."""
    f = Forme(nom)
    d, bas = large / 2, -0.50
    hasard = random.Random(graine)
    f.boite((large + 0.04, 1.0, 0.02), (0, 0, bas - 0.01), sombre())
    for s in (-1, 1):
        # Elle s'arrête sous la grille : au ras du sol, elle scintillerait avec lui.
        f.boite((0.02, 1.0, 0.46), (s * (d + 0.01), 0, bas + 0.23), sombre())
        f.boite((0.05, 0.05, 0.44), (s * (d - 0.02), 0.0, bas + 0.22), tole())
        # La cornière qui porte le caillebotis.
        f.boite((0.05, 1.0, 0.012), (s * (d - 0.015), 0, -0.042), sombre())
        f.boite((0.012, 0.62, 0.030), (s * (d - 0.004), 0.26 * s, bas + 0.36), lueur())
    f.boite((large, 0.06, 0.05), (0, 0.0, bas + 0.02), tole())
    place = -d + 0.12
    for rayon, mat in ((0.085, tuyau()), (0.050, bronze()), (0.065, tole()), (0.032, acier())):
        place += rayon
        if place + rayon > d - 0.08:
            break
        z = bas + 0.06 + rayon
        f.rond(rayon, (place, -0.5, z), (place, 0.5, z), mat, 14)
        y = hasard.uniform(-0.38, 0.38)
        f.rond(rayon * 1.35, (place, y - 0.025, z), (place, y + 0.025, z), sombre(), 14)
        place += rayon + 0.035
    for k in range(4):
        x = d - 0.10 - 0.035 * k
        if x > place:
            f.souple([(x, -0.5, bas + 0.05), (x + hasard.uniform(-0.03, 0.03), -0.15, bas + 0.04), (x + hasard.uniform(-0.03, 0.03), 0.2, bas + 0.06), (x, 0.5, bas + 0.05)],
                0.013, gomme(), 6, 0.1)
    f.finir()


def portique():
    """Arche du couloir : pans coupés, montants épais, lumières verticales sur les faces."""
    f = Forme("Portique")
    a = [(-1.36, 0), (-1.36, 2.20), (-0.86, 3.0), (0.86, 3.0), (1.36, 2.20), (1.36, 0)]
    b = [(-1.13, 0), (-1.13, 2.02), (-0.70, 2.64), (0.70, 2.64), (1.13, 2.02), (1.13, 0)]
    c = [(-1.18, 0), (-1.18, 2.045), (-0.725, 2.70), (0.725, 2.70), (1.18, 2.045), (1.18, 0)]
    # Un rien plus petite que la tôle qui la porte : au même nu, les deux scintilleraient.
    arche(f, [(x * 0.994, z * 0.998) for x, z in a], b, -0.155, 0.155, jaune(), 0.018)
    arche(f, a, c, -0.205, 0.205, tole(), 0.010)
    # Gorge noire au milieu, avec ses rivets.
    e = [(x * 0.992, z * 0.997) for x, z in b]
    arche(f, b, e, -0.022, 0.022, sombre())
    for s in (-1, 1):
        # Pied renforcé, puis marques de danger.
        f.boite((0.30, 0.46, 0.34), (s * 1.215, 0, 0.17), coque(), 0.020)
        for k in range(3):
            f.boite((0.006, 0.34, 0.045), (s * 1.128, 0, 0.50 + 0.10 * k), sombre(), pose=Matrix.Translation((0, 0, 0.0)))
        for y in (-1, 1):
            f.boite((0.105, 0.020, 0.46), (s * 1.262, y * 0.208, 1.50), sombre(), 0.006)
            f.boite((0.060, 0.014, 0.38), (s * 1.262, y * 0.216, 1.50), lampe(), 0.004)
            voyant(f, s * 1.04, y * 0.206, 2.42, y)
            for z in (0.62, 0.95, 2.0):
                f.rond(0.014, (s * 1.27, y * 0.204, z), (s * 1.27, y * 0.214, z), acier(), 6)
        for z in (0.95, 1.25, 1.55, 1.85):
            for y in (-0.11, 0.11):
                f.rond(0.012, (s * 1.131, y, z), (s * 1.122, y, z), acier(), 6)
    for x in (-0.5, 0.0, 0.5):
        for y in (-1, 1):
            f.rond(0.014, (x, y * 0.204, 2.84), (x, y * 0.214, 2.84), acier(), 6)
    f.finir()


def niche():
    """Renfoncement de 3 m dans la paroi : claustra éclairé par derrière, gros tuyaux en bas et en haut."""
    f = Forme("Niche")
    l, bas, haut, fond = 1.5, 0.52, 2.34, 0.76
    f.boite((0.02, 2 * l, haut - bas), (fond, 0, (bas + haut) / 2), sombre())
    for z in (bas, haut):
        f.boite((fond, 2 * l - 0.012, 0.02), (fond / 2, 0, z), sombre())
    for s in (-1, 1):
        f.boite((fond, 0.02, haut - bas), (fond / 2, s * l, (bas + haut) / 2), sombre())
    f.boite((0.01, 2 * l - 0.1, 1.05), (fond - 0.02, 0, 1.62), lueur())
    # Claustra : des lames, et des montants décalés d'un rang à l'autre.
    x = 0.55
    rangs = 13
    for k in range(rangs + 1):
        f.boite((0.014, 2 * l, 0.030), (x, 0, 1.08 + k * 0.088), oxyde())
    for k in range(rangs):
        for i in range(24):
            y = -l + 0.06 + i * 0.125 + (0.062 if k % 2 else 0.0)
            f.boite((0.010, 0.034, 0.060), (x + 0.004, y, 1.124 + k * 0.088), oxyde())
    # Le rebord, comme un hublot.
    f.cadre([(-l - 0.05, bas - 0.05), (-l - 0.05, haut + 0.05), (l + 0.05, haut + 0.05), (l + 0.05, bas - 0.05)],
        [(-l + 0.05, bas + 0.03), (-l + 0.05, haut - 0.03), (l - 0.05, haut - 0.03), (l - 0.05, bas + 0.03)], -0.035, 0.05, tole(), pose=PAROI, moule=0.010)
    for rayon, cx, cz, mat in ((0.085, 0.13, 0.66, bronze()), (0.085, 0.29, 0.80, tole()), (0.085, 0.45, 0.94, bronze()), (0.07, 0.20, 2.22, tole()), (0.055, 0.40, 2.18, bronze())):
        f.rond(rayon, (cx, -l, cz), (cx, l, cz), mat, 18)
        for y in (-1.2, -0.05, 1.15):
            f.rond(rayon * 1.22, (cx, y - 0.03, cz), (cx, y + 0.03, cz), sombre(), 18)
    for y in (-0.62, 0.55):
        f.profil([(0.05, 0.54), (0.05, 0.60), (0.52, 1.02), (0.60, 1.02), (0.60, 0.54)], y - 0.02, y + 0.02, sombre(), pose=Matrix.Diagonal((-1, 1, 1, 1)) @ LONG)
    f.finir()


def coffre():
    """Coffre technique à façade octogonale moulée, tenu par deux arceaux."""
    f = Forme("Coffre")
    cz, dy, dz = 1.47, 0.62, 0.66
    f.profil(octogone(0, cz, dy, dz, 0.26), 0.02, 0.56, coque(), moule=0.02)

    def anneau(k, j, x0, x1, mat, moule=0.012):
        f.cadre(octogone(0, cz, dy * k, dz * k, 0.26 * k), octogone(0, cz, dy * j, dz * j, 0.26 * j), x0, x1, mat, pose=PAROI, moule=moule)

    anneau(1.0, 0.86, -0.075, 0.03, coque(), 0.022)
    anneau(0.74, 0.58, -0.060, 0.03, coque(), 0.018)
    f.profil(octogone(0, cz, dy * 0.44, dz * 0.44, 0.115), -0.045, 0.03, coque(), moule=0.015)
    f.boite((0.03, 0.09, 0.34), (-0.046, 0, cz), sombre(), 0.010)
    for s in (-1, 1):
        f.souple([(0.10, s * 0.70, cz - 0.62), (-0.10, s * 0.70, cz - 0.50), (-0.115, s * 0.70, cz), (-0.10, s * 0.70, cz + 0.50), (0.10, s * 0.70, cz + 0.62)], 0.017, acier(), 10, 0.05)
        f.boite((0.05, 0.16, 0.10), (0.02, s * 0.62, cz + 0.30), sombre(), 0.008)
        f.boite((0.05, 0.16, 0.10), (0.02, s * 0.62, cz - 0.30), sombre(), 0.008)
    f.boite((0.006, 0.15, 0.085), (-0.078, 0.36, cz + 0.545), etiquette())
    for k in range(3):
        f.rond(0.013, (-0.070, -0.22 - 0.06 * k, cz + 0.55), (-0.086, -0.22 - 0.06 * k, cz + 0.55), ambre() if k == 0 else sombre(), 10)
    f.finir()


def machine(nom, graine):
    """Un mètre vingt de mécanique : bloc, cylindres, brides, gaines."""
    f = Forme(nom)
    h = random.Random(graine)
    f.boite((0.44, 1.0, 0.62), (0.32, 0, 1.36), coque(), 0.03)
    f.boite((0.30, 0.50, 0.30), (0.12, -0.18, 1.62), sombre(), 0.02)
    # Un gros cylindre à ailettes.
    for k in range(9):
        f.rond(0.150 if k % 2 else 0.125, (0.10, 0.12 + 0.040 * k, 1.38), (0.10, 0.12 + 0.040 * (k + 1), 1.38), bronze(), 22)
    f.rond(0.055, (0.10, 0.48, 1.38), (0.10, 0.56, 1.38), acier(), 14)
    # Un tambour de face, avec ses boulons.
    f.rond(0.175, (0.10, -0.24, 1.26), (-0.055, -0.24, 1.26), tole(), 26)
    f.rond(0.115, (-0.055, -0.24, 1.26), (-0.080, -0.24, 1.26), bronze(), 22, 0.095)
    for k in range(8):
        t = math.tau * k / 8
        y, z = -0.24 + 0.145 * math.cos(t), 1.26 + 0.145 * math.sin(t)
        f.rond(0.013, (-0.055, y, z), (-0.070, y, z), acier(), 6)
    for k in range(5):
        y = -0.36 + 0.09 * k
        f.rond(0.024, (0.02, y, 1.78), (0.02, y, 1.86), acier(), 10)
        # Devant le bloc noir, jamais au même nu.
        f.boite((0.10, 0.018, 0.14), (0.014, y + 0.045, 1.62), acier())
    for k in range(7):
        y0, y1 = h.uniform(-0.52, 0.52), h.uniform(-0.52, 0.52)
        z0, z1 = h.uniform(1.62, 1.95), h.uniform(1.02, 1.25)
        x = h.uniform(-0.09, -0.02)
        anneaux = k % 3 == 0
        f.souple([(0.22, y0, z0), (x, y0 + 0.03, z0 - 0.02), (x - 0.02, (y0 + y1) / 2 + h.uniform(-0.12, 0.12), (z0 + z1) / 2 - 0.10), (x, y1, z1), (0.24, y1, z1 - 0.05)],
            0.026 if anneaux else h.uniform(0.009, 0.015), gomme() if k % 2 == 0 or anneaux else oxyde(), 8, 0.018 if anneaux else 0.05, 0.22 if anneaux else 0.0)
    # Vanne.
    f.rond(0.018, (0.05, 0.38, 1.72), (-0.07, 0.38, 1.72), acier(), 10)
    f.tour([(0.062 + 0.010 * math.cos(t), 0.010 * math.sin(t)) for t in (0, math.tau / 6, math.tau / 3, math.pi, 2 * math.tau / 3, 5 * math.tau / 6)], oxyde(), 24,
        pose=Matrix.Translation((-0.07, 0.38, 1.72)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    for k in range(3):
        t = math.pi * k / 3
        f.rond(0.006, (-0.07, 0.38 - 0.06 * math.cos(t), 1.72 - 0.06 * math.sin(t)), (-0.07, 0.38 + 0.06 * math.cos(t), 1.72 + 0.06 * math.sin(t)), oxyde(), 6)
    f.boite((0.012, 0.12, 0.07), (-0.036, -0.18, 1.728), etiquette())
    f.rond(0.014, (-0.03, 0.0, 1.70), (-0.05, 0.0, 1.70), ambre(), 10)
    f.finir()


def gorge():
    """Un mètre d'angle entre la paroi et le plafond : tôle inclinée, un tuyau en bas, des câbles en haut."""
    f = Forme("Gorge")
    long(f, [(0.0, 2.38), (0.0, 3.0), (-0.62, 3.0), (-0.58, 2.98), (-0.02, 2.38)], -0.5, 0.5, tole())
    for y in (-0.25, 0.25):
        long(f, [(-0.01, 2.36), (-0.60, 2.97), (-0.64, 2.95), (-0.06, 2.33)], y - 0.02, y + 0.02, sombre())
    f.rond(0.075, (-0.115, -0.5, 2.27), (-0.115, 0.5, 2.27), tuyau(), 16)
    f.rond(0.092, (-0.115, -0.03, 2.27), (-0.115, 0.03, 2.27), sombre(), 16)
    for k, (x, z, r) in enumerate(((-0.66, 2.95, 0.026), (-0.715, 2.965, 0.018), (-0.60, 2.905, 0.014))):
        f.rond(r, (x, -0.5, z), (x, 0.5, z), gomme() if k else bronze(), 10)
    f.finir()
    # Quatre tubes froids dans la pente, comme des persiennes de lumière.
    t = Forme("Gorge_tubes")
    long(t, [(-0.05, 2.42), (-0.50, 2.90), (-0.515, 2.885), (-0.065, 2.405)], -0.47, 0.47, matiere("reflecteur", (0.62, 0.62, 0.56), 0.1, 0.45))
    for s in (-1, 1):
        long(t, [(-0.04, 2.40), (-0.50, 2.89), (-0.56, 2.835), (-0.10, 2.345)], s * 0.47 - 0.018, s * 0.47 + 0.018, sombre())
    t.finir()
    b = Forme("Gorge_lumiere")
    for k in range(4):
        x, z = -0.130 - 0.115 * k, 2.435 + 0.1225 * k
        b.rond(0.017, (x, -0.455, z), (x, 0.455, z), matiere("tube_froid", (0.55, 0.8, 1.0), 0.0, 0.3, 5.0), 12)
    b.finir()


def cables():
    """Câbles qui pendent d'une arche à l'autre, sur 3,5 m."""
    f = Forme("Cables")
    h = random.Random(4)
    for k in range(5):
        x = 0.50 + 0.055 * k
        creux = 2.52 + h.uniform(-0.07, 0.10)
        f.souple([(x, -1.75, 2.80), (x + h.uniform(-0.05, 0.03), -0.8, creux + 0.05), (x + h.uniform(-0.05, 0.03), h.uniform(-0.2, 0.3), creux), (x, 0.9, creux + 0.08), (x, 1.75, 2.80)],
            h.choice((0.011, 0.014, 0.020)), gomme() if k != 2 else oxyde(), 8, 0.09)
    f.finir()


def panneau():
    """Paroi matelassée d'un mètre, entre 0,56 et 2,2 m de haut."""
    f = Forme("Panneau")
    f.boite((0.03, 0.98, 1.64), (-0.010, 0, 1.38), sombre())
    for z, dz in ((0.86, 0.27), (1.44, 0.27), (1.98, 0.23)):
        f.profil(octogone(0, z, 0.465, dz, 0.055), -0.055, -0.02, tole(), moule=0.016)
        f.boite((0.012, 0.62, 0.018), (-0.058, 0, z), sombre(), 0.004)
        for y in (-0.40, 0.40):
            for t in (-1, 1):
                f.rond(0.012, (-0.054, y, z + t * (dz - 0.055)), (-0.062, y, z + t * (dz - 0.055)), acier(), 6)
    f.finir()


def bouche():
    """Bouche d'aération au pied d'un mur."""
    f = Forme("Bouche")
    f.cadre([(-0.31, 0.07), (-0.31, 0.37), (0.31, 0.37), (0.31, 0.07)], [(-0.26, 0.115), (-0.26, 0.325), (0.26, 0.325), (0.26, 0.115)], -0.028, 0.0, tole(), pose=PAROI, moule=0.006)
    f.boite((0.004, 0.52, 0.21), (-0.002, 0, 0.22), sombre())
    for k in range(6):
        f.boite((0.030, 0.52, 0.004), (0, 0, 0), sombre() if k % 5 == 3 else tole(), pose=Matrix.Translation((-0.014, 0, 0.135 + 0.034 * k)) @ Matrix.Rotation(math.radians(38), 4, "Y"))
    for s in (-1, 1):
        for z in (0.093, 0.347):
            f.rond(0.009, (-0.027, s * 0.285, z), (-0.034, s * 0.285, z), acier(), 6)
    f.finir()


def cadre_porte():
    """Cadre d'un passage de 1,6 m sur 2,3 : pans coupés, tôle jaune épaisse, quatre feux ambre."""
    f = Forme("Cadre_porte")

    def tour(dx, haut, coupe):
        return [(-dx, 0), (-dx, haut - coupe), (-dx + coupe, haut), (dx - coupe, haut), (dx, haut - coupe), (dx, 0)]

    arche(f, tour(1.02, 2.52, 0.34), tour(0.795, 2.295, 0.24), -0.235, 0.0, jaune(), 0.016)
    arche(f, tour(1.07, 2.56, 0.36), tour(0.93, 2.42, 0.30), -0.205, -0.10, tole(), 0.010)
    arche(f, tour(0.86, 2.36, 0.27), tour(0.80, 2.30, 0.243), -0.250, -0.225, sombre(), 0.004)
    for s in (-1, 1):
        for z in (0.34, 2.10):
            voyant(f, s * 0.945, -0.232, z)
        f.boite((0.20, 0.27, 0.20), (s * 0.925, -0.125, 0.10), coque(), 0.014)
        # Bandes obliques, peintes sur le montant.
        for k in range(5):
            f.boite((0.120, 0.004, 0.030), (0, 0, 0), sombre(), pose=Matrix.Translation((s * 0.945, -0.236, 0.98 + 0.085 * k)) @ Matrix.Rotation(math.radians(s * 32), 4, "Y"))
        for z in (0.62, 0.82, 1.55, 1.85):
            f.rond(0.013, (s * 0.945, -0.234, z), (s * 0.945, -0.244, z), acier(), 6)
    # Le seuil, strié.
    f.boite((1.60, 0.235, 0.008), (0, -0.1175, 0.004), acier())
    for k in range(5):
        f.boite((1.54, 0.014, 0.006), (0, -0.035 - 0.040 * k, 0.010), sombre())
    f.finir()


def porte(nom, large, haut, mince=False):
    """Porte à lames horizontales. « mince » : porte d'ascenseur, en tôle, sans verrous."""
    f = Forme(nom)
    d = large / 2
    f.boite((large, 0.05, haut), (0, 0, haut / 2), sombre())
    epais = 0.062 if mince else 0.10
    lames = 9
    pas = haut / lames
    for k in range(lames):
        z = pas * (k + 0.5)
        f.boite((large - 0.03, epais, pas - 0.022), (0, 0, z), tole() if mince or k in (3, 5) else jaune(), 0.014)
    for y in () if mince else (-1, 1):
        # Chevrons sur la lame du milieu, verrous de part et d'autre.
        n = round((large - 0.32) / 0.185)
        for k in range(n + 1):
            f.boite((0.062, 0.004, pas * 0.80), (0, 0, 0), sombre(), pose=Matrix.Translation((-d + 0.16 + (large - 0.32) * k / n, y * 0.051, pas * 4.5)) @ Matrix.Rotation(math.radians(28), 4, "Y"))
        for s in (-1, 1):
            f.boite((0.13, 0.04, 0.34), (s * (d - 0.12), y * 0.062, haut * 0.5), coque(), 0.014)
            f.rond(0.030, (s * (d - 0.12), y * 0.075, haut * 0.5), (s * (d - 0.12), y * 0.100, haut * 0.5), acier(), 12)
        for z in (pas * 1.5, pas * 7.5):
            f.boite((0.30, 0.006, 0.055), (0, y * 0.051, z), sombre(), 0.002)
    f.finir()


def bouchon():
    """Tape qui ferme un raccord libre : un grand octogone moulé et ses boulons."""
    f = Forme("Bouchon")
    f.boite((1.6, 0.09, 2.29), (0, -0.045, 1.145), sombre())
    vers = Matrix.Translation((0, -0.09, 0)) @ DEBOUT
    f.cadre(octogone(0, 1.15, 0.77, 1.10, 0.26), octogone(0, 1.15, 0.64, 0.97, 0.21), 0.0, 0.050, tole(), pose=vers, moule=0.014)
    f.cadre(octogone(0, 1.15, 0.54, 0.86, 0.18), octogone(0, 1.15, 0.45, 0.76, 0.15), 0.0, 0.038, tole(), pose=vers, moule=0.012)
    f.boite((0.62, 0.03, 0.09), (0, -0.115, 0.66), jaune(), 0.01)
    for k in range(4):
        f.boite((0.05, 0.004, 0.075), (0, 0, 0), sombre(), pose=Matrix.Translation((-0.21 + 0.14 * k, -0.131, 0.66)) @ Matrix.Rotation(math.radians(28), 4, "Y"))
    for x, z in octogone(0, 1.15, 0.705, 1.035, 0.235):
        f.rond(0.024, (x, -0.135, z), (x, -0.155, z), acier(), 6)
    for s in (-1, 1):
        f.rond(0.024, (s * 0.705, -0.135, 1.15), (s * 0.705, -0.155, 1.15), acier(), 6)
        f.souple([(s * 0.25, -0.09, 1.02), (s * 0.25, -0.17, 1.02), (s * 0.25, -0.17, 0.82), (s * 0.25, -0.09, 0.82)], 0.013, acier(), 8, 0.03)
    f.finir()


def pilier():
    """Poteau d'angle de la colonne, du sol au plafond."""
    f = Forme("Pilier")
    f.rond(0.175, (0, 0, 0), (0, 0, 3.0), tole(), 6)
    for z in (0.0, 0.52, 2.30):
        f.rond(0.205, (0, 0, z), (0, 0, z + 0.10), jaune() if z else coque(), 6)
    for k in range(6):
        t = math.tau * (k + 0.5) / 6
        f.rond(0.024, (0.172 * math.cos(t), 0.172 * math.sin(t), 0.0), (0.172 * math.cos(t), 0.172 * math.sin(t), 3.0), gomme() if k % 2 else bronze(), 8)
    f.finir()


def poutre():
    """Poutre de plafond de 2,4 m suivant Y, qui porte des câbles."""
    f = Forme("Poutre")
    long(f, [(-0.10, 3.0), (-0.10, 2.97), (-0.025, 2.955), (-0.025, 2.855), (-0.085, 2.84), (-0.085, 2.815), (0.085, 2.815), (0.085, 2.84), (0.025, 2.855), (0.025, 2.955), (0.10, 2.97), (0.10, 3.0)], -1.2, 1.2, tole())
    for k in range(6):
        y = -1.0 + 0.4 * k
        f.boite((0.13, 0.012, 0.11), (0, y, 2.905), sombre())
    for k, r in enumerate((0.016, 0.022, 0.013)):
        f.souple([(0.055 + 0.035 * k, -1.2, 2.86), (0.06 + 0.035 * k, -0.4, 2.80 - 0.02 * k), (0.055 + 0.035 * k, 0.4, 2.82), (0.055 + 0.035 * k, 1.2, 2.86)], r, gomme(), 8, 0.12)
    f.finir()


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    caillebotis("Caillebotis", 1.6, 1.0)
    tranchee("Tranchee", 1.6, 1)
    portique()
    niche()
    coffre()
    machine("Mecanique", 3)
    gorge()
    cables()
    panneau()
    bouche()
    cadre_porte()
    porte("Porte_lames", 1.6, 2.3)
    porte("Porte_lames_sas", 1.74, 2.2)
    porte("Porte_lames_etroite", 0.9, 2.1)
    porte("Porte_lames_portail", 1.2, 2.1)
    porte("Porte_lames_exterieure", 1.9, 2.3)
    porte("Porte_ascenseur", 1.8, 2.2, True)
    porte("Porte_ascenseur_etroite", 1.0, 2.2, True)
    bouchon()
    pilier()
    poutre()
    fichier = os.path.join(RACINE, "prototype-godot", "assets", "objets", "couloirs.glb")
    bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB")
    print("ÉCRIT", fichier, os.path.getsize(fichier) // 1000, "ko")


main()
