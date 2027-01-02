"""Machines et charpente des pièces : assets/objets/machines.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/machines.py

À lancer depuis la racine du dépôt, puis « --import » et reconstruire les scènes. Unité : le mètre.
Machines contre un mur : origine au pied du mur, X le long du mur, -Y vers la pièce, Z vers le haut.
Machines rondes : origine au sol, au milieu. Charpente : à sa hauteur dans la pièce, sol à z = 0, plafond à z = 3.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import Forme, acier, matiere, rouille, sombre, tole

RACINE = os.getcwd()


def _m(nom, couleur, metal=0.2, rugueux=0.5, lueur=0.0):
    return lambda: matiere(nom, couleur, metal, rugueux, lueur)


jaune = _m("jaune", (0.55, 0.36, 0.05), 0.1, 0.65)
coque = _m("coque", (0.16, 0.15, 0.12), 0.4, 0.45)
bronze = _m("bronze", (0.30, 0.23, 0.13), 0.8, 0.4)
gomme = _m("gomme", (0.02, 0.02, 0.02), 0.0, 0.4)
oxyde = _m("oxyde", (0.24, 0.08, 0.04), 0.4, 0.6)
tuyau = _m("tuyau", (0.33, 0.22, 0.15), 0.7)
bleu = _m("bleu", (0.10, 0.26, 0.42))
rouge = _m("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6)
etiquette = _m("etiquette", (0.66, 0.63, 0.52), 0.0, 0.7)
plastique = _m("plastique", (0.47, 0.44, 0.35), 0.0)
lueur = _m("lueur", (1.0, 0.36, 0.08), 0.0, 0.5, 2.0)
ambre = _m("ambre", (1.0, 0.5, 0.1), 0.0, 0.3, 4.0)
machine = _m("machine", (0.44, 0.42, 0.34), 0.35, 0.6)


def tourne(angle, r=0.0, z=0.0):
    """Repère au bord d'un cercle : +X vers le dehors."""
    return Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation((r, 0, z))


def ecrous(f, rayon, z, nombre, r=0.018, haut=0.025, mat=None):
    for k in range(nombre):
        t = math.tau * k / nombre
        x, y = rayon * math.cos(t), rayon * math.sin(t)
        f.rond(r, (x, y, z), (x, y, z + haut), mat or acier(), 6)


def vis(f, x, y, z, r=0.009):
    f.rond(r, (x, y + 0.004, z), (x, y - 0.005, z), acier(), 6)


def ouies(f, x, y, z, large, nombre, pas=0.04):
    """Fentes d'aération sur une façade, dans un creux sombre."""
    f.boite((large + 0.03, 0.006, nombre * pas + 0.03), (x, y - 0.002, z), sombre())
    for k in range(nombre):
        f.boite((large, 0.022, pas * 0.45), (x, y - 0.010, z + (k - (nombre - 1) / 2) * pas), coque(), pose=None)


def manometre(f, x, y, z, r=0.045):
    f.rond(r, (x, y, z), (x, y - 0.035, z), acier(), 18)
    f.rond(r * 0.84, (x, y - 0.03, z), (x, y - 0.037, z), etiquette(), 18)
    f.boite((0.006, 0.004, r * 0.7), (x + r * 0.15, y - 0.039, z + r * 0.18), oxyde(), pose=None)
    f.rond(0.011, (x, y, z - r), (x, y, z - r - 0.05), bronze(), 8)


