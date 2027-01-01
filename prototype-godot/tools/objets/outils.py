"""Outils tenus en main et petits appareils fixés aux murs : assets/objets/outils.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/outils.py

À lancer depuis la racine du dépôt, puis « --import » et reconstruire les scènes. Unité : le mètre.
Outils en main : la bouche ou l'électrode vers +Y, le joueur derrière, en -Y. Boîtiers : origine contre le mur, au
milieu du boîtier, X le long du mur, -Y vers la pièce.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import Forme, acier, matiere, rouille, sombre

RACINE = os.getcwd()


def _m(nom, couleur, metal=0.2, rugueux=0.5):
    return lambda: matiere(nom, couleur, metal, rugueux)


jaune = _m("jaune", (0.55, 0.36, 0.05), 0.1, 0.65)
rouge = _m("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6)
vert = _m("vert_soin", (0.08, 0.40, 0.20), 0.1, 0.7)
coque = _m("coque", (0.16, 0.15, 0.12), 0.4, 0.45)
bronze = _m("bronze", (0.30, 0.23, 0.13), 0.8, 0.4)
gomme = _m("gomme", (0.02, 0.02, 0.02), 0.0, 0.4)
oxyde = _m("oxyde", (0.24, 0.08, 0.04), 0.4, 0.6)
etiquette = _m("etiquette", (0.66, 0.63, 0.52), 0.0, 0.7)
plastique = _m("plastique", (0.47, 0.44, 0.35), 0.0)
machine = _m("machine", (0.44, 0.42, 0.34), 0.35, 0.6)
cuir = _m("cuir", (0.30, 0.13, 0.06), 0.0, 0.6)
encre = _m("encre", (0.03, 0.03, 0.03), 0.0, 0.7)
capot = _m("capot", (0.80, 0.86, 0.80), 0.0, 0.2)

# L'axe Z de ces pièces tournées : vers l'avant de l'outil, ou du mur vers la pièce.
DEVANT = Matrix.Rotation(-math.pi / 2, 4, "X")
FACE = Matrix.Rotation(math.pi / 2, 4, "X")
# « profil » trace dans (y, z) ; ainsi tourné, il trace une plaque vue de face, dans (-x, z).
PLAT = Matrix.Rotation(math.pi / 2, 4, "Z")


def long(y, z=0.0, x=0.0):
    return Matrix.Translation((x, y, z)) @ DEVANT


def arrondi(large, haut, r, n=5):
    """Contour d'un rectangle aux coins ronds."""
    points = []
    for cx, cz, debut in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(n + 1):
            a = math.radians(debut + 90 * k / n)
            points.append((cx * (large / 2 - r) + r * math.cos(a), cz * (haut / 2 - r) + r * math.sin(a)))
    return points


def vis(f, x, y, z, r=0.006):
    """Vis à fente, face à la pièce."""
    f.rond(r, (x, y + 0.002, z), (x, y - 0.003, z), acier(), 10)
    f.boite((r * 1.5, 0.0006, r * 0.28), (0, 0, 0), encre(), pose=Matrix.Translation((x, y - 0.0031, z)) @ Matrix.Rotation(x * 40 + z * 23, 4, "Y"))


def vis_cote(f, s, x, y, z, r=0.0042):
    f.rond(r, (s * (x - 0.002), y, z), (s * (x + 0.002), y, z), acier(), 8)


def eclair(f, x, y, z, haut, mat):
    """Éclair plat, face à la pièce."""
    forme = [(0.16, 0.50), (-0.24, -0.06), (-0.02, -0.06), (-0.14, -0.50), (0.26, 0.10), (0.03, 0.10)]
    f.profil([(-(x + a * haut), z + b * haut) for a, b in forme], y, y + 0.0015, mat, pose=PLAT)


def cadran(f, pose, rayon, part):
    """Manomètre tourné vers +Z de « pose » : lunette, papier, graduations dont une zone rouge, aiguille à « part »."""
    r = rayon
    f.tour([(0.0, -0.016), (r * 0.8, -0.016), (r, -0.010), (r, 0.002), (r * 0.91, 0.0045), (r * 0.84, 0.0), (0.0, 0.0)], acier(), 28, ferme=False, pose=pose)
    f.tour([(0.0, 0.0006), (r * 0.84, 0.0006), (r * 0.84, -0.001)], etiquette(), 28, ferme=False, pose=pose)

    def tourne(p):
        return pose @ Matrix.Rotation(math.radians(215 - 250 * p), 4, "Z")

    for k in range(13):
        fort = k % 3 == 0
        f.boite((r * (0.20 if fort else 0.12), r * 0.045, 0.0004), (r * (0.70 if fort else 0.74), 0, 0.0009), rouge() if k > 9 else encre(), pose=tourne(k / 12))
    f.boite((r * 0.72, r * 0.07, 0.0006), (r * 0.26, 0, 0.0018), rouge(), pose=tourne(part))
    f.rond(r * 0.12, (0, 0, 0), (0, 0, 0.0028), sombre(), 12, pose=pose)


def nettoyeur():
    """Pistolet haute pression de 0,82 m : coques jaunes moulées, poignée caoutchouc, gâchette, manchon isolé, lance
    en inox et buse plate. Origine dans l'axe de la lance, au-dessus de la gâchette."""
    f = Forme("Nettoyeur")
    # Deux demi-coques, séparées par un joint noir.
    flanc = [(-0.216, 0.008), (-0.206, 0.032), (-0.165, 0.045), (-0.020, 0.042), (0.040, 0.030), (0.066, 0.024), (0.066, -0.026), (0.048, -0.045), (-0.052, -0.045), (-0.078, -0.034), (-0.196, -0.034), (-0.214, -0.018)]
    f.profil(flanc, -0.0012, 0.0012, gomme())
    for s in (-1, 1):
        x = sorted((s * 0.0014, s * 0.0300))
        f.profil([(y * 0.992 - 0.0006, z * 0.985) for y, z in flanc], x[0], x[1], jaune(), moule=0.006)
        # Panneau noir en relief, sa plaque et ses ouïes.
        f.boite((0.004, 0.150, 0.040), (s * 0.0300, -0.090, 0.003), sombre(), 0.0018)
        f.boite((0.0012, 0.058, 0.020), (s * 0.0324, -0.058, 0.005), etiquette())
        for k, l in enumerate((0.044, 0.034, 0.040)):
            f.boite((0.0006, l, 0.0018), (s * 0.0332, -0.060, 0.010 - 0.0055 * k), encre())
        for k in range(5):
            f.boite((0.0026, 0.0045, 0.026), (0, 0, 0), jaune(), 0.0010, Matrix.Translation((s * 0.0320, -0.112 - 0.0095 * k, 0.003)) @ Matrix.Rotation(0.35, 4, "X"))
        for y, z in ((-0.190, 0.024), (-0.190, -0.022), (0.010, 0.026), (0.030, -0.030), (0.048, 0.012)):
            vis_cote(f, s, 0.0300, y, z)
    # Dessus antidérapant.
    f.boite((0.034, 0.120, 0.006), (0, -0.085, 0.0450), gomme(), 0.0022)
    for k in range(10):
        f.boite((0.030, 0.0045, 0.0035), (0, -0.138 + 0.0115 * k, 0.0490), gomme(), 0.0012)

    # Poignée, creusée pour les doigts, et sa semelle.
    crosse = [(-0.108, -0.028), (-0.113, -0.052), (-0.1215, -0.066), (-0.1185, -0.080), (-0.1285, -0.094), (-0.1255, -0.108), (-0.1355, -0.122), (-0.1335, -0.136), (-0.144, -0.158),
        (-0.192, -0.158), (-0.186, -0.120), (-0.176, -0.075), (-0.178, -0.045), (-0.190, -0.028)]
    f.profil(crosse, -0.0185, 0.0185, gomme(), moule=0.006)
    for s in (-1, 1):
        for k in range(7):
            f.boite((0.002, 0.030, 0.0026), (0, 0, 0), sombre(), pose=Matrix.Translation((s * 0.0187, -0.1500 - 0.0024 * k, -0.062 - 0.0115 * k)) @ Matrix.Rotation(0.2, 4, "X"))
    f.boite((0.042, 0.056, 0.012), (0, -0.168, -0.163), jaune(), 0.004)
    # Gâchette, son axe, son pontet et le verrou rouge.
    f.profil([(-0.092, -0.030), (-0.076, -0.030), (-0.080, -0.062), (-0.092, -0.094), (-0.104, -0.116), (-0.109, -0.112), (-0.099, -0.088), (-0.093, -0.062)], -0.0085, 0.0085, acier(), moule=0.0022)
    f.rond(0.0045, (-0.0330, -0.082, -0.030), (0.0330, -0.082, -0.030), acier(), 10)
    f.souple([(0, -0.030, -0.042), (0, -0.036, -0.088), (0, -0.066, -0.130), (0, -0.108, -0.149), (0, -0.146, -0.158)], 0.0055, jaune(), 10, 0.012)
    f.boite((0.006, 0.010, 0.030), (0, 0, 0), rouge(), 0.002, Matrix.Translation((0.0125, -0.096, -0.060)) @ Matrix.Rotation(-0.25, 4, "X"))

    # Arrivée d'eau : raccord tournant en laiton, manchon de sertissage, flexible tressé.
    b = Matrix.Translation((0, -0.170, -0.168)) @ Matrix.Rotation(math.pi + 0.35, 4, "X")
    f.tour([(0.0, 0.0), (0.0125, 0.0), (0.0125, 0.008), (0.0, 0.008)], bronze(), 20, ferme=False, pose=b)
    f.rond(0.0165, (0, 0, 0.008), (0, 0, 0.022), bronze(), 6, pose=b)
    f.tour([(0.0, 0.022), (0.0135, 0.022), (0.0135, 0.026), (0.0122, 0.028), (0.0135, 0.031), (0.0122, 0.034), (0.0135, 0.037), (0.0122, 0.040), (0.0135, 0.043), (0.0135, 0.052), (0.0, 0.052)], acier(), 20, ferme=False, pose=b)
    bout = b @ Matrix.Translation((0, 0, 0.048))
    d = bout.to_translation()
    f.souple([tuple(d), (0.0, d.y - 0.030, d.z - 0.040), (-0.004, d.y - 0.085, d.z - 0.052), (-0.010, d.y - 0.150, d.z - 0.020), (-0.016, d.y - 0.215, d.z + 0.030)], 0.0105, gomme(), 12, 0.008, 0.07)

    # Manchon isolé, entre deux bagues ; la lance sort de l'écrou.
    f.tour([(0.0, 0.0), (0.0225, 0.0), (0.0250, 0.003), (0.0250, 0.014), (0.0225, 0.017), (0.0, 0.017)], sombre(), 28, ferme=False, pose=long(0.062, -0.002))
    f.rond(0.0200, (0, 0.079, -0.002), (0, 0.092, -0.002), bronze(), 6)
    profil = [(0.0, 0.0), (0.0190, 0.0), (0.0215, 0.004)]
    for k in range(12):
        profil += [(0.0215, 0.008 + 0.0105 * k), (0.0192, 0.0105 + 0.0105 * k), (0.0192, 0.0150 + 0.0105 * k)]
    profil += [(0.0215, 0.136), (0.0235, 0.140), (0.0235, 0.147), (0.0150, 0.152), (0.0, 0.152)]
    f.tour(profil, gomme(), 24, ferme=False, pose=long(0.092, -0.002))
    f.rond(0.0165, (0, 0.243, -0.002), (0, 0.256, -0.002), acier(), 6)
    f.rond(0.0118, (0, 0.250, -0.002), (0, 0.535, -0.002), acier(), 20)
    # Le métal a bleui et pris l'eau près de la buse ; une gaine rouge marque la partie chaude.
    f.tour([(0.0118, 0.0), (0.0128, 0.0), (0.0128, 0.034), (0.0118, 0.034)], rouge(), 20, pose=long(0.452, -0.002))
    for y in (0.447, 0.489):
        f.tour([(0.0118, 0.0), (0.0136, 0.0), (0.0136, 0.004), (0.0118, 0.004)], acier(), 20, pose=long(y, -0.002))
    # Raccord rapide à bague moletée, puis la buse plate et sa jupe.
    f.tour([(0.0, 0.0), (0.0150, 0.0), (0.0172, 0.003), (0.0172, 0.008), (0.0152, 0.010), (0.0152, 0.021), (0.0172, 0.023), (0.0172, 0.029), (0.0140, 0.032), (0.0, 0.032)], bronze(), 26, ferme=False, pose=long(0.528, -0.002))
    for k in range(18):
        t = math.tau * k / 18
        f.boite((0.0020, 0.010, 0.0020), (0.0156 * math.cos(t), 0.5435, -0.002 + 0.0156 * math.sin(t)), acier())
    f.rond(0.0120, (0, 0.558, -0.002), (0, 0.570, -0.002), acier(), 6)
    f.profil([(0.568, -0.0140), (0.568, 0.0100), (0.604, 0.0050), (0.610, 0.0040), (0.610, -0.0080), (0.604, -0.0090)], -0.020, 0.020, jaune(), moule=0.0035)
    f.boite((0.026, 0.004, 0.0034), (0, 0.6095, -0.002), encre())

    # Trois buses de rechange, serrées dans un râtelier sur le manchon : on reconnaît l'angle du jet à la couleur.
    f.boite((0.060, 0.016, 0.005), (0, 0.196, 0.0235), sombre(), 0.0015)
    f.boite((0.016, 0.010, 0.010), (0, 0.196, 0.0185), sombre())
    for k, mat in enumerate((rouge(), vert(), etiquette())):
        x = -0.020 + 0.020 * k
        f.rond(0.0062, (x, 0.180, 0.0315), (x, 0.196, 0.0315), bronze(), 6)
        f.tour([(0.0, 0.0), (0.0075, 0.0), (0.0080, 0.004), (0.0066, 0.018), (0.0, 0.018)], mat, 14, ferme=False, pose=long(0.196, 0.0315, x))
        f.boite((0.0150, 0.006, 0.008), (x, 0.190, 0.0275), sombre(), 0.0012)

    # Manomètre tourné vers le tireur.
    c = Matrix.Translation((0, 0.006, 0.072)) @ Matrix.Rotation(math.radians(52), 4, "X")
    f.rond(0.0060, (0, 0.012, 0.036), (0, 0.010, 0.064), bronze(), 10)
    f.rond(0.0090, (0, 0.012, 0.040), (0, 0.012, 0.047), bronze(), 6)
    cadran(f, c, 0.024, 0.62)
    f.finir()


