"""La portion de Nutri-G et le verre de Flux : assets/objets/repas.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/repas.py

À lancer depuis la racine du dépôt, puis « --import » et reconstruire les scènes. Unité : le mètre. Origine : sous
l'objet, au milieu. Jusqu'à huit de chaque sont visibles dans l'armoire froide : rester léger.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import Forme, acier, matiere

RACINE = os.getcwd()


def nutri():
    return matiere("nutri", (0.24, 0.32, 0.07), 0.0, 0.25)


def contour(large, prof, r, n=4):
    points = []
    for cx, cy, debut in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(n + 1):
            t = math.radians(debut + 90 * k / n)
            points.append((cx * (large / 2 - r) + r * math.cos(t), cy * (prof / 2 - r) + r * math.sin(t)))
    return points


def empiler(f, anneaux, mat, bas=False, haut=False):
    """Peau tendue sur des anneaux de même nombre de points, [(points, z)]."""
    p = bmesh.new()
    rangs = [[p.verts.new((x, y, z)) for x, y in points] for points, z in anneaux]
    n = len(rangs[0])
    for a, b in zip(rangs, rangs[1:]):
        for k in range(n):
            p.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    if bas:
        p.faces.new(list(reversed(rangs[0])))
    if haut:
        p.faces.new(rangs[-1])
    f._verser(p, mat, None)


def barquette(nom, echelle=1.0):
    """Plateau embouti, et une pâte sortie d'une buse cannelée : trois tours qui s'affaissent, la pointe repliée."""
    f = Forme(nom)
    empiler(f, [(contour(0.168, 0.118, 0.020), 0.0), (contour(0.176, 0.126, 0.024), 0.003), (contour(0.194, 0.144, 0.030), 0.029),
        (contour(0.210, 0.160, 0.034), 0.031), (contour(0.212, 0.162, 0.035), 0.034), (contour(0.208, 0.158, 0.034), 0.036),
        (contour(0.190, 0.140, 0.029), 0.033), (contour(0.172, 0.122, 0.022), 0.007)], acier(), bas=True, haut=True)
    n, cannelures = 40, 9
    anneaux = []
    # Nappe qui s'étale au fond, puis les trois tours.
    profil = [(0.064, 0.007), (0.066, 0.010), (0.060, 0.013)]
    for tour, rayon in enumerate((0.057, 0.043, 0.028)):
        z = 0.014 + tour * 0.0155
        profil += [(rayon * 0.90, z), (rayon, z + 0.006), (rayon * 0.97, z + 0.011), (rayon * 0.80, z + 0.0150)]
    profil += [(0.011, 0.065), (0.006, 0.071), (0.002, 0.074)]
    for i, (r, z) in enumerate(profil):
        creux = 0.0 if i < 2 else 0.085
        penche = max(0.0, (z - 0.045) / 0.03)
        cx, cy = 0.004 * math.sin(z * 90) + 0.012 * penche ** 2, 0.003 * math.cos(z * 70)
        points = []
        for k in range(n):
            t = math.tau * k / n
            c = 1.0 + creux * math.cos(cannelures * t + z * 95.0) + (0.10 * math.sin(3 * t + 1.0) + 0.05 * math.sin(5 * t) if i < 3 else 0.0)
            points.append((cx + r * c * math.cos(t) * (1.12 if i < 3 else 1.0), cy + r * c * math.sin(t) * (0.84 if i < 3 else 1.0)))
        anneaux.append((points, z))
    empiler(f, anneaux, nutri(), haut=True)
    # Éclats d'algue séchée sur la pâte et au bord du plateau.
    alea = random.Random(6)
    grain = matiere("pate_trace", (0.11, 0.13, 0.05), 0.0, 0.6)
    for _ in range(9):
        t, r = alea.uniform(0, math.tau), alea.uniform(0.060, 0.072)
        f.boite((alea.uniform(0.003, 0.007), 0.003, 0.0012), (r * math.cos(t), r * 0.72 * math.sin(t), 0.0085), grain,
            pose=None)
    f.bm.transform(Matrix.Scale(echelle, 4))
    f.finir()


def verre(nom, echelle=1.0, bas=0.0):
    """Gobelet épais à fond lourd, avec trois bourrelets pour la prise, et le Flux qui colle à la paroi."""
    f = Forme(nom)
    dehors = [(0.0, 0.0), (0.030, 0.0), (0.0325, 0.003)]
    for k in range(3):
        z = 0.018 + 0.011 * k
        r = 0.0325 + 0.068 * z
        dehors += [(r, z - 0.005), (r + 0.0016, z), (r, z + 0.005)]
    dehors += [(0.0418, 0.133), (0.0408, 0.1355), (0.0392, 0.134)]
    f.tour(dehors, matiere("verre", (0.6, 0.8, 0.75), 0.0, 0.05), 28, ferme=False)
    f.tour([(0.0392, 0.134), (0.0300, 0.014), (0.0, 0.012)], matiere("verre", (0.6, 0.8, 0.75), 0.0, 0.05), 28, ferme=False)
    flux = matiere("flux", (0.16, 0.60, 0.28), 0.0, 0.12)
    f.tour([(0.0, 0.0135), (0.0293, 0.0150), (0.0368, 0.108), (0.0371, 0.1115), (0.0350, 0.1085), (0.030, 0.1072), (0.0, 0.1068)], flux, 28, ferme=False)
    # Des bulles épaisses, serrées contre le bord.
    alea = random.Random(12)
    bulle = matiere("flux_bulle", (0.45, 0.80, 0.50), 0.0, 0.15)
    for _ in range(13):
        t, r, b = alea.uniform(0, math.tau), alea.choice((0.032, 0.031, 0.024, 0.012)), alea.uniform(0.0018, 0.0042)
        f.tour([(b * math.sin(a), b * 0.8 * math.cos(a)) for a in (3.14, 2.2, 1.4, 0.7, 0.0)], bulle, 8, ferme=False,
            pose=Matrix.Translation((r * math.cos(t), r * math.sin(t), 0.1072)))
    f.bm.transform(Matrix.Translation((0, 0, bas)) @ Matrix.Scale(echelle, 4))
    f.finir()


def panier():
    """Bac industriel de récolte, 0,34 x 0,24 m : tôle épaisse peinte, usée aux arêtes, rebord plié, cornières boulonnées,
    côtés pleins où les mains se posent à plat. Des algues mouillées en débordent. Origine au milieu du bac."""
    f = Forme("Panier_algues")
    peint = matiere("bac_peint", (0.16, 0.21, 0.22), 0.35, 0.55)
    nu = acier()
    rouille = matiere("bac_rouille", (0.17, 0.08, 0.04), 0.2, 0.85)
    noir = matiere("sombre", (0.03, 0.03, 0.03), 0.3, 0.6)
    empiler(f, [(contour(0.300, 0.204, 0.010), -0.080), (contour(0.306, 0.210, 0.014), -0.077), (contour(0.322, 0.226, 0.014), 0.046),
        (contour(0.322, 0.226, 0.014), 0.060), (contour(0.308, 0.212, 0.010), 0.060), (contour(0.290, 0.194, 0.008), -0.070)], peint, bas=True, haut=True)
    # Rebord plié, en tôle double, dont la peinture est partie.
    for y in (-0.1145, 0.1145):
        f.boite((0.340, 0.011, 0.020), (0, y, 0.052), peint, 0.003)
        f.boite((0.318, 0.0085, 0.0022), (0, y, 0.0622), nu, 0.0008)
    for x in (-0.1645, 0.1645):
        f.boite((0.011, 0.240, 0.020), (x, 0, 0.052), peint, 0.003)
        f.boite((0.0085, 0.218, 0.0022), (x, 0, 0.0622), nu, 0.0008)
    penche = math.atan2(0.008, 0.123)
    for s in (-1, 1):
        # Cornières d'angle boulonnées.
        for t in (-1, 1):
            f.boite((0.030, 0.0030, 0.118), (0, 0, 0), nu, 0.001, Matrix.Translation((t * 0.1440, s * 0.1100, -0.016)) @ Matrix.Rotation(-s * penche, 4, "X"))
            f.boite((0.0030, 0.026, 0.118), (0, 0, 0), nu, 0.001, Matrix.Translation((t * 0.1578, s * 0.0980, -0.016)) @ Matrix.Rotation(t * penche, 4, "Y"))
            for z in (-0.060, 0.026):
                f.rond(0.0052, (t * 0.1440, s * (0.1118 + 0.065 * z), z), (t * 0.1440, s * (0.1165 + 0.065 * z), z), noir, 6)
        # Deux nervures embouties sur la face longue, et des éclats de rouille au pied.
        for z in (-0.046, 0.014):
            f.boite((0.226, 0.0070, 0.013), (0, s * (0.1095 + 0.065 * z), z), peint, 0.0030)
        for x, l in ((-0.085, 0.034), (0.020, 0.052), (0.098, 0.020)):
            f.boite((l, 0.0012, 0.0045), (x, s * 0.1048, -0.0745), rouille, 0.0005)
        # Plaque rivetée entre les nervures, et des rayures jusqu'au métal.
        f.boite((0.062, 0.0016, 0.026), (0.052, s * 0.1092, -0.016), nu, 0.0006)
        for x, z, l, a in ((-0.070, -0.012, 0.050, 0.3), (-0.050, -0.022, 0.030, 0.2), (-0.010, 0.030, 0.040, -0.15), (0.100, 0.031, 0.022, 0.5), (-0.020, -0.062, 0.060, 0.06)):
            f.boite((l, 0.0008, 0.0012), (0, 0, 0), nu, pose=Matrix.Translation((x, s * (0.1086 + 0.065 * z), z)) @ Matrix.Rotation(a, 4, "Y"))
        # Patins sous le bac.
        f.boite((0.280, 0.022, 0.010), (0, s * 0.070, -0.084), noir, 0.003)
    # La masse d'algues, bosselée, puis des lanières luisantes ; quelques-unes pendent par-dessus le bord.
    algue, clair = matiere("algue", (0.05, 0.20, 0.05), 0.0, 0.25), matiere("nutri", (0.20, 0.42, 0.10), 0.0, 0.35)
    alea = random.Random(21)
    anneaux = []
    for r, z in ((1.0, 0.030), (0.96, 0.046), (0.80, 0.055), (0.56, 0.062), (0.30, 0.066), (0.08, 0.067)):
        anneaux.append(([(0.150 * r * math.cos(t) * (1 + 0.10 * math.sin(5 * t + z * 130)), 0.102 * r * math.sin(t) * (1 + 0.12 * math.sin(4 * t - z * 110))) for t in (math.tau * k / 36 for k in range(36))], z))
    empiler(f, anneaux, algue, haut=True)
    for k in range(150):
        t, r = alea.uniform(0, math.tau), alea.uniform(0.0, 0.85)
        x, y = 0.145 * r * math.cos(t), 0.098 * r * math.sin(t)
        z = 0.066 - 0.022 * r * r + alea.uniform(0.0, 0.016)
        d, l = alea.uniform(0, math.tau), alea.uniform(0.030, 0.075)
        pend = k < 15
        if pend:
            d = t
            x, y, z = 0.128 * math.cos(t), 0.086 * math.sin(t), 0.066
            bx, by = 0.178 * math.cos(t) if abs(math.cos(t)) > 0.5 else 0.15 * math.cos(t), 0.128 * math.sin(t)
            points = [(x * 0.7, y * 0.7, 0.078), (x, y, 0.074), (bx, by, 0.066), (bx * 1.02, by * 1.02, 0.030), (bx * 1.0 + alea.uniform(-0.01, 0.01), by, 0.030 - l)]
        else:
            points = [(x, y, z), (x + l * 0.4 * math.cos(d), y + l * 0.4 * math.sin(d), z + alea.uniform(0.004, 0.026)), (x + l * math.cos(d + 0.5), y + l * math.sin(d + 0.5), z + alea.uniform(-0.006, 0.006))]
        f.souple(points, alea.uniform(0.0022, 0.0056), clair if k % 3 == 0 else algue, 5, 0.010)
    f.finir()


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    barquette("Portion_nutri_g")
    verre("Verre_flux")
    # Ceux des clients, plus petits ; leur gobelet se tient par le milieu.
    barquette("Barquette_client", 0.72)
    verre("Gobelet_client", 0.77, -0.052)
    panier()
    for objet in bpy.data.objects:
        for face in objet.data.polygons:
            face.use_smooth = True
        objet.data.set_sharp_from_angle(angle=math.radians(40))
    fichier = os.path.join(RACINE, "prototype-godot", "assets", "objets", "repas.glb")
    bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB", export_yup=True, export_apply=True)
    print("ÉCRIT", fichier, os.path.getsize(fichier) // 1000, "ko", {o.name: len(o.data.polygons) for o in bpy.data.objects})


main()
