"""Assemble les personnages : un fichier .glb par sexe, avec toutes les têtes, toutes les tenues et les animations.

    blender -b --factory-startup --python prototype-godot/tools/personnages/modeles.py -- <dossier Rocketbox> <homme|femme>

Le jeu garde une tête « tete_<coiffure> » et un corps « corps_<tenue> », et efface les autres (scripts/personnage.gd).
Dans un même sexe, toutes les têtes ont le même patron : chaque tête reçoit donc une déformation « visage_<nom> » vers
les traits de chacune des autres. Elles se mélangent librement. Le cou de chaque tête est prolongé pour entrer
dans tous les cols.
"""
import json
import os
import re
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from alleger import alleger
from commun import *

SOURCE, SEXE = arguments()
COU = {"homme": "jeune", "femme": "douce"}[SEXE]
# Visage -> nom de la tenue portée par ce modèle, s'il en donne une.
TENUES = {
    "homme": {"massif": "veste", "sombre": "combinaison", "jeune": "salopette", "ancien": "gilet", "creuse": "carreaux",
        "mat": "chemise", "jardin": "blouson"},
    "femme": {"ronde": "gilet", "nette": "cuir", "fine": "maillot", "franche": "parka"},
}[SEXE]
# Ce modèle n'a pas de crâne sous sa casquette de compagnie aérienne : seul son visage sert.
SANS_COIFFURE = ("lisse", "jardin")
COUVERTS = {}
VISAGE_OS = re.compile(r"Eye|Jaw|Lip|Tongue|Mouth|Masseter|Caninus|Cheek|Nose")
HAUT_OS = re.compile(r"Clavicle|Arm|Forearm|Hand|Finger|Neck|Head")

L = SEXE[0].replace("h", "m")
# Animation -> fichier, pas entre deux images gardées, fichier du haut du corps.
ANIMATIONS = {
    "attente-loop": (f"{L}_idle_neutral_01", 6, None),
    "attente_longue-loop": (f"{L}_idle_waiting_01", 9, None),
    "regarder": (f"{L}_idle_look_around_01", 3, None),
    "marche-loop": (f"{L}_walk_neutral", 1, None),
    "boire": (f"{L}_drink_drinking", 5, None),
    "asseoir": (f"{L}_sit_down_chair_01", 2, None),
    "lever": (f"{L}_sit_stand_up_chair_01", 2, None),
    "assis-loop": (f"{L}_sit_chair_idle_neutral_01", 6, None),
    "boire_assis": (f"{L}_sit_chair_idle_neutral_01", 5, f"{L}_drink_drinking"),
    "servir": ("m_work_mid", 4, None),
}
if SEXE == "homme":
    ANIMATIONS.update({
        "marche_souple-loop": ("m_walk_neutral_02", 1, None),
        "marche_lente-loop": ("m_walk_slow_01", 1, None),
        "gratter": ("m_idle_scratch_head_01", 3, None),
        "assis_detendu-loop": ("m_sit_chair_idle_neutral_02", 9, None),
    })


# --- Lecture

def importer(fichier):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=fichier)
    return [o for o in bpy.data.objects if o not in avant]


class Morceau:
    """Points, faces, patrons et poids d'une partie de modèle, en mètres."""

    def __init__(self, objet=None, genres=()):
        self.points, self.faces, self.uv, self.genre, self.poids = [], [], [], [], []
        if objet is None:
            return
        m = objet.data
        noms = [g.name for g in objet.vertex_groups]
        garde = {}
        uv = m.uv_layers[0].data
        for face in m.polygons:
            nom = m.materials[face.material_index].name.lower()
            genre = next((g for g in genres if g in nom), None)
            if genre is None:
                continue
            for v in face.vertices:
                if v not in garde:
                    garde[v] = len(self.points)
                    self.points.append(np.array(objet.matrix_world @ m.vertices[v].co))
                    self.poids.append({noms[g.group]: g.weight for g in m.vertices[v].groups if g.weight > 0.001})
            self.faces.append([garde[v] for v in face.vertices])
            self.uv.append([(uv[b].uv[0] * 1024, (1 - uv[b].uv[1]) * 1024) for b in face.loop_indices])
            self.genre.append(genre)

    def cles(self):
        """Position sur le patron -> point, pour la peau de la tête."""
        d = {}
        for face, uv, genre in zip(self.faces, self.uv, self.genre):
            if genre == "head":
                for v, c in zip(face, uv):
                    d[(round(c[0]), round(c[1]))] = v
        return d

    def uv_des_points(self):
        d = [None] * len(self.points)
        for face, uv, genre in zip(self.faces, self.uv, self.genre):
            if genre == "head":
                for v, c in zip(face, uv):
                    if d[v] is None:
                        d[v] = c
        return d