def poste_a_souder():
    """Poste à souder portable : caisse rouge entre deux pare-chocs, cadran et molette vers le soudeur, pince et sa
    baguette devant, câbles et prise de masse sur le flanc gauche. Origine au-dessus du milieu de la caisse."""
    f = Forme("Poste_a_souder")
    alea = random.Random(12)
    # Caisse, de y = -0,16 à 0,04 et de z = -0,078 à 0,046.
    f.boite((0.120, 0.186, 0.116), (0, -0.060, -0.016), rouge(), 0.010)
    for y0, y1 in ((-0.166, -0.142), (0.022, 0.046)):
        f.cadre(arrondi(0.136, 0.134, 0.018), arrondi(0.104, 0.102, 0.010), 0, y1 - y0, gomme(), Matrix.Translation((0, y1, -0.016)) @ FACE, 0.003)
        for a in (-0.050, 0.050):
            for z in (-0.066, 0.034):
                f.boite((0.014, y1 - y0 - 0.006, 0.014), (a * 1.18, (y0 + y1) / 2, z * 1.0 - (0.0 if z > 0 else 0.004)), gomme(), 0.003)
    for s in (-1, 1):
        for y in (-0.145, 0.025):
            f.rond(0.008, (s * 0.046, y, -0.080), (s * 0.046, y, -0.087), gomme(), 12)
        # Flancs : ouïes, vis, une bande claire usée.
        f.boite((0.0030, 0.088, 0.046), (s * 0.0595, -0.040, 0.006), encre())
        for k in range(6):
            f.boite((0.010, 0.084, 0.0030), (0, 0, 0), rouge(), pose=Matrix.Translation((s * 0.0625, -0.040, -0.0125 + 0.0078 * k)) @ Matrix.Rotation(s * 0.75, 4, "Y"))
        for y in (-0.130, 0.012):
            for z in (-0.060, 0.030):
                vis_cote(f, s, 0.0600, y, z)
        y = -0.136
        while y < 0.010:
            bout = min(0.016, y + alea.uniform(0.020, 0.060))
            f.boite((0.0008, bout - y, 0.009), (s * 0.0603, (y + bout) / 2, -0.042), etiquette())
            y = bout + alea.uniform(0.001, 0.004)
        for _ in range(7):
            f.boite((0.0008, alea.uniform(0.003, 0.010), alea.uniform(0.002, 0.005)), (s * 0.0603, alea.uniform(-0.130, 0.010), alea.uniform(-0.071, -0.050)), rouille())
    # Étiquette de danger à gauche, sur la tôle libre derrière les ouïes.
    f.profil([(-0.129, 0.006), (-0.099, 0.006), (-0.114, 0.030)], -0.0612, -0.0600, jaune())
    f.profil([(-0.1125, 0.0245), (-0.1185, 0.0150), (-0.1145, 0.0150), (-0.1165, 0.0085), (-0.1095, 0.0172), (-0.1130, 0.0172)], -0.0618, -0.0610, encre())

    # Façade du soudeur : ampèremètre, molette d'intensité, interrupteur, deux témoins.
    f.boite((0.104, 0.006, 0.102), (0, -0.1540, -0.016), sombre(), 0.002)
    f.boite((0.062, 0.008, 0.046), (-0.016, -0.1590, 0.006), plastique(), 0.003)
    f.boite((0.054, 0.002, 0.038), (-0.016, -0.1635, 0.006), etiquette())
    for k in range(13):
        a = math.radians(140 - 100 * k / 12)
        fort = k % 3 == 0
        f.boite((0.0052 if fort else 0.0030, 0.0005, 0.0007), (0, 0, 0), rouge() if k > 9 else encre(), pose=Matrix.Translation((-0.016 + 0.027 * math.cos(a), -0.1648, -0.010 + 0.027 * math.sin(a))) @ Matrix.Rotation(-a, 4, "Y"))
    a = math.radians(112)
    f.fil([(-0.016, -0.1652, -0.010), (-0.016 + 0.024 * math.cos(a), -0.1652, -0.010 + 0.024 * math.sin(a))], 0.0005, rouge(), 4)
    f.rond(0.0030, (-0.016, -0.1635, -0.010), (-0.016, -0.1665, -0.010), encre(), 12)
    m = Matrix.Translation((-0.020, -0.1565, -0.046)) @ FACE
    f.tour([(0.0, 0.0), (0.0175, 0.0), (0.0175, 0.002), (0.0, 0.002)], acier(), 28, ferme=False, pose=m)
    f.tour([(0.0, 0.002), (0.0145, 0.002), (0.0130, 0.014), (0.0115, 0.016), (0.0, 0.016)], gomme(), 20, ferme=False, pose=m)
    for k in range(12):
        t = math.tau * k / 12
        f.boite((0.0022, 0.0026, 0.012), (0.0139 * math.cos(t), 0.0139 * math.sin(t), 0.008), gomme(), pose=m)
    f.boite((0.0018, 0.010, 0.0008), (0, 0.006, 0.0163), etiquette(), pose=m @ Matrix.Rotation(-0.7, 4, "Z"))
    for k in range(9):
        t = math.radians(225 - 270 * k / 8)
        f.boite((0.0032, 0.0010, 0.0008), (0.0200, 0, 0.0008), etiquette(), pose=m @ Matrix.Rotation(t, 4, "Z"))
    f.boite((0.016, 0.005, 0.022), (0.026, -0.1590, -0.046), acier(), 0.0015)
    f.boite((0.010, 0.010, 0.014), (0, 0, 0), rouge(), 0.002, Matrix.Translation((0.026, -0.1620, -0.046)) @ Matrix.Rotation(0.25, 4, "X"))
    for z, mat in ((0.018, vert()), (-0.002, jaune())):
        f.tour([(0.0, 0.0), (0.0052, 0.0), (0.0052, 0.003), (0.0038, 0.003), (0.0030, 0.006), (0.0, 0.0068)], mat, 14, ferme=False, pose=Matrix.Translation((0.034, -0.1565, z)) @ FACE)
    for x in (-0.045, 0.045):
        for z in (-0.060, 0.028):
            vis(f, x, -0.1565, z, 0.0036)

    # Poignée gainée sur deux pattes de tôle boulonnées.
    for y in (-0.132, 0.012):
        f.boite((0.030, 0.014, 0.004), (0, y, 0.0435), acier(), 0.001)
        f.profil([(y - 0.007, 0.042), (y + 0.007, 0.042), (y + 0.006, 0.094), (y, 0.100), (y - 0.006, 0.094)], -0.0025, 0.0025, acier())
        for x in (-0.010, 0.010):
            f.rond(0.0035, (x, y, 0.045), (x, y, 0.049), acier(), 6)
    profil = [(0.0, 0.0), (0.0125, 0.0), (0.0140, 0.003)]
    for k in range(13):
        profil += [(0.0140, 0.007 + 0.0095 * k), (0.0122, 0.0088 + 0.0095 * k), (0.0122, 0.0125 + 0.0095 * k)]
    profil += [(0.0140, 0.130), (0.0125, 0.133), (0.0, 0.133)]
    f.tour(profil, gomme(), 20, ferme=False, pose=long(-0.1265, 0.091))

    # Devant : deux prises, et un étrier qui tient la pince.
    f.boite((0.104, 0.006, 0.102), (0, 0.034, -0.016), sombre(), 0.002)
    for x in (-0.030, 0.030):
        f.tour([(0.0, 0.0), (0.0140, 0.0), (0.0140, 0.006), (0.0105, 0.008), (0.0105, 0.018), (0.0, 0.018)], bronze(), 20, ferme=False, pose=long(0.036, -0.050, x))
        f.tour([(0.0, 0.014), (0.0125, 0.014), (0.0125, 0.034), (0.0085, 0.046), (0.0, 0.046)], gomme(), 16, ferme=False, pose=long(0.036, -0.050, x))
    P = -0.012
    f.boite((0.040, 0.006, 0.040), (0, 0.040, P + 0.006), acier(), 0.0015)
    for x in (-0.0185, 0.0185):
        f.boite((0.003, 0.046, 0.022), (x, 0.064, P), acier(), 0.001)
        f.rond(0.0038, (x * 1.0, 0.076, P), (x * 1.22, 0.076, P), acier(), 6)
    # La pince porte-électrode : manche strié, collerette, mors en cuivre, levier, baguette enrobée au bout brûlé.
    profil = [(0.0, 0.0), (0.0110, 0.0), (0.0150, 0.006)]
    for k in range(9):
        profil += [(0.0160, 0.012 + 0.0095 * k), (0.0142, 0.0138 + 0.0095 * k), (0.0142, 0.0178 + 0.0095 * k)]
    profil += [(0.0165, 0.100), (0.0230, 0.103), (0.0230, 0.108), (0.0150, 0.111), (0.0, 0.111)]
    f.tour(profil, gomme(), 22, ferme=False, pose=long(0.048, P))
    for s in (-1, 1):
        f.profil([(0.156, P + s * 0.0035), (0.156, P + s * 0.0115), (0.192, P + s * 0.0100), (0.206, P + s * 0.0060), (0.206, P + s * 0.0030)], -0.0085, 0.0085, bronze(), moule=0.0012)
    for k in range(3):
        f.boite((0.0172, 0.0025, 0.0030), (0, 0.184 + 0.006 * k, P + 0.0098 - 0.0016 * k), oxyde())
    f.profil([(0.100, P + 0.018), (0.158, P + 0.016), (0.170, P + 0.010), (0.170, P + 0.014), (0.158, P + 0.021), (0.098, P + 0.030), (0.094, P + 0.026)], -0.0060, 0.0060, rouge(), moule=0.0015)
    f.rond(0.0021, (0, 0.186, P), (0, 0.206, P), acier(), 8)
    f.rond(0.0040, (0, 0.204, P), (0, 0.292, P), etiquette(), 10)
    f.rond(0.0043, (0, 0.283, P), (0, 0.297, P), oxyde(), 10, 0.0030)
    f.rond(0.0024, (0, 0.295, P), (0, 0.301, P), encre(), 8)

    # Le câble de la pince, lové sur le flanc gauche, et la prise de masse qui mord un de ses tours.
    def boucle(r, x, t):
        return (x, -0.058 + r * 1.25 * math.cos(t), -0.018 + r * math.sin(t))

    chemin = [(-0.030, 0.082, -0.050), (-0.044, 0.096, -0.048), (-0.066, 0.076, -0.040)]
    chemin += [boucle(0.046 - 0.0004 * k, -0.0705 - 0.0011 * k, math.tau * k / 10 - 0.2) for k in range(1, 27)]
    chemin += [(-0.090, 0.018, 0.026), (-0.060, 0.040, 0.030), (-0.022, 0.030, 0.014), (-0.004, 0.046, P)]
    f.souple(chemin, 0.0056, gomme(), 8, 0.014)
    f.souple([(0.030, 0.082, -0.050), (0.030, 0.100, -0.056), (0.004, 0.106, -0.064), (-0.040, 0.100, -0.064), (-0.078, 0.066, -0.056), (-0.096, 0.020, -0.046), (-0.100, -0.010, -0.036)], 0.0056, rouge(), 8, 0.012)
    f.boite((0.034, 0.016, 0.006), (-0.078, -0.058, 0.032), cuir(), 0.002)
    f.boite((0.004, 0.018, 0.034), (-0.0935, -0.058, 0.018), cuir(), 0.001)
    for s in (-1, 1):
        mors = Matrix.Translation((-0.104, -0.034, -0.030)) @ Matrix.Rotation(s * 0.13, 4, "X")
        f.profil([(0.034, s * 0.010), (0.034, s * 0.013), (-0.010, s * 0.012), (-0.040, s * 0.006), (-0.046, s * 0.001), (-0.038, s * 0.001), (-0.010, s * 0.007)], -0.0075, 0.0075, bronze(), pose=mors)
        f.boite((0.0165, 0.026, 0.0045), (0, 0.024, s * 0.0125), rouge(), 0.0015, mors)
    f.rond(0.0060, (-0.1115, -0.036, -0.030), (-0.0965, -0.036, -0.030), acier(), 14)
    f.finir()