def vanne(f, x, y, z, r=0.055, mat=None):
    """Petit volant, face à la pièce."""
    f.rond(0.012, (x, y, z), (x, y - 0.07, z), acier(), 8)
    f.tour([(r - 0.008, -0.008), (r + 0.008, -0.008), (r + 0.008, 0.008), (r - 0.008, 0.008)], mat or oxyde(), 18,
        pose=Matrix.Translation((x, y - 0.065, z)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for a in (0.0, 1.047, 2.094):
        dx, dz = math.cos(a) * r, math.sin(a) * r
        f.rond(0.005, (x - dx, y - 0.065, z - dz), (x + dx, y - 0.065, z + dz), mat or oxyde(), 6)


def caisson(f, large, haut, prof, creux=None):
    """Corps d'une machine contre un mur : socle en retrait, cornières aux angles, dessus en tôle pliée, panneaux vissés."""
    f.boite((large - 0.06, prof - 0.05, 0.09), (0, -prof / 2 + 0.01, 0.045), sombre())
    f.boite((large - 0.02, prof - 0.02, haut - 0.10), (0, -prof / 2 + 0.005, (haut + 0.06) / 2), machine(), 0.012)
    f.boite((large + 0.02, prof + 0.01, 0.035), (0, -prof / 2, haut - 0.0175), coque(), 0.010)
    for s in (-1, 1):
        f.boite((0.045, 0.02, haut - 0.12), (s * (large / 2 - 0.022), -prof, (haut + 0.06) / 2), coque(), 0.006)
        for z in (0.16, haut / 2, haut - 0.09):
            vis(f, s * (large / 2 - 0.022), -prof - 0.010, z)
        # Le flanc : un panneau, une poignée, des vis.
        f.boite((0.012, prof * 0.72, haut * 0.62), (s * large / 2, -prof / 2, haut * 0.5), coque(), 0.004)
        f.fil([(s * (large / 2 + 0.004), -prof * 0.35, haut * 0.62), (s * (large / 2 + 0.035), -prof * 0.35, haut * 0.62), (s * (large / 2 + 0.035), -prof * 0.65, haut * 0.62), (s * (large / 2 + 0.004), -prof * 0.65, haut * 0.62)], 0.008, acier())


def reacteur():
    f = Forme("Reacteur")
    f.tour([(0.0, 0.0), (0.96, 0.0), (0.96, 0.07), (0.92, 0.12), (0.0, 0.12)], coque(), 48, ferme=False)
    ecrous(f, 0.93, 0.085, 24, 0.022, 0.04)
    # La cuve du bas, prise entre des ailettes.
    f.tour([(0.80, 0.12), (0.80, 1.00), (0.86, 1.06), (0.90, 1.06), (0.90, 1.14), (0.70, 1.14)], machine(), 48, ferme=False)
    for k in range(36):
        t = math.tau * k / 36
        if k % 9 == 4:
            continue
        f.boite((0.10, 0.016, 0.78), (0, 0, 0), coque(), pose=tourne(t, 0.845, 0.56))
    for z in (0.30, 0.80):
        f.tour([(0.875, z - 0.022), (0.91, z - 0.022), (0.91, z + 0.022), (0.875, z + 0.022)], bronze(), 48)
    # Le cœur se voit entre les barreaux.
    f.tour([(0.76, 1.14), (0.76, 1.62)], lueur(), 48, ferme=False)
    for k in range(48):
        f.boite((0.05, 0.030, 0.48), (0, 0, 0), sombre(), pose=tourne(math.tau * k / 48, 0.87, 1.38))
    for z in (1.27, 1.49):
        f.tour([(0.86, z - 0.012), (0.905, z - 0.012), (0.905, z + 0.012), (0.86, z + 0.012)], sombre(), 48)
    # La couronne et le dôme boulonné.
    f.tour([(0.70, 1.62), (0.93, 1.62), (0.93, 1.72), (0.86, 1.76), (0.86, 1.98), (0.90, 1.98), (0.90, 2.06), (0.80, 2.08), (0.62, 2.24), (0.36, 2.33), (0.0, 2.35)], machine(), 48, ferme=False)
    f.tour([(0.862, 1.80), (0.875, 1.80), (0.875, 1.94), (0.862, 1.94)], jaune(), 48)
    ecrous(f, 0.86, 2.055, 20, 0.020, 0.04)
    for k in range(24):
        f.boite((0.006, 0.055, 0.135), (0, 0, 0), sombre(), pose=tourne(math.tau * k / 24, 0.874, 1.87) @ Matrix.Rotation(0.6, 4, "X"))
    f.rond(0.24, (0, 0, 2.30), (0, 0, 2.42), coque(), 24)
    ecrous(f, 0.20, 2.42, 8, 0.016, 0.02)
    # Grosses conduites : du dôme au pied, coudées, avec leurs brides.
    for t in (2.2, 2.75, 3.3, 4.0, 4.55):
        p = tourne(t)
        f.souple([(0.42, 0, 2.28), (0.62, 0, 2.42), (0.86, 0, 2.38), (0.985, 0, 2.15), (0.985, 0, 1.6), (0.985, 0, 1.0), (0.985, 0, 0.35), (0.97, 0, 0.08)], 0.052, tuyau() if t != 3.3 else bronze(), 12, 0.07, pose=p)
        for z in (0.42, 1.18, 2.02):
            f.rond(0.078, (0.985, 0, z - 0.022), (0.985, 0, z + 0.022), acier() if z != 1.18 else jaune(), 12, pose=p)
    # Câbles de commande des barres.
    h = random.Random(2)
    for k in range(7):
        t = -1.2 + k * 0.35
        f.souple([(0.12 * math.cos(t), 0.12 * math.sin(t), 2.40), (0.30 * math.cos(t), 0.30 * math.sin(t), 2.56 + h.uniform(-0.03, 0.05)), (0.60 * math.cos(t + 0.15), 0.60 * math.sin(t + 0.15), 2.33), (0.875 * math.cos(t + 0.2), 0.875 * math.sin(t + 0.2), 2.08)], h.choice((0.011, 0.016)), gomme() if k % 3 else oxyde(), 8, 0.06)
    f.finir()


def cuve():
    """Cuve d'eau debout, 1,2 m de large et 2,2 m de haut."""
    f = Forme("Cuve_eau")
    for k in range(4):
        f.boite((0.12, 0.16, 0.20), (0, 0, 0), coque(), 0.01, pose=tourne(math.tau * (k + 0.5) / 4, 0.48, 0.10))
    f.tour([(0.0, 0.14), (0.42, 0.14), (0.56, 0.22), (0.585, 0.30), (0.585, 1.92), (0.56, 2.02), (0.42, 2.12), (0.16, 2.17), (0.0, 2.17)], acier(), 48, ferme=False)
    for z in (0.36, 0.90, 1.44, 1.86):
        f.tour([(0.583, z - 0.03), (0.604, z - 0.024), (0.604, z + 0.024), (0.583, z + 0.03)], coque(), 48)
    f.tour([(0.586, 1.56), (0.592, 1.56), (0.592, 1.74), (0.586, 1.74)], bleu(), 48)
    f.rond(0.15, (0, 0, 2.14), (0, 0, 2.22), coque(), 20)
    ecrous(f, 0.125, 2.22, 8, 0.013, 0.018)
    # Regard de niveau : tube de verre entre deux robinets, et deux manomètres.
    for z in (0.62, 1.30):
        f.boite((0.07, 0.08, 0.06), (0.10, -0.605, z), bronze(), 0.006)
    f.rond(0.018, (0.10, -0.625, 0.62), (0.10, -0.625, 1.30), matiere("capot", (0.8, 0.86, 0.8), 0, 0.1), 10)
    f.rond(0.013, (0.10, -0.625, 0.62), (0.10, -0.625, 1.02), bleu(), 8)
    manometre(f, -0.16, -0.575, 1.18, 0.06)
    manometre(f, -0.16, -0.575, 1.00, 0.045)
    vanne(f, -0.14, -0.57, 0.56, 0.07)
    f.finir()


def filtration():
    f = Forme("Filtration")
    caisson(f, 1.6, 0.9, 0.7)
    # Le cadre de l'afficheur, à gauche du voyant.
    for z in (0.445, 0.795):
        f.boite((1.10, 0.025, 0.035), (-0.1, -0.705, z), coque(), 0.006)
    for x in (-0.632, 0.432):
        f.boite((0.035, 0.025, 0.36), (x, -0.705, 0.62), coque(), 0.006)
    ouies(f, -0.1, -0.695, 0.26, 1.0, 5)
    for k, x in enumerate((-0.5, 0.0, 0.5)):
        f.tour([(0.0, 0.90), (0.17, 0.90), (0.17, 0.95), (0.145, 0.96), (0.145, 1.50), (0.17, 1.51), (0.17, 1.56), (0.13, 1.60), (0.0, 1.62)], bleu(), 28, ferme=False, pose=Matrix.Translation((x, -0.35, 0)))
        for z in (1.08, 1.38):
            f.tour([(0.144, z - 0.02), (0.158, z - 0.02), (0.158, z + 0.02), (0.144, z + 0.02)], acier(), 28, pose=Matrix.Translation((x, -0.35, 0)))
        f.boite((0.16, 0.012, 0.11), (x, -0.494, 1.23), etiquette(), 0.003)
        f.rond(0.032, (x, -0.35, 1.60), (x, -0.35, 1.70), bronze(), 12)
    f.souple([(-0.5, -0.35, 1.68), (-0.5, -0.30, 1.78), (-0.25, -0.28, 1.80), (0.0, -0.30, 1.78), (0.0, -0.35, 1.68)], 0.028, tuyau(), 10, 0.05)
    f.souple([(0.0, -0.35, 1.68), (0.05, -0.32, 1.82), (0.25, -0.30, 1.85), (0.5, -0.32, 1.80), (0.5, -0.35, 1.68)], 0.028, tuyau(), 10, 0.05)
    manometre(f, 0.25, -0.60, 1.02, 0.05)
    manometre(f, -0.25, -0.60, 1.02, 0.05)
    f.finir()


def fondoir():
    f = Forme("Fondoir")
    caisson(f, 1.3, 0.9, 0.7)
    for z in (0.305, 0.795):
        f.boite((1.10, 0.025, 0.03), (-0.08, -0.705, z), coque(), 0.006)
    ouies(f, 0.0, -0.695, 0.20, 0.9, 3)
    # Résistances au fond de la trémie, et le col de la trémie.
    f.cadre([(-0.40, -0.66), (0.66, -0.66), (0.66, -0.04), (-0.40, -0.04)], [(-0.35, -0.62), (0.61, -0.62), (0.61, -0.08), (-0.35, -0.08)], 0.88, 0.96, coque())
    for k in range(6):
        f.rond(0.010, (-0.30, -0.15 - 0.08 * k, 0.915), (0.56, -0.15 - 0.08 * k, 0.915), lueur(), 8)
    f.cadre([(-0.40, -0.66), (0.66, -0.66), (0.66, -0.04), (-0.40, -0.04)], [(-0.36, -0.62), (0.62, -0.62), (0.62, -0.08), (-0.36, -0.08)], 1.49, 1.53, acier())
    manometre(f, -0.52, -0.60, 1.02, 0.05)
    f.finir()


def electrolyseur():
    f = Forme("Electrolyseur")
    caisson(f, 1.25, 1.7, 0.7)
    ouies(f, -0.10, -0.695, 0.46, 0.75, 5)
    # Les électrodes, dessus : isolateurs en rang et leur barre de cuivre.
    for k in range(5):
        x = -0.45 + 0.15 * k
        f.tour([(0.0, 1.70), (0.045, 1.70), (0.045, 1.72), (0.028, 1.74), (0.045, 1.76), (0.028, 1.78), (0.045, 1.80), (0.02, 1.83), (0.0, 1.83)], etiquette(), 16, ferme=False, pose=Matrix.Translation((x, -0.42, 0)))
    f.boite((0.72, 0.03, 0.018), (-0.15, -0.42, 1.838), bronze(), 0.004)
    f.souple([(-0.45, -0.42, 1.84), (-0.55, -0.40, 1.93), (-0.62, -0.25, 1.80), (-0.64, -0.12, 1.3), (-0.65, -0.10, 0.5)], 0.018, gomme(), 8, 0.07)
    f.boite((0.18, 0.012, 0.10), (0.48, -0.705, 0.30), jaune(), 0.003)
    f.finir()


def diffuseur():
    f = Forme("Diffuseur")
    caisson(f, 1.2, 1.0, 0.6)
    ouies(f, 0.0, -0.595, 0.27, 1.0, 7)
    # La turbine dépasse du dessus, sous son col.
    f.tour([(0.0, 0.99), (0.24, 0.99), (0.24, 1.03), (0.20, 1.05), (0.20, 1.09), (0.17, 1.09), (0.17, 1.03), (0.0, 1.03)], coque(), 28, ferme=False, pose=Matrix.Translation((-0.25, -0.32, 0)))
    for k in range(9):
        f.boite((0.13, 0.02, 0.004), (0.10, 0, 0), acier(), pose=Matrix.Translation((-0.25, -0.32, 1.065)) @ Matrix.Rotation(math.tau * k / 9, 4, "Z") @ Matrix.Rotation(0.5, 4, "X"))
    f.finir()


def groupe():
    """Groupe électrogène : moteur à plat, alternateur et réservoir dans un berceau."""
    f = Forme("Groupe_electrogene")
    for y in (-0.08, -0.62):
        f.boite((1.4, 0.07, 0.09), (0, y, 0.10), coque(), 0.008)
        for x in (-0.6, 0.6):
            f.rond(0.045, (x, y, 0.0), (x, y, 0.06), gomme(), 12)
    f.boite((0.62, 0.46, 0.36), (0.02, -0.35, 0.38), machine(), 0.02)
    f.boite((0.56, 0.52, 0.10), (0.02, -0.35, 0.22), sombre(), 0.01)
    # Culasses à ailettes et leurs pipes.
    for k in range(3):
        x = -0.17 + 0.19 * k
        for i in range(7):
            f.boite((0.15, 0.26, 0.010), (x, -0.35, 0.58 + 0.026 * i), coque())
        f.boite((0.12, 0.20, 0.18), (x, -0.35, 0.66), sombre())
        f.boite((0.13, 0.20, 0.035), (x, -0.35, 0.775), oxyde(), 0.008)
        f.souple([(x, -0.22, 0.68), (x, -0.13, 0.70), (x - 0.06, -0.12, 0.78), (-0.44, -0.14, 0.84)], 0.022, rouille(), 8, 0.05)
        f.souple([(x, -0.35, 0.79), (x + 0.03, -0.42, 0.86), (x + 0.06, -0.56, 0.74), (0.02 + 0.05 * k, -0.585, 0.50)], 0.008, oxyde() if k == 1 else gomme(), 6, 0.04)
    # Alternateur, à droite ; ventilateur du radiateur, à gauche.
    f.rond(0.20, (0.33, -0.35, 0.40), (0.66, -0.35, 0.40), coque(), 24)
    for k in range(6):
        f.rond(0.212, (0.38 + 0.05 * k, -0.35, 0.40), (0.392 + 0.05 * k, -0.35, 0.40), machine(), 24)
    f.rond(0.07, (0.66, -0.35, 0.40), (0.69, -0.35, 0.40), acier(), 16)
    f.boite((0.09, 0.56, 0.56), (-0.50, -0.35, 0.44), coque(), 0.01)
    for k in range(12):
        f.boite((0.012, 0.50, 0.010), (-0.55, -0.35, 0.22 + 0.04 * k), acier())
    # Réservoir jaune, dessus, et son bouchon.
    f.boite((0.70, 0.30, 0.13), (0.30, -0.20, 0.87), jaune(), 0.03)
    f.rond(0.035, (0.50, -0.20, 0.93), (0.50, -0.20, 0.965), sombre(), 14)
    for x in (0.0, 0.6):
        f.rond(0.012, (x, -0.20, 0.15), (x, -0.20, 0.83), acier(), 8)
    f.boite((0.26, 0.05, 0.20), (0.42, -0.665, 0.60), plastique(), 0.01)
    manometre(f, 0.36, -0.685, 0.63, 0.04)
    manometre(f, 0.48, -0.685, 0.63, 0.04)
    f.fil([(-0.68, -0.66, 0.14), (-0.68, -0.66, 0.90), (-0.68, -0.04, 0.90), (-0.68, -0.04, 0.14)], 0.018, jaune(), 8)
    f.fil([(0.68, -0.66, 0.14), (0.68, -0.66, 0.78), (0.68, -0.04, 0.78), (0.68, -0.04, 0.14)], 0.018, jaune(), 8)
    f.finir()


def bac():
    """Socle et couvercle d'une cuve d'algues : le verre, entre les deux, fait 0,52 m de rayon."""
    f = Forme("Bac_socle")
    f.tour([(0.0, 0.0), (0.62, 0.0), (0.62, 0.08), (0.57, 0.11), (0.57, 0.38), (0.62, 0.41), (0.62, 0.48), (0.59, 0.51), (0.515, 0.51), (0.515, 0.45), (0.0, 0.45)], machine(), 40, ferme=False)
    ecrous(f, 0.595, 0.05, 16, 0.014, 0.045)
    for k in range(8):
        f.boite((0.05, 0.03, 0.28), (0, 0, 0), coque(), 0.004, pose=tourne(math.tau * (k + 0.5) / 8, 0.585, 0.245))
    f.finir()
    f = Forme("Bac_couvercle")
    f.tour([(0.50, 2.0), (0.62, 2.0), (0.62, 2.07), (0.58, 2.10), (0.58, 2.16), (0.50, 2.20), (0.24, 2.24), (0.0, 2.24)], machine(), 40, ferme=False)
    ecrous(f, 0.598, 2.065, 16, 0.013, 0.022)
    f.rond(0.13, (0, 0, 2.22), (0, 0, 2.30), coque(), 20)
    ecrous(f, 0.11, 2.30, 6, 0.012, 0.016)
    # Quatre tirants tiennent le couvercle au socle.
    for k in range(4):
        t = math.tau * (k + 0.5) / 4
        x, y = 0.56 * math.cos(t), 0.56 * math.sin(t)
        f.rond(0.013, (x, y, 0.48), (x, y, 2.02), acier(), 8)
    for t in (0.6, 2.7, 4.8):
        f.souple([(0.10 * math.cos(t), 0.10 * math.sin(t), 2.27), (0.22 * math.cos(t), 0.22 * math.sin(t), 2.40), (0.42 * math.cos(t), 0.42 * math.sin(t), 2.32), (0.50 * math.cos(t), 0.50 * math.sin(t), 2.19)], 0.014, gomme(), 8, 0.04)
    f.finir()


def nervure():
    """Poutrelle de plafond, percée, sur 1 m de large. Le jeu en met bout à bout d'un mur à l'autre."""
    f = Forme("Nervure")
    f.boite((1.0, 0.16, 0.018), (0, 0, 2.990), coque())
    f.boite((1.0, 0.11, 0.018), (0, 0, 2.829), coque())
    # L'âme : pleine en haut et en bas, ajourée entre des goussets.
    f.boite((1.0, 0.014, 0.035), (0, 0, 2.965), coque())
    f.boite((1.0, 0.014, 0.030), (0, 0, 2.852), coque())
    for k in range(4):
        x = -0.375 + 0.25 * k
        f.boite((0.09, 0.014, 0.10), (x + 0.125, 0, 2.908), coque())
        for s in (-1, 1):
            f.boite((0.014, 0.05, 0.145), (x + 0.125, s * 0.028, 2.908), coque())
        for s in (-1, 1):
            f.rond(0.010, (x, s * 0.036, 2.820), (x, s * 0.036, 2.814), acier(), 6)
    f.finir()


def chemin():
    """Échelle à câbles d'un mètre, suspendue sous le plafond : ses bouts se raccordent."""
    f = Forme("Chemin")
    for s in (-1, 1):
        f.boite((0.012, 1.0, 0.05), (s * 0.17, 0, 2.785), coque())
    for k in range(5):
        f.boite((0.34, 0.025, 0.012), (0, -0.4 + 0.2 * k, 2.768), coque())
    for s in (-1, 1):
        f.rond(0.007, (s * 0.17, 0, 2.80), (s * 0.17, 0, 3.0), acier(), 6)
    h = random.Random(7)
    x = -0.145
    k = 0
    while x < 0.14:
        r = (0.017, 0.011, 0.022, 0.013)[k % 4]
        x += r
        ecart = [h.uniform(-0.008, 0.008) for _ in range(3)]
        f.souple([(x, -0.5, 2.775 + r), (x + ecart[0], -0.2, 2.775 + r), (x + ecart[1], 0.15, 2.775 + r + 0.006), (x, 0.5, 2.775 + r)], r, (gomme(), oxyde(), gomme(), plastique(), gomme(), bronze())[k % 6], 8, 0.15)
        x += r + 0.002
        k += 1
    for y in (-0.33, 0.27):
        f.boite((0.32, 0.018, 0.05), (0, y, 2.797), sombre(), 0.004)
    f.finir()


def montant():
    """Angle de deux murs : une grosse gaine et ses câbles, du sol au plafond. +Y Blender vers l'angle."""
    f = Forme("Montant")
    f.rond(0.085, (0, 0.03, 0.0), (0, 0.03, 3.0), tole(), 14)
    for z in (0.02, 0.75, 1.5, 2.25, 2.93):
        f.rond(0.102, (0, 0.03, z), (0, 0.03, z + 0.05), coque(), 14)
    for x, r, m in ((-0.12, 0.022, bronze), (-0.165, 0.016, gomme), (0.12, 0.022, gomme), (0.162, 0.014, oxyde)):
        f.rond(r, (x, 0.05, 0.0), (x, 0.05, 3.0), m(), 8)
    for z in (0.45, 1.2, 1.95, 2.6):
        f.boite((0.40, 0.02, 0.045), (0, 0.028, z), sombre(), 0.004)
    f.boite((0.11, 0.012, 0.075), (0, -0.057, 1.68), etiquette(), 0.003)
    f.finir()


def gyrophare():
    """Cage et socle de la lampe de secours, sous le plafond : z = 0 au plafond."""
    f = Forme("Gyrophare")
    f.tour([(0.0, 0.0), (0.13, 0.0), (0.13, -0.025), (0.105, -0.06), (0.0, -0.06)], coque(), 24, ferme=False)
    ecrous(f, 0.112, -0.040, 6, 0.010, 0.012)
    for k in range(4):
        t = math.tau * k / 4
        x, y = math.cos(t), math.sin(t)
        f.souple([(0.098 * x, 0.098 * y, -0.05), (0.098 * x, 0.098 * y, -0.15), (0.07 * x, 0.07 * y, -0.195), (0.0, 0.0, -0.21)], 0.005, acier(), 6, 0.03)
    f.tour([(0.093, -0.125), (0.103, -0.125), (0.103, -0.115), (0.093, -0.115)], acier(), 24)
    f.finir()


# Tubes des lettres de l'enseigne, dans un carré de 1 : largeur, hauteur.
LETTRES = {
    "N": [[(0, 0), (0, 1), (1, 0), (1, 1)]],
    "U": [[(0, 1), (0, 0.18), (0.2, 0), (0.8, 0), (1, 0.18), (1, 1)]],
    "T": [[(-0.08, 1), (1.08, 1)], [(0.5, 0.94), (0.5, 0)]],
    "R": [[(0, 0), (0, 1), (0.8, 1), (1, 0.85), (1, 0.64), (0.8, 0.5), (0.08, 0.5)], [(0.5, 0.46), (1, 0)]],
    "I": [[(0, 0), (0, 1)]],
    "G": [[(1, 0.85), (0.8, 1), (0.2, 1), (0, 0.84), (0, 0.16), (0.2, 0), (0.8, 0), (1, 0.16), (1, 0.45), (0.55, 0.45)]],
    "-": [[(0, 0.5), (0.6, 0.5)]],
}


def enseigne_bar():
    """Enseigne au néon du bar, choisie par Julien : une buse qui extrude la pâte d'algues, et son nom.
    Origine au milieu, tubes vers -Y, 2,06 m sur 0,62."""
    rose = matiere("tube_rose", (1.0, 0.16, 0.30), 0.0, 0.3, 4.0)
    cyan = matiere("tube_cyan", (0.12, 0.85, 1.0), 0.0, 0.3, 4.0)
    vert = matiere("tube_vert", (0.42, 1.0, 0.10), 0.0, 0.3, 4.0)
    f = Forme("Enseigne_bar")
    # Le châssis : deux rails, des montants, un transformateur, et les isolateurs qui portent les tubes.
    for z in (-0.27, 0.27):
        f.boite((2.06, 0.03, 0.03), (0, 0.02, z), sombre(), 0.004)
    for x in (-1.015, -0.55, 1.015):
        f.boite((0.03, 0.03, 0.54), (x, 0.02, 0), sombre(), 0.004)
    f.boite((0.26, 0.08, 0.11), (0.52, 0.07, 0.24), coque(), 0.01)
    for x in (-0.85, 0.85):
        f.rond(0.008, (x, 0.02, 0.27), (x, 0.02, 0.50), acier(), 6)

    def isolateur(x, z, y=-0.040):
        f.rond(0.012, (x, 0.02, z), (x, y, z), sombre(), 8)

    def trait(points, mat, r=0.011, y=-0.035, tenu=True):
        f.souple([(x, y, z) for x, z in points], r, mat, 8, 0.009)
        if tenu:
            for x, z in (points[0], points[-1]):
                isolateur(x, z, y - 0.005)

    def droit(points, mat, r=0.011):
        f.fil([(x, -0.035, z) for x, z in points], r, mat, 8)
        for x, z in (points[0], points[-1]):
            isolateur(x, z)

    def bulle(x, z, rayon):
        f.tour([(rayon - 0.006, -0.006), (rayon + 0.006, -0.006), (rayon + 0.006, 0.006), (rayon - 0.006, 0.006)], vert, 24,
            pose=Matrix.Translation((x, -0.035, z)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        isolateur(x, z - rayon, -0.028)

    def goutte(x, haut, bas, large=0.015):
        """Un filet qui s'étire, puis une larme lourde au bout, pleine."""
        profil = [(0.0, 0.0), (large * 0.62, large * 0.22), (large, large * 0.95), (large * 0.80, large * 1.7), (large * 0.45, large * 2.5), (0.006, large * 3.6), (0.005, haut - bas)]
        f.tour(profil, vert, 14, ferme=False, pose=Matrix.Translation((x, -0.040, bas)))

    def lettre(signe, x, large, mat, bas=-0.13, haut=0.24, r=0.012):
        for tube in LETTRES[signe]:
            droit([(x + a * large, bas + b * haut) for a, b in tube], mat, r)

    def numero(x, z, mat):
        """Le numéro de la recette, voir « Pâte n° 4 » dans data/programmes.json."""
        f.tour([(0.076, -0.008), (0.092, -0.008), (0.092, 0.008), (0.076, 0.008)], mat, 36,
            pose=Matrix.Translation((x, -0.035, z)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        droit([(x + 0.014, z - 0.052), (x + 0.014, z + 0.055), (x - 0.042, z - 0.020), (x + 0.036, z - 0.020)], mat, 0.009)

    c = -0.79
    # La buse d'une machine, et la pâte qui en sort en boudin et s'entasse sur un plateau.
    droit([(c - 0.105, 0.235), (c - 0.105, 0.165), (c - 0.035, 0.105), (c - 0.035, 0.075)], cyan, 0.012)
    droit([(c + 0.105, 0.235), (c + 0.105, 0.165), (c + 0.035, 0.105), (c + 0.035, 0.075)], cyan, 0.012)
    droit([(c - 0.085, 0.185), (c + 0.085, 0.185)], cyan, 0.009)
    trait([(c, 0.072), (c + 0.012, 0.035), (c - 0.045, 0.015), (c - 0.055, -0.015), (c + 0.05, -0.022), (c + 0.085, -0.05), (c + 0.04, -0.075), (c - 0.08, -0.070),
        (c - 0.125, -0.10), (c - 0.08, -0.130), (c + 0.09, -0.122), (c + 0.150, -0.150), (c + 0.10, -0.182), (c - 0.12, -0.178)], vert, 0.018, -0.040, False)
    droit([(c - 0.205, -0.180), (c - 0.165, -0.222), (c + 0.165, -0.222), (c + 0.205, -0.180)], cyan, 0.012)
    goutte(c - 0.035, 0.075, 0.035, 0.008)
    bulle(c - 0.165, -0.02, 0.026)
    bulle(c - 0.130, 0.050, 0.014)
    bulle(c + 0.165, -0.04, 0.018)
    # NUTRI-G, un tube par trait. Le grand G est fait de pâte, et tout coule.
    for signe, x in (("N", -0.46), ("U", -0.285), ("T", -0.11), ("R", 0.065), ("I", 0.24), ("-", 0.295)):
        lettre(signe, x, 0.0 if signe == "I" else 0.118, rose)
    lettre("G", 0.42, 0.19, vert, -0.165, 0.34, 0.017)
    numero(0.83, -0.01, cyan)
    for x, haut, bas, large in ((-0.46, -0.13, -0.215, 0.013), (-0.051, -0.13, -0.240, 0.018), (0.24, -0.13, -0.200, 0.012), (0.465, -0.165, -0.250, 0.018), (0.572, -0.165, -0.225, 0.013)):
        goutte(x, haut, bas, large)
    f.finir()


def tremie():
    """Entrée de la machine à Nutri-G : un bac à lèvre épaisse, une flèche au pochoir, et la pâte séchée qui a débordé.
    Origine au milieu du bac, 0,5 m sur 0,4 et 0,22 de profond ; façade vers -Y."""
    seche = matiere("pate_seche", (0.17, 0.25, 0.05), 0.0, 0.32)
    alea = random.Random(31)
    f = Forme("Tremie")
    # La lèvre, autour de l'ouverture, et les vis de la façade.
    for y in (-0.10, 0.09):
        f.boite((0.54, 0.05, 0.035), (0, y, 0.205), acier(), 0.010)
    for x in (-0.25, 0.25):
        f.boite((0.05, 0.22, 0.035), (x, 0, 0.205), acier(), 0.010)
    f.boite((0.44, 0.010, 0.27), (0, -0.114, -0.045), coque(), 0.004)
    for x in (-0.20, 0.20):
        for z in (-0.16, 0.07):
            vis(f, x, -0.120, z)
    # La flèche qui plonge, dans la peinture du pochoir.
    f.tour([(0.0, 0.0), (0.075, 0.0), (0.075, 0.002), (0.0, 0.002)], etiquette(), 3, ferme=False,
        pose=Matrix.Translation((0.095, -0.119, -0.055)) @ Matrix.Rotation(math.pi / 2, 4, "X") @ Matrix.Rotation(-math.pi / 2, 4, "Z"))
    f.boite((0.034, 0.003, 0.055), (0.095, -0.1200, 0.005), etiquette(), pose=None)

    def bosse(x, y, z, large, prof, haut):
        profil = [(math.cos(t), math.sin(t)) for t in (-1.57, -1.1, -0.6, 0.0, 0.6, 1.1, 1.57)]
        f.tour([(max(0.0, c), s) for c, s in profil], seche, 14, ferme=False,
            pose=Matrix.Translation((x, y, z)) @ Matrix.Diagonal((large, prof, haut, 1.0)))

    trace = matiere("pate_trace", (0.11, 0.13, 0.05), 0.0, 0.6)

    def filet(x, haut, longueur, large, y=-0.1195):
        """Coulure figée : elle part en nappe, s'amincit en serpentant, et finit en goutte. Sous elle, l'auréole plus large et
        plus longue que la pâte a laissée en séchant."""
        for mat, lg, lo, epais in ((trace, 1.9, 1.16, 0.0010), (seche, 1.0, 1.0, None)):
            n = 22
            p = bmesh.new()
            rangs = []
            a, b = alea.uniform(0, 6), alea.uniform(0, 6)
            for i in range(n + 1):
                s = i / n
                # Évasée en haut, mince au milieu, renflée au bout.
                l = large * lg * (0.50 + 1.25 * math.exp(-s * 7.0) + 0.55 * math.exp(-((s - 0.93) / 0.07) ** 2)) * (1.0 + 0.13 * math.sin(9 * s + a))
                l *= max(0.06, math.sqrt(max(0.0, 1.0 - max(0.0, (s - 0.93) / 0.07) ** 2)))
                e = epais or large * (0.30 + 0.45 * math.exp(-((s - 0.92) / 0.08) ** 2)) * max(0.15, min(1.0, (1.0 - s) * 14))
                cx = x + large * 0.45 * (math.sin(4.3 * s + b) - math.sin(b)) * min(1.0, 3 * s)
                z = haut - longueur * lo * s
                rangs.append([p.verts.new((cx + l * math.cos(t), y - e * math.sin(t), z)) for t in [math.pi * k / 8 for k in range(9)]])
            for r0, r1 in zip(rangs, rangs[1:]):
                for k in range(8):
                    p.faces.new((r0[k], r1[k], r1[k + 1], r0[k + 1])).smooth = True
            bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
            # Ouverte derrière : les faces doivent regarder la pièce.
            if sum(q.normal.y for q in p.faces) > 0:
                bmesh.ops.reverse_faces(p, faces=p.faces[:])
            f._verser(p, mat, None)

    # Au fond du bac, puis sur la lèvre, puis le long de la façade.
    bosse(-0.02, -0.01, 0.198, 0.19, 0.065, 0.020)
    for x, large, haut in ((-0.215, 0.040, 0.016), (-0.165, 0.055, 0.024), (-0.10, 0.045, 0.017), (-0.03, 0.035, 0.013), (0.075, 0.032, 0.014), (0.150, 0.050, 0.022), (0.210, 0.045, 0.018)):
        bosse(x, -0.112, 0.214, large, 0.034, haut)
    for x, longueur, large in ((-0.222, 0.21, 0.014), (-0.178, 0.10, 0.017), (-0.135, 0.065, 0.012), (-0.035, 0.050, 0.010), (0.080, 0.055, 0.011), (0.145, 0.075, 0.013), (0.180, 0.13, 0.015), (0.222, 0.30, 0.016)):
        filet(x, 0.205, longueur, large * 0.8)
    # Une éclaboussure, et des gouttes isolées.
    for _ in range(16):
        r = alea.uniform(0.0015, 0.0048)
        bosse(alea.uniform(-0.235, 0.235), -0.1195, alea.uniform(-0.17, 0.16), r, r * 0.4, r * alea.uniform(1.0, 1.7))
    f.finir()
    # Ce qui a coulé sous les deux becs, le long de la façade. Origine : entre eux, en haut, contre la façade.
    f = Forme("Coulures_becs")
    for centre, nombre in ((-0.2, 5), (0.2, 4)):
        for k in range(nombre):
            x = centre + (k - (nombre - 1) / 2) * 0.030 + alea.uniform(-0.008, 0.008)
            filet(x, alea.uniform(-0.012, 0.0), alea.uniform(0.05, 0.19), alea.uniform(0.006, 0.011), 0.0)
        for _ in range(9):
            r = alea.uniform(0.0012, 0.0038)
            bosse(centre + alea.uniform(-0.10, 0.10), 0.0, alea.uniform(-0.20, 0.0), r, r * 0.4, r * 1.3)
    f.finir()


def nacelle(f, axe, peinture):
    """Propulseur caréné le long de Z, tuyère vers le haut, de -0,33 à 0,33."""
    f.tour([(0.060, -0.30), (0.092, -0.335), (0.118, -0.30), (0.126, -0.18), (0.122, 0.10), (0.098, 0.20), (0.060, 0.20), (0.060, -0.30)], peinture, 28, ferme=False, pose=axe)
    for z in (-0.15, 0.06):
        f.tour([(0.122, z - 0.012), (0.134, z - 0.012), (0.134, z + 0.012), (0.122, z + 0.012)], acier(), 28, pose=axe)
    f.tour([(0.062, 0.18), (0.070, 0.23), (0.104, 0.33), (0.098, 0.33), (0.060, 0.23), (0.0, 0.21)], bronze(), 28, ferme=False, pose=axe)
    f.tour([(0.0, -0.27), (0.060, -0.27)], sombre(), 20, ferme=False, pose=axe)
    f.tour([(0.0, -0.33), (0.018, -0.31), (0.022, -0.26)], acier(), 14, ferme=False, pose=axe)
    for k in range(7):
        f.boite((0.044, 0.004, 0.018), (0.040, 0, -0.285), acier(), pose=axe @ Matrix.Rotation(math.tau * k / 7, 4, "Z"))


def propulseur():
    """Propulseur de rechange, posé debout sur son entrée d'air, sanglé dans son berceau."""
    f = Forme("Propulseur_rechange")
    nacelle(f, Matrix.Translation((0, 0, 0.36)), acier())
    f.tour([(0.0, 0.0), (0.135, 0.0), (0.135, 0.02), (0.12, 0.035), (0.0, 0.035)], sombre(), 28, ferme=False)
    f.finir()


def drone():
    """Drone de récolte : coque ventrue, un gros œil, deux propulseurs carénés, pinces repliées et soute grillagée.
    Origine au sol sous son milieu, l'avant vers -Y ; coque de 0,6 m sur 0,9, à 0,72 de haut."""
    f = Forme("Drone")
    peinture = matiere("jaune_drone", (0.62, 0.40, 0.06), 0.15, 0.55)
    verre = matiere("verre_drone", (0.015, 0.02, 0.025), 0.3, 0.08)
    # Coque : un profil de casque, plus une arête plus étroite dessus et une ceinture sombre.
    f.profil([(-0.45, 0.62), (-0.45, 0.80), (-0.36, 0.89), (0.20, 0.91), (0.42, 0.84), (0.45, 0.64), (0.34, 0.56), (-0.34, 0.56)], -0.27, 0.27, peinture, moule=0.035)
    f.profil([(-0.30, 0.88), (-0.22, 0.945), (0.16, 0.955), (0.30, 0.89)], -0.13, 0.13, peinture, moule=0.015)
    f.boite((0.575, 0.80, 0.035), (0, 0, 0.665), sombre(), 0.008)
    for x in (-0.278, 0.278):
        # Trappe de visite et ses vis, bande de danger.
        f.boite((0.014, 0.30, 0.12), (x, 0.13, 0.775), coque(), 0.005)
        for y in (0.0, 0.26):
            for z in (0.73, 0.82):
                f.rond(0.008, (x, y, z), (x * 1.045, y, z), acier(), 6)
        for k in range(4):
            f.boite((0.008, 0.035, 0.11), (x, -0.34 + 0.062 * k, 0.775), sombre(), pose=None)
    # L'œil : un tube épais, l'iris sombre, la lentille et son anneau éclairé.
    face = Matrix.Translation((0, -0.44, 0.745)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    f.tour([(0.0, -0.02), (0.135, -0.02), (0.135, 0.05), (0.118, 0.075), (0.100, 0.075), (0.092, 0.03), (0.0, 0.03)], coque(), 36, ferme=False, pose=face)
    f.tour([(0.074, 0.031), (0.088, 0.031), (0.088, 0.040), (0.074, 0.040)], ambre(), 36, pose=face)
    f.tour([(0.0, 0.056), (0.035, 0.052), (0.060, 0.042), (0.072, 0.030)], verre, 30, ferme=False, pose=face)
    for k in range(6):
        t = math.tau * k / 6 + 0.26
        f.rond(0.008, (0.124 * math.cos(t), -0.505, 0.745 + 0.124 * math.sin(t)), (0.124 * math.cos(t), -0.520, 0.745 + 0.124 * math.sin(t)), acier(), 6)
    # Deux projecteurs et une petite caméra de côté.
    for x in (-0.205, 0.205):
        f.rond(0.042, (x, -0.43, 0.815), (x, -0.495, 0.815), acier(), 18)
        f.rond(0.034, (x, -0.49, 0.815), (x, -0.4975, 0.815), etiquette(), 18)
    f.boite((0.06, 0.07, 0.05), (0.205, -0.465, 0.69), coque(), 0.008)
    f.rond(0.015, (0.205, -0.49, 0.69), (0.205, -0.515, 0.69), verre, 12)
    for s in (-1, 1):
        # Propulseur caréné : entrée d'air bombée, corps cerclé, tuyère évasée et brûlée.
        axe = Matrix.Translation((s * 0.43, 0.10, 0.72)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
        nacelle(f, axe, peinture)
        f.boite((0.07, 0.20, 0.07), (s * 0.31, 0.06, 0.72), coque(), 0.010)
        f.souple([(s * 0.24, 0.36, 0.86), (s * 0.31, 0.38, 0.90), (s * 0.40, 0.30, 0.89), (s * 0.43, 0.20, 0.84)], 0.013, gomme(), 8, 0.03)
        # Bras replié sous le nez : épaule, avant-bras, pince.
        f.rond(0.036, (s * 0.20, -0.30, 0.56), (s * 0.27, -0.30, 0.56), acier(), 16)
        f.fil([(s * 0.235, -0.30, 0.56), (s * 0.235, -0.12, 0.47), (s * 0.20, -0.40, 0.45)], 0.021, peinture, 10)
        f.rond(0.030, (s * 0.265, -0.12, 0.47), (s * 0.195, -0.12, 0.47), acier(), 14)
        f.rond(0.027, (s * 0.20, -0.38, 0.452), (s * 0.20, -0.43, 0.448), sombre(), 12)
        for a in (-1, 1):
            f.fil([(s * 0.20, -0.42, 0.45), (s * 0.20 + a * 0.042, -0.465, 0.45), (s * 0.20 + a * 0.012, -0.53, 0.45)], 0.009, acier(), 6)
        # Patins.
        f.fil([(s * 0.20, -0.27, 0.36), (s * 0.20, 0.27, 0.36)], 0.014, sombre(), 8)
        for y in (-0.2, 0.2):
            f.rond(0.011, (s * 0.20, y, 0.36), (s * 0.23, y, 0.57), acier(), 8)
    # Soute : un bac grillagé entre les patins.
    f.boite((0.36, 0.46, 0.015), (0, 0.04, 0.385), sombre(), 0.003)
    f.boite((0.40, 0.50, 0.025), (0, 0.04, 0.545), sombre(), 0.006)
    for k in range(8):
        y = -0.19 + 0.46 * k / 7
        for x in (-0.18, 0.18):
            f.rond(0.005, (x, y, 0.385), (x, y, 0.545), acier(), 6)
    for y in (-0.19, 0.27):
        for k in range(1, 7):
            f.rond(0.005, (-0.18 + 0.36 * k / 7, y, 0.385), (-0.18 + 0.36 * k / 7, y, 0.545), acier(), 6)
    # Antenne et feu de dérive.
    f.rond(0.014, (-0.08, 0.20, 0.95), (-0.08, 0.20, 0.985), acier(), 10)
    f.rond(0.0035, (-0.08, 0.20, 0.98), (-0.08, 0.26, 1.16), sombre(), 6)
    f.tour([(0.0, 1.0), (0.018, 0.99), (0.024, 0.965), (0.024, 0.945)], ambre(), 14, ferme=False, pose=Matrix.Translation((0.07, 0.20, 0)))
    f.finir()


def extincteur(nom="Extincteur", en_main=False):
    """Extincteur à poudre, tenu droit. Origine un peu au-dessus de son milieu ; l'étiquette vers -Y, l'embout vers +Y."""
    f = Forme(nom)
    rouge = matiere("rouge_extincteur", (0.42, 0.035, 0.025), 0.1, 0.35)
    f.tour([(0.0, -0.225), (0.060, -0.225), (0.066, -0.240), (0.074, -0.240), (0.076, -0.225), (0.075, -0.205), (0.075, 0.055), (0.071, 0.085),
        (0.058, 0.110), (0.036, 0.126), (0.026, 0.130), (0.026, 0.142)], rouge, 40, ferme=False)
    f.tour([(0.0745, -0.215), (0.0775, -0.215), (0.0775, -0.198), (0.0745, -0.198)], gomme(), 40)
    # Étiquette enroulée, avec ses pavés d'écriture.
    def pave(a0, a1, z0, z1, r, mat):
        n = 10
        for k in range(n):
            t0, t1 = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
            t = (t0 + t1) / 2 - math.pi / 2
            f.boite((0.0012, r * (t1 - t0) * 1.04, z1 - z0), (0, 0, 0), mat, pose=Matrix.Rotation(t, 4, "Z") @ Matrix.Translation((r, 0, (z0 + z1) / 2)))
    pave(-0.95, 0.95, -0.150, 0.030, 0.0752, etiquette())
    pave(-0.80, 0.80, -0.005, 0.018, 0.0760, sombre())
    for k in range(3):
        pave(-0.72 + 0.52 * k, -0.32 + 0.52 * k, -0.075, -0.025, 0.0760, oxyde())
    for k in range(4):
        pave(-0.75, 0.75 - 0.18 * (k % 2), -0.092 - 0.013 * k, -0.088 - 0.013 * k, 0.0760, sombre())
    # Tête : bague, corps de vanne, manomètre, les deux leviers, la goupille et son anneau.
    f.tour([(0.0, 0.138), (0.034, 0.138), (0.034, 0.152), (0.022, 0.156), (0.0, 0.156)], bronze(), 6, ferme=False)
    f.boite((0.030, 0.050, 0.036), (0, 0, 0.170), acier(), 0.005)
    f.rond(0.016, (0, -0.024, 0.168), (0, -0.036, 0.168), bronze(), 16)
    f.rond(0.013, (0, -0.035, 0.168), (0, -0.0375, 0.168), etiquette(), 16)
    f.boite((0.002, 0.001, 0.010), (0.002, -0.0382, 0.171), oxyde())
    # En main, les leviers sont tournés vers celui qui le porte : il les presse en refermant la main.
    tete = Matrix.Rotation(math.radians(-135.0), 4, "Z") if en_main else Matrix.Identity(4)
    f.profil([(-0.016, 0.182), (-0.020, 0.192), (0.060, 0.196), (0.112, 0.180), (0.112, 0.174), (0.058, 0.188)], -0.011, 0.011, sombre(), moule=0.002, pose=tete)
    f.profil([(-0.018, 0.200), (-0.012, 0.212), (0.060, 0.224), (0.118, 0.216), (0.118, 0.210), (0.058, 0.216)], -0.012, 0.012, acier(), moule=0.002, pose=tete)
    f.rond(0.0025, (-0.026, 0.004, 0.198), (0.022, 0.004, 0.198), bronze(), 6, pose=tete)
    f.tour([(0.011, -0.0015), (0.0135, -0.0015), (0.0135, 0.0015), (0.011, 0.0015)], bronze(), 16, pose=tete @ Matrix.Translation((-0.038, 0.004, 0.194)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    # Flexible court jusqu'au cornet, qui pointe devant.
    # En main, il est décroché et plus long : la main droite le dirige vers le feu.
    if en_main:
        # Le tuyau pend, remonte dans le poing, puis se couche vers l'avant.
        f.souple([(0.0, 0.015, 0.168), (0.045, 0.060, 0.172), (0.115, 0.050, 0.130), (0.190, 0.000, 0.030), (0.245, -0.045, -0.015), (0.277, -0.030, 0.030), (0.270, 0.000, 0.110),
            (0.263, 0.022, 0.180), (0.259, 0.060, 0.214), (0.257, 0.100, 0.220)], 0.0130, gomme(), 14, 0.010)
        f.tour([(0.0125, 0.0), (0.0170, 0.0), (0.0170, 0.018), (0.0125, 0.018)], bronze(), 18, pose=Matrix.Translation((0.257, 0.083, 0.220)) @ Matrix.Rotation(-math.pi / 2, 4, "X"))
    else:
        f.souple([(0.012, 0.010, 0.168), (0.050, 0.040, 0.172), (0.040, 0.110, 0.168), (0.0, 0.170, 0.170), (0.0, 0.200, 0.170)], 0.0095, gomme(), 10, 0.015)
    cornet = Matrix.Translation((0.257, 0.095, 0.220) if en_main else (0, 0.190, 0.170)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
    f.tour([(0.0, 0.0), (0.013, 0.0), (0.014, 0.025), (0.018, 0.035), (0.030, 0.105), (0.032, 0.110), (0.028, 0.110), (0.015, 0.040), (0.0, 0.036)], sombre(), 24, ferme=False, pose=cornet)
    f.finir()


# Ce qui pointe devant une arme : l'axe Z de ces pièces tournées va vers +Y, leur axe Y vers le bas.
DEVANT = Matrix.Rotation(-math.pi / 2, 4, "X")


def lance_flammes():
    """Lance-flammes industriel à hydrogène, la bouche vers +Y. Origine dans l'axe du canon, au milieu de l'arme.
    Dessin à nous : canon sous une cage, gros réservoir accroché dessous, veilleuse au bout, crosse en tube."""
    f = Forme("Lance_flammes")
    bleu = matiere("bleu_volant", (0.06, 0.20, 0.42), 0.2, 0.45)
    H = 0.010

    def long(y, z=H, x=0.0):
        return Matrix.Translation((x, y, z)) @ DEVANT

    # Boîte de culasse : flancs moulés, couvercle nervuré, plaques vissées, levier de sûreté.
    f.profil([(-0.205, -0.030), (-0.205, 0.030), (-0.185, 0.050), (0.085, 0.050), (0.120, 0.034), (0.120, -0.024), (0.100, -0.040), (-0.090, -0.040), (-0.110, -0.030)],
        -0.034, 0.034, coque(), moule=0.004)
    f.boite((0.044, 0.215, 0.010), (0, -0.055, 0.053), sombre(), 0.003)
    for k in range(9):
        f.boite((0.040, 0.009, 0.006), (0, -0.140 + 0.022 * k, 0.060), sombre(), 0.0015)
    for s in (-1, 1):
        f.boite((0.005, 0.150, 0.046), (s * 0.0355, -0.030, 0.008), plastique(), 0.002)
        f.boite((0.002, 0.052, 0.018), (s * 0.0385, -0.060, 0.014), jaune())
        for k in range(3):
            f.boite((0.0022, 0.005, 0.026), (0, 0, 0), sombre(), pose=Matrix.Translation((s * 0.0386, -0.076 + 0.016 * k, 0.014)) @ Matrix.Rotation(0.6, 4, "X"))
        for a in (-0.098, 0.038):
            for z in (-0.008, 0.025):
                f.rond(0.0040, (s * 0.037, a, z), (s * 0.0405, a, z), acier(), 6)
        for k in range(4):
            f.boite((0.002, 0.008, 0.028), (s * 0.0385, -0.012 + 0.013 * k, 0.008), gomme())
    f.rond(0.008, (-0.036, -0.150, 0.006), (-0.044, -0.150, 0.006), acier(), 12)
    f.boite((0.004, 0.028, 0.008), (-0.044, -0.140, 0.010), matiere("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6), 0.001)

    # Poignée de tir et sa détente, sous une grande sous-garde pour les gants.
    f.profil([(-0.105, -0.030), (-0.150, -0.030), (-0.182, -0.135), (-0.176, -0.146), (-0.138, -0.146), (-0.132, -0.138)], -0.0165, 0.0165, gomme(), moule=0.005)
    for k in range(5):
        f.boite((0.0345, 0.004, 0.0035), (0, -0.1745 + 0.0056 * k, -0.120 + 0.018 * k), sombre())
    f.fil([(0, -0.112, -0.090), (0, -0.075, -0.094), (0, -0.045, -0.082), (0, -0.036, -0.038)], 0.0035, acier(), 8)
    f.boite((0.008, 0.010, 0.034), (0, -0.088, -0.054), acier(), 0.002)
    # Garde-main sous la boîte, arrondi et strié : la main gauche s'y pose à plat, le poignet droit.
    f.boite((0.030, 0.118, 0.012), (0, 0.042, -0.034), sombre(), 0.003)
    f.boite((0.046, 0.112, 0.030), (0, 0.042, -0.052), gomme(), 0.012)
    for k in range(8):
        f.boite((0.0475, 0.0050, 0.0315), (0, -0.002 + 0.0125 * k, -0.0525), gomme(), 0.011)

    # Canon, et sa cage : anneaux et barreaux, on voit le tube au travers.
    f.tour([(0.0, 0.0), (0.0150, 0.0), (0.0150, 0.420), (0.0, 0.420)], acier(), 20, ferme=False, pose=long(0.115))
    for k in range(9):
        f.tour([(0.0150, 0.0), (0.0205, 0.0), (0.0205, 0.004), (0.0150, 0.004)], oxyde(), 18, pose=long(0.150 + 0.018 * k))
    for y, large in ((0.118, 0.018), (0.205, 0.008), (0.290, 0.008), (0.375, 0.008), (0.452, 0.014)):
        f.tour([(0.030, 0.0), (0.037, 0.0), (0.037, large), (0.030, large)], coque(), 28, pose=long(y))
    for k in range(8):
        t = math.tau * (k + 0.5) / 8
        f.boite((0.012, 0.340, 0.0035), (0, 0, 0), coque(), 0.0012, Matrix.Translation((0.0345 * math.sin(t), 0.290, H + 0.0345 * math.cos(t))) @ Matrix.Rotation(t, 4, "Y"))
    # Bouche : tulipe brûlée, à fentes, et sa bague.
    f.tour([(0.015, 0.0), (0.024, 0.004), (0.024, 0.020), (0.021, 0.026), (0.030, 0.078), (0.034, 0.084), (0.034, 0.094), (0.029, 0.094), (0.017, 0.030), (0.0, 0.026)], oxyde(), 28, ferme=False, pose=long(0.466))
    f.tour([(0.0335, 0.0), (0.0370, 0.0), (0.0370, 0.007), (0.0335, 0.007)], acier(), 28, pose=long(0.546))
    for k in range(6):
        t = math.tau * k / 6
        f.boite((0.007, 0.030, 0.003), (0, 0, 0), gomme(), pose=Matrix.Translation((0.0268 * math.sin(t), 0.520, H + 0.0268 * math.cos(t))) @ Matrix.Rotation(t, 4, "Y") @ Matrix.Rotation(-0.15, 4, "X"))
    # Veilleuse au-dessus de la bouche : son tube de cuivre, son bec, et la petite flamme.
    f.souple([(0.012, 0.070, 0.056), (0.012, 0.130, 0.062), (0.010, 0.300, 0.060), (0.004, 0.450, 0.058), (0.0, 0.520, 0.056)], 0.0032, bronze(), 8, 0.03)
    for y in (0.209, 0.294, 0.379):
        f.boite((0.012, 0.006, 0.012), (0.010, y, 0.054), sombre(), 0.0015)
    f.tour([(0.0, 0.0), (0.0065, 0.0), (0.0065, 0.022), (0.0045, 0.030), (0.0, 0.030)], acier(), 12, ferme=False, pose=long(0.512, 0.056))
    f.tour([(0.0, 0.0), (0.0040, 0.003), (0.0048, 0.010), (0.0030, 0.019), (0.0, 0.028)], matiere("flamme_veilleuse", (1.0, 0.5, 0.05), 0.0, 0.5, 4.0), 10, ferme=False, pose=long(0.541, 0.056))

    # Le réservoir d'hydrogène : ogives, sangles tendues, bandes, valve et tuyau armé.
    z = -0.092
    f.tour([(0.0, 0.0), (0.020, 0.002), (0.042, 0.012), (0.053, 0.030), (0.055, 0.045), (0.055, 0.195), (0.053, 0.210), (0.042, 0.228), (0.020, 0.238), (0.0, 0.240)], bleu, 36, ferme=False, pose=long(0.112, z))
    f.tour([(0.0553, 0.0), (0.0560, 0.0), (0.0560, 0.022), (0.0553, 0.022)], etiquette(), 36, pose=long(0.222, z))
    for y in (0.160, 0.290):
        f.tour([(0.0552, 0.0), (0.0590, 0.0), (0.0590, 0.014), (0.0552, 0.014)], acier(), 36, pose=long(y, z))
        f.boite((0.022, 0.014, 0.036), (0, y + 0.007, -0.030), coque(), 0.002)
        f.rond(0.0045, (0.050, y + 0.007, z + 0.032), (0.062, y + 0.007, z + 0.040), acier(), 6)
    f.tour([(0.0, 0.0), (0.016, 0.0), (0.016, 0.012), (0.010, 0.014), (0.010, 0.026), (0.0, 0.026)], bronze(), 14, ferme=False, pose=long(0.348, z))
    f.tour([(0.010, 0.0), (0.017, 0.0), (0.017, 0.006), (0.010, 0.006)], matiere("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6), 8, pose=long(0.374, z))
    f.souple([(0.0, 0.360, z + 0.012), (-0.030, 0.376, z + 0.026), (-0.058, 0.330, -0.050), (-0.056, 0.200, -0.028), (-0.050, 0.110, -0.016), (-0.036, 0.072, -0.012)], 0.0080, gomme(), 10, 0.010, 0.14)
    f.rond(0.0115, (-0.032, 0.076, -0.012), (-0.050, 0.094, -0.014), bronze(), 6)

    # Crosse : deux tubes, une plaque d'épaule en caoutchouc.
    f.fil([(0, -0.200, 0.024), (0, -0.318, 0.020)], 0.0085, acier(), 12)
    f.fil([(0, -0.200, -0.016), (0, -0.235, -0.050), (0, -0.318, -0.062)], 0.0085, acier(), 12)
    f.boite((0.026, 0.044, 0.016), (0, -0.262, 0.030), gomme(), 0.005)
    f.profil([(-0.316, 0.044), (-0.336, 0.040), (-0.342, 0.010), (-0.336, -0.060), (-0.342, -0.088), (-0.318, -0.088), (-0.312, -0.020)], -0.021, 0.021, gomme(), moule=0.004)

    # Poignée de transport, et le boîtier du cadran de pression tourné vers le tireur.
    f.boite((0.012, 0.012, 0.036), (0, -0.012, 0.074), coque(), 0.002)
    f.boite((0.012, 0.012, 0.036), (0, 0.090, 0.066), coque(), 0.002)
    f.tour([(0.0, 0.0), (0.0115, 0.0), (0.0130, 0.006), (0.0130, 0.108), (0.0115, 0.114), (0.0, 0.114)], gomme(), 16, ferme=False, pose=long(-0.018, 0.096))
    c = Matrix.Translation(CADRAN) @ Matrix.Rotation(math.radians(48), 4, "X")
    f.rond(0.010, (0, -0.150, 0.050), CADRAN, sombre(), 12)
    f.tour([(0.0, -0.022), (0.022, -0.022), (0.029, -0.014), (0.029, 0.002), (0.0265, 0.005), (0.0245, 0.0), (0.0, 0.0)], acier(), 32, ferme=False, pose=c)
    f.tour([(0.0, 0.0006), (0.0243, 0.0006), (0.0243, -0.001)], etiquette(), 32, ferme=False, pose=c)
    for k in range(16):
        part = (k + 0.5) / 16
        mat = matiere("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6) if part < 0.2 else sombre()
        f.boite((0.0045 if k % 4 == 0 or part < 0.2 else 0.0025, 0.0030 if part < 0.2 else 0.0009, 0.0006), (0.0200, 0, 0.0010), mat, pose=c @ Matrix.Rotation(math.radians(215 - 250 * part), 4, "Z"))
    f.finir()


# Milieu du cadran du lance-flammes : l'aiguille s'y pose, voir _forme_lance_flammes dans construire_scenes.gd.
CADRAN = (0.0, -0.176, 0.084)


def aiguille_charge():
    """Petite aiguille du cadran du lance-flammes, vers le haut quand son plan fait face."""
    f = Forme("Aiguille_charge")
    f.rond(0.0012, (0, -0.0015, -0.005), (0, -0.0015, 0.019), matiere("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6), 4, 0.0004)
    f.rond(0.0030, (0, 0.0, 0), (0, -0.0034, 0), sombre(), 14)
    f.finir()


# Ce qui regarde la pièce : l'axe Z de ces pièces tournées sort du mur, vers -Y.
FACE = Matrix.Rotation(math.pi / 2, 4, "X")


def volant():
    """Volant de fonderie, 0,33 m : jante à bosses pour la prise, cinq bras cintrés, moyeu en creux et son écrou.
    Origine au milieu de la jante, axe vers -Y. Sert à la purge du réacteur et aux vannes d'eau."""
    f = Forme("Volant")
    fonte = rouge()
    f.tour([(0.146 + 0.0145 * math.cos(math.tau * k / 12), 0.0145 * math.sin(math.tau * k / 12)) for k in range(12)], fonte, 60, pose=FACE)
    for k in range(10):
        # Une bosse : trois anneaux qui gonflent puis rentrent dans la jante.
        for d, r in ((-0.075, 0.0165), (0.0, 0.0195), (0.075, 0.0165)):
            t = math.tau * k / 10 + d
            a, b = t - 0.055, t + 0.055
            f.rond(r, (0.146 * math.cos(a), 0, 0.146 * math.sin(a)), (0.146 * math.cos(b), 0, 0.146 * math.sin(b)), fonte, 12)
    for k in range(5):
        t = math.tau * k / 5 + 0.3
        bras = [(r * math.cos(t + d), y, r * math.sin(t + d)) for r, d, y in ((0.026, 0.0, 0.030), (0.065, 0.10, 0.026), (0.105, 0.14, 0.012), (0.140, 0.08, 0.0))]
        f.souple(bras, 0.0095, fonte, 8, 0.012)
    f.tour([(0.0, -0.045), (0.034, -0.045), (0.036, -0.018), (0.030, -0.010), (0.0, -0.010)], fonte, 28, ferme=False, pose=FACE)
    f.rond(0.017, (0, 0.012, 0), (0, -0.004, 0), acier(), 6)
    f.rond(0.008, (0, 0, 0), (0, -0.012, 0), bronze(), 10)
    f.finir()


def _chapeau(f, x, y, z, tige):
    """Chapeau de vanne vers la pièce : bride boulonnée, presse-étoupe, arcade et tige filetée jusqu'à « tige »."""
    p = Matrix.Translation((x, y, z)) @ FACE
    f.tour([(0.0, 0.0), (0.060, 0.0), (0.060, 0.016), (0.040, 0.020), (0.034, 0.040), (0.0, 0.040)], bronze(), 28, ferme=False, pose=p)
    for k in range(6):
        t = math.tau * k / 6 + 0.52
        f.rond(0.0075, (x + 0.049 * math.cos(t), y - 0.014, z + 0.049 * math.sin(t)), (x + 0.049 * math.cos(t), y - 0.026, z + 0.049 * math.sin(t)), acier(), 6)
    f.rond(0.024, (x, y - 0.038, z), (x, y - 0.054, z), acier(), 6)
    f.rond(0.0095, (x, y - 0.04, z), (x, tige, z), acier(), 12)
    n = int((y - 0.056 - tige) / 0.007)
    for k in range(n):
        q = y - 0.058 - 0.007 * k
        f.rond(0.0112, (x, q, z), (x, q - 0.003, z), acier(), 12)


def purge():
    """Boîtier de purge du réacteur, 0,62 m sur 0,80 : cadran de pression, vanne en bronze, conduites et évent.
    Origine au milieu du caisson ; l'axe du volant est à z = -0,06, sa jante à y = -0,15."""
    f = Forme("Purge")
    f.boite((0.62, 0.12, 0.80), (0, 0.01, 0.05), machine(), 0.012)
    f.boite((0.585, 0.020, 0.765), (0, -0.056, 0.05), coque(), 0.006)
    for x in (-0.277, 0.277):
        for z in (-0.315, 0.417):
            vis(f, x, -0.068, z, 0.010)
    # Le grand cadran de pression : boîtier, papier crème, graduations, zones verte, orange et rouge.
    c = Matrix.Translation((0, 0, 0.290)) @ FACE
    f.tour([(0.0, 0.060), (0.142, 0.060), (0.142, 0.068), (0.134, 0.074), (0.134, 0.094), (0.126, 0.102), (0.117, 0.102), (0.114, 0.080), (0.0, 0.080)], acier(), 56, ferme=False, pose=c)
    f.tour([(0.0, 0.0812), (0.113, 0.0812), (0.113, 0.079)], etiquette(), 48, ferme=False, pose=c)
    for k in range(6):
        t = math.tau * k / 6 + 0.26
        f.rond(0.0055, (0.138 * math.cos(t), -0.066, 0.290 + 0.138 * math.sin(t)), (0.138 * math.cos(t), -0.073, 0.290 + 0.138 * math.sin(t)), bronze(), 6)
    for k in range(54):
        part = (k + 0.5) / 54
        mat = matiere("vert_soin", (0.08, 0.40, 0.20), 0.1, 0.7) if part < 0.5 else jaune() if part < 0.8 else matiere("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6)
        f.boite((0.011, 0.0094, 0.0012), (0.101, 0, 0.0816), mat, pose=c @ Matrix.Rotation(math.radians(225 - 270 * part), 4, "Z"))
    for k in range(21):
        long = 0.016 if k % 5 == 0 else 0.008
        f.boite((long, 0.0030 if k % 5 == 0 else 0.0014, 0.0010), (0.0945 - long / 2, 0, 0.0817), sombre(), pose=c @ Matrix.Rotation(math.radians(225 - 13.5 * k), 4, "Z"))
    # Le corps de vanne et ses deux conduites : l'eau chaude arrive d'en bas à droite, sort en vapeur en haut à gauche.
    f.tour([(0.0, 0.050), (0.052, 0.050), (0.062, 0.070), (0.056, 0.092), (0.0, 0.092)], bronze(), 28, ferme=False, pose=Matrix.Translation((0, 0, -0.06)) @ FACE)
    _chapeau(f, 0.0, -0.088, -0.06, -0.165)
    f.souple([(0.0, -0.080, -0.06), (0.16, -0.080, -0.06), (0.262, -0.080, -0.075), (0.285, -0.080, -0.13), (0.285, -0.080, -0.24), (0.285, -0.080, -0.38)], 0.021, tuyau(), 14, 0.02)
    f.souple([(0.0, -0.080, -0.06), (-0.16, -0.080, -0.06), (-0.262, -0.080, -0.045), (-0.285, -0.080, 0.01), (-0.285, -0.080, 0.20), (-0.285, -0.080, 0.47)], 0.021, tuyau(), 14, 0.02)
    for x in (-0.10, 0.10):
        f.rond(0.031, (x - 0.010, -0.080, -0.06), (x + 0.010, -0.080, -0.06), acier(), 6)
    for x, z in ((0.285, -0.20), (0.285, -0.335), (-0.285, 0.12), (-0.285, 0.40)):
        f.boite((0.056, 0.030, 0.020), (x, -0.074, z), acier(), 0.004)
    # L'évent, évasé et noirci.
    f.tour([(0.021, 0.45), (0.030, 0.46), (0.030, 0.48), (0.024, 0.49), (0.040, 0.545), (0.035, 0.545), (0.018, 0.49), (0.0, 0.48)], bronze(), 20, ferme=False, pose=Matrix.Translation((-0.285, -0.080, 0)))
    # Plaque du geste, entre le cadran et le volant.
    f.boite((0.20, 0.006, 0.048), (0.0, -0.069, 0.113), sombre(), 0.002)
    f.finir()


def aiguille():
    """Aiguille du cadran de purge, pointée vers le haut. Origine sur son axe."""
    f = Forme("Aiguille")
    f.rond(0.0048, (0, 0, -0.026), (0, 0, 0.088), matiere("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6), 4, 0.0011)
    f.rond(0.0110, (0, 0.003, 0), (0, -0.007, 0), sombre(), 20)
    f.rond(0.0050, (0, -0.006, 0), (0, -0.009, 0), acier(), 12)
    f.finir()


def vanne_eau():
    """Corps de vanne sur un tuyau vertical : ventre de fonte, brides boulonnées, chapeau. Origine au milieu ;
    la jante du volant est à y = -0,23."""
    f = Forme("Vanne_eau")
    f.tour([(0.075, -0.150), (0.122, -0.150), (0.122, -0.128), (0.084, -0.122), (0.080, -0.095), (0.098, -0.045), (0.098, 0.045), (0.080, 0.095), (0.084, 0.122),
        (0.122, 0.128), (0.122, 0.150), (0.075, 0.150)], rouge(), 36, ferme=False)
    for z in (-0.176, 0.150):
        f.tour([(0.070, z), (0.122, z), (0.122, z + 0.026), (0.070, z + 0.026)], acier(), 36)
    for z in (-0.186, 0.176):
        ecrous(f, 0.104, z, 8, 0.0105, 0.012)
    f.rond(0.048, (0, -0.06, 0), (0, -0.115, 0), rouge(), 24)
    _chapeau(f, 0.0, -0.110, 0.0, -0.245)
    f.finir()


def armoire_pleine(nom, large, haut, prof):
    """Machine fermée des modules à vendre, aux dimensions données."""
    f = Forme(nom)
    caisson(f, large, haut, prof)
    f.finir()


bpy.ops.wm.read_factory_settings(use_empty=True)
reacteur()
cuve()
filtration()
fondoir()
electrolyseur()
diffuseur()
groupe()
bac()
nervure()
chemin()
montant()
gyrophare()
enseigne_bar()
tremie()
drone()
propulseur()
extincteur()
extincteur("Extincteur_en_main", True)
lance_flammes()
aiguille_charge()
volant()
purge()
aiguille()
vanne_eau()
armoire_pleine("Bloc_haut", 1.3, 1.5, 0.7)
armoire_pleine("Batterie", 0.85, 1.9, 0.6)
SORTIE = os.path.join(RACINE, "prototype-godot", "assets", "objets", "machines.glb")
# Adoucit les faces presque alignées, garde les arêtes vives.
for objet in bpy.data.objects:
    for face in objet.data.polygons:
        face.use_smooth = True
    objet.data.set_sharp_from_angle(angle=math.radians(38))
bpy.ops.export_scene.gltf(filepath=SORTIE, export_format="GLB", export_apply=True, export_yup=True)
print("poids", os.path.getsize(SORTIE) // 1024, "ko")
