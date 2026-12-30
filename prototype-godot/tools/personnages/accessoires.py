"""Lunettes, cache-œil, œil artificiel, gobelet et barquette : assets/personnages/accessoires.glb.

    blender -b --factory-startup --python prototype-godot/tools/personnages/accessoires.py

Ce qui se porte sur le visage a son origine entre les deux yeux, le visage tourné vers -Y.
"""
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
RACINE = os.getcwd()
MATIERES = {}


def matiere(nom, couleur, metal=0.0, rugueux=0.5, alpha=1.0, lueur=0.0):
    if nom not in MATIERES:
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        p.inputs["Base Color"].default_value = (*couleur, 1)
        p.inputs["Metallic"].default_value = metal
        p.inputs["Roughness"].default_value = rugueux
        p.inputs["Alpha"].default_value = alpha
        if lueur:
            p.inputs["Emission Color"].default_value = (*couleur, 1)
            p.inputs["Emission Strength"].default_value = lueur
        if alpha < 1:
            m.surface_render_method = "BLENDED"
        MATIERES[nom] = m
    return MATIERES[nom]


def tube(chemin, rayon, cotes=6, ferme=False):
    """Fil rond qui suit une liste de points."""
    p = [Vector(x) for x in chemin]
    points, faces = [], []
    n = len(p)
    for i in range(n):
        avant = p[(i - 1) % n] if ferme or i else p[0]
        apres = p[(i + 1) % n] if ferme or i < n - 1 else p[-1]
        sens = (apres - avant).normalized()
        a = sens.cross(Vector((0, 1, 0)) if abs(sens.y) < 0.9 else Vector((1, 0, 0))).normalized()
        b = sens.cross(a)
        for k in range(cotes):
            t = 2 * np.pi * k / cotes
            points.append(p[i] + (a * np.cos(t) + b * np.sin(t)) * rayon)
    for i in range(n if ferme else n - 1):
        for k in range(cotes):
            j = (i + 1) % n
            faces.append((i * cotes + k, i * cotes + (k + 1) % cotes, j * cotes + (k + 1) % cotes, j * cotes + k))
    return points, faces


def plaque(contour, epaisseur=0.0):
    """Surface pleine, un peu bombée, dans un contour."""
    c = sum((Vector(x) for x in contour), Vector()) / len(contour)
    points = [Vector(x) for x in contour] + [c + Vector((0, -0.002 - epaisseur, 0))]
    n = len(contour)
    return points, [(k, (k + 1) % n, n) for k in range(n)]


def tour(profil, cotes=20):
    """Objet tourné autour de l'axe vertical : liste de (rayon, hauteur)."""
    points = [Vector((r * np.cos(2 * np.pi * k / cotes), r * np.sin(2 * np.pi * k / cotes), z)) for r, z in profil for k in range(cotes)]
    faces = [(i * cotes + k, i * cotes + (k + 1) % cotes, (i + 1) * cotes + (k + 1) % cotes, (i + 1) * cotes + k)
        for i in range(len(profil) - 1) for k in range(cotes)]
    return points, faces


