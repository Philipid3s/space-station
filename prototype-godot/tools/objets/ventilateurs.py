"""Ventilateurs encastrés dans le plafond : assets/objets/ventilateurs.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/ventilateurs.py

À lancer depuis la racine du dépôt, puis « --import » et reconstruire les scènes. Unité : le mètre. Le plafond est à
z = 0, le puits monte au-dessus. Pour chaque modèle : le bâti, la grille, et l'hélice à part, son moyeu à l'origine
et son axe suivant Z (Y dans le jeu), pour que le jeu la fasse tourner. Les lampes sont tout en haut du puits,
au-dessus des pales : c'est ce qui dessine leur ombre sur le sol.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import Forme, acier, matiere, reflet, rouille, sombre, tole

RACINE = os.getcwd()
HAUT = 0.46


def jaune():
    return matiere("jaune", (0.55, 0.36, 0.05), 0.1, 0.65)


def lampe():
    return matiere("lampe", (0.9, 0.95, 1.0), 0.0, 0.3, 3.0)


def moteur(f, z, rayon, x=0.0):
    """Le moteur au-dessus de l'hélice, tenu par trois bras."""
    pose = Matrix.Translation((x, 0, 0))
    f.rond(rayon * 0.24, (0, 0, z + 0.035), (0, 0, z + 0.125), sombre(), 20, pose=pose)
    for k in range(3):
        t = math.tau * (k + 0.25) / 3
        f.rond(0.010, (0, 0, z + 0.10), (rayon * math.cos(t), rayon * math.sin(t), z + 0.13), sombre(), 6, pose=pose)


def diodes(f, nombre, rayon, x=0.0, decalage=0.0):
    """Petites lampes au fond du puits."""
    for k in range(nombre):
        t = math.tau * k / nombre + decalage
        a, b = x + rayon * math.cos(t), rayon * math.sin(t)
        f.rond(0.024, (a, b, HAUT - 0.030), (a, b, HAUT - 0.002), sombre(), 12)
        f.rond(0.017, (a, b, HAUT - 0.036), (a, b, HAUT - 0.029), lampe(), 12)


def cercle():
    """Premier modèle : rond, cinq larges pales, grille en cercles comme sur un gros extracteur."""
    f = Forme("Cercle")
    f.tour([(0.62, 0.0), (0.62, -0.012), (0.600, -0.024), (0.440, -0.034), (0.405, -0.020), (0.395, 0.03), (0.395, HAUT), (0.410, HAUT), (0.410, 0.0)], tole(), 48)
    f.tour([(0.0, HAUT), (0.0, HAUT + 0.012), (0.41, HAUT + 0.012), (0.41, HAUT)], sombre(), 32, False)
    for k in range(8):
        t = math.tau * (k + 0.5) / 8
        a, b = 0.545 * math.cos(t), 0.545 * math.sin(t)
        f.rond(0.013, (a, b, -0.024), (a, b, -0.036), acier(), 6)
    f.tour([(0.396, 0.17), (0.396, 0.20), (0.388, 0.20), (0.388, 0.17)], rouille(), 40)
    moteur(f, 0.16, 0.395)
    diodes(f, 3, 0.26)
    f.finir()
    g = Forme("Cercle_grille")
    for r in (0.10, 0.175, 0.25, 0.325, 0.40):
        g.tour([(r + 0.0042 * math.cos(a), -0.034 + 0.0042 * math.sin(a)) for a in (0, math.tau / 6, math.tau / 3, math.pi, 2 * math.tau / 3, 5 * math.tau / 6)], acier(), 40)
    for k in range(4):
        t = math.tau * (k + 0.5) / 4
        g.rond(0.006, (0.07 * math.cos(t), 0.07 * math.sin(t), -0.028), (0.43 * math.cos(t), 0.43 * math.sin(t), -0.028), acier(), 6)
    g.rond(0.078, (0, 0, -0.024), (0, 0, -0.040), tole(), 24, 0.070)
    g.finir()
    h = Forme("Cercle_helice")
    h.rond(0.085, (0, 0, -0.030), (0, 0, 0.040), sombre(), 24, 0.075)
    for k in range(5):
        h.pale(72 * k, 0.07, 0.372, 0.13, 0.215, 34, 17, tole(), 0.005, -0.05)
    h.finir()


