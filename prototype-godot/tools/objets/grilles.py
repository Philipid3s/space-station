"""Grille d'échappement de vapeur, d'après la photo de Julien : assets/objets/grilles.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/grilles.py

À lancer depuis la racine du dépôt, puis « --import » et reconstruire les scènes. Unité : le mètre.
Un cadre carré en tôle emboutie, quatre volets inclinés sur leurs charnières, un grillage fin derrière, un gros tuyau
rond et une vis à chaque coin. Origine au milieu de la grille, contre le mur ; X le long du mur, -Y vers la pièce.

Le cadre, chaque volet et le grillage sont des formes à part : scripts/grille_vue.gd fait battre les volets. Les
mesures partagées avec le jeu (rang des volets, charnières) sont dans _grille, tools/construire_scenes.gd.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import Forme, acier, matiere, rouille, sombre

RACINE = os.getcwd()
# Bord du cadre, ouverture, et distance du mur à la face du cadre.
COTE, TROU, AVANT = 0.31, 0.235, 0.25
# Le tuyau qui arrive derrière le grillage.
TUYAU, MAILLE = 0.128, 0.155


def use():
    """L'acier terne, rouillé et gras de la grille : shaders/acier_use.gdshader."""
    return matiere("acier_use", (0.34, 0.33, 0.31), 0.8, 0.5)


def conduit():
    return matiere("acier_conduit", (0.34, 0.33, 0.31), 0.8, 0.5)


def carre(r, coin, pas=4):
    """Carré de demi-côté r aux coins arrondis, dans le plan du mur."""
    points = []
    for cx, cy, debut in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(pas + 1):
            a = math.radians(debut + 90 * k / pas)
            points.append((cx * (r - coin) + coin * math.cos(a), cy * (r - coin) + coin * math.sin(a)))
    return points


# Un contour (x, y) posé debout : z de la forme devient la distance au mur, vers la pièce.
DEBOUT = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def cadre():
    f = Forme("Grille_cadre")
    # Le caisson qui tient la grille loin du mur, et le rebord embouti en trois marches.
    f.cadre(carre(0.272, 0.02), carre(0.252, 0.014), 0.0, AVANT - 0.022, use(), DEBOUT)
    f.cadre(carre(0.292, 0.022), carre(0.25, 0.014), 0.0, 0.010, use(), DEBOUT, 0.003)
    f.cadre(carre(COTE, 0.030), carre(0.262, 0.018), AVANT - 0.034, AVANT - 0.012, use(), DEBOUT, 0.005)
    f.cadre(carre(COTE - 0.016, 0.024), carre(TROU, 0.010), AVANT - 0.018, AVANT, use(), DEBOUT, 0.006)
    f.cadre(carre(TROU + 0.010, 0.014), carre(TROU - 0.004, 0.010), AVANT - 0.070, AVANT + 0.004, use(), DEBOUT, 0.002)
    # Le fond, percé pour le tuyau, et le col roulé autour du trou.
    n = 40
    rond = [(MAILLE * math.cos(math.tau * k / n + math.pi / 4), MAILLE * math.sin(math.tau * k / n + math.pi / 4)) for k in range(n)]
    plat = []
    for k in range(n):
        a = math.tau * k / n + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        t = 0.25 / max(abs(c), abs(s))
        plat.append((c * t, s * t))
    f.cadre(plat, rond, AVANT - 0.118, AVANT - 0.112, use(), DEBOUT)
    for rayon, avance, gros in ((MAILLE + 0.006, 0.108, 0.011), (MAILLE + 0.030, 0.111, 0.004)):
        f.tour([(rayon + gros * math.cos(a), gros * math.sin(a) + AVANT - avance) for a in (math.tau * k / 8 for k in range(8))], use(), 40, pose=DEBOUT)
    # Les glissières de côté, avec les charnières des volets.
    for s in (-1, 1):
        f.boite((0.012, 0.085, 2 * TROU - 0.02), (s * (TROU - 0.006), -(AVANT - 0.055), 0), use(), 0.002)
        for k in range(4):
            z = 0.218 - 0.112 * k
            f.boite((0.006, 0.026, 0.030), (s * (TROU - 0.014), -(AVANT - 0.022), z), acier(), 0.002)
            f.rond(0.0055, (s * (TROU - 0.020), -(AVANT - 0.022), z), (s * (TROU + 0.001), -(AVANT - 0.022), z), sombre(), 10)
    # Une vis à chaque coin : rondelle, tête bombée, fente jamais dans le même sens.
    random.seed(7)
    for x in (-1, 1):
        for z in (-1, 1):
            cx, cz = x * (COTE - 0.044), z * (COTE - 0.044)
            f.rond(0.0165, (cx, -AVANT + 0.002, cz), (cx, -AVANT - 0.003, cz), rouille(), 18)
            f.rond(0.0125, (cx, -AVANT - 0.002, cz), (cx, -AVANT - 0.0085, cz), acier(), 18, 0.0085)
            f.boite((0.0032, 0.0016, 0.0165), (0, 0, 0), sombre(), pose=Matrix.Translation((cx, -AVANT - 0.0082, cz)) @ Matrix.Rotation(random.uniform(0, math.pi), 4, "Y"))
    # Joint écrasé contre la paroi.
    f.cadre(carre(0.298, 0.024), carre(0.286, 0.022), 0.0, 0.006, sombre(), DEBOUT)
    f.finir()