def couvrir(morceau):
    """Partie du patron couverte par la peau de la tête, sur une grille de 1024."""
    grille = np.zeros((1024, 1024), bool)
    for uv, genre in zip(morceau.uv, morceau.genre):
        if genre != "head":
            continue
        p = np.array(uv)
        if p.min(0)[1] >= 1024 or p.min(0)[0] >= 1024:
            continue  # Chignons et bas de cou, rangés sur une autre image.
        for k in range(1, len(p) - 1):
            a, b, c = p[0], p[k], p[k + 1]
            x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)), 0).astype(int)
            x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)), 1023).astype(int)
            y, x = np.mgrid[y0:y1 + 1, x0:x1 + 1]
            d = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if abs(d) < 1e-6:
                continue
            u = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / d
            v = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / d
            grille[y0:y1 + 1, x0:x1 + 1] |= (u >= -0.02) & (v >= -0.02) & (u + v <= 1.02)
    return grille


class Traits:
    """Position du visage d'un modèle pour n'importe quel endroit du patron."""

    def __init__(self, morceau):
        self.exact = {c: morceau.points[v] for c, v in morceau.cles().items()}
        t, p = [], []
        for face, uv, genre in zip(morceau.faces, morceau.uv, morceau.genre):
            if genre == "head":
                for k in range(1, len(face) - 1):
                    t.append([uv[0], uv[k], uv[k + 1]])
                    p.append([morceau.points[face[0]], morceau.points[face[k]], morceau.points[face[k + 1]]])
        self.t, self.p = np.array(t), np.array(p)

    def lire(self, c):
        for dx in (0, -1, 1):
            for dy in (0, -1, 1):
                trouve = self.exact.get((round(c[0]) + dx, round(c[1]) + dy))
                if trouve is not None:
                    return trouve
        a, b, d = self.t[:, 0], self.t[:, 1], self.t[:, 2]
        aire = (b[:, 0] - a[:, 0]) * (d[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (d[:, 0] - a[:, 0])
        aire = np.where(np.abs(aire) < 1e-6, 1e-6, aire)
        u = ((c[0] - a[:, 0]) * (d[:, 1] - a[:, 1]) - (c[1] - a[:, 1]) * (d[:, 0] - a[:, 0])) / aire
        v = ((b[:, 0] - a[:, 0]) * (c[1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[0] - a[:, 0])) / aire
        reste = np.minimum(np.minimum(u, v), 1 - u - v)
        i = int(np.argmax(reste))
        if reste[i] < -0.35:
            return None
        return self.p[i][0] * (1 - u[i] - v[i]) + self.p[i][1] * u[i] + self.p[i][2] * v[i]


# --- Têtes

def coiffer(tete):
    """Écarte les mèches du crâne de 2 mm, pour qu'il ne les traverse pas. Les cils passent une image plus loin sur le
    patron : la texture se répète, mais le jeu les reconnaît et les garde noirs."""
    yeux = [np.mean([p for p, w in zip(tete.points, tete.poids) if w.get(f"Bip01 {c}Eye", 0) > 0.5], 0) for c in "LR"]
    centre = np.mean(yeux, 0) + np.array([0, 0.08, 0.02])
    cils = 0
    bouge = set()
    for k, (face, genre) in enumerate(zip(tete.faces, tete.genre)):
        if genre != "opacity":
            continue
        coins = [tete.points[v] for v in face]
        milieu = np.mean(coins, 0)
        # Certaines mèches sont modelées à l'envers : éclairées par-dessous, elles feraient des plaques noires.
        if np.dot(np.cross(coins[1] - coins[0], coins[2] - coins[0]), milieu - centre) < 0:
            tete.faces[k] = face[::-1]
            tete.uv[k] = tete.uv[k][::-1]
        if min(np.linalg.norm(milieu - o) for o in yeux) < 0.026:
            tete.uv[k] = [(x + 1024, y) for x, y in tete.uv[k]]
            cils += 1
        else:
            bouge.update(face)
    # Chignons, longues mèches et casquettes empiètent sur le coin du patron réservé aux yeux et à la bouche : ces faces
    # passent une image plus bas, et le jeu ne les prend plus pour des yeux.
    for k, (face, uv, genre) in enumerate(zip(tete.faces, tete.uv, tete.genre)):
        x, y = np.mean(uv, 0)
        if genre != "head" or x >= 366 or y <= 614 + max(0, x - 165) * 0.74:
            continue
        ou = np.mean([tete.points[v] for v in face], 0)
        vers = ou - np.mean(yeux, 0)
        loin_des_yeux = min(np.linalg.norm(ou - o) for o in yeux) > 0.032
        bouche = abs(vers[0]) < 0.045 and vers[1] < 0.10 and -0.16 < vers[2] < -0.02
        if loin_des_yeux and not bouche:
            tete.uv[k] = [(a, b + 1024) for a, b in uv]
    for v in bouge:
        d = tete.points[v] - centre
        d[2] = max(d[2], 0)
        tete.points[v] = tete.points[v] + d / max(np.linalg.norm(d), 0.01) * 0.002
    print("## cils", cils, "points de mèches", len(bouge))


def est_du_cou(morceau, face):
    """Vrai pour la peau du cou, de la nuque et du haut de la poitrine."""
    return all(sum(w for g, w in morceau.poids[v].items() if re.search(r"Neck|Spine|Clavicle|UpperArm", g)) > 0.5 for v in face)


def prolonger_le_cou(tete, cou):
    """Ajoute le bas du cou d'un autre modèle, soudé là où leurs patrons se touchent. Ces faces passent une image plus loin
    sur le patron : le jeu sait qu'elles ne portent ni cheveux ni bonnet, même si la coiffure est rangée au même endroit."""
    sien = Morceau()
    for face, uv, genre in zip(tete.faces, tete.uv, tete.genre):
        if genre == "head" and est_du_cou(tete, face):
            sien.uv.append(uv)
            sien.genre.append(genre)
    dessus = couvrir(sien)
    bord = np.array([tete.points[v] for f, g in zip(tete.faces, tete.genre) if g == "head" and est_du_cou(tete, f) for v in f])
    cles = tete.cles()
    dehors = normales(cou.points, [f for f, g in zip(cou.faces, cou.genre) if g == "head"])

    def couvert(c):
        return dessus[min(max(int(c[1]), 0), 1023), min(max(int(c[0]), 0), 1023)]
    soude = {}
    ajoute = 0
    for face, uv, genre in zip(cou.faces, cou.uv, cou.genre):
        if genre != "head" or not est_du_cou(cou, face):
            continue
        # Un triangle à cheval sur le bord compte : sans lui, il y aurait un trou.
        milieu = np.mean(uv, 0)
        if couvert(milieu) and all(couvert(np.array(c) * 0.88 + milieu * 0.12) for c in uv):
            continue
        neuve = []
        for v, c in zip(face, uv):
            if v not in soude:
                pres = next((cles[(round(c[0]) + dx, round(c[1]) + dy)] for dx in (0, -1, 1) for dy in (0, -1, 1)
                    if (round(c[0]) + dx, round(c[1]) + dy) in cles), None)
                # Même place sur le patron, mais ailleurs sur la tête : une mèche ou un chignon.
                if pres is not None and np.linalg.norm(tete.points[pres] - cou.points[v]) > 0.05:
                    pres = None
                if pres is None and len(bord):
                    d = np.linalg.norm(bord - cou.points[v], axis=1)
                    if d.min() < 0.006:
                        pres = next(w for w, p in enumerate(tete.points) if np.linalg.norm(p - bord[d.argmin()]) < 1e-6)
                if pres is None:
                    pres = len(tete.points)
                    # Sous la peau déjà là, il glisse de 3 mm.
                    tete.points.append(cou.points[v] - dehors[v] * (0.003 if couvert(c) else 0))
                    tete.poids.append(dict(cou.poids[v]))
                soude[v] = pres
            neuve.append(soude[v])
        if len(set(neuve)) == len(neuve):
            tete.faces.append(neuve)
            tete.uv.append([(a + 1024, b) for a, b in uv])
            tete.genre.append("head")
            ajoute += 1
    return ajoute


def rentrer_le_cou(tete):
    """Sous le col, la peau rentre peu à peu : elle ne traverse aucun vêtement."""
    haut, bas = (1.485, 1.415) if SEXE == "homme" else (1.415, 1.345)
    du_cou = {v for f, g in zip(tete.faces, tete.genre) if g == "head" and est_du_cou(tete, f) for v in f}
    n = normales(tete.points, [f for f, g in zip(tete.faces, tete.genre) if g == "head"])
    for v in du_cou:
        # La nuque est plus haute que la gorge.
        y = tete.points[v][1] - (0.0 if SEXE == "homme" else 0.05)
        z = tete.points[v][2] - 0.25 * max(0.0, y)
        t = min(1.0, max(0.0, (haut - z) / (haut - bas)))
        # Sur les côtés, là où les revers s'ouvrent, un peu plus.
        cote = min(1.0, max(0.0, (abs(tete.points[v][0]) - 0.02) / 0.03))
        tete.points[v] = tete.points[v] - n[v] * (0.013 + 0.005 * cote) * t
    limite, devant = (haut + 0.01, 0.03) if SEXE == "homme" else (haut + 0.045, 0.05)
    # La gorge ne porte pas de cheveux, même si de longues mèches sont rangées au même endroit du patron.
    for k, (face, genre) in enumerate(zip(tete.faces, tete.genre)):
        if genre == "head" and tete.uv[k][0][0] <= 1024 and tete.uv[k][0][1] <= 1024 and all(v in du_cou and tete.points[v][2] < limite
                and tete.points[v][1] < devant and abs(tete.points[v][0]) < 0.12 for v in face):
            tete.uv[k] = [(a + 1024, b) for a, b in tete.uv[k]]


def cacher_l_encolure(corps, tete):
    """Le bord de la tenue que le cou de son propre modèle cachait doit rester sous celui des autres : il rentre."""
    faces = [f for f, g in zip(tete.faces, tete.genre) if g == "head"]
    arbre = BVHTree.FromPolygons([tuple(p) for p in tete.points], faces)
    rentre = 0
    for v, p in enumerate(corps.points):
        if abs(p[0]) > 0.15 or p[2] < 1.32:
            continue
        ou, n, _, loin = arbre.find_nearest(Vector(p), 0.04)
        if ou is not None and (Vector(p) - ou).dot(n) < 0.0005:
            corps.points[v] = p - np.array(n) * 0.016 - np.array([0, 0, 0.004])
            rentre += 1
    print("## encolure", rentre, "points rentrés")


def ranger_les_yeux(tete, modele):
    """Remet l'œil du patron au même endroit que chez les autres."""
    yeux = {tuple(np.round(modele.points[v], 3)): c for f, uv in zip(modele.faces, modele.uv) for v, c in zip(f, uv)
        if 205 < c[0] < 362 and c[1] > 860}
    places = np.array(list(yeux))
    for face, uv in zip(tete.faces, tete.uv):
        x, y = np.mean(uv, 0)
        if 120 < x < 275 and 630 < y < 835:
            proches = [np.linalg.norm(places - tete.points[v], axis=1) for v in face]
            if max(p.min() for p in proches) < 0.004:
                for k, p in enumerate(proches):
                    uv[k] = yeux[tuple(places[int(p.argmin())])]


ZONE_VISAGE = flou(polygone(miroir([(512, 165), (430, 172), (372, 225), (335, 285), (205, 280), (180, 440), (240, 560), (340, 610), (512, 640)])), 5)[::2, ::2]
ZONE_BARBE = flou(polygone(miroir([(512, 380), (430, 395), (330, 340), (300, 350), (310, 500), (390, 560), (512, 585)]))
    & ~polygone(miroir([(512, 392), (455, 410), (470, 434), (512, 440)])), 4)[::2, ::2]


def sculpter(points, centre_yeux):
    """Déformations simples, en plus des vrais visages : nom -> déplacement de chaque point."""
    p = np.array(points)
    yeux = np.array(centre_yeux)
    r = p - yeux
    cote = np.sign(r[:, 0])

    def cloche(x, y, z, rx, ry, rz):
        return np.exp(-(((np.abs(r[:, 0]) - x) / rx) ** 2 + ((r[:, 1] - y) / ry) ** 2 + ((r[:, 2] - z) / rz) ** 2))
    d = {}
    nez = cloche(0, -0.02, -0.035, 0.016, 0.03, 0.02)
    d["nez_long"] = nez[:, None] * np.array([0, -0.008, -0.004])
    large = cloche(0.012, -0.01, -0.042, 0.014, 0.025, 0.012)
    d["nez_large"] = np.stack([large * cote * 0.005, large * 0, large * 0], 1)
    menton = cloche(0, -0.0, -0.115, 0.03, 0.04, 0.025)
    d["menton"] = menton[:, None] * np.array([0, -0.009, -0.004])
    machoire = cloche(0.055, 0.045, -0.085, 0.03, 0.05, 0.035)
    d["machoire"] = np.stack([machoire * cote * 0.009, machoire * 0, machoire * -0.002], 1)
    joues = cloche(0.042, 0.012, -0.055, 0.02, 0.03, 0.025)
    d["joues"] = np.stack([joues * cote * 0.007, joues * -0.003, joues * 0], 1)
    arcade = cloche(0.028, -0.005, 0.02, 0.025, 0.02, 0.011)
    d["arcade"] = arcade[:, None] * np.array([0, -0.005, -0.002])
    oreille = np.where(np.abs(r[:, 0]) > 0.068, 1.0, 0.0) * np.exp(-((r[:, 2] + 0.02) / 0.035) ** 2 - ((r[:, 1] - 0.09) / 0.03) ** 2)
    d["oreilles"] = np.stack([oreille * cote * 0.009, oreille * -0.003, oreille * 0], 1)
    return d


def normales(points, faces):
    p, n = np.array(points), np.zeros((len(points), 3))
    for f in faces:
        c = np.cross(p[f[1]] - p[f[0]], p[f[2]] - p[f[0]])
        for v in f:
            n[v] += c
    return n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]


def lire_couverts():
    """Visage -> endroits du patron couverts de tissu ou de cheveux, d'après les images de tetes.py."""
    d = {}
    for nom in MODELES[SEXE]:
        fichier = os.path.join(SORTIE, SEXE, f"cheveux_{nom}.jpg")
        if not os.path.exists(fichier):
            continue
        image = bpy.data.images.load(fichier)
        image.colorspace_settings.name = "Non-Color"
        cote = image.size[0]
        p = np.array(image.pixels[:], dtype=np.float32).reshape(cote, cote, 4)[::-1]
        pas = 1024 // cote
        couvert = np.maximum(p[:, :, 1], p[:, :, 2]).repeat(pas, 0).repeat(pas, 1)
        # Un peu plus large : le bord d'une visière s'écarte déjà du front.
        couvert = np.clip(flou(np.clip(couvert, 0, 1), 5) * 2.2, 0, 1)
        d[nom] = flou(couvert, 4)
    return d


def deformer_tete(nom, tete, traits):
    uv = tete.uv_des_points()
    n = len(tete.points)
    base_poids = np.array([0.0 if c is None else ZONE_VISAGE[min(int(c[1]), 1023), min(int(c[0]), 1023)] for c in uv])
    yeux = np.array([c is not None and c[0] < 365 and 1024 > c[1] > 640 + c[0] * 0.3 for c in uv])
    base = np.array(tete.points)
    colles = np.array([c is None for c in uv])  # Mèches et cils : ils suivent la peau la plus proche.
    formes = {}
    for autre, t in traits.items():
        if autre == nom:
            continue
        # Là où l'autre porte un chapeau ou des cheveux, ses traits ne valent rien.
        dessus = COUVERTS.get(autre)
        poids = base_poids if dessus is None else base_poids * np.array(
            [0.0 if c is None else 1 - dessus[min(int(c[1]), 1023), min(int(c[0]), 1023)] for c in uv])
        d = np.zeros((n, 3))
        for v, c in enumerate(uv):
            if c is None or (poids[v] < 0.002 and not yeux[v]):
                continue
            but = t.lire(c)
            if but is None:
                continue
            ecart = but - base[v]
            if np.linalg.norm(ecart) < 0.045:
                d[v] = ecart * (1.0 if yeux[v] else poids[v])
        formes["visage_" + autre] = d
    centre = (traits[nom].lire((443, 290)) + traits[nom].lire((581, 290))) / 2
    for cle, d in sculpter(base, centre).items():
        formes[cle] = d * np.where(yeux, 0, base_poids)[:, None]
    if SEXE == "homme":
        barbe = np.array([0.0 if c is None or y else ZONE_BARBE[min(int(c[1]), 1023), min(int(c[0]), 1023)] for c, y in zip(uv, yeux)])
        formes["barbe"] = normales(base, tete.faces) * barbe[:, None] * 0.008
    if colles.any():
        peau = np.flatnonzero(~colles & ~yeux)
        for v in np.flatnonzero(colles):
            dist = np.linalg.norm(base[peau] - base[v], axis=1)
            pres = peau[np.argsort(dist)[:4]]
            p = 1 / (np.sort(dist)[:4] + 0.001)
            for d in formes.values():
                d[v] = (d[pres] * p[:, None]).sum(0) / p.sum()
    return formes


# --- Corps

def deformer_corps(corps):
    """Corpulence : on écarte les points du tronc de son axe, pour que les épaisseurs de tissu se suivent."""
    p = np.array(corps.points)
    tronc = np.array([sum(w for g, w in poids.items() if re.search(r"Spine|Pelvis", g)) for poids in corps.poids])
    haut = np.array([sum(w for g, w in poids.items() if re.search(r"Spine2|Clavicle|UpperArm", g)) for poids in corps.poids])
    membres = np.array([sum(w for g, w in poids.items() if re.search(r"UpperArm|Forearm|Thigh|Calf", g)) for poids in corps.poids])
    z = p[:, 2] / (1.0 if SEXE == "homme" else 0.95)
    axe = p[:, :2] - np.array([0, 0.0 if SEXE == "homme" else 0.05])
    sens = axe / np.maximum(np.linalg.norm(axe, axis=1), 0.02)[:, None]
    devant = np.clip(-sens[:, 1], 0, 1)
    # Les cuisses gardent leur place à l'entrejambe.
    ventre = np.exp(-((z - 1.07) / 0.15) ** 2) * np.clip(tronc + 0.5, 0, 1) * (z > 0.8)
    d = {"ventre": np.zeros_like(p), "maigre": np.zeros_like(p), "carrure": np.zeros_like(p)}
    d["ventre"][:, :2] = sens * (ventre * (0.03 + 0.055 * devant))[:, None]
    d["maigre"][:, :2] = -sens * (np.exp(-((z - 1.12) / 0.22) ** 2) * tronc * 0.018)[:, None]
    epaules = np.exp(-((z - 1.40) / 0.13) ** 2) * haut
    d["carrure"][:, 0] = np.sign(p[:, 0]) * np.minimum(np.abs(p[:, 0]) / 0.2, 1) * epaules * 0.018
    d["carrure"][:, 1] = sens[:, 1] * np.exp(-((z - 1.32) / 0.13) ** 2) * tronc * 0.014
    n = normales(corps.points, corps.faces)
    gros = np.zeros_like(p)
    gros[:] = n * (membres * (z > 0.55) * (z < 1.6) * (np.abs(p[:, 0]) < 0.52))[:, None] * 0.006
    d["ventre"] += gros * 0.7
    d["carrure"] += gros * 0.7
    d["maigre"] -= gros * 0.8
    return d


# --- Écriture

def poser(nom, morceau, squelette, formes):
    maillage = bpy.data.meshes.new(nom)
    inverse = squelette.matrix_world.inverted()
    maillage.from_pydata([inverse @ Vector(p) for p in morceau.points], [], morceau.faces)
    objet = bpy.data.objects.new(nom, maillage)
    bpy.context.scene.collection.objects.link(objet)
    genres = sorted(set(morceau.genre), key=("head", "body", "opacity").index)
    for g in genres:
        titre = {"head": "tete", "body": "corps", "opacity": "meches"}[g]
        maillage.materials.append(bpy.data.materials.get(titre) or bpy.data.materials.new(titre))
    uv = maillage.uv_layers.new(name="patron")
    for face, patron, genre in zip(maillage.polygons, morceau.uv, morceau.genre):
        face.material_index = genres.index(genre)
        face.use_smooth = True
        for b, (x, y) in zip(face.loop_indices, patron):
            uv.data[b].uv = (x / 1024, 1 - y / 1024)
    maillage.set_sharp_from_angle(angle=np.radians(70))
    for v, poids in enumerate(morceau.poids):
        for os_, w in poids.items():
            groupe = objet.vertex_groups.get(os_) or objet.vertex_groups.new(name=os_)
            groupe.add([v], w, "REPLACE")
    if formes:
        objet.shape_key_add(name="base")
        base = np.array(morceau.points)
        for cle, d in formes.items():
            forme = objet.shape_key_add(name=cle, from_mix=False)
            forme.points.foreach_set("co", np.array([inverse @ Vector(p) for p in base + d], np.float32).ravel())
    objet.parent = squelette
    objet.modifiers.new("squelette", "ARMATURE").object = squelette
    return objet


# --- Animations

def lire_animation(fichier):
    dossier = next(d for d, _, f in os.walk(os.path.join(SOURCE, "Animations")) if fichier + ".max.fbx" in f)
    objets = importer(os.path.join(dossier, fichier + ".max.fbx"))
    source = next(o for o in objets if o.type == "ARMATURE")
    return objets, source, int(round(source.animation_data.action.frame_range[1]))


def animer(perso, nom, fichier, pas, fichier_haut, mesures):
    """Recopie l'orientation de chaque os, car la pose de repos n'est pas tout à fait la même."""
    objets, source, images = lire_animation(fichier)
    objets_haut, source_haut, images_haut = lire_animation(fichier_haut) if fichier_haut else ([], None, 0)
    if fichier_haut:
        images = min(images, images_haut)
    corps = [b for b in perso.data.bones if not VISAGE_OS.search(b.name) and b.name in source.pose.bones]
    repos = {b.name: ((b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local).to_quaternion() for b in corps}
    scene = bpy.context.scene
    trajet = {}
    for image in (1, images):
        scene.frame_set(image)
        trajet[image] = source.matrix_world.translation.copy()
    marche_ = nom.startswith("marche")
    action = bpy.data.actions.new(nom)
    perso.animation_data_create().action = action
    precedent = {}
    liste = list(range(1, images + 1, pas))
    if liste[-1] != images:
        liste.append(images)
    for image in liste:
        scene.frame_set(image)
        lieu, sens, _ = source.matrix_world.decompose()
        # On avance dans le jeu, pas dans l'animation : la marche se fait sur place.
        avance = trajet[1].lerp(trajet[images], (image - 1) / (images - 1)) if marche_ else trajet[1]
        perso.location = (lieu.x - avance.x, lieu.y - avance.y, lieu.z)
        perso.rotation_mode = "QUATERNION"
        perso.rotation_quaternion = sens
        perso.keyframe_insert("location", frame=image)
        perso.keyframe_insert("rotation_quaternion", frame=image)
        poses = {}
        for b in corps:
            depart = poses[b.parent.name] @ repos[b.name] if b.parent else repos[b.name]
            if source_haut and HAUT_OS.search(b.name):
                autre = source_haut.pose.bones
                voulu = poses[b.parent.name] @ (autre[b.parent.name].matrix.to_quaternion().inverted() @ autre[b.name].matrix.to_quaternion())
            else:
                voulu = source.pose.bones[b.name].matrix.to_quaternion()
            tour = depart.inverted() @ voulu
            if b.name in precedent:
                tour.make_compatible(precedent[b.name])
            precedent[b.name] = tour
            poses[b.name] = voulu
            articulation = perso.pose.bones[b.name]
            articulation.rotation_mode = "QUATERNION"
            articulation.rotation_quaternion = tour
            articulation.keyframe_insert("rotation_quaternion", frame=image)
    ecart = trajet[images] - trajet[1]
    mesures[nom.replace("-loop", "")] = {"duree": round((images - 1) / 30, 3), "avance": round(np.hypot(ecart.x, ecart.y), 3)}
    case = perso.animation_data.action_slot
    perso.animation_data.action = None
    piste = perso.animation_data.nla_tracks.new()
    piste.name = nom
    piste.strips.new(nom, 1, action).action_slot = case
    piste.mute = True
    for o in objets + objets_haut:
        bpy.data.objects.remove(o)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    squelette, tetes, corps, gorges = None, {}, {}, {}
    for nom, modele in MODELES[SEXE].items():
        objets = importer(os.path.join(SOURCE, modele, "Export", modele + ".fbx"))
        armature = next(o for o in objets if o.type == "ARMATURE")
        maillage = next(o for o in objets if o.type == "MESH")
        if nom != "jardin":
            tetes[nom] = Morceau(maillage, ("head", "opacity"))
        else:
            gorges[nom] = Morceau(maillage, ("head", "opacity"))
        if nom in TENUES:
            corps[nom] = Morceau(maillage, ("body",))
        for o in objets:
            if o is not armature or squelette:
                bpy.data.objects.remove(o)
        if not squelette:
            squelette = armature
            squelette.name = "Squelette"
            squelette.animation_data_clear()
    for nom, morceau in corps.items():
        cacher_l_encolure(morceau, tetes.get(nom, gorges.get(nom)))
    COUVERTS.update(lire_couverts())
    for tete in tetes.values():
        coiffer(tete)
    if "mat" in tetes:
        ranger_les_yeux(tetes["mat"], tetes["jeune"])
    traits = {nom: Traits(t) for nom, t in tetes.items()}
    reference = Morceau()
    for liste in ("points", "faces", "uv", "genre", "poids"):
        setattr(reference, liste, [x.copy() if hasattr(x, "copy") else x for x in getattr(tetes[COU], liste)])
    for nom, tete in tetes.items():
        if nom in SANS_COIFFURE:
            continue
        ajoute = prolonger_le_cou(tete, reference) if nom != COU else 0
        rentrer_le_cou(tete)
        formes = deformer_tete(nom, tete, traits)
        poser("tete_" + nom, tete, squelette, formes)
        grand = max(np.linalg.norm(d, axis=1).max() for d in formes.values())
        print("##", nom, "faces", len(tete.faces), "cou ajouté", ajoute, "plus grand écart", round(grand * 1000), "mm", flush=True)
    for nom, morceau in corps.items():
        poser("corps_" + TENUES[nom], morceau, squelette, deformer_corps(morceau))
        print("## corps", TENUES[nom], len(morceau.faces), flush=True)
    mesures = {}
    for nom, (fichier, pas, haut) in ANIMATIONS.items():
        animer(squelette, nom, fichier, pas, haut, mesures)
    for piste in squelette.animation_data.nla_tracks:
        piste.mute = False
    os.makedirs(SORTIE, exist_ok=True)
    fichier = os.path.join(SORTIE, SEXE + ".glb")
    bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB", export_animation_mode="NLA_TRACKS", export_image_format="NONE",
        export_tangents=True, export_morph_normal=True, export_morph_tangent=False, export_try_sparse_sk=True,
        export_force_sampling=False, export_optimize_animation_size=True)
    alleger(fichier, {nom: pas for nom, (_, pas, _) in ANIMATIONS.items()})
    with open(os.path.join(SORTIE, SEXE + "_mesures.json"), "w", encoding="utf-8") as sortie:
        json.dump(mesures, sortie, indent="\t")
    print("## ÉCRIT", fichier, round(os.path.getsize(fichier) / 1e6, 1), "Mo", mesures)


main()