def boite(l, p, h, z=0.0, evase=1.0):
    points = [Vector((x * l / 2 * (evase if haut else 1), y * p / 2 * (evase if haut else 1), z + (h if haut else 0))) for haut in (0, 1) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    return points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def objet(nom, morceaux):
    points, faces, genres, liste = [], [], [], []
    for (p, f), mat in morceaux:
        if mat not in liste:
            liste.append(mat)
        faces += [tuple(k + len(points) for k in face) for face in f]
        genres += [liste.index(mat)] * len(f)
        points += p
    m = bpy.data.meshes.new(nom)
    m.from_pydata(points, [], faces)
    for mat in liste:
        m.materials.append(mat)
    for face, g in zip(m.polygons, genres):
        face.material_index = g
        face.use_smooth = True
    m.set_sharp_from_angle(angle=np.radians(45))
    o = bpy.data.objects.new(nom, m)
    bpy.context.scene.collection.objects.link(o)
    return o


def verre(forme, x, cote):
    """Contour d'un verre autour de l'œil, plaqué sur la courbe du visage."""
    points = []
    for k in range(28):
        t = 2 * np.pi * k / 28
        a, b = np.cos(t), np.sin(t)
        if forme == "rondes":
            u, v = a * 0.0215, b * 0.0205
        elif forme == "carrees":
            u, v = np.sign(a) * abs(a) ** 0.35 * 0.0255, np.sign(b) * abs(b) ** 0.35 * 0.0165
        else:
            u, v = a * (0.0265 - 0.004 * b * (a * cote < 0)), b * 0.021 - 0.003 - 0.004 * (a * cote > 0) * (b < 0)
        px = x * cote + u
        points.append((px, -0.0325 + 0.10 * max(abs(px) - 0.03, 0) + 3.5 * max(abs(px) - 0.045, 0) ** 2 * 3, v - 0.002))
    return points


def lunettes(forme, monture, verres, epais):
    x = {"rondes": 0.0325, "carrees": 0.0335, "aviateur": 0.034}[forme]
    parties = []
    for cote in (-1, 1):
        contour = verre(forme, x, cote)
        parties += [(tube(contour, epais, ferme=True), monture), (plaque(contour), verres)]
        bord = max(contour, key=lambda p: p[0] * cote)
        parties.append((tube([(bord[0], bord[1], 0.006), (0.068 * cote, -0.016, 0.006), (0.0745 * cote, 0.02, 0.003), (0.0765 * cote, 0.07, -0.002),
            (0.0755 * cote, 0.088, -0.014), (0.0735 * cote, 0.096, -0.032)], epais * 1.1), monture))
    parties.append((tube([(-x + 0.021, -0.0335, 0.004), (-0.006, -0.0385, 0.008), (0.006, -0.0385, 0.008), (x - 0.021, -0.0335, 0.004)], epais), monture))
    if forme == "aviateur":
        parties.append((tube([(-x + 0.012, -0.033, 0.0165), (0, -0.038, 0.0165), (x - 0.012, -0.033, 0.0165)], epais), monture))
    return parties


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    acier = matiere("acier", (0.42, 0.40, 0.36), 0.9, 0.35)
    ecaille = matiere("ecaille", (0.05, 0.025, 0.012), 0.0, 0.35)
    laiton = matiere("laiton", (0.55, 0.36, 0.13), 0.9, 0.35)
    clair = matiere("verre_clair", (0.75, 0.85, 0.82), 0.0, 0.05, 0.05)
    fume = matiere("verre_fume", (0.16, 0.09, 0.03), 0.0, 0.06, 0.72)
    cuir = matiere("cuir", (0.035, 0.028, 0.024), 0.0, 0.6)
    objet("lunettes_rondes", lunettes("rondes", acier, clair, 0.0009))
    objet("lunettes_carrees", lunettes("carrees", ecaille, clair, 0.0019))
    objet("lunettes_aviateur", lunettes("aviateur", laiton, fume, 0.0010))
    # Cache-œil : coque sur l'œil gauche, lanière autour de la tête.
    coque = [(0.032 + 0.024 * np.cos(t) * (1.0 if np.sin(t) > 0 else 0.86), -0.021 + 0.30 * max(0.032 + 0.024 * np.cos(t) - 0.03, 0), 0.019 * np.sin(t) - 0.001)
        for t in np.linspace(0, 2 * np.pi, 24, endpoint=False)]
    objet("cache_oeil", [(plaque(coque, 0.006), cuir), (tube(coque, 0.0012, ferme=True), cuir)])
    # Œil artificiel : bague vissée et lentille rouge.
    bague, lentille = [], []
    for r, y in ((0.021, -0.012), (0.021, -0.024), (0.015, -0.028), (0.011, -0.024)):
        bague.append([(0.032 + r * np.cos(t), y + 0.30 * max(r * np.cos(t), 0), r * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 24, endpoint=False)])
    points = [Vector(p) for anneau in bague for p in anneau]
    faces = [(i * 24 + k, (i + 1) * 24 + k, (i + 1) * 24 + (k + 1) % 24, i * 24 + (k + 1) % 24) for i in range(3) for k in range(24)]
    lentille = [(0.032 + 0.0115 * np.cos(t), -0.0245, 0.0115 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 20, endpoint=False)]
    rouge = matiere("lentille", (0.9, 0.09, 0.03), 0.0, 0.15, 1.0, 2.5)
    objet("oeil_artificiel", [((points, faces), acier), (plaque(lentille, 0.002), rouge)])
    # À la main : gobelet et barquette du réfectoire.
    carton = matiere("carton", (0.55, 0.50, 0.40), 0.0, 0.8)
    jus = matiere("jus", (0.10, 0.36, 0.13), 0.0, 0.25)
    pate = matiere("pate", (0.24, 0.27, 0.09), 0.0, 0.7)
    bande = matiere("bande", (0.50, 0.12, 0.05), 0.0, 0.7)
    objet("gobelet", [(tour([(0.0, -0.05), (0.029, -0.05), (0.032, -0.012)]), carton), (tour([(0.0322, -0.012), (0.0345, 0.018)]), bande),
        (tour([(0.0345, 0.018), (0.037, 0.05), (0.035, 0.05), (0.034, 0.036)]), carton), (tour([(0.034, 0.036), (0.0, 0.036)]), jus)])
    objet("barquette", [(boite(0.15, 0.10, 0.032, 0, 1.12), carton), (boite(0.15, 0.10, 0.002, 0.031, 1.0), pate)])
    fichier = os.path.join(RACINE, "prototype-godot", "assets", "personnages", "accessoires.glb")
    bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB")
    print("ÉCRIT", fichier, os.path.getsize(fichier) // 1000, "ko")


main()