def volet():
    """Un volet, pendu à sa charnière : origine sur l'axe. Fermé, il tombe droit ; le jeu le penche."""
    f = Forme("Grille_volet")
    large = TROU - 0.018
    # Une tôle pliée : un ourlet roulé sur l'axe, un dos plat, un nez relevé qui jette l'eau.
    pli = [(0.004, 0.006), (-0.005, 0.007), (-0.008, 0.0), (-0.006, -0.010), (-0.011, -0.055), (-0.016, -0.096), (-0.030, -0.116), (-0.033, -0.114)]
    f.profil(pli, -large, large, use(), 0.0022)
    # Les joues, qui le raidissent.
    for s in (-1, 1):
        x = s * large
        f.profil([(-0.002, 0.004), (-0.011, -0.055), (-0.016, -0.096), (0.006, -0.082), (0.010, -0.020)], x - 0.0011, x + 0.0011, use())
        f.rond(0.0042, (x - s * 0.004, 0, 0), (x + s * 0.010, 0, 0), acier(), 10)
    # Deux nervures embouties.
    for z in (-0.034, -0.074):
        f.boite((2 * large - 0.07, 0.005, 0.007), (0, -0.0115 - 0.05 * (abs(z) - 0.034) * 1.5, z), use(), 0.0022)
    f.finir()


def maille():
    """Le disque du grillage : ses fils sont dessinés par shaders/grillage.gdshader, qui les bouche aussi."""
    f = Forme("Grille_maille")
    f.rond(MAILLE + 0.002, (0, -(AVANT - 0.121), 0), (0, -(AVANT - 0.1195), 0), sombre(), 48)
    f.finir()


def collier(f, centre, axe, r):
    """Bride boulonnée autour du tuyau."""
    sens = {"x": Matrix.Rotation(math.pi / 2, 4, "Y"), "z": Matrix.Identity(4)}[axe]
    pose = Matrix.Translation(centre) @ sens
    for s in (-1, 1):
        f.tour([(r - 0.004, s * 0.002), (r + 0.030, s * 0.002), (r + 0.030, s * 0.012), (r + 0.006, s * 0.013), (r - 0.004, s * 0.022)], conduit(), 36, pose=pose)
    f.tour([(r - 0.002, -0.0025), (r + 0.026, -0.0025), (r + 0.026, 0.0025), (r - 0.002, 0.0025)], sombre(), 36, pose=pose)
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        c = (math.cos(a) * (r + 0.019), math.sin(a) * (r + 0.019))
        f.rond(0.0065, (*c, -0.020), (*c, 0.020), acier(), 6, pose=pose)


def tuyau():
    """Le gros conduit du réacteur à la grille, pour un mur du local technique. Même origine que le cadre."""
    f = Forme("Grille_conduit")
    r = TUYAU - 0.026
    z = 1.20                     # le long du plafond : 2,62 m, la grille étant à 1,42 m
    y = -0.125                   # au-dessus du caisson
    loin, sortie = -3.42, -0.62  # au-dessus du réacteur
    virage = []
    # Le trajet : il sort du caisson, tourne sous le plafond, longe le mur, s'écarte vers le réacteur et y descend.
    coude = 0.20
    for k in range(9):
        a = math.radians(90 * k / 8)
        virage.append((-coude + coude * math.cos(a), y, z - coude + coude * math.sin(a)))
    chemin = [(0, y, 0.24), (0, y, 0.55)] + [(0, y, z - coude - 0.05)] + virage
    f.souple(chemin, r, conduit(), 28, 0.06)
    f.souple([(-coude, y, z), (-1.1, y, z), (-1.9, y, z)], r, conduit(), 28, 0.12)
    f.souple([(-1.9, y, z), (-2.15, y - 0.02, z), (-2.75, y - 0.30, z), (loin + 0.26, sortie, z), (loin + 0.10, sortie, z - 0.035), (loin + 0.02, sortie, z - 0.12), (loin, sortie, z - 0.30)], r, conduit(), 28, 0.05)
    # Là où il entre : une embase évasée.
    f.tour([(r - 0.004, 0.0), (r + 0.019, 0.0), (r + 0.019, 0.010), (r + 0.010, 0.018), (r + 0.005, 0.050), (r - 0.004, 0.050)], conduit(), 36, pose=Matrix.Translation((0, y, 0.262)))
    collier(f, (0, y, 0.62), "z", r)
    collier(f, (-0.42, y, z), "x", r)
    collier(f, (-1.9, y, z), "x", r)
    # Suspentes au plafond et collier au mur.
    for x in (-0.95, -1.62):
        f.tour([(r + 0.001, -0.016), (r + 0.006, -0.016), (r + 0.006, 0.016), (r + 0.001, 0.016)], sombre(), 32, pose=Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
        f.rond(0.008, (x, y, z + r), (x, y, 1.60), acier(), 8)
    f.boite((0.05, 0.11, 0.035), (0, -0.01, 0.80), sombre(), 0.003)
    f.tour([(r + 0.001, -0.016), (r + 0.006, -0.016), (r + 0.006, 0.016), (r + 0.001, 0.016)], sombre(), 32, pose=Matrix.Translation((0, y, 0.80)))
    f.finir()


bpy.ops.wm.read_factory_settings(use_empty=True)
cadre()
volet()
maille()
tuyau()
SORTIE = os.path.join(RACINE, "prototype-godot", "assets", "objets", "grilles.glb")
for objet in bpy.data.objects:
    for face in objet.data.polygons:
        face.use_smooth = True
    objet.data.set_sharp_from_angle(angle=math.radians(38))
bpy.ops.export_scene.gltf(filepath=SORTIE, export_format="GLB", export_apply=True, export_yup=True)
print("poids", os.path.getsize(SORTIE) // 1024, "ko")