def carre():
    """Deuxième modèle : bâti carré à pans coupés, sept pales étroites, barreaux droits et marques de danger."""
    f = Forme("Carre")
    d, o = 0.60, 0.40

    def pans(c, coupe):
        return [(c, -c + coupe), (c, c - coupe), (c - coupe, c), (-c + coupe, c), (-c, c - coupe), (-c, -c + coupe), (-c + coupe, -c), (c - coupe, -c)]

    f.cadre(pans(d, 0.17), pans(o, 0.10), -0.030, 0.0, tole())
    f.cadre(pans(d - 0.03, 0.16), pans(o, 0.10), -0.040, -0.030, tole())
    f.cadre(pans(o + 0.012, 0.106), pans(o, 0.10), 0.0, HAUT, tole())
    f.cadre(pans(o + 0.002, 0.10), pans(o - 0.010, 0.095), 0.24, 0.265, rouille())
    for k in range(4):
        tour = Matrix.Rotation(math.pi / 2 * k, 4, "Z")
        f.boite((0.075, 0.20, 0.004), (0.655, 0, -0.041), jaune(), pose=tour @ Matrix.Rotation(math.pi / 4, 4, "Z"))
        for y in (-0.30, 0.30):
            f.rond(0.013, (0.49, y, -0.040), (0.49, y, -0.050), acier(), 6, pose=tour)
    f.boite((2 * o + 0.02, 2 * o + 0.02, 0.012), (0, 0, HAUT + 0.006), sombre())
    moteur(f, 0.16, 0.40)
    diodes(f, 4, 0.27, decalage=math.pi / 4)
    f.finir()
    g = Forme("Carre_grille")
    for i in range(6):
        y = -0.35 + 0.14 * i
        g.boite((2 * o + 0.05, 0.010, 0.022), (0, y, -0.022), acier(), 0.002)
    for x in (-0.20, 0.20):
        g.boite((0.014, 2 * o + 0.04, 0.012), (x, 0, -0.012), sombre())
    g.finir()
    h = Forme("Carre_helice")
    h.rond(0.105, (0, 0, -0.030), (0, 0, 0.040), jaune(), 7, 0.095)
    for k in range(7):
        h.pale(360 / 7 * k, 0.09, 0.375, 0.085, 0.125, 42, 22, acier(), 0.004, 0.03)
    h.finir()


def double():
    """Troisième modèle : deux petites hélices dans une même platine, comme au dos d'une armoire électronique."""
    f = Forme("Double")
    r, x0 = 0.262, 0.31
    f.boite((1.36, 0.075, 0.030), (0, 0.3225, -0.015), tole(), 0.005)
    f.boite((1.36, 0.075, 0.030), (0, -0.3225, -0.015), tole(), 0.005)
    for x in (-0.635, 0.0, 0.635):
        f.boite((0.09 if x else 0.07, 0.60, 0.030), (x, 0, -0.015), tole(), 0.004)
    for x in (-x0, x0):
        pose = Matrix.Translation((x, 0, 0))
        # Un carré percé d'un rond.
        ronde = [math.tau * (k + 0.5) / 32 for k in range(32)]
        f.cadre([(0.305 * math.cos(t) / max(abs(math.cos(t)), abs(math.sin(t))), 0.305 * math.sin(t) / max(abs(math.cos(t)), abs(math.sin(t)))) for t in ronde],
            [(r * math.cos(t), r * math.sin(t)) for t in ronde], -0.020, -0.002, tole(), pose)
        f.tour([(0.285, -0.004), (0.285, -0.022), (r + 0.012, -0.026), (r, -0.016), (r, HAUT), (r + 0.010, HAUT), (r + 0.010, -0.004)], tole(), 36, pose=pose)
        f.tour([(0.0, HAUT), (0.0, HAUT + 0.010), (r + 0.01, HAUT + 0.010), (r + 0.01, HAUT)], sombre(), 24, False, pose)
        moteur(f, 0.13, r, x)
        diodes(f, 2, 0.17, x, math.pi / 2)
        for k in range(4):
            t = math.tau * (k + 0.5) / 4
            f.rond(0.009, (x + 0.355 * math.cos(t), 0.355 * math.sin(t), -0.028), (x + 0.355 * math.cos(t), 0.355 * math.sin(t), -0.036), acier(), 6)
    f.boite((0.05, 0.16, 0.006), (0, 0, -0.033), jaune(), 0.001)
    f.finir()
    g = Forme("Double_grille")
    for x in (-x0, x0):
        for q in (0.07, 0.135, 0.20, 0.262):
            g.tour([(q + 0.0034 * math.cos(a), -0.028 + 0.0034 * math.sin(a)) for a in (0, math.tau / 4, math.pi, 3 * math.tau / 4)], acier(), 32, pose=Matrix.Translation((x, 0, 0)))
        for k in range(2):
            t = math.pi * (k + 0.5) / 2
            g.rond(0.0045, (x + 0.29 * math.cos(t), 0.29 * math.sin(t), -0.024), (x - 0.29 * math.cos(t), -0.29 * math.sin(t), -0.024), acier(), 6)
    g.finir()
    h = Forme("Double_helice")
    h.rond(0.072, (0, 0, -0.026), (0, 0, 0.030), sombre(), 20, 0.066)
    for k in range(7):
        h.pale(360 / 7 * k, 0.06, 0.246, 0.075, 0.130, 40, 24, sombre(), 0.004, -0.05)
    h.finir()


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cercle()
    carre()
    double()
    fichier = os.path.join(RACINE, "prototype-godot", "assets", "objets", "ventilateurs.glb")
    bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB")
    print("ÉCRIT", fichier, os.path.getsize(fichier) // 1000, "ko")


main()