def trousse():
    """Mallette d'électricien de 0,26 x 0,10 x 0,15 m : deux coques jaunes cerclées d'acier, coins renforcés, grenouillères,
    et ses outils isolés sous des sangles. Face vers -Y, poignée en haut."""
    f = Forme("Trousse")
    Z = -0.020
    f.boite((0.250, 0.010, 0.140), (0, 0, Z), gomme())
    for s in (-1, 1):
        f.boite((0.258, 0.046, 0.148), (0, s * 0.0265, Z), jaune(), 0.011)
        f.cadre(arrondi(0.264, 0.154, 0.012), arrondi(0.250, 0.140, 0.008), 0.0015, 0.0065, acier(), Matrix.Translation((0, 0, Z)) @ (FACE if s < 0 else FACE.inverted()), 0.0012)
        # Nervures des deux grandes faces, pour raidir la tôle.
        f.cadre(arrondi(0.214, 0.108, 0.014), arrondi(0.202, 0.096, 0.010), 0.0480, 0.0515, jaune(), Matrix.Translation((0, 0, Z)) @ (FACE if s < 0 else FACE.inverted()), 0.0012)
        for x in (-1, 1):
            for z in (-1, 1):
                f.boite((0.030, 0.027, 0.030), (x * 0.1165, s * 0.0375, Z + z * 0.0615), sombre(), 0.0075)
                f.rond(0.0032, (x * 0.1165, s * 0.0500, Z + z * 0.0615), (x * 0.1165, s * 0.0525, Z + z * 0.0615), acier(), 8)
    for x in (-1, 1):
        # Les petits côtés : une nervure double, un œillet de sangle.
        for y in (-0.030, 0.030):
            f.boite((0.004, 0.008, 0.078), (x * 0.1295, y, Z), jaune(), 0.0018)
        f.boite((0.004, 0.018, 0.012), (x * 0.1315, 0, Z + 0.030), acier(), 0.001)
        f.tour([(0.0075, -0.0014), (0.0105, -0.0014), (0.0105, 0.0014), (0.0075, 0.0014)], acier(), 16, pose=Matrix.Translation((x * 0.1355, 0, Z + 0.021)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        # Grenouillères, sur le dessus et la face.
        X = x * 0.083
        f.boite((0.030, 0.030, 0.0030), (X, -0.012, Z + 0.0755), acier(), 0.001)
        f.boite((0.030, 0.0030, 0.032), (X, -0.0510, Z + 0.0560), acier(), 0.001)
        f.profil([(-0.0500, Z + 0.0770), (-0.0545, Z + 0.0740), (-0.0560, Z + 0.0480), (-0.0600, Z + 0.0420), (-0.0585, Z + 0.0405), (-0.0530, Z + 0.0460)], X - 0.0105, X + 0.0105, acier(), moule=0.0010)
        f.fil([(X - 0.0085, -0.0515, Z + 0.070), (X - 0.0085, -0.020, Z + 0.0790), (X + 0.0085, -0.020, Z + 0.0790), (X + 0.0085, -0.0515, Z + 0.070)], 0.0013, acier(), 6)
        f.boite((0.024, 0.006, 0.006), (X, -0.0175, Z + 0.0785), acier(), 0.0015)
        # Attaches de la poignée.
        f.boite((0.022, 0.030, 0.006), (x * 0.052, 0, Z + 0.0770), sombre(), 0.002)
        f.fil([(x * 0.052, 0, Z + 0.078), (x * 0.052, 0, Z + 0.112), (x * 0.044, 0, Z + 0.121)], 0.0042, acier(), 10)
    f.rond(0.0042, (-0.110, 0, Z - 0.0765), (0.110, 0, Z - 0.0765), acier(), 10)
    for k in range(7):
        f.rond(0.0052, (-0.110 + 0.0333 * k, 0, Z - 0.0765), (-0.094 + 0.0333 * k, 0, Z - 0.0765), acier(), 10)
    profil = [(0.0, 0.0), (0.0090, 0.0), (0.0115, 0.004)]
    for k in range(7):
        profil += [(0.0125, 0.010 + 0.0115 * k), (0.0125, 0.0145 + 0.0115 * k), (0.0108, 0.0165 + 0.0115 * k), (0.0108, 0.0195 + 0.0115 * k)]
    profil += [(0.0115, 0.092), (0.0090, 0.096), (0.0, 0.096)]
    f.tour(profil, gomme(), 18, ferme=False, pose=Matrix.Translation((-0.048, 0, Z + 0.121)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))

    # L'éclair dans son rond, au milieu de la face.
    f.rond(0.0320, (0, -0.0480, Z), (0, -0.0505, Z), sombre(), 32)
    f.rond(0.0290, (0, -0.0500, Z), (0, -0.0510, Z), jaune(), 32)
    eclair(f, 0, -0.0522, Z, 0.046, encre())
    # Deux tournevis isolés à droite, une pince à gauche, chacun sous sa sangle.
    for x, mat, haut in ((0.060, rouge(), 0.0), (0.082, vert(), -0.006)):
        p = Matrix.Translation((x, -0.0600, Z - 0.052 + haut))
        f.rond(0.0022, (0, 0, 0.004), (0, 0, 0.050), acier(), 8, pose=p)
        f.rond(0.0036, (0, 0, 0.014), (0, 0, 0.050), mat, 10, pose=p)
        f.tour([(0.0, 0.048), (0.0062, 0.048), (0.0078, 0.054), (0.0062, 0.060), (0.0078, 0.068), (0.0084, 0.082), (0.0072, 0.092), (0.0, 0.094)], mat, 12, ferme=False, pose=p)
        for k in range(6):
            t = math.tau * k / 6
            f.boite((0.0016, 0.0016, 0.022), (0.0080 * math.cos(t), 0.0080 * math.sin(t), 0.076), encre(), pose=p)
    for s in (-1, 1):
        q = Matrix.Translation((-0.071, -0.0590, Z + 0.012)) @ Matrix.Rotation(s * 0.10, 4, "Y")
        f.profil([(-s * 0.0005, 0.000), (-s * 0.0090, 0.004), (-s * 0.0075, 0.018), (-s * 0.0035, 0.034), (-s * 0.0005, 0.034)], -0.0035, 0.0035, acier(), pose=q @ PLAT, moule=0.0008)
        f.souple([(s * 0.004, 0, 0.004), (s * 0.013, 0, -0.012), (s * 0.014, 0, -0.034), (s * 0.010, 0, -0.058)], 0.0050, rouge(), 10, 0.01, pose=q)
    f.rond(0.0060, (-0.071, -0.0545, Z + 0.016), (-0.071, -0.0640, Z + 0.016), acier(), 14)
    for x0, x1, z in ((0.046, 0.096, Z - 0.022), (-0.094, -0.048, Z - 0.016)):
        f.boite((x1 - x0, 0.0022, 0.012), ((x0 + x1) / 2, -0.0700, z), cuir(), 0.0008)
        for x in (x0, x1):
            f.boite((0.0022, 0.020, 0.012), (x, -0.0600, z), cuir(), 0.0006)
            f.rond(0.0030, (x, -0.0705, z), (x, -0.0722, z), bronze(), 8)
    f.finir()


def plaque_signal():
    """Support d'une plaque de tools/signaletique.gd, 0,60 x 0,214 m : tôle pliée sur quatre entretoises, rondelles et
    vis. L'image est posée par atelier.gd, à y = -0,0235."""
    f = Forme("Plaque_signal")
    f.boite((0.600, 0.0030, 0.214), (0, -0.0185, 0), machine(), 0.0008)
    f.cadre(arrondi(0.604, 0.218, 0.014), arrondi(0.588, 0.202, 0.009), 0.012, 0.0265, acier(), FACE, 0.0012)
    for x in (-0.272, 0.272):
        for z in (-0.079, 0.079):
            f.rond(0.0110, (x, 0.0, z), (x, -0.020, z), sombre(), 14)
            f.rond(0.0135, (x, -0.0200, z), (x, -0.0265, z), acier(), 18)
            f.rond(0.0088, (x, -0.0255, z), (x, -0.0320, z), acier(), 6)
    f.finir()


def trappe_filtres():
    """Accès aux filtres du distributeur, 0,54 x 0,54 m : porte en inox sur charnière, ouïes devant la cartouche,
    poignée étrier et deux verrous quart de tour."""
    f = Forme("Trappe_filtres")
    f.cadre(arrondi(0.560, 0.560, 0.022), arrondi(0.500, 0.500, 0.014), -0.012, 0.012, sombre(), FACE, 0.003)
    f.boite((0.516, 0.022, 0.516), (0, -0.016, 0), acier(), 0.009)
    # Ouïes : on devine le média plissé derrière.
    f.boite((0.330, 0.0030, 0.168), (-0.040, -0.0270, -0.120), encre())
    for k in range(22):
        f.boite((0.0060, 0.0030, 0.160), (-0.040 - 0.156 + 0.0149 * k, -0.0280, -0.120), etiquette() if k % 5 else oxyde())
    f.cadre(arrondi(0.352, 0.190, 0.014), arrondi(0.322, 0.160, 0.008), 0.024, 0.036, acier(), Matrix.Translation((-0.040, 0, -0.120)) @ FACE, 0.002)
    for k in range(6):
        f.boite((0.326, 0.016, 0.0030), (0, 0, 0), acier(), pose=Matrix.Translation((-0.040, -0.0340, -0.185 + 0.026 * k)) @ Matrix.Rotation(0.75, 4, "X"))
    # Charnière à gauche.
    f.rond(0.0085, (-0.262, -0.022, -0.215), (-0.262, -0.022, 0.215), sombre(), 12)
    for z in (-0.17, 0.0, 0.17):
        f.rond(0.0115, (-0.262, -0.022, z - 0.035), (-0.262, -0.022, z + 0.035), acier(), 14)
    # Poignée étrier et verrous.
    f.souple([(-0.085, -0.024, 0.040), (-0.085, -0.066, 0.040), (0.0, -0.070, 0.040), (0.085, -0.066, 0.040), (0.085, -0.024, 0.040)], 0.0095, jaune(), 12, 0.012)
    for x in (-0.085, 0.085):
        f.rond(0.018, (x, -0.026, 0.040), (x, -0.032, 0.040), acier(), 18)
    for z in (-0.165, 0.165):
        f.rond(0.023, (0.215, -0.026, z), (0.215, -0.034, z), sombre(), 22)
        f.boite((0.040, 0.010, 0.012), (0, 0, 0), acier(), 0.003, Matrix.Translation((0.215, -0.038, z)) @ Matrix.Rotation(0.5 if z > 0 else -0.2, 4, "Y"))
    for x in (-0.20, 0.0, 0.20):
        for z in (-0.236, 0.236):
            vis(f, x, -0.0275, z, 0.0060)
    # Le nettoyage laisse des coulures sous les ouïes.
    alea = random.Random(3)
    for _ in range(9):
        x, l = alea.uniform(-0.19, 0.11), alea.uniform(0.008, 0.026)
        f.boite((alea.uniform(0.003, 0.009), 0.0008, l), (x, -0.0274, -0.215 - l / 2), rouille())
    f.finir()


def boite_issue():
    """Bloc d'issue de secours, 0,78 x 0,33 x 0,10 m : boîtier de plastique vieilli, joint, vitre en relief, presse-étoupe.
    L'image éclairée de l'intérieur est posée par construire_scenes.gd, à y = -0,070."""
    f = Forme("Boite_issue")
    f.cadre(arrondi(0.800, 0.330, 0.018), arrondi(0.60, 0.16, 0.01), 0.0, 0.008, machine(), FACE, 0.002)
    for x in (-0.386, 0.386):
        for z in (-0.145, 0.145):
            f.rond(0.0085, (x, -0.007, z), (x, -0.013, z), acier(), 6)
    # Corps creux, évasé en deux temps, puis la lunette et son joint.
    f.cadre(arrondi(0.744, 0.290, 0.030), arrondi(0.700, 0.246, 0.018), 0.006, 0.050, plastique(), FACE, 0.004)
    f.cadre(arrondi(0.728, 0.274, 0.026), arrondi(0.690, 0.236, 0.016), 0.046, 0.056, gomme(), FACE)
    f.cadre(arrondi(0.752, 0.298, 0.032), arrondi(0.668, 0.214, 0.020), 0.054, 0.092, plastique(), FACE, 0.007)
    f.cadre(arrondi(0.674, 0.220, 0.022), arrondi(0.652, 0.198, 0.016), 0.074, 0.089, gomme(), FACE, 0.002)
    # Vitre bombée : trois gradins adoucis.
    vitre = [(0.660, 0.206, 0.018, 0.082), (0.656, 0.202, 0.018, 0.092), (0.640, 0.186, 0.022, 0.099), (0.590, 0.140, 0.030, 0.1025)]
    for (a, b, r, y0), (c, d, q, y1) in zip(vitre, vitre[1:]):
        _gradin(f, arrondi(a, b, r), y0, arrondi(c, d, q), y1)
    _couvercle(f, arrondi(*vitre[-1][:3]), vitre[-1][3])
    for x in (-0.352, 0.352):
        for z in (-0.125, 0.125):
            f.rond(0.0095, (x, -0.090, z), (x, -0.0935, z), sombre(), 14)
            vis(f, x, -0.0945, z, 0.0070)
    # Deux attaches en haut, une languette d'ouverture en bas, un bouton d'essai.
    for x in (-0.22, 0.22):
        f.boite((0.060, 0.034, 0.012), (x, -0.058, 0.151), acier(), 0.003)
        f.rond(0.005, (x - 0.026, -0.070, 0.158), (x + 0.026, -0.070, 0.158), acier(), 10)
        f.boite((0.044, 0.044, 0.010), (x, -0.060, -0.152), acier(), 0.003)
    f.rond(0.010, (0.13, -0.070, -0.147), (0.13, -0.070, -0.156), rouge(), 14)
    # L'alimentation descend du plafond par un tube et son presse-étoupe.
    for z0, z1, r, n in ((0.140, 0.152, 0.024, 20), (0.152, 0.168, 0.021, 6), (0.168, 0.180, 0.0165, 18)):
        f.rond(r, (0, -0.032, z0), (0, -0.032, z1), bronze(), n)
    f.rond(0.0115, (0, -0.032, 0.175), (0, -0.032, 0.585), coque(), 14)
    f.boite((0.052, 0.018, 0.020), (0, -0.032, 0.42), acier(), 0.004)
    f.boite((0.014, 0.032, 0.014), (0, -0.016, 0.42), acier())
    f.finir()


def _gradin(f, dehors, y0, dedans, y1):
    p = bmesh.new()
    a = [p.verts.new((x, -y0, z)) for x, z in dehors]
    b = [p.verts.new((x, -y1, z)) for x, z in dedans]
    for k in range(len(a)):
        p.faces.new((a[k], a[(k + 1) % len(a)], b[(k + 1) % len(a)], b[k]))
    bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
    for face in p.faces:
        face.normal_update()
        if face.normal.y > 0 or (abs(face.normal.y) < 1e-4 and face.normal.dot(face.calc_center_median()) < 0):
            face.normal_flip()
    f._verser(p, capot(), None)


def _couvercle(f, contour, y):
    p = bmesh.new()
    face = p.faces.new([p.verts.new((x, -y, z)) for x, z in contour])
    face.normal_update()
    if face.normal.y > 0:
        face.normal_flip()
    f._verser(p, capot(), None)


def coffret_electrique():
    """Coffret électrique d'un module, 0,36 x 0,50 x 0,12 m : porte sur charnières, serrure quart de tour, auvent,
    presse-étoupes. Bandeau rouge peint ; le mot et l'éclair au pochoir sont posés par atelier.gd."""
    f = Forme("Coffret_electrique")
    alea = random.Random(9)
    f.boite((0.348, 0.100, 0.488), (0, -0.050, 0), machine(), 0.010)
    f.boite((0.330, 0.006, 0.470), (0, -0.1010, 0), gomme(), 0.002)
    f.boite((0.336, 0.018, 0.476), (0, -0.1110, 0), plastique(), 0.007)
    # Pourtour embouti de la porte ; son milieu est à y = -0,120.
    f.cadre(arrondi(0.322, 0.462, 0.014), arrondi(0.296, 0.436, 0.008), 0.118, 0.1232, plastique(), FACE, 0.002)
    f.boite((0.292, 0.0030, 0.062), (0, -0.1206, 0.085), rouge())
    for s in (-1, 1):
        f.boite((0.292, 0.0014, 0.0035), (0, -0.1204, 0.085 + s * 0.0345), etiquette())
    # Auvent contre les gouttes.
    f.profil([(0.0, 0.262), (-0.132, 0.250), (-0.140, 0.240), (-0.136, 0.238), (-0.130, 0.245), (0.0, 0.244)], -0.184, 0.184, coque(), moule=0.0012)
    for z in (-0.150, 0.150):
        for k in range(3):
            f.rond(0.0070, (-0.1720, -0.1160, z - 0.030 + 0.0205 * k), (-0.1720, -0.1160, z - 0.011 + 0.0205 * k), acier(), 10)
        f.boite((0.026, 0.003, 0.054), (-0.1540, -0.1215, z), acier(), 0.001)
        for s in (-1, 1):
            vis(f, -0.1500, -0.1230, z + s * 0.016, 0.0042)
    # Serrure quart de tour, à droite.
    q = Matrix.Translation((0.124, -0.120, -0.020)) @ FACE
    f.tour([(0.0, 0.0), (0.0200, 0.0), (0.0200, 0.004), (0.0160, 0.007), (0.0, 0.007)], acier(), 24, ferme=False, pose=q)
    f.boite((0.011, 0.040, 0.013), (0, 0, 0.011), sombre(), 0.003, q @ Matrix.Rotation(0.12, 4, "Z"))
    # Flancs : ouïes et pattes de fixation.
    for s in (-1, 1):
        f.boite((0.002, 0.060, 0.100), (s * 0.1742, -0.050, -0.090), encre())
        for k in range(7):
            f.boite((0.009, 0.060, 0.003), (0, 0, 0), machine(), pose=Matrix.Translation((s * 0.1765, -0.050, -0.132 + 0.014 * k)) @ Matrix.Rotation(s * 0.7, 4, "Y"))
        for z in (-0.190, 0.190):
            f.boite((0.030, 0.006, 0.036), (s * 0.188, -0.003, z), acier(), 0.0015)
            f.rond(0.0062, (s * 0.193, -0.005, z), (s * 0.193, -0.011, z), acier(), 6)
    # Presse-étoupes : un câble repart dans le mur, l'autre est bouché.
    f.rond(0.030, (0, -0.050, 0.240), (0, -0.050, 0.268), bronze(), 6)
    for x in (-0.090, -0.040, 0.060):
        f.rond(0.0165, (x, -0.055, -0.242), (x, -0.055, -0.254), bronze(), 6)
        f.rond(0.0130, (x, -0.055, -0.254), (x, -0.055, -0.266), sombre(), 14)
    for x, d in ((-0.090, 0.012), (-0.040, -0.006)):
        f.souple([(x, -0.055, -0.262), (x, -0.056, -0.300), (x + d, -0.044, -0.345), (x + d, -0.012, -0.368), (x + d, 0.004, -0.372)], 0.0085, gomme(), 10, 0.012)
        f.rond(0.016, (x + d, 0.0, -0.371), (x + d, -0.006, -0.371), sombre(), 14)
    # Peinture partie au bord de la porte et autour de la serrure.
    for _ in range(12):
        x, z = (alea.choice((-1, 1)) * alea.uniform(0.150, 0.158), alea.uniform(-0.220, 0.040)) if alea.random() < 0.6 else (alea.uniform(-0.15, 0.15), -alea.uniform(0.220, 0.228))
        f.rond(alea.uniform(0.0015, 0.0040), (x, -0.1228, z), (x, -0.1235, z), rouille(), 7)
    f.finir()


def trappe_treuil():
    """Réducteur du treuil d'ascenseur, 0,28 x 0,36 m : carter de fonte boulonné, deux câbles qui montent, cliquet et
    graisseur. Origine contre le mur, au milieu ; l'axe de la manivelle est à z = -0,04, sa face à y = -0,060."""
    f = Forme("Trappe_treuil")
    Z = -0.040
    f.cadre(arrondi(0.280, 0.360, 0.024), arrondi(0.06, 0.06, 0.02), 0.0, 0.010, coque(), FACE, 0.003)
    for x in (-0.120, 0.120):
        for z in (-0.160, 0.160):
            f.rond(0.0085, (x, -0.009, z), (x, -0.016, z), acier(), 6)
    c = Matrix.Translation((0, 0, Z)) @ FACE
    f.tour([(0.0, 0.008), (0.112, 0.008), (0.112, 0.020), (0.106, 0.024), (0.096, 0.026), (0.092, 0.042), (0.080, 0.050), (0.040, 0.053), (0.034, 0.057), (0.0, 0.057)], machine(), 48, ferme=False, pose=c)
    for k in range(10):
        t = math.tau * k / 10 + 0.16
        f.rond(0.0060, (0.102 * math.cos(t), -0.022, Z + 0.102 * math.sin(t)), (0.102 * math.cos(t), -0.030, Z + 0.102 * math.sin(t)), acier(), 6)
    # Nervures de fonderie entre l'axe et le bord.
    for k in range(5):
        t = math.tau * k / 5 + 0.9
        f.boite((0.034, 0.008, 0.008), (0.062, 0, 0), machine(), 0.002, Matrix.Translation((0, -0.0515, Z)) @ Matrix.Rotation(t, 4, "Y"))
    # Le sens de rotation, gravé puis peint : un arc et sa pointe, pas de mot.
    for k in range(9):
        t = math.radians(150 - 11 * k)
        f.boite((0.0052, 0.0010, 0.0155), (0, 0, 0), etiquette(), pose=Matrix.Translation((0.0705 * math.cos(t), -0.0516, Z + 0.0705 * math.sin(t))) @ Matrix.Rotation(-t, 4, "Y"))
    t = math.radians(48)
    f.rond(0.0135, (0.0705 * math.cos(t), -0.0508, Z + 0.0705 * math.sin(t)), (0.0705 * math.cos(t), -0.0522, Z + 0.0705 * math.sin(t)), etiquette(), 3)
    f.tour([(0.0, 0.055), (0.026, 0.055), (0.026, 0.062), (0.015, 0.066), (0.0, 0.066)], bronze(), 24, ferme=False, pose=c)
    # Les câbles sortent du tambour et partent vers le haut, sous leurs serre-câbles.
    for x in (-0.100, -0.082):
        f.souple([(x + 0.016, -0.020, 0.044), (x, -0.022, 0.085), (x, -0.022, 0.215)], 0.0042, acier(), 8, 0.006, 0.12)
    f.boite((0.044, 0.016, 0.016), (-0.091, -0.020, 0.112), bronze(), 0.003)
    f.boite((0.054, 0.024, 0.026), (-0.091, -0.014, 0.172), coque(), 0.004)
    for x in (-0.108, -0.074):
        f.rond(0.0045, (x, -0.026, 0.112), (x, -0.032, 0.112), acier(), 6)
    # Graisseur à bille, et la graisse noire qui en a coulé.
    f.rond(0.0060, (0.070, -0.036, Z - 0.056), (0.082, -0.048, Z - 0.066), bronze(), 6)
    f.rond(0.0034, (0.082, -0.048, Z - 0.066), (0.088, -0.054, Z - 0.071), acier(), 10)
    f.souple([(0.078, -0.040, Z - 0.068), (0.080, -0.030, Z - 0.088), (0.080, -0.013, Z - 0.104), (0.081, -0.0115, Z - 0.128)], 0.0040, encre(), 7, 0.012)
    # Cliquet qui retient la charge.
    f.boite((0.012, 0.007, 0.046), (0, 0, 0), rouge(), 0.002, Matrix.Translation((-0.050, -0.056, Z - 0.040)) @ Matrix.Rotation(-0.75, 4, "Y"))
    f.rond(0.0058, (-0.066, -0.048, Z - 0.056), (-0.066, -0.064, Z - 0.056), acier(), 6)
    f.finir()


def manivelle():
    """Manivelle forgée : moyeu fendu et serré par un boulon, bras galbé, poignée tournante. Origine sur l'axe, contre le
    carter ; elle tourne autour de Y, la poignée vers -Y."""
    f = Forme("Manivelle")
    f.tour([(0.0, 0.004), (0.0165, 0.004), (0.0185, 0.008), (0.0185, 0.026), (0.0165, 0.030), (0.0, 0.030)], acier(), 24, ferme=False, pose=FACE)
    f.boite((0.0155, 0.006, 0.0155), (0, -0.031, 0), sombre(), 0.0015)
    f.rond(0.0052, (-0.022, -0.017, -0.013), (0.022, -0.017, -0.013), acier(), 6)
    # Le bras : une suite de sections ovales qui s'écartent du carter.
    points = [(0.000, 0.017, 0.0150, 0.0085), (0.020, 0.018, 0.0125, 0.0070), (0.045, 0.022, 0.0095, 0.0060), (0.072, 0.028, 0.0095, 0.0060), (0.088, 0.031, 0.0125, 0.0070), (0.098, 0.031, 0.0090, 0.0060)]
    p = bmesh.new()
    rangs = [[p.verts.new((a * math.cos(math.tau * k / 14), -y + b * math.sin(math.tau * k / 14), z)) for k in range(14)] for z, y, a, b in points]
    for a, b in zip(rangs, rangs[1:]):
        for k in range(14):
            p.faces.new((a[k], a[(k + 1) % 14], b[(k + 1) % 14], b[k])).smooth = True
    p.faces.new(rangs[0])
    p.faces.new(rangs[-1])
    bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
    f._verser(p, acier(), None)
    poignee = Matrix.Translation((0, 0, 0.088)) @ FACE
    f.tour([(0.0, 0.034), (0.0105, 0.034), (0.0105, 0.040), (0.0, 0.040)], bronze(), 18, ferme=False, pose=poignee)
    f.tour([(0.0, 0.040), (0.0100, 0.040), (0.0125, 0.046), (0.0140, 0.060), (0.0135, 0.078), (0.0110, 0.092), (0.0120, 0.099), (0.0095, 0.106), (0.0, 0.107)], rouge(), 20, ferme=False, pose=poignee)
    f.rond(0.0052, (0, -0.105, 0.088), (0, -0.110, 0.088), acier(), 6)
    f.finir()


def grille_ascenseur(nom, large):
    """Grille de cabine, haute de 2,20 m : cadre de tube, croisillons rivetés, barre basse à bourrelet. Origine en bas, au
    milieu. Elle monte d'un bloc avec les portes."""
    f = Forme(nom)
    alea = random.Random(3)
    haut, d = 2.20, large / 2
    for s in (-1, 1):
        # Montants en U, et leurs galets de guidage.
        f.boite((0.036, 0.006, haut), (s * (d - 0.018), 0.016, haut / 2), jaune(), 0.0015)
        f.boite((0.006, 0.030, haut), (s * (d - 0.003), 0.000, haut / 2), jaune(), 0.0015)
        f.boite((0.006, 0.022, haut - 0.10), (s * (d - 0.033), 0.005, haut / 2), jaune(), 0.0015)
        for z in (0.30, 1.10, 1.90):
            f.rond(0.015, (s * (d - 0.018), -0.016, z), (s * (d - 0.018), -0.002, z), gomme(), 16)
            f.rond(0.0055, (s * (d - 0.018), -0.019, z), (s * (d - 0.018), 0.000, z), acier(), 6)
    for z, h in ((haut - 0.030, 0.060), (haut / 2, 0.046)):
        f.boite((large - 0.072, 0.026, h), (0, 0.004, z), jaune(), 0.005)
        for k in range(round(large / 0.22) + 1):
            x = -(d - 0.07) + k * (large - 0.14) / round(large / 0.22)
            f.rond(0.0060, (x, -0.008, z), (x, -0.013, z), acier(), 8)
    # Poignée de tirage en creux, au milieu.
    f.cadre(arrondi(0.17, 0.085, 0.02), arrondi(0.135, 0.050, 0.014), 0.008, 0.016, acier(), Matrix.Translation((0, 0, haut / 2)) @ FACE, 0.002)
    f.boite((0.136, 0.003, 0.051), (0, -0.0095, haut / 2), encre())
    # Barre basse : chevrons usés, et un bourrelet de caoutchouc qui touche le seuil.
    f.boite((large - 0.072, 0.034, 0.110), (0, 0.002, 0.083), jaune(), 0.005)
    x = -d + 0.075
    while x < d - 0.085:
        f.profil([(-(x + a), z) for a, z in ((0.0, 0.034), (0.040, 0.034), (0.085, 0.132), (0.045, 0.132))], -0.0172, -0.0154, encre(), pose=PLAT)
        x += 0.085
    f.tour([(0.016, -d + 0.036), (0.016, d - 0.036)], gomme(), 14, ferme=False, pose=Matrix.Translation((0, 0.002, 0.020)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    for _ in range(round(large * 14)):
        x, z, r = alea.uniform(-d + 0.05, d - 0.05), alea.uniform(0.032, 0.058), alea.uniform(0.0015, 0.0045)
        f.rond(r, (x, -0.0146, z), (x, -0.0166, z), rouille(), 7)
    # Croisillons : deux nappes de plats croisés, rivetées là où elles se croisent.
    for z0, z1 in ((0.140, haut / 2 - 0.020), (haut / 2 + 0.020, haut - 0.058)):
        x0, x1 = -d + 0.036, d - 0.036
        cases = max(3, round((x1 - x0) / 0.15))
        pas = (x1 - x0) / cases
        rangs = round((z1 - z0) / (pas * 1.25))
        pz = (z1 - z0) / rangs
        for s, y in ((1, 0.000), (-1, 0.0065)):
            for k in range(-rangs, cases + rangs):
                # Le plat passe par (k, 0) et monte d'un rang par case ; on garde ce qui est dans le cadre.
                a, b = max(0, -k), min(rangs, cases - k)
                if b <= a:
                    continue
                gauche = [x0 + (k + t) * pas if s > 0 else x1 - (k + t) * pas for t in (a, b)]
                A, B = Vector((gauche[0], y, z0 + a * pz)), Vector((gauche[1], y, z0 + b * pz))
                v = B - A
                f.boite((0.0170, 0.0040, v.length), (0, 0, 0), acier(), pose=Matrix.Translation((A + B) / 2) @ v.to_track_quat("Z", "Y").to_matrix().to_4x4() @ _dresser(v))
        for i in range(cases + 1):
            for j in range(rangs + 1):
                # Les deux nappes partent des mêmes coins : elles se croisent sur la grille, et au milieu des cases.
                X, Zc = x0 + i * pas, z0 + j * pz
                if 0 < i < cases and 0 < j < rangs:
                    f.rond(0.0062, (X, -0.0055, Zc), (X, 0.0110, Zc), bronze(), 6)
                if i < cases and j < rangs:
                    f.rond(0.0062, (X + pas / 2, -0.0055, Zc + pz / 2), (X + pas / 2, 0.0110, Zc + pz / 2), bronze(), 6)
    f.finir()


def _dresser(v):
    """Tourne un plat autour de sa longueur pour que son épaisseur reste suivant Y."""
    q = v.to_track_quat("Z", "Y").to_matrix()
    y = q @ Vector((0, 1, 0))
    return Matrix.Identity(4) if abs(y.y) > 0.7 else Matrix.Rotation(math.pi / 2, 4, "Z")


def panneau_extincteur():
    """Niche d'extincteur, 0,42 x 0,84 m : tôle emboutie au cadre rouge, deux colliers à sangle, chevrons, fiche de contrôle,
    et une plaque émaillée en haut pour le pictogramme (posé par construire_scenes.gd à z = 0,43). Origine au mur, au milieu."""
    f = Forme("Panneau_extincteur")
    f.cadre(arrondi(0.420, 0.840, 0.045), arrondi(0.350, 0.770, 0.030), 0.0, 0.026, rouge(), FACE, 0.006)
    f.boite((0.360, 0.006, 0.780), (0, -0.005, 0), plastique())
    for x in (-0.115, -0.060, 0.060, 0.115):
        f.boite((0.022, 0.008, 0.600), (x, -0.0100, 0.02), plastique(), 0.0035)
    for x in (-0.192, 0.192):
        for z in (-0.385, 0.0, 0.385):
            f.rond(0.0075, (x, -0.0245, z), (x, -0.0305, z), acier(), 6)
    # Chevrons au pied.
    f.boite((0.346, 0.002, 0.050), (0, -0.0140, -0.352), jaune())
    x = -0.170
    while x < 0.135:
        f.profil([(-(x + a), z) for a, z in ((0.0, -0.375), (0.020, -0.375), (0.045, -0.329), (0.025, -0.329))], -0.0172, -0.0150, encre(), pose=PLAT)
        x += 0.045
    # Colliers : une patte, un demi-cercle garni de caoutchouc, sa sangle ouverte sur le devant.
    for z in (-0.100, 0.150):
        f.boite((0.060, 0.050, 0.030), (0, -0.030, z), acier(), 0.003)
        contour = [math.radians(a) for a in range(200, -21, -11)]
        for r0, r1, h, mat in ((0.0835, 0.0865, 0.026, acier()), (0.0815, 0.0836, 0.020, gomme())):
            dehors = [(r1 * math.cos(a), 0.110 - r1 * math.sin(a)) for a in contour]
            dedans = [(r0 * math.cos(a), 0.110 - r0 * math.sin(a)) for a in contour]
            f.cadre([(x, -y) for x, y in dehors], [(x, -y) for x, y in dedans], z - h / 2, z + h / 2, mat, ouvert=True)
        for s in (-1, 1):
            f.boite((0.010, 0.016, 0.030), (s * 0.0830, -0.142, z), acier(), 0.002)
            f.rond(0.0040, (s * 0.0860, -0.142, z), (s * 0.0935, -0.142, z), bronze(), 8)
    # Fiche de contrôle pendue à son fil.
    f.fil([(0.150, -0.016, 0.250), (0.152, -0.018, 0.205)], 0.0008, acier(), 5)
    fiche = Matrix.Translation((0.152, -0.0185, 0.160)) @ Matrix.Rotation(0.07, 4, "Y")
    f.boite((0.050, 0.0012, 0.088), (0, 0, 0), etiquette(), pose=fiche)
    f.boite((0.050, 0.0028, 0.014), (0, -0.0006, 0.037), rouge(), pose=fiche)
    for k in range(5):
        f.boite((0.038, 0.0028, 0.0016), (0, -0.0006, 0.020 - 0.011 * k), encre(), pose=fiche)
    # Cadre de la plaque émaillée, tenu par deux équerres.
    f.cadre(arrondi(0.196, 0.196, 0.020), arrondi(0.172, 0.172, 0.012), 0.026, 0.042, acier(), Matrix.Translation((0, 0, 0.430)) @ FACE, 0.003)
    f.boite((0.184, 0.004, 0.184), (0, -0.0290, 0.430), rouge())
    for x in (-0.070, 0.070):
        f.boite((0.018, 0.030, 0.060), (x, -0.014, 0.395), acier(), 0.002)
    f.finir()


def radar():
    """Radar d'approche, 0,50 x 0,62 m, encastré : façade moulée, tube rond au fond de sa lunette, couronne graduée, molettes et
    bascules. Origine sur la face du mur, au centre du tube. Le verre est un objet à part, pour son image."""
    f = Forme("Radar")
    B = -0.050
    bas = Matrix.Translation((0, 0, B)) @ FACE
    f.cadre(arrondi(0.520, 0.640, 0.040), arrondi(0.476, 0.596, 0.028), -0.004, 0.016, coque(), bas, 0.005)
    # La façade est percée d'un rond : 48 points, du même angle dedans et dehors.
    def carre(t):
        c, s = math.cos(t), math.sin(t)
        k = min(0.240 / max(abs(c), 1e-6), (0.300 + B if s > 0 else 0.300 - B) / max(abs(s), 1e-6))
        return c * k, s * k
    angles = [math.tau * k / 96 for k in range(96)]
    f.cadre([carre(t) for t in angles], [(0.176 * math.cos(t), 0.176 * math.sin(t)) for t in angles], 0.002, 0.012, plastique(), FACE)
    # Lunette : gros bourrelet, puis un cône noir qui descend vers le verre.
    f.tour([(0.214, 0.010), (0.214, 0.020), (0.206, 0.030), (0.190, 0.033), (0.180, 0.030), (0.172, 0.020), (0.168, -0.008), (0.176, -0.012)], plastique(), 72, ferme=False, pose=FACE)
    f.tour([(0.1735, 0.0235), (0.1710, 0.0200), (0.1660, -0.010), (0.1600, -0.012)], gomme(), 72, ferme=False, pose=FACE)
    f.tour([(0.170, -0.060), (0.170, -0.012), (0.150, -0.030), (0.0, -0.040)], encre(), 48, ferme=False, pose=FACE)
    for k in range(72):
        t = math.tau * k / 72
        fort, moyen = k % 18 == 0, k % 6 == 0
        longueur = 0.0110 if fort else 0.0080 if moyen else 0.0045
        f.boite((longueur, 0.0008, 0.0022 if moyen else 0.0011), (0.2060 - longueur / 2, 0, 0), rouge() if fort else encre(),
            pose=Matrix.Rotation(-t, 4, "Y") @ Matrix.Translation((0, -0.0325, 0)))
    for k in range(4):
        t = math.tau * (k + 0.5) / 4
        vis(f, 0.240 * math.cos(t) * 0.98, -0.0115, 0.240 * math.sin(t) * 0.98, 0.0075)
    for x in (-0.228, 0.228):
        vis(f, x, -0.0115, -0.336, 0.0060)
    # Pupitre : trois molettes à repère, deux bascules, une plaque.
    f.cadre(arrondi(0.440, 0.088, 0.014), arrondi(0.428, 0.076, 0.010), 0.0115, 0.0145, coque(), Matrix.Translation((0, 0, -0.283)) @ FACE)
    for k, x in enumerate((-0.178, -0.112, -0.046)):
        m = Matrix.Translation((x, -0.012, -0.283)) @ FACE
        f.tour([(0.0, 0.0), (0.0250, 0.0), (0.0250, 0.002), (0.0, 0.002)], sombre(), 28, ferme=False, pose=m)
        f.tour([(0.0, 0.002), (0.0190, 0.002), (0.0190, 0.008), (0.0155, 0.011), (0.0140, 0.022), (0.0120, 0.024), (0.0, 0.024)], gomme(), 24, ferme=False, pose=m)
        for i in range(14):
            t = math.tau * i / 14
            f.boite((0.0020, 0.0026, 0.011), (0.0150 * math.cos(t), 0.0150 * math.sin(t), 0.016), gomme(), pose=m)
        f.boite((0.0018, 0.011, 0.0010), (0, 0.006, 0.0244), etiquette(), pose=m @ Matrix.Rotation((0.6, -0.9, 0.1)[k], 4, "Z"))
        for i in range(7):
            f.boite((0.0034, 0.0010, 0.0006), (0.0290, 0, 0.0008), encre(), pose=m @ Matrix.Rotation(math.radians(225 - 45 * i), 4, "Z"))
    for k, x in enumerate((0.014, 0.050)):
        f.rond(0.0095, (x, -0.011, -0.283), (x, -0.016, -0.283), acier(), 6)
        f.rond(0.0040, (x, -0.014, -0.283), (x, -0.038, -0.283 + (0.010, -0.010)[k]), acier(), 10, 0.0052)
    f.boite((0.118, 0.003, 0.034), (0.140, -0.0130, -0.283), sombre(), 0.001)
    for x in (0.087, 0.193):
        vis(f, x, -0.0140, -0.283, 0.0034)
    f.finir()
    # Le verre bombé : un dôme de 0,166 de rayon, 12 mm de flèche.
    v = Forme("Radar_verre")
    R, fleche = 0.1665, 0.014
    v.tour([(R * k / 12, 0.002 + fleche * (1 - (k / 12) ** 2)) for k in range(13)], capot(), 64, ferme=False, pose=FACE)
    v.finir()


def carburant():
    """Ravitaillement des vaisseaux : le raccord au bout du tuyau, sa bague qui se visse, la prise au mur et l'étui."""
    # Raccord : la bouche à l'origine, vers +Y ; le tuyau repart de y = -0,30.
    f = Forme("Raccord_carburant")
    f.tour([(0.0, 0.020), (0.040, 0.020), (0.044, 0.014), (0.044, -0.060), (0.052, -0.070), (0.052, -0.085), (0.046, -0.095), (0.040, -0.150), (0.034, -0.180), (0.034, -0.215), (0.0, -0.215)], acier(), 32, ferme=False, pose=DEVANT)
    f.tour([(0.0, 0.0205), (0.030, 0.0205), (0.030, 0.012), (0.0, 0.006)], encre(), 24, ferme=False, pose=DEVANT)
    f.tour([(0.046, -0.100), (0.050, -0.102), (0.050, -0.112), (0.0445, -0.114)], rouge(), 32, pose=DEVANT)
    for s in (-1, 1):
        f.souple([(s * 0.036, -0.088, 0), (s * 0.092, -0.100, 0), (s * 0.104, -0.130, 0), (s * 0.104, -0.185, 0), (s * 0.090, -0.212, 0), (s * 0.030, -0.205, 0)], 0.0085, acier(), 12, 0.014)
        f.tour([(0.0, -0.030), (0.0125, -0.030), (0.0140, -0.024), (0.0125, -0.014), (0.0140, -0.004), (0.0125, 0.006), (0.0140, 0.016), (0.0125, 0.026), (0.0, 0.026)], gomme(), 16, ferme=False, pose=Matrix.Translation((s * 0.104, -0.158, 0)) @ DEVANT)
    f.boite((0.020, 0.060, 0.012), (0, -0.140, 0.046), jaune(), 0.003)
    f.rond(0.0060, (-0.014, -0.114, 0.046), (0.014, -0.114, 0.046), acier(), 8)
    f.rond(0.0480, (0, -0.212, 0), (0, -0.236, 0), bronze(), 6)
    f.tour([(0.0, -0.236), (0.036, -0.236), (0.036, -0.244), (0.033, -0.248), (0.036, -0.254), (0.033, -0.260), (0.036, -0.266), (0.036, -0.300), (0.0, -0.300)], acier(), 24, ferme=False, pose=DEVANT)
    f.finir()
    # Bague : trois oreilles à saisir, molette, filet à l'intérieur.
    f = Forme("Bague_carburant")
    f.tour([(0.0470, 0.034), (0.0600, 0.034), (0.0640, 0.030), (0.0640, -0.010), (0.0600, -0.016), (0.0470, -0.016)], bronze(), 36, pose=DEVANT)
    for k in range(30):
        t = math.tau * k / 30
        f.boite((0.0030, 0.030, 0.0042), (0.0642, 0.010, 0), bronze(), pose=Matrix.Rotation(t, 4, "Y"))
    for k in range(3):
        o = Matrix.Rotation(math.tau * k / 3 + 0.5, 4, "Y")
        f.boite((0.030, 0.026, 0.020), (0.074, 0.010, 0), bronze(), 0.006, o)
        f.boite((0.004, 0.018, 0.012), (0.0895, 0.010, 0), jaune(), 0.001, o)
    f.finir()
    # Prise : plaque de fonte rouge, embase filetée, clapet, bouchon pendu à sa chaînette, tresse de masse.
    f = Forme("Prise_carburant")
    f.cadre(arrondi(0.460, 0.460, 0.050), arrondi(0.100, 0.100, 0.048), 0.0, 0.034, rouge(), FACE, 0.008)
    f.cadre(arrondi(0.390, 0.390, 0.036), arrondi(0.372, 0.372, 0.030), 0.032, 0.038, rouge(), FACE, 0.0015)
    for x in (-0.196, 0.196):
        for z in (-0.196, 0.196):
            f.rond(0.0140, (x, -0.032, z), (x, -0.045, z), acier(), 6)
    f.tour([(0.050, 0.030), (0.122, 0.030), (0.122, 0.048), (0.112, 0.056), (0.080, 0.060), (0.066, 0.072), (0.066, 0.100), (0.050, 0.100)], bronze(), 44, pose=FACE)
    for k in range(8):
        t = math.tau * k / 8 + 0.39
        f.rond(0.0090, (0.102 * math.cos(t), -0.052, 0.102 * math.sin(t)), (0.102 * math.cos(t), -0.064, 0.102 * math.sin(t)), acier(), 6)
    profil = [(0.036, 0.090)]
    for k in range(7):
        profil += [(0.0455, 0.100 + 0.0125 * k), (0.0485, 0.1045 + 0.0125 * k), (0.0455, 0.1090 + 0.0125 * k)]
    profil += [(0.0440, 0.196), (0.0400, 0.200), (0.0340, 0.200), (0.0340, 0.090)]
    f.tour(profil, acier(), 40, pose=FACE)
    f.tour([(0.0, 0.170), (0.0345, 0.170), (0.0345, 0.168)], encre(), 24, ferme=False, pose=FACE)
    for k in range(3):
        t = math.tau * k / 3
        f.boite((0.030, 0.003, 0.004), (0.017, 0, 0), bronze(), pose=Matrix.Translation((0, -0.1715, 0)) @ Matrix.Rotation(t, 4, "Y"))
    # Couronne d'avertissement autour de l'embase.
    for k in range(24):
        t = math.tau * k / 24
        f.boite((0.030, 0.0030, 0.0185), (0.147, 0, 0), jaune() if k % 2 else encre(), pose=Matrix.Translation((0, -0.0345, 0)) @ Matrix.Rotation(t, 4, "Y"))
    chaine = [(0.118, -0.048, -0.070), (0.128, -0.052, -0.110), (0.126, -0.052, -0.150), (0.112, -0.052, -0.178)]
    f.souple(chaine, 0.0034, acier(), 6, 0.006, 0.45)
    b = Matrix.Translation((0.108, -0.070, -0.236)) @ Matrix.Rotation(0.18, 4, "Z") @ FACE
    f.tour([(0.0, 0.0), (0.0560, 0.0), (0.0590, 0.004), (0.0590, 0.024), (0.0540, 0.030), (0.0220, 0.032), (0.0180, 0.040), (0.0, 0.040)], bronze(), 32, ferme=False, pose=b)
    f.souple([(-0.150, -0.040, 0.150), (-0.190, -0.056, 0.080), (-0.184, -0.060, -0.020), (-0.150, -0.046, -0.110)], 0.0062, tuyau_cuivre(), 8, 0.007, 0.18)
    for x, z in ((-0.150, 0.150), (-0.150, -0.110)):
        f.rond(0.0105, (x, -0.034, z), (x, -0.050, z), acier(), 6)
    f.finir()
    # Étui sur le flanc de la pompe : la bouche du raccord plonge dedans. Origine au fond de l'étui, le mur vers -X.
    f = Forme("Etui_carburant")
    f.boite((0.012, 0.190, 0.260), (-0.094, 0, 0.060), coque(), 0.004)
    f.tour([(0.0, -0.016), (0.070, -0.016), (0.078, -0.008), (0.078, 0.066), (0.084, 0.072), (0.084, 0.080), (0.072, 0.080), (0.070, 0.0), (0.0, 0.0)], sombre(), 32, ferme=False)
    f.tour([(0.0790, 0.030), (0.0805, 0.030), (0.0805, 0.052), (0.0790, 0.052)], jaune(), 32)
    for y in (-0.062, 0.062):
        f.boite((0.060, 0.010, 0.060), (-0.066, y, 0.030), coque(), 0.002)
        for z in (-0.040, 0.160):
            f.rond(0.0085, (-0.089, y, z), (-0.081, y, z), acier(), 6)
    f.souple([(0.0, 0.0, -0.014), (0.0, 0.0, -0.050), (-0.040, 0.0, -0.080), (-0.096, 0.0, -0.086)], 0.0090, tuyau_cuivre(), 10, 0.012)
    f.finir()
    # Départ du tuyau sur la pompe, vers +X.
    f = Forme("Depart_carburant")
    d = Matrix.Rotation(math.pi / 2, 4, "Y")
    f.tour([(0.0, 0.0), (0.075, 0.0), (0.075, 0.014), (0.050, 0.018), (0.044, 0.030), (0.0, 0.030)], bronze(), 32, ferme=False, pose=d)
    for k in range(6):
        t = math.tau * k / 6
        f.rond(0.0075, (0.012, 0.060 * math.cos(t), 0.060 * math.sin(t)), (0.022, 0.060 * math.cos(t), 0.060 * math.sin(t)), acier(), 6)
    f.rond(0.047, (0.028, 0, 0), (0.052, 0, 0), bronze(), 6)
    f.tour([(0.0, 0.052), (0.036, 0.052), (0.036, 0.060), (0.033, 0.064), (0.036, 0.070), (0.036, 0.096), (0.0, 0.096)], acier(), 24, ferme=False, pose=d)
    f.finir()


tuyau_cuivre = _m("tuyau", (0.33, 0.22, 0.15), 0.7)


def tuyauterie():
    """Le tuyau vertical d'une arrivée d'eau, ses colliers, et les trois raccords qui peuvent fuir. Axe Z au milieu du tuyau
    de 0,05 m de rayon, le mur à y = +0,08."""
    f = Forme("Tuyau_arrivee")
    f.tour([(0.050, 0.0), (0.050, 3.0)], tuyau_cuivre(), 20, ferme=False)
    for z in (0.0, 2.955):
        f.tour([(0.049, z), (0.078, z), (0.078, z + 0.010), (0.060, z + 0.016), (0.056, z + 0.045), (0.049, z + 0.045)] if z == 0.0 else
            [(0.049, z), (0.056, z), (0.060, z + 0.029), (0.078, z + 0.035), (0.078, z + 0.045), (0.049, z + 0.045)], bronze(), 24)
    f.finir()
    # Collier à deux demi-coquilles, fixé au mur par une tige filetée.
    f = Forme("Collier_mur")
    f.tour([(0.050, -0.015), (0.056, -0.015), (0.056, 0.015), (0.050, 0.015)], acier(), 24)
    for s in (-1, 1):
        f.boite((0.030, 0.012, 0.028), (s * 0.066, 0, 0), acier(), 0.002)
        f.rond(0.0052, (s * 0.068, -0.012, 0), (s * 0.068, 0.012, 0), bronze(), 6)
    f.rond(0.0060, (0, 0.050, 0), (0, 0.080, 0), acier(), 8)
    f.rond(0.0200, (0, 0.074, 0), (0, 0.080, 0), acier(), 16)
    f.finir()
    # Manchon des longues conduites : deux lèvres et un corps à pans.
    f = Forme("Manchon")
    f.tour([(0.049, -0.040), (0.060, -0.040), (0.062, -0.036), (0.062, -0.024), (0.057, -0.020), (0.057, 0.020), (0.062, 0.024), (0.062, 0.036), (0.060, 0.040), (0.049, 0.040)], bronze(), 24)
    f.finir()
    f = Forme("Suspente")
    f.tour([(0.050, -0.014), (0.0555, -0.014), (0.0555, 0.014), (0.050, 0.014)], acier(), 20, pose=Matrix.Rotation(math.pi / 2, 4, "Y"))
    f.boite((0.024, 0.014, 0.022), (0, 0, 0.064), acier(), 0.002)
    f.rond(0.0048, (0, 0, 0.070), (0, 0, 0.150), acier(), 8)
    f.finir()

    def ecrou(f, z0, z1, r, mat):
        f.rond(r, (0, 0, z0), (0, 0, z1), mat, 6)
        for z, s in ((z0, -1), (z1, 1)):
            f.tour([(0.050, z), (r * 0.86, z), (r * 0.80, z + s * 0.004), (0.050, z + s * 0.004)], mat, 24)

    def tartre(f, alea, z, nombre, haut):
        """Dépôts de calcaire et traînées sous un joint qui suinte."""
        for _ in range(nombre):
            t = alea.uniform(-2.6, -0.5)
            r = 0.0515
            l = alea.uniform(0.3, 1.0) * haut
            x, y = r * math.cos(t), r * math.sin(t)
            f.souple([(x * 1.02, y * 1.02, z), (x * 1.01, y * 1.01, z - l * 0.5), (x * 0.985, y * 0.985, z - l)], alea.uniform(0.0012, 0.0028), etiquette() if alea.random() < 0.6 else rouille(), 6, 0.02)

    # 0 : petite vanne d'arrêt en laiton, prise entre deux écrous, avec son volant.
    f = Forme("Raccord_0")
    alea = random.Random(4)
    ecrou(f, -0.098, -0.064, 0.070, bronze())
    ecrou(f, 0.064, 0.098, 0.070, bronze())
    f.tour([(0.050, -0.064), (0.056, -0.064), (0.058, -0.046), (0.072, -0.030), (0.076, 0.0), (0.072, 0.030), (0.058, 0.046), (0.056, 0.064), (0.050, 0.064)], bronze(), 32, ferme=False)
    b = Matrix.Translation((0, -0.060, 0)) @ FACE
    f.tour([(0.0, 0.0), (0.036, 0.0), (0.036, 0.014), (0.028, 0.018), (0.024, 0.030), (0.0, 0.030)], bronze(), 24, ferme=False, pose=b)
    f.rond(0.0230, (0, -0.088, 0), (0, -0.102, 0), bronze(), 6)
    f.rond(0.0060, (0, -0.100, 0), (0, -0.134, 0), acier(), 10)
    v = Matrix.Translation((0, -0.126, 0)) @ FACE
    f.tour([(0.040 + 0.0058 * math.cos(math.tau * k / 10), 0.0058 * math.sin(math.tau * k / 10)) for k in range(10)], rouge(), 36, pose=v)
    for k in range(4):
        t = math.tau * k / 4 + 0.35
        f.rond(0.0042, (0, -0.126, 0), (0.038 * math.cos(t), -0.126, 0.038 * math.sin(t)), rouge(), 8)
    f.rond(0.0110, (0, -0.120, 0), (0, -0.131, 0), rouge(), 16)
    f.rond(0.0070, (0, -0.131, 0), (0, -0.136, 0), acier(), 6)
    tartre(f, alea, -0.100, 6, 0.10)
    f.finir()
    # 1 : raccord union en laiton, gros écrou central sur deux embouts filetés ; le joint blanc dépasse.
    f = Forme("Raccord_1")
    alea = random.Random(8)
    for s in (-1, 1):
        for k in range(5):
            z = s * (0.040 + 0.0075 * k)
            f.tour([(0.050, z - 0.0036), (0.0575, z), (0.050, z + 0.0036)], bronze(), 24)
        f.tour([(0.050, s * 0.078), (0.064, s * 0.080), (0.066, s * 0.086), (0.066, s * 0.104), (0.060, s * 0.112), (0.050, s * 0.114)], bronze(), 28)
    ecrou(f, -0.034, 0.030, 0.080, bronze())
    f.tour([(0.050, 0.031), (0.0605, 0.032), (0.0615, 0.036), (0.050, 0.038)], etiquette(), 28)
    for k in range(5):
        t = alea.uniform(-2.4, -0.6)
        f.souple([(0.060 * math.cos(t), 0.060 * math.sin(t), 0.034), (0.068 * math.cos(t), 0.068 * math.sin(t), 0.028 + alea.uniform(-0.01, 0.01)), (0.071 * math.cos(t + 0.1), 0.071 * math.sin(t + 0.1), 0.040)], 0.0009, etiquette(), 4, 0.01)
    tartre(f, alea, -0.038, 7, 0.13)
    f.finir()
    # 2 : manchon soudé, cordon irrégulier, métal bruni par la chaleur, et une bride de réparation.
    f = Forme("Raccord_2")
    alea = random.Random(15)
    f.tour([(0.050, -0.072), (0.0565, -0.070), (0.0565, 0.070), (0.050, 0.072)], tuyau_cuivre(), 32)
    for z in (-0.072, 0.072):
        for s in (-1, 1):
            f.tour([(0.0502, z + s * 0.010), (0.0512, z + s * 0.012), (0.0512, z + s * 0.034), (0.0502, z + s * 0.036)], oxyde(), 32)
        for k in range(34):
            t = math.tau * k / 34
            r = alea.uniform(0.0066, 0.0090)
            p = bmesh.new()
            bmesh.ops.create_uvsphere(p, u_segments=8, v_segments=5, radius=1.0)
            p.transform(Matrix.Rotation(t, 4, "Z") @ Matrix.Translation((0.0540, 0, z + alea.uniform(-0.002, 0.002))) @ Matrix.Rotation(0.5, 4, "X") @ Matrix.Diagonal((r * 0.75, r * 0.72, r * 1.15, 1)))
            for face in p.faces:
                face.smooth = True
            f._verser(p, acier(), None)
    f.tour([(0.0565, -0.016), (0.0600, -0.016), (0.0600, 0.016), (0.0565, 0.016)], acier(), 32)
    f.tour([(0.0560, -0.022), (0.0580, -0.022), (0.0580, 0.022), (0.0560, 0.022)], gomme(), 32)
    f.boite((0.036, 0.018, 0.030), (0.0, -0.066, 0), acier(), 0.003)
    f.rond(0.0052, (-0.030, -0.070, 0), (0.030, -0.070, 0), bronze(), 6)
    f.rond(0.0092, (0.018, -0.070, 0), (0.028, -0.070, 0), bronze(), 6)
    tartre(f, alea, -0.084, 6, 0.11)
    f.finir()


bpy.ops.wm.read_factory_settings(use_empty=True)
nettoyeur()
poste_a_souder()
trousse()
boite_issue()
plaque_signal()
trappe_filtres()
coffret_electrique()
trappe_treuil()
manivelle()
grille_ascenseur("Grille_ascenseur", 1.8)
grille_ascenseur("Grille_ascenseur_etroite", 1.0)
panneau_extincteur()
radar()
carburant()
tuyauterie()
SORTIE = os.path.join(RACINE, "prototype-godot", "assets", "objets", "outils.glb")
# Adoucit les faces presque alignées, garde les arêtes vives.
for objet in bpy.data.objects:
    for face in objet.data.polygons:
        face.use_smooth = True
    objet.data.set_sharp_from_angle(angle=math.radians(38))
bpy.ops.export_scene.gltf(filepath=SORTIE, export_format="GLB", export_apply=True, export_yup=True)
print("poids", os.path.getsize(SORTIE) // 1024, "ko")
