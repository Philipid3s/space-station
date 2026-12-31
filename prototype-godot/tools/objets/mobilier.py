"""Mobilier de la station : assets/objets/mobilier.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/mobilier.py

À lancer depuis la racine du dépôt, puis « --import » et reconstruire les scènes. Unité : le mètre.
Meubles contre un mur : origine au pied du mur, X le long du mur, -Y vers la pièce, Z vers le haut.
Sièges : origine au sol, sous l'assise ; on s'y assoit face à -Y.
Les volumes solides restent ceux de tools/construire_scenes.gd : garder les mêmes dimensions.
"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from claviers import clavier
from commun import Forme as FormeCommune, acier, matiere, sombre

RACINE = os.getcwd()
LONG = Matrix.Rotation(math.pi / 2, 4, "Z")
DEBOUT = Matrix.Rotation(math.pi / 2, 4, "X")


class Forme(FormeCommune):
    def boite(self, taille, centre, mat, chanfrein=0.0, pose=None):
        """Les petits arrondis n'ont qu'une facette : on ne voit pas la différence, et le fichier est bien plus léger."""
        if not chanfrein or chanfrein > 0.008:
            return super().boite(taille, centre, mat, chanfrein, pose)
        p = bmesh.new()
        bmesh.ops.create_cube(p, size=1.0)
        p.transform(Matrix.Translation(centre) @ Matrix.Diagonal((*taille, 1)))
        bmesh.ops.bevel(p, geom=p.edges[:], offset=min(chanfrein, min(taille) * 0.45), segments=1, affect="EDGES", profile=0.5)
        self._verser(p, mat, pose)


def plastique():
    return matiere("plastique", (0.50, 0.46, 0.36), 0.0, 0.55)


def coque():
    return matiere("coque", (0.16, 0.15, 0.12), 0.4, 0.45)


def cuir():
    return matiere("cuir", (0.33, 0.14, 0.05), 0.0, 0.5)


def gomme():
    return matiere("gomme", (0.02, 0.02, 0.02), 0.0, 0.4)


def jaune():
    return matiere("jaune", (0.55, 0.36, 0.05), 0.1, 0.65)


def rouge():
    return matiere("fil_rouge", (0.5, 0.08, 0.05), 0.1, 0.6)


def touche():
    return matiere("touche", (0.62, 0.58, 0.46), 0.0, 0.5)


def faience():
    return matiere("faience", (0.62, 0.62, 0.56), 0.0, 0.35)


def etiquette():
    return matiere("etiquette", (0.7, 0.68, 0.58), 0.0, 0.7)


def bleu():
    return matiere("bleu", (0.10, 0.26, 0.42), 0.2, 0.6)


def tuyau():
    return matiere("tuyau", (0.33, 0.22, 0.15), 0.7, 0.5)


def tissu():
    return matiere("couverture", (0.34, 0.13, 0.09), 0.0, 0.95)


def drap():
    return matiere("matelas", (0.45, 0.43, 0.36), 0.0, 0.9)


def lueur():
    return matiere("lueur", (1.0, 0.36, 0.08), 0.0, 0.5, 2.0)


def chaude():
    return matiere("lampe_chaude", (1.0, 0.72, 0.38), 0.0, 0.3, 3.0)


def moule(f, taille, centre, mat, rayon=0.012, pose=None):
    f.boite(taille, centre, mat, rayon, pose)


def coussin(f, taille, centre, mat, pose=None, bombe=0.35):
    """Coussin rembourré : une boîte aux coins ronds, bombée au milieu."""
    p = bmesh.new()
    bmesh.ops.create_cube(p, size=1.0)
    bmesh.ops.subdivide_edges(p, edges=p.edges[:], cuts=4, use_grid_fill=True)
    demi = Vector(taille) / 2
    rayon = min(taille) * 0.48
    for v in p.verts:
        c = Vector((v.co.x * taille[0], v.co.y * taille[1], v.co.z * taille[2]))
        dedans = Vector((max(-demi[i] + rayon, min(demi[i] - rayon, c[i])) for i in range(3)))
        ecart = c - dedans
        if ecart.length > 1e-6:
            c = dedans + ecart.normalized() * min(rayon, max(abs(e) for e in ecart))
        v.co = c + Vector(centre)
    bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
    for face in p.faces:
        face.smooth = True
    f._verser(p, mat, pose)


def boulon(f, x, y, z, mat=None, r=0.012):
    f.rond(r, (x, y, z), (x, y, z + 0.008), mat or acier(), 6)


def vis(f, x, y, z, r=0.008, pose=None):
    """Tête de vis sur une face avant."""
    f.rond(r, (x, y, z), (x, y - 0.004, z), acier(), 6, pose=pose)


def ouies(f, x, y, z, largeur, nombre, pas=0.03, pose=None):
    for k in range(nombre):
        f.boite((largeur, 0.012, pas * 0.45), (x, y, z + k * pas), gomme(), pose=pose)


def poignee(f, x, y, z, largeur, mat=None, pose=None):
    mat = mat or acier()
    f.boite((largeur, 0.012, 0.018), (x, y - 0.034, z), mat, 0.004, pose)
    for s in (-1, 1):
        f.boite((0.014, 0.034, 0.014), (x + s * (largeur / 2 - 0.012), y - 0.017, z), mat, pose=pose)


# --- Commandes ---

def boutons(f, x, y, z, pose, colonnes, rangs, pas=0.036, teintes=None):
    """Plaque de gros boutons carrés, éteints : ils ne disent rien au joueur."""
    f.boite((colonnes * pas + 0.02, rangs * pas + 0.02, 0.008), (x, y, z + 0.004), coque(), 0.003, pose)
    for r in range(rangs):
        for c in range(colonnes):
            mat = (teintes or {}).get((r, c), touche)()
            f.boite((pas * 0.72, pas * 0.72, 0.014), (x + (c - (colonnes - 1) / 2) * pas, y + ((rangs - 1) / 2 - r) * pas, z + 0.013), mat, 0.003, pose)


def molettes(f, x, y, z, pose, nombre, pas=0.05):
    f.boite((nombre * pas + 0.015, 0.06, 0.006), (x, y, z + 0.003), coque(), 0.002, pose)
    for k in range(nombre):
        cx = x + (k - (nombre - 1) / 2) * pas
        f.rond(0.017, (cx, y, z + 0.006), (cx, y, z + 0.012), acier(), 16, pose=pose)
        f.rond(0.014, (cx, y, z + 0.012), (cx, y, z + 0.03), gomme(), 10, 0.012, pose)
        f.boite((0.003, 0.012, 0.002), (cx, y + 0.005, z + 0.031), etiquette(), pose=pose)


def leviers(f, x, y, z, pose, nombre, pas=0.035):
    f.boite((nombre * pas + 0.015, 0.05, 0.006), (x, y, z + 0.003), acier(), 0.002, pose)
    for k in range(nombre):
        cx = x + (k - (nombre - 1) / 2) * pas
        penche = 0.012 if k % 3 else -0.012
        f.rond(0.008, (cx, y, z + 0.006), (cx, y, z + 0.011), sombre(), 8, pose=pose)
        f.rond(0.0035, (cx, y, z + 0.01), (cx, y + penche, z + 0.034), acier(), 6, 0.005, pose)


def curseurs(f, x, y, z, pose, nombre, pas=0.03):
    f.boite((nombre * pas + 0.02, 0.13, 0.006), (x, y, z + 0.003), coque(), 0.002, pose)
    for k in range(nombre):
        cx = x + (k - (nombre - 1) / 2) * pas
        f.boite((0.004, 0.1, 0.002), (cx, y, z + 0.007), gomme(), pose=pose)
        f.boite((0.016, 0.024, 0.016), (cx, y + 0.03 * math.sin(k * 2.3), z + 0.013), touche() if k % 4 else rouge(), 0.003, pose)


def bascules(f, x, y, z, pose, nombre, pas=0.034):
    """Gros interrupteurs à bascule, rouges, l'un ou l'autre enfoncé."""
    f.boite((nombre * pas + 0.018, 0.066, 0.008), (x, y, z + 0.004), sombre(), 0.003, pose)
    for k in range(nombre):
        c = Matrix.Translation((x + (k - (nombre - 1) / 2) * pas, y, z + 0.01)) @ Matrix.Rotation(math.radians(11 if k % 3 else -11), 4, "X")
        f.boite((pas * 0.72, 0.046, 0.014), (0, 0, 0), rouge(), 0.003, pose @ c)
        f.boite((0.002, 0.01, 0.001), (0, 0.012, 0.0073), etiquette(), pose=pose @ c)


def cadrans(f, x, y, z, pose, nombre, pas=0.085):
    """Cadrans à aiguille, sous leur capot, l'aiguille au repos."""
    f.boite((nombre * pas + 0.012, 0.075, 0.01), (x, y, z + 0.005), sombre(), 0.003, pose)
    for k in range(nombre):
        c = pose @ Matrix.Translation((x + (k - (nombre - 1) / 2) * pas, y, z + 0.01))
        f.boite((pas * 0.86, 0.058, 0.004), (0, 0, 0.001), touche(), 0.002, c)
        for i in range(9):
            a = math.radians(50 - i * 12.5)
            f.boite((0.0016, 0.007 if i % 4 else 0.011, 0.0008), (0, 0.04, 0.0032), rouge() if i > 6 else gomme(), pose=c @ Matrix.Translation((0, -0.022, 0)) @ Matrix.Rotation(a, 4, "Z"))
        f.boite((0.0014, 0.04, 0.001), (0, 0.02, 0.0045), rouge(), pose=c @ Matrix.Translation((0, -0.022, 0)) @ Matrix.Rotation(math.radians(47), 4, "Z"))
        f.boite((pas * 0.86, 0.014, 0.009), (0, -0.023, 0.004), coque(), 0.002, c)


def manche(f, x, y, z, pose):
    f.rond(0.055, (x, y, z), (x, y, z + 0.015), coque(), 20, 0.05, pose)
    f.rond(0.034, (x, y, z + 0.015), (x, y, z + 0.04), gomme(), 14, 0.014, pose)
    f.rond(0.009, (x, y, z + 0.035), (x, y, z + 0.1), acier(), 8, pose=pose)
    f.rond(0.014, (x, y, z + 0.09), (x, y, z + 0.15), gomme(), 10, 0.019, pose)
    f.rond(0.009, (x, y, z + 0.15), (x, y, z + 0.158), rouge(), 10, pose=pose)


def _ruban(f, a, b, z, haut, mat, pose):
    """Bout de bande magnétique tendu entre deux points, sur la tranche."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    f.boite((math.hypot(dx, dy), 0.0012, haut), (0, 0, 0), mat,
        pose=pose @ Matrix.Translation(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z)) @ Matrix.Rotation(math.atan2(dy, dx), 4, "Z"))


def _vumetre(f, x, y, z, pose, penche=0.4, large=0.058):
    """Petit cadran à aiguille, à plat : cadre sombre, papier crème, zone rouge."""
    f.boite((large + 0.010, 0.040, 0.008), (x, y, z + 0.004), sombre(), 0.003, pose)
    f.boite((large, 0.030, 0.002), (x, y, z + 0.0085), etiquette(), pose=pose)
    f.boite((large * 0.28, 0.004, 0.001), (x + large * 0.30, y + 0.009, z + 0.0100), rouge(), pose=pose)
    f.boite((large * 0.55, 0.0015, 0.001), (x - large * 0.13, y + 0.009, z + 0.0100), sombre(), pose=pose)
    f.boite((0.0014, 0.024, 0.001), (0, 0.012, 0), sombre(), pose=pose @ Matrix.Translation((x, y - 0.013, z + 0.0104)) @ Matrix.Rotation(penche, 4, "Z"))


def _compteur(f, x, y, z, pose):
    """Trois rouleaux de chiffres dans leur fenêtre, et le poussoir de remise à zéro."""
    f.boite((0.040, 0.018, 0.005), (x, y, z + 0.0025), sombre(), 0.002, pose)
    for k in range(3):
        f.boite((0.0085, 0.012, 0.002), (x - 0.013 + 0.0105 * k, y, z + 0.0055), etiquette() if k < 2 else rouge(), pose=pose)
        f.boite((0.0030, 0.007, 0.001), (x - 0.013 + 0.0105 * k, y, z + 0.0068), sombre(), pose=pose)
    f.rond(0.0035, (x + 0.0165, y, z), (x + 0.0165, y, z + 0.009), touche(), 10, pose=pose)


def _touche_piano(f, x, y, z, large, mat, signe, pose):
    """Touche de lecteur, en pente, avec son signe gravé."""
    f.profil([(-0.020, 0.0), (-0.021, 0.007), (-0.014, 0.014), (0.017, 0.018), (0.019, 0.016), (0.019, 0.0)], x - large / 2, x + large / 2, mat,
        pose=pose @ Matrix.Translation((0, y, z)), moule=0.0012)
    dessus = pose @ Matrix.Translation((x, y + 0.002, z + 0.0163)) @ Matrix.Rotation(0.13, 4, "X")
    encre = sombre() if mat.name.split(".")[0] != "coque" else etiquette()
    if signe == "lecture":
        f.rond(0.0052, (0, 0, -0.001), (0, 0, 0.0008), encre, 3, pose=dessus @ Matrix.Rotation(-math.pi / 2, 4, "Z"))
    elif signe == "retour":
        f.rond(0.0052, (0, 0, -0.001), (0, 0, 0.0008), encre, 3, pose=dessus @ Matrix.Rotation(math.pi / 2, 4, "Z"))
    elif signe == "arret":
        f.boite((0.008, 0.008, 0.0016), (0, 0, 0), encre, pose=dessus)
    elif signe == "pause":
        for s in (-1, 1):
            f.boite((0.0026, 0.009, 0.0016), (s * 0.0030, 0, 0), encre, pose=dessus)
    else:
        f.rond(0.0040, (0, 0, -0.001), (0, 0, 0.0008), encre, 14, pose=dessus)


def bandes(f, x, y, z, pose):
    """Magnétophone à bandes, à plat dans le plan de travail : deux bobines, le trajet de la bande, les têtes sous leur
    capot, deux vumètres, un compteur et des touches."""
    f.boite((0.50, 0.34, 0.018), (x, y, z + 0.009), plastique(), 0.006, pose)
    f.boite((0.472, 0.312, 0.006), (x, y, z + 0.0195), coque(), 0.002, pose)
    f.boite((0.472, 0.004, 0.004), (x, y - 0.062, z + 0.0235), jaune(), pose=pose)
    haut = z + 0.0225
    for a in (-1, 1):
        for b in (-1, 1):
            f.rond(0.005, (x + a * 0.224, y + b * 0.144, haut), (x + a * 0.224, y + b * 0.144, haut + 0.0025), acier(), 6, pose=pose)
    for s in (-1, 1):
        c = pose @ Matrix.Translation((x + s * 0.115, y + 0.052, haut))
        plein = 0.080 if s < 0 else 0.052
        f.tour([(0.0, 0.0), (0.030, 0.0), (0.030, 0.004), (0.0, 0.004)], acier(), 28, ferme=False, pose=c)
        f.tour([(0.022, 0.0065), (plein, 0.0065), (plein, 0.0165), (0.022, 0.0165)], tuyau(), 40, pose=c)
        for h in (0.004, 0.017):
            # Flasque ajouré : jante, moyeu et trois bras qui s'évasent.
            f.tour([(0.086, h), (0.101, h), (0.101, h + 0.0022), (0.086, h + 0.0022)], acier(), 44, pose=c)
            f.tour([(0.012, h), (0.032, h), (0.032, h + 0.0022), (0.012, h + 0.0022)], acier(), 28, pose=c)
            for k in range(3):
                bras = c @ Matrix.Rotation(math.tau * k / 3 + s * 0.7, 4, "Z")
                f.boite((0.030, 0.022, 0.0022), (0.045, 0, h + 0.0011), acier(), pose=bras)
                f.boite((0.030, 0.034, 0.0022), (0.074, 0, h + 0.0011), acier(), pose=bras)
        # Moyeu à trois ergots.
        f.tour([(0.0, 0.0245), (0.009, 0.0245), (0.013, 0.021), (0.013, 0.004)], sombre(), 20, ferme=False, pose=c)
        for k in range(3):
            f.boite((0.012, 0.004, 0.005), (0.013, 0, 0.0215), etiquette(), pose=c @ Matrix.Rotation(math.tau * k / 3, 4, "Z"))
    # La bande : bobine pleine, guide, têtes, cabestan, guide, bobine qui se remplit.
    h, milieu = 0.0085, haut + 0.0115
    trajet = [(x - 0.193, y + 0.034), (x - 0.176, y - 0.060), (x - 0.060, y - 0.078), (x + 0.060, y - 0.078), (x + 0.176, y - 0.060), (x + 0.165, y + 0.040)]
    for a, b in zip(trajet, trajet[1:]):
        _ruban(f, a, b, milieu, h, tuyau(), pose)
    for px, py in ((x - 0.176, y - 0.054), (x + 0.176, y - 0.054), (x - 0.064, y - 0.072), (x + 0.064, y - 0.072)):
        f.tour([(0.0, 0.0), (0.0085, 0.0), (0.0085, 0.004), (0.0050, 0.0055), (0.0050, 0.0175), (0.0085, 0.019), (0.0085, 0.022), (0.0, 0.0235)], acier(), 16, ferme=False,
            pose=pose @ Matrix.Translation((px, py, haut)))
    f.rond(0.0125, (x + 0.095, y - 0.086, haut), (x + 0.095, y - 0.086, haut + 0.018), gomme(), 18, pose=pose)
    f.rond(0.0045, (x + 0.095, y - 0.086, haut), (x + 0.095, y - 0.086, haut + 0.023), acier(), 10, pose=pose)
    f.boite((0.098, 0.034, 0.026), (x, y - 0.082, haut + 0.013), plastique(), 0.006, pose)
    f.boite((0.070, 0.012, 0.002), (x, y - 0.082, haut + 0.0268), sombre(), pose=pose)
    # Devant : vumètres, touches, compteur.
    for s in (-1, 1):
        _vumetre(f, x + s * 0.190, y - 0.122, haut, pose, 0.5 if s < 0 else 0.15)
    signes = [("retour", touche()), ("lecture", touche()), ("arret", touche()), ("lecture", touche()), ("prise", rouge())]
    f.boite((0.196, 0.044, 0.003), (x - 0.010, y - 0.128, haut + 0.001), sombre(), pose=pose)
    for k, (signe, mat) in enumerate(signes):
        _touche_piano(f, x - 0.086 + 0.038 * k, y - 0.128, haut + 0.002, 0.034, mat, signe, pose)
    _compteur(f, x, y + 0.128, haut, pose)


def cassettes(f, x, y, z, pose):
    """Lecteur de cassettes de bureau : la cassette derrière son clapet, vumètre, compteur, haut-parleur et touches piano."""
    f.boite((0.204, 0.244, 0.014), (x, y, z + 0.007), sombre(), 0.004, pose)
    f.boite((0.200, 0.240, 0.038), (x, y, z + 0.031), plastique(), 0.010, pose)
    haut = z + 0.050
    # Le puits et sa lèvre, puis la cassette : coquille, étiquette, fenêtre, moyeux dentés.
    puits = pose @ Matrix.Translation((x, y + 0.040, haut))
    f.boite((0.136, 0.092, 0.003), (0, 0, 0.0002), gomme(), pose=puits)
    f.cadre([(-0.076, -0.053), (0.076, -0.053), (0.076, 0.053), (-0.076, 0.053)], [(-0.066, -0.043), (0.066, -0.043), (0.066, 0.043), (-0.066, 0.043)],
        -0.001, 0.007, coque(), pose=puits, moule=0.002)
    f.boite((0.108, 0.068, 0.007), (0, 0, 0.0045), touche(), 0.002, puits)
    f.boite((0.096, 0.042, 0.001), (0, 0.008, 0.0083), etiquette(), pose=puits)
    f.boite((0.096, 0.007, 0.0012), (0, 0.0245, 0.0085), rouge(), pose=puits)
    for k in range(2):
        f.boite((0.060 - 0.018 * k, 0.0012, 0.0012), (-0.012 - 0.009 * k, 0.0165 - 0.005 * k, 0.0086), sombre(), pose=puits)
    f.boite((0.050, 0.015, 0.0014), (0, 0.000, 0.0086), gomme(), 0.0, puits)
    for s in (-1, 1):
        f.tour([(0.0038, 0.0), (0.0068, 0.0), (0.0068, 0.0018), (0.0038, 0.0018)], etiquette(), 16, pose=puits @ Matrix.Translation((s * 0.021, 0.0, 0.0085)))
        for k in range(3):
            f.boite((0.0085, 0.0014, 0.0012), (0, 0, 0), etiquette(), pose=puits @ Matrix.Translation((s * 0.021, 0.0, 0.0094)) @ Matrix.Rotation(math.pi * k / 3 + 0.2 * s, 4, "Z"))
        f.rond(0.0022, (s * 0.048, 0.029, 0.007), (s * 0.048, 0.029, 0.0088), acier(), 6, pose=puits)
        f.rond(0.0022, (s * 0.048, -0.029, 0.007), (s * 0.048, -0.029, 0.0088), acier(), 6, pose=puits)
        f.rond(0.004, (s * 0.060 - 0.008, 0.0535, 0.005), (s * 0.060 + 0.008, 0.0535, 0.005), acier(), 10, pose=puits)
    f.boite((0.052, 0.012, 0.001), (0, -0.0265, 0.0083), coque(), pose=puits)
    # Haut-parleur, compteur et vumètre.
    for k in range(9):
        f.boite((0.0042, 0.013, 0.002), (x - 0.034 + 0.0085 * k, y + 0.1055, haut), sombre(), pose=pose)
    _compteur(f, x - 0.062, y - 0.032, haut, pose)
    _vumetre(f, x + 0.052, y - 0.033, haut - 0.002, pose, 0.3, 0.050)
    f.rond(0.0030, (x - 0.026, y - 0.032, haut - 0.001), (x - 0.026, y - 0.032, haut + 0.003), rouge(), 10, pose=pose)
    # Touches piano, dans leur creux.
    f.boite((0.184, 0.046, 0.003), (x, y - 0.086, haut), sombre(), pose=pose)
    for k, (signe, mat) in enumerate((("prise", rouge()), ("retour", touche()), ("lecture", touche()), ("lecture", touche()), ("arret", jaune()), ("pause", coque()))):
        _touche_piano(f, x - 0.075 + 0.030 * k, y - 0.086, haut + 0.001, 0.0275, mat, signe, pose)
    for a in (-1, 1):
        f.rond(0.004, (x + a * 0.088, y + 0.108, haut - 0.001), (x + a * 0.088, y + 0.108, haut + 0.001), acier(), 6, pose=pose)


def disquettes(f, x, y, z, pose=None):
    """Deux lecteurs de disquettes dans une face avant."""
    for k in range(2):
        cz = z + k * 0.075
        f.boite((0.24, 0.012, 0.066), (x, y - 0.006, cz), plastique(), 0.004, pose)
        f.boite((0.19, 0.006, 0.008), (x, y - 0.013, cz + 0.008), gomme(), pose=pose)
        f.boite((0.03, 0.02, 0.016), (x, y - 0.018, cz + 0.01), coque(), 0.002, pose)
        f.boite((0.05, 0.003, 0.012), (x + 0.075, y - 0.013, cz - 0.02), etiquette(), pose=pose)


def torsade(f, passages, rayon, brin, pas, mat, cotes=5, tours=9):
    """Fil torsadé, comme un scoubidou : un brin qui tourne serré autour de ce chemin."""
    c = [Vector(q) for q in passages]
    c = [c[0] * 2 - c[1]] + c + [c[-1] * 2 - c[-2]]
    axe = []
    for k in range(1, len(c) - 2):
        for i in range(60):
            t = i / 60
            axe.append(0.5 * (2 * c[k] + (c[k + 1] - c[k - 1]) * t + (2 * c[k - 1] - 5 * c[k] + 4 * c[k + 1] - c[k + 2]) * t ** 2
                + (3 * c[k] - c[k - 1] - 3 * c[k + 1] + c[k + 2]) * t ** 3))
    axe.append(c[-2])
    long = [0.0]
    for a, b in zip(axe, axe[1:]):
        long.append(long[-1] + (b - a).length)
    points, rang = [], 0
    for i in range(int(long[-1] / pas * tours) + 1):
        s = i * pas / tours
        while rang < len(axe) - 2 and long[rang + 1] < s:
            rang += 1
        part = (s - long[rang]) / max(1e-9, long[rang + 1] - long[rang])
        sens = (axe[rang + 1] - axe[rang]).normalized()
        u = sens.cross(Vector((0, 0, 1)))
        u = u.normalized() if u.length > 0.05 else Vector((1, 0, 0))
        v = u.cross(sens).normalized()
        w = math.tau * i / tours
        points.append(axe[rang].lerp(axe[rang + 1], part) + (u * math.cos(w) + v * math.sin(w)) * rayon)
    p = bmesh.new()
    rangs = []
    for i, q in enumerate(points):
        sens = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        u = sens.cross(Vector((0.3, 0.2, 1.0))).normalized()
        v = u.cross(sens).normalized()
        rangs.append([p.verts.new(q + (u * math.cos(math.tau * k / cotes) + v * math.sin(math.tau * k / cotes)) * brin) for k in range(cotes)])
    for a, b in zip(rangs, rangs[1:]):
        for k in range(cotes):
            p.faces.new((a[k], a[(k + 1) % cotes], b[(k + 1) % cotes], b[k]))
    bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
    f._verser(p, mat, None)


def casque():
    """Casque d'opérateur du début des années 80, posé à plat : arceau d'acier, coques crème, mousses orange, micro sur
    tige et fil torsadé jusqu'à sa prise. Origine sur le plan de travail, l'ouverture de l'arceau vers -Y."""
    f = Forme("Casque")
    mousse = matiere("mousse_orange", (0.62, 0.20, 0.03), 0.0, 0.95)
    z = 0.045
    for s in (-1, 1):
        axe = Matrix.Translation((s * 0.066, -0.045, z)) @ Matrix.Rotation(s * math.pi / 2, 4, "Y")
        # De l'oreille vers le dehors : mousse épaisse, coque ventrue, cuvelage sombre à fentes, pastille.
        f.tour([(0.0, -0.010), (0.018, -0.010), (0.024, -0.020), (0.036, -0.021), (0.0435, -0.013), (0.0435, -0.003), (0.038, 0.002), (0.0, 0.002)], mousse, 32, ferme=False, pose=axe)
        f.tour([(0.039, 0.000), (0.041, 0.006), (0.040, 0.014), (0.032, 0.021), (0.0, 0.021)], plastique(), 36, ferme=False, pose=axe)
        f.tour([(0.0, 0.0205), (0.024, 0.0205), (0.024, 0.0225), (0.020, 0.0245), (0.0, 0.0245)], coque(), 28, ferme=False, pose=axe)
        for k in range(5):
            f.boite((0.0022, 0.026 - abs(k - 2) * 0.004, 0.001), (-0.012 + 0.006 * k, 0, 0.0248), gomme(), pose=axe)
        # Étrier et tige réglable crantée.
        f.fil([(s * 0.080, -0.045, z + 0.030), (s * 0.092, -0.045, z + 0.016), (s * 0.092, -0.010, z), (s * 0.092, -0.045, z - 0.016), (s * 0.080, -0.045, z - 0.030)], 0.0022, acier(), 8)
        f.boite((0.0035, 0.052, 0.009), (s * 0.092, 0.012, z), acier(), 0.001)
        for k in range(5):
            f.boite((0.0042, 0.0015, 0.0095), (s * 0.092, 0.000 + 0.006 * k, z), sombre())
        f.boite((0.010, 0.024, 0.020), (s * 0.092, 0.036, z), plastique(), 0.003)
    # L'arceau : deux lames d'acier, et le bandeau de cuir qui pose sur la tête.
    n = 30
    for k in range(n):
        t0, t1 = math.pi * k / n, math.pi * (k + 1) / n
        for rx, ry, large, epais, mat, dz in ((0.092, 0.088, 0.0045, 0.0016, acier(), 0.0065), (0.092, 0.088, 0.0045, 0.0016, acier(), -0.0065), (0.084, 0.080, 0.022, 0.005, cuir(), 0.0)):
            if mat.name.startswith("cuir") and not 4 <= k < n - 4:
                continue
            a, b = Vector((rx * math.cos(t0), 0.040 + ry * math.sin(t0), 0)), Vector((rx * math.cos(t1), 0.040 + ry * math.sin(t1), 0))
            d = b - a
            f.boite((d.length * 1.06, epais, large), (0, 0, 0), mat, pose=Matrix.Translation(((a.x + b.x) / 2, (a.y + b.y) / 2, z + dz)) @ Matrix.Rotation(math.atan2(d.y, d.x), 4, "Z"))
    # Micro sur tige souple, avec sa bonnette.
    f.rond(0.011, (0.088, -0.045, z), (0.098, -0.045, z), sombre(), 18)
    f.souple([(0.096, -0.047, z), (0.098, -0.085, z + 0.004), (0.080, -0.125, z + 0.002), (0.045, -0.142, z - 0.004)], 0.0026, acier(), 8, 0.008, 0.12)
    f.tour([(0.0, -0.014), (0.007, -0.0125), (0.0115, -0.006), (0.0125, 0.001), (0.0105, 0.008), (0.006, 0.013), (0.0, 0.0145)], mousse, 18, ferme=False,
        pose=Matrix.Translation((0.034, -0.143, z - 0.005)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    # Le fil : il sort de la coque gauche, fait le tour et finit dans une prise vissée au pupitre.
    f.rond(0.0045, (-0.074, -0.078, z - 0.018), (-0.076, -0.092, z - 0.026), gomme(), 10)
    f.souple([(-0.076, -0.090, z - 0.025), (-0.080, -0.106, 0.014), (-0.074, -0.126, 0.009)], 0.0024, gomme(), 8, 0.006)
    torsade(f, [(-0.074, -0.126, 0.0095), (-0.045, -0.158, 0.0095), (0.020, -0.176, 0.0095), (0.095, -0.160, 0.0095), (0.136, -0.105, 0.0095), (0.128, -0.030, 0.0095), (0.142, 0.040, 0.0095), (0.166, 0.082, 0.012)], 0.0068, 0.0021, 0.0052, gomme())
    f.souple([(0.166, 0.082, 0.014), (0.174, 0.100, 0.030), (0.176, 0.110, 0.050), (0.176, 0.111, 0.044)], 0.0024, gomme(), 8, 0.006)
    f.boite((0.040, 0.030, 0.004), (0.176, 0.112, 0.002), coque(), 0.0015)
    f.tour([(0.0, 0.0), (0.011, 0.0), (0.011, 0.006), (0.0075, 0.008), (0.0075, 0.034), (0.0045, 0.040), (0.0045, 0.048), (0.0, 0.049)], acier(), 18, ferme=False, pose=Matrix.Translation((0.176, 0.112, 0.003)))
    f.tour([(0.0078, 0.012), (0.0088, 0.012), (0.0088, 0.032), (0.0078, 0.032)], gomme(), 18, pose=Matrix.Translation((0.176, 0.112, 0.003)))
    return lisser(f.finir(), 40)


def cadre_ecran():
    """Encadrement d'un écran encastré : joint de caoutchouc, pente sombre, corps moulé, liseré peint et quatre vis.
    Ouverture de 0,2 m de côté, étirée par Atelier.cadre_ecran : tout ce qui ne doit pas se déformer est dans les
    coins, au-delà de 0,1 m. Origine au milieu de l'image, face vers -Y."""
    f = Forme("Cadre_ecran")
    lisere = matiere("lisere", (0.7, 0.45, 0.05), 0.1, 0.6)

    def contour(r):
        rond, m = r * 0.8, 6
        c = 0.1 + r - rond
        return [(sx * c + rond * math.cos(q + math.pi / 2 * k / m), sz * c + rond * math.sin(q + math.pi / 2 * k / m))
            for sx, sz, q in ((1, 1, 0.0), (-1, 1, math.pi / 2), (-1, -1, math.pi), (1, -1, math.pi * 1.5)) for k in range(m + 1)]

    def bande(coupe, mat):
        p = bmesh.new()
        rangs = [[p.verts.new((x, -h, zz)) for x, zz in contour(r)] for r, h in coupe]
        n = len(rangs[0])
        for a, b in zip(rangs, rangs[1:]):
            for k in range(n):
                p.faces.new((a[k], b[k], b[(k + 1) % n], a[(k + 1) % n]))
        f._verser(p, mat, None)

    bande([(0.0005, 0.004), (0.0010, 0.018), (0.006, 0.021), (0.012, 0.019), (0.014, 0.014)], gomme())
    bande([(0.014, 0.014), (0.032, 0.044), (0.037, 0.048)], coque())
    bande([(0.037, 0.048), (0.040, 0.052), (0.044, 0.053), (0.068, 0.053), (0.069, 0.050)], plastique())
    bande([(0.069, 0.050), (0.070, 0.0535), (0.076, 0.0535), (0.077, 0.050)], lisere)
    bande([(0.077, 0.050), (0.078, 0.052), (0.083, 0.050), (0.088, 0.044), (0.090, 0.036), (0.090, -0.020)], plastique())
    for sx in (-1, 1):
        for sz in (-1, 1):
            c = 0.1417
            f.tour([(0.0, 0.0525), (0.0105, 0.0525), (0.0105, 0.0545), (0.0, 0.0545)], coque(), 18, ferme=False, pose=Matrix.Translation((sx * c, 0, sz * c)) @ DEBOUT)
            f.rond(0.0072, (sx * c, -0.054, sz * c), (sx * c, -0.0585, sz * c), acier(), 6)
            f.boite((0.0095, 0.002, 0.0018), (0, 0, 0), sombre(), pose=Matrix.Translation((sx * c, -0.0587, sz * c)) @ Matrix.Rotation(0.6 * sx + 0.3 * sz, 4, "Y"))
    return lisser(f.finir(), 40)


def cadre_baie():
    """Encadrement d'une baie vitrée : un joint, une embrasure profonde, un cadre plat à boulons et son liseré, les quatre
    coins coupés comme les sas. Ouverture d'un mètre, étirée par Atelier._fenetre au milieu seulement : coins et boulons
    gardent leur taille. Origine au milieu de la vitre, dans l'épaisseur du mur ; la pièce vers -Y."""
    f = Forme("Cadre_baie")
    lisere = matiere("lisere", (0.7, 0.45, 0.05), 0.1, 0.6)
    COUPE = 0.20

    def contour(r):
        a, b = 0.5 + r, 0.5 - COUPE + r * (math.sqrt(2) - 1)
        return [(a, b), (b, a), (-b, a), (-a, b), (-a, -b), (-b, -a), (b, -a), (a, -b)]

    def bande(coupe, mat):
        p = bmesh.new()
        rangs = [[p.verts.new((x, -h, z)) for x, z in contour(r)] for r, h in coupe]
        for a, b in zip(rangs, rangs[1:]):
            for k in range(8):
                p.faces.new((a[k], b[k], b[(k + 1) % 8], a[(k + 1) % 8]))
        f._verser(p, mat, None)

    bande([(-0.050, 0.020), (-0.050, 0.034), (-0.044, 0.040), (-0.030, 0.040), (-0.026, 0.034)], gomme())
    bande([(-0.028, 0.034), (0.018, 0.104), (0.024, 0.108)], sombre())
    bande([(0.024, 0.108), (0.028, 0.114), (0.034, 0.116), (0.104, 0.116), (0.106, 0.112)], coque())
    bande([(0.106, 0.112), (0.107, 0.1165), (0.119, 0.1165), (0.120, 0.112)], lisere)
    bande([(0.120, 0.112), (0.122, 0.115), (0.140, 0.112), (0.150, 0.100), (0.150, 0.070)], coque())
    # Dehors, plus simple.
    bande([(0.150, -0.070), (0.150, -0.105), (0.020, -0.105), (-0.050, -0.030), (-0.050, -0.020)], coque())
    for sx in (-1, 1):
        for sz in (-1, 1):
            m = 0.5 - COUPE / 2 + 0.068 / math.sqrt(2)
            for d in (-0.075, 0.075):
                x, z = sx * (m + d / math.sqrt(2)), sz * (m - d / math.sqrt(2))
                f.rond(0.017, (x, -0.115, z), (x, -0.119, z), sombre(), 20)
                f.rond(0.0125, (x, -0.118, z), (x, -0.127, z), acier(), 6)
            # Renfort soudé dans chaque coin de l'embrasure.
            f.boite((0.030, 0.016, 0.018), (0, 0, 0), coque(), 0.003, Matrix.Translation((sx * (0.5 - COUPE / 2 - 0.004), -0.078, sz * (0.5 - COUPE / 2 - 0.004))) @ Matrix.Rotation(-sx * sz * math.pi / 4, 4, "Y"))
    return f.finir()


# --- Pupitres ---

BAS, HAUT = 0.08, 0.85


def console(nom, largeur, prof, travees, dessus=None, dossier=0.93):
    """Pupitre contre un mur. « travees » : façades de gauche à droite, (largeur relative, genre)."""
    f = Forme(nom)
    f.boite((largeur - 0.06, prof - 0.09, BAS), (0, -(prof - 0.09) / 2, BAS / 2), sombre())
    # Plan de travail : une seule pièce moulée, qui remonte vers le mur.
    f.profil([(0, 0.76), (-prof + 0.03, 0.76), (-prof, 0.785), (-prof, 0.815), (-prof + 0.025, 0.835), (-0.17, HAUT + 0.015), (-0.11, dossier),
        (0, dossier)], -largeur / 2, largeur / 2, plastique(), moule=0.006)
    f.boite((largeur - 0.02, 0.012, 0.012), (0, -prof - 0.001, 0.8), gomme(), 0.003)
    for s in (-1, 1):
        # Joues, un peu plus larges que le corps, sans dépasser la largeur annoncée.
        f.profil([(0, 0.0), (-prof + 0.05, 0.0), (-prof + 0.01, 0.05), (-prof + 0.01, 0.76), (0, 0.76)],
            s * largeur / 2, s * (largeur / 2 - 0.035), coque(), moule=0.005)
    somme = sum(t[0] for t in travees)
    x = -largeur / 2 + 0.035
    face = -prof + 0.045
    for part, genre in travees:
        l = (largeur - 0.07) * part / somme
        c = x + l / 2
        if genre == "genoux":
            f.boite((l, 0.02, 0.68), (c, -0.1, 0.42), sombre())
            f.boite((l, 0.05, 0.05), (c, -0.13, 0.16), acier(), 0.006)
        else:
            f.boite((l, prof - 0.045, 0.68), (c, face / 2, 0.42), coque())
            if genre == "tiroirs":
                for k, (z, h) in enumerate(((0.655, 0.15), (0.475, 0.17), (0.24, 0.26))):
                    moule(f, (l - 0.02, 0.024, h), (c, face - 0.01, z), plastique(), 0.006)
                    poignee(f, c, face - 0.022, z + h * 0.18, min(0.2, l * 0.5))
                    f.boite((0.07, 0.003, 0.022), (c - l * 0.28, face - 0.0235, z - h * 0.2), etiquette())
            elif genre == "porte":
                moule(f, (l - 0.02, 0.024, 0.63), (c, face - 0.01, 0.42), plastique(), 0.006)
                ouies(f, c, face - 0.018, 0.17, l * 0.6, 6)
                poignee(f, c + l * 0.3, face - 0.022, 0.62, 0.1)
                for a in (-1, 1):
                    for b in (0.13, 0.71):
                        vis(f, c + a * (l / 2 - 0.03), face - 0.022, b)
            elif genre == "baie":
                # Appareils glissés dans un rack, à vis moletées.
                z = 0.12
                for h, contenu in ((0.2, "grille"), (0.165, "disquettes"), (0.12, "leviers"), (0.12, "molettes")):
                    cz = z + h / 2
                    f.boite((l - 0.03, 0.02, h - 0.008), (c, face - 0.008, cz), plastique() if contenu != "grille" else sombre(), 0.004)
                    for a in (-1, 1):
                        for b in (-1, 1):
                            vis(f, c + a * (l / 2 - 0.028), face - 0.018, cz + b * (h / 2 - 0.02), 0.006)
                    devant = Matrix.Translation((c, face - 0.018, cz)) @ DEBOUT
                    if contenu == "grille":
                        ouies(f, c, face - 0.018, z + 0.035, l * 0.7, 5)
                    elif contenu == "disquettes":
                        disquettes(f, c, face - 0.018, z + 0.045)
                    elif contenu == "leviers":
                        leviers(f, 0, 0, 0, devant, max(3, int((l - 0.14) / 0.045)), 0.045)
                    else:
                        molettes(f, 0, 0, 0, devant, max(2, int((l - 0.14) / 0.06)), 0.06)
                    z += h
        x += l
        if x < largeur / 2 - 0.05:
            f.boite((0.012, prof - 0.04, 0.68), (x, (face - 0.012) / 2, 0.42), sombre())
    # Repère du plan incliné : X le long du mur, Y vers le mur, posé au milieu du plan.
    pente = math.atan2(HAUT + 0.015 - 0.835, prof - 0.195)
    milieu = -(prof - 0.025 + 0.17) / 2
    plan = Matrix.Translation((0, milieu, (HAUT + 0.015 + 0.835) / 2)) @ Matrix.Rotation(pente, 4, "X")
    if dessus:
        dessus(f, plan, prof - 0.195)
    return f.finir()


def dessus_terminal(f, p, prof):
    cadrans(f, -0.19, 0.19, 0, p, 2)
    bascules(f, 0.02, 0.19, 0, p, 4)
    boutons(f, 0.62, 0.02, 0, p, 6, 4, teintes={(0, 5): rouge, (3, 0): jaune, (3, 1): jaune})
    molettes(f, 0.62, 0.15, 0, p, 4)
    leviers(f, -0.62, 0.15, 0, p, 6)
    curseurs(f, -0.62, 0.02, 0, p, 6)
    cassettes(f, 1.1, 0.02, 0, p)
    boutons(f, -1.12, 0.05, 0, p, 5, 3, teintes={(0, 0): rouge})


def dessus_fenetre(f, p, prof):
    bandes(f, -0.62, 0.0, 0, p)
    cassettes(f, 0.0, 0.0, 0, p)
    curseurs(f, 0.42, 0.0, 0, p, 9)
    molettes(f, 0.95, 0.09, 0, p, 6)
    leviers(f, 0.95, -0.02, 0, p, 8)


def dessus_regie(f, p, prof):
    manche(f, -0.62, -0.02, 0, p)
    boutons(f, -0.28, 0.0, 0, p, 6, 4, teintes={(0, 0): jaune, (0, 1): jaune})
    curseurs(f, 0.2, 0.0, 0, p, 8)
    bandes(f, 0.82, 0.0, 0, p)


def dessus_drones(f, p, prof):
    manche(f, 0.36, -0.06, 0, p)
    manche(f, -0.36, -0.06, 0, p)
    leviers(f, -0.6, -0.03, 0, p, 5)
    cadrans(f, -0.6, 0.06, 0, p, 2)
    boutons(f, 0.6, 0.0, 0, p, 4, 3, teintes={(2, 3): rouge})
    molettes(f, 0, 0.13, 0, p, 6)


def dessus_poste(f, p, prof):
    """Pupitre étroit : le clavier tient toute la profondeur."""
    bascules(f, 0.46, -0.075, 0, p, 4)
    boutons(f, 0.46, 0.035, 0, p, 4, 3, teintes={(0, 3): rouge})
    cadrans(f, -0.46, 0.04, 0, p, 2)
    leviers(f, -0.46, -0.05, 0, p, 4)


# --- Appareils ---

def armoire_a_bandes():
    """Armoire informatique de 0,62 x 1,9 x 0,5 m. Ses bobines sont à part : le jeu les fait tourner."""
    f = Forme("Armoire_bandes")
    av = -0.46
    f.boite((0.56, 0.42, 0.08), (0, -0.24, 0.04), sombre())
    f.boite((0.6, 0.44, 1.78), (0, -0.23, 0.97), plastique(), 0.012)
    for s in (-1, 1):
        f.profil([(-0.01, 0.06), (-0.47, 0.06), (-0.49, 0.09), (-0.49, 1.85), (-0.46, 1.9), (-0.01, 1.9)], s * 0.31, s * 0.285, coque(), moule=0.006)
    f.boite((0.57, 0.42, 0.05), (0, -0.24, 1.875), coque(), 0.01)
    # Platine sombre derrière sa vitre, avec les têtes, les galets et les deux puits à vide.
    f.boite((0.55, 0.014, 0.78), (0, av + 0.003, 1.4), sombre(), 0.004)
    f.cadre([(-0.28, 1.0), (0.28, 1.0), (0.28, 1.8), (-0.28, 1.8)], [(-0.262, 1.018), (0.262, 1.018), (0.262, 1.782), (-0.262, 1.782)], 0.45, 0.485, acier(), DEBOUT, 0.006)
    f.boite((0.13, 0.03, 0.09), (0, av - 0.018, 1.33), acier(), 0.008)
    f.boite((0.05, 0.036, 0.05), (0, av - 0.02, 1.33), gomme(), 0.004)
    for s in (-1, 1):
        f.rond(0.018, (s * 0.12, av, 1.36), (s * 0.12, av - 0.028, 1.36), acier(), 14)
        f.rond(0.012, (s * 0.2, av, 1.4), (s * 0.2, av - 0.028, 1.4), acier(), 12)
        f.boite((0.075, 0.01, 0.24), (s * 0.13, av - 0.006, 1.15), gomme(), 0.003)
        for x in (-0.042, 0.042):
            f.boite((0.006, 0.02, 0.25), (s * 0.13 + x, av - 0.01, 1.15), acier())
        f.fil([(s * 0.245, av - 0.02, 1.54), (s * 0.212, av - 0.02, 1.4), (s * 0.165, av - 0.02, 1.27), (s * 0.13, av - 0.02, 1.1), (s * 0.1, av - 0.02, 1.27), (s * 0.12, av - 0.02, 1.378), (0, av - 0.024, 1.378)],
            0.003, tuyau(), 5)
    # Rangée de touches, étiquette, deux lecteurs de disquettes, puis la porte du bas.
    f.boite((0.55, 0.02, 0.09), (0, av - 0.002, 0.945), coque(), 0.004)
    for k in range(8):
        f.boite((0.042, 0.014, 0.042), (-0.196 + k * 0.056, av - 0.017, 0.945), rouge() if k == 7 else jaune() if k == 0 else touche(), 0.004)
    disquettes(f, -0.12, av - 0.002, 0.76)
    f.boite((0.2, 0.016, 0.15), (0.16, av - 0.004, 0.797), sombre(), 0.004)
    for k in range(4):
        f.rond(0.013, (0.1 + k * 0.04, av - 0.01, 0.835), (0.1 + k * 0.04, av - 0.028, 0.835), acier(), 12)
    f.boite((0.14, 0.004, 0.04), (0.16, av - 0.014, 0.765), etiquette())
    f.boite((0.54, 0.024, 0.54), (0, av - 0.002, 0.41), plastique(), 0.008)
    ouies(f, 0, av - 0.012, 0.2, 0.42, 7, 0.032)
    poignee(f, 0.17, av - 0.014, 0.6, 0.12)
    for a in (-1, 1):
        for z in (0.17, 0.65):
            vis(f, a * 0.245, av - 0.014, z)
    f.boite((0.16, 0.004, 0.05), (-0.13, av - 0.015, 0.58), etiquette())
    f.finir()
    for nom, plein in (("Bobine_pleine", 0.108), ("Bobine_vide", 0.07)):
        # Axe suivant Y : elle tourne à plat devant la platine.
        f = Forme(nom)
        f.tour([(0.03, -0.006), (plein, -0.006), (plein, 0.006), (0.03, 0.006)], tuyau(), 32, pose=DEBOUT)
        for z in (-0.0085, 0.0065):
            f.tour([(0.112, z), (0.124, z), (0.124, z + 0.002), (0.112, z + 0.002)], acier(), 32, pose=DEBOUT)
            for k in range(3):
                f.boite((0.09, 0.042, 0.002), (0.07, 0, z + 0.001), acier(), pose=DEBOUT @ Matrix.Rotation(math.tau * k / 3, 4, "Z"))
        f.rond(0.034, (0, 0.009, 0), (0, -0.013, 0), rouge() if plein > 0.1 else jaune(), 20)
        f.rond(0.012, (0, -0.013, 0), (0, -0.02, 0), acier(), 10)
        f.boite((0.05, 0.002, 0.018), (0, -0.0205, 0), etiquette())
        f.finir()


# --- Sièges et tables ---

def pietement(f, haut, rayon=0.17, colonne=0.035):
    f.tour([(0.0, 0.0), (rayon, 0.0), (rayon, 0.012), (rayon - 0.02, 0.022), (colonne + 0.03, 0.035), (colonne + 0.006, 0.09), (0.0, 0.09)], coque(), 24)
    for k in range(6):
        a = math.tau * (k + 0.5) / 6
        boulon(f, math.cos(a) * (rayon - 0.035), math.sin(a) * (rayon - 0.035), 0.022, r=0.01)
    f.rond(colonne, (0, 0, 0.05), (0, 0, haut), acier(), 16)
    f.rond(colonne + 0.012, (0, 0, haut - 0.12), (0, 0, haut), sombre(), 16, colonne + 0.03)


def assise_ronde(f, haut, rayon=0.19):
    """Coussin rond, bourrelet et cerclage. « haut » : le dessus."""
    f.tour([(0.0, haut - 0.08), (rayon - 0.02, haut - 0.08), (rayon - 0.005, haut - 0.07), (rayon - 0.005, haut - 0.04), (0.0, haut - 0.04)], acier(), 28)
    f.tour([(0.0, haut - 0.045), (rayon - 0.01, haut - 0.045), (rayon + 0.002, haut - 0.032), (rayon + 0.002, haut - 0.018), (rayon - 0.012, haut - 0.004),
        (rayon - 0.05, haut), (rayon - 0.058, haut - 0.005), (rayon - 0.066, haut), (0.0, haut)], cuir(), 28)


def lisser(o, angle=40):
    """Adoucit les faces presque alignées, garde les arêtes vives."""
    maille = o.data
    for face in maille.polygons:
        face.use_smooth = True
    maille.set_sharp_from_angle(angle=math.radians(angle))
    return o


def siege():
    """Siège de réfectoire : assise à 0,50 m, dossier bas et rond."""
    f = Forme("Siege")
    pietement(f, 0.43)
    assise_ronde(f, 0.5)
    def arc(r, n=14, demi=math.radians(62)):
        return [(r * math.sin(-demi + 2 * demi * k / n), r * math.cos(-demi + 2 * demi * k / n)) for k in range(n + 1)]
    f.cadre(arc(0.243), arc(0.222), 0.6, 0.73, plastique(), moule=0.006, ouvert=True)
    f.cadre(arc(0.223, demi=math.radians(56)), arc(0.208, demi=math.radians(56)), 0.615, 0.715, cuir(), moule=0.006, ouvert=True)
    for s in (-1, 1):
        f.fil([(s * 0.1, 0.12, 0.43), (s * 0.115, 0.215, 0.45), (s * 0.12, 0.236, 0.62)], 0.011, acier(), 8)
    return lisser(f.finir())


def tabouret(nom, haut):
    f = Forme(nom)
    pietement(f, haut - 0.07)
    assise_ronde(f, haut)
    if haut > 0.6:
        f.tour([(0.165, 0.3), (0.185, 0.3), (0.185, 0.32), (0.165, 0.32)], acier(), 28)
        for k in range(3):
            f.boite((0.14, 0.018, 0.012), (0.1, 0, 0.31), acier(), pose=Matrix.Rotation(math.tau * k / 3, 4, "Z"))
    return lisser(f.finir())


def table(nom, longueur):
    f = Forme(nom)
    c = -longueur / 2
    # Plateau embouti cerclé de caoutchouc, avec un creux par convive.
    f.boite((0.75, longueur, 0.022), (0, c, 0.764), acier(), 0.008)
    f.boite((0.73, longueur - 0.02, 0.03), (0, c, 0.742), coque(), 0.006)
    f.boite((0.752, longueur + 0.002, 0.014), (0, c, 0.752), gomme(), 0.004)
    f.tour([(0.0, 0.0), (0.24, 0.0), (0.24, 0.014), (0.2, 0.03), (0.075, 0.06), (0.05, 0.13), (0.045, 0.6), (0.09, 0.7), (0.17, 0.73), (0.0, 0.73)], coque(), 24,
        pose=Matrix.Translation((0, c, 0)))
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        boulon(f, math.cos(a) * 0.215, c + math.sin(a) * 0.215, 0.016)
    f.boite((0.6, 0.03, 0.1), (0, -0.015, 0.69), acier(), 0.005)
    # Porte-condiments contre le mur.
    f.boite((0.2, 0.09, 0.05), (0, -0.055, 0.8), plastique(), 0.008)
    for k, mat in enumerate((rouge(), jaune())):
        x = -0.055 + k * 0.045
        f.rond(0.017, (x, -0.055, 0.81), (x, -0.055, 0.88), mat, 12, 0.014)
        f.rond(0.006, (x, -0.055, 0.88), (x, -0.055, 0.905), etiquette(), 8, 0.003)
    f.boite((0.06, 0.05, 0.075), (0.055, -0.055, 0.85), etiquette(), 0.003)
    return lisser(f.finir(), 30)


def fauteuil():
    """Fauteuil de poste de commande : coque beige à pans coupés, gros accoudoirs, pied boulonné. Assis face à -Y."""
    f = Forme("Fauteuil")
    def plaque(points, y0, y1, mat, pose=None, moule=0.0):
        """Contour (x, z) d'épaisseur y0 à y1."""
        f.profil([(-x, z) for x, z in points], y0, y1, mat, pose=(pose or Matrix.Identity(4)) @ LONG, moule=moule)
    # Socle trapu, à pans, avec ses boulons et une colonne qui coulisse.
    f.profil([(-0.27, 0.0), (0.27, 0.0), (0.27, 0.03), (0.17, 0.1), (-0.17, 0.1), (-0.27, 0.03)], -0.22, 0.22, coque(), moule=0.006)
    for a in (-1, 1):
        f.boite((0.05, 0.5, 0.045), (a * 0.235, 0, 0.0225), sombre(), 0.008)
        for b in (-1, 1):
            boulon(f, a * 0.235, b * 0.21, 0.045)
    for k in range(3):
        f.boite((0.26, 0.012, 0.014), (0, 0.19 + k * 0.022, 0.092 - k * 0.0155), gomme())
    f.boite((0.2, 0.2, 0.16), (0, 0.0, 0.17), sombre(), 0.012)
    f.boite((0.16, 0.16, 0.16), (0, 0.0, 0.32), acier(), 0.008)
    f.boite((0.34, 0.36, 0.045), (0, 0.0, 0.405), coque(), 0.008)
    # Assise : bac moulé et coussin en boudins.
    f.profil([(-0.3, 0.46), (-0.27, 0.42), (0.24, 0.42), (0.27, 0.45), (0.27, 0.5), (-0.28, 0.5)], -0.265, 0.265, plastique(), moule=0.01)
    f.boite((0.536, 0.5, 0.014), (0, -0.01, 0.458), coque())
    for k in range(3):
        coussin(f, (0.49, 0.178, 0.1), (0, -0.2 + k * 0.163, 0.525), cuir())
    # Dossier : coque épaisse cernée d'un jonc sombre, coussins devant, grille et boîtier derrière.
    dos = Matrix.Translation((0, 0.245, 0.47)) @ Matrix.Rotation(math.radians(-9), 4, "X")
    def pans(g):
        return [(-0.25 - g, 0.0 - g), (0.25 + g, 0.0 - g), (0.29 + g, 0.1), (0.29 + g, 0.5), (0.2 + g * 0.6, 0.7 + g), (-0.2 - g * 0.6, 0.7 + g), (-0.29 - g, 0.5), (-0.29 - g, 0.1)]
    plaque(pans(-0.006), 0.0, 0.085, plastique(), dos, 0.014)
    plaque(pans(0.007), 0.018, 0.042, coque(), dos, 0.006)
    for k, (h, l) in enumerate(((0.15, 0.47), (0.15, 0.49), (0.15, 0.47))):
        coussin(f, (l, 0.1, h + 0.012), (0, -0.025, 0.135 + k * 0.15), cuir(), dos)
    coussin(f, (0.35, 0.115, 0.14), (0, -0.035, 0.59), cuir(), dos)
    plaque([(-0.2, 0.12), (-0.03, 0.12), (-0.03, 0.56), (-0.15, 0.56), (-0.2, 0.49)], 0.08, 0.088, sombre(), dos)
    for k in range(12):
        f.boite((0.13, 0.01, 0.012), (-0.105, 0.089, 0.155 + k * 0.03), gomme(), pose=dos)
    f.boite((0.12, 0.05, 0.16), (0.12, 0.1, 0.13), coque(), 0.008, dos)
    f.boite((0.07, 0.004, 0.035), (0.12, 0.127, 0.16), etiquette(), pose=dos)
    for a in (-1, 1):
        for z in (0.12, 0.5):
            f.rond(0.009, (a * 0.25, 0.082, z), (a * 0.25, 0.09, z), acier(), 6, pose=dos)
    f.souple([(0.17, 0.35, 0.56), (0.24, 0.42, 0.5), (0.21, 0.36, 0.37), (0.12, 0.2, 0.37)], 0.007, gomme(), 7)
    # Accoudoirs : deux caissons, un coussin dessus, et quelques touches au bout du droit.
    for s in (-1, 1):
        f.profil([(-0.24, 0.43), (0.17, 0.43), (0.25, 0.52), (0.25, 0.66), (0.21, 0.7), (-0.27, 0.7), (-0.31, 0.66), (-0.31, 0.53)], s * 0.272, s * 0.375, plastique(), moule=0.01)
        f.profil([(-0.2, 0.5), (0.13, 0.5), (0.19, 0.56), (0.19, 0.62), (-0.24, 0.62), (-0.24, 0.55)], s * 0.374, s * 0.379, coque(), moule=0.0)
        coussin(f, (0.082, 0.33, 0.05), (s * 0.324, 0.02 if s > 0 else -0.02, 0.712), cuir())
        for y in (-0.21, 0.16):
            f.rond(0.007, (s * 0.378, y, 0.585), (s * 0.383, y, 0.585), acier(), 6)
    f.boite((0.075, 0.09, 0.008), (0.324, -0.225, 0.703), coque(), 0.003)
    for k in range(4):
        f.boite((0.026, 0.03, 0.012), (0.307 + (k % 2) * 0.034, -0.243 + (k // 2) * 0.037, 0.711), rouge() if k == 0 else touche(), 0.003)
    return lisser(f.finir(), 35)


def banc():
    f = Forme("Banc")
    for x in (-1.1, 0.0, 1.1):
        f.profil([(-0.02, 0.0), (-0.47, 0.0), (-0.47, 0.025), (-0.28, 0.06), (-0.28, 0.33), (-0.46, 0.36), (-0.02, 0.36)], x - 0.035, x + 0.035, coque(), moule=0.005)
        for y in (-0.08, -0.4):
            boulon(f, x, y, 0.024 if y < -0.3 else 0.36, r=0.012)
    f.boite((2.6, 0.46, 0.035), (0, -0.25, 0.37), plastique(), 0.012)
    for k in range(4):
        x = -0.96 + k * 0.64
        for j in range(3):
            coussin(f, (0.61, 0.15, 0.08), (x, -0.1 - j * 0.148, 0.415), cuir())
    f.boite((2.6, 0.03, 0.34), (0, -0.016, 0.72), plastique(), 0.01)
    for k in range(4):
        x = -0.96 + k * 0.64
        for j in range(2):
            coussin(f, (0.6, 0.07, 0.15), (x, -0.045, 0.65 + j * 0.14), cuir())
    for s in (-1, 1):
        f.fil([(s * 1.27, -0.03, 0.62), (s * 1.27, -0.4, 0.62), (s * 1.27, -0.44, 0.58), (s * 1.27, -0.44, 0.37)], 0.016, acier(), 10)
    return lisser(f.finir(), 35)


# --- Réfectoire ---

def comptoir():
    """Bar de 8,5 m : la façade des clients est à -Y, à 0,60 m ; le plateau fait 0,80 m."""
    f = Forme("Comptoir")
    f.boite((8.44, 0.5, 0.1), (0, -0.29, 0.05), sombre())
    f.boite((8.5, 0.57, 0.88), (0, -0.3, 0.54), coque())
    n = 8
    pas = 8.5 / n
    for k in range(-4, 5):
        # Le panneau du milieu porte le logo.
        x = k * (8.5 / 9)
        if k == 0:
            f.boite((8.5 / 9 + 0.06, 0.024, 0.8), (x, -0.586, 0.53), plastique(), 0.008)
            continue
        f.boite((8.5 / 9 - 0.03, 0.024, 0.8), (x, -0.586, 0.53), plastique(), 0.008)
        for j in range(7):
            f.boite((8.5 / 9 - 0.12, 0.018, 0.045), (x, -0.602, 0.3 + j * 0.078), cuir(), 0.008)
        for a in (-1, 1):
            vis(f, x + a * (8.5 / 18 - 0.035), -0.598, 0.17)
            vis(f, x + a * (8.5 / 18 - 0.035), -0.598, 0.89)
    # Bandeau de lumière sous le plateau.
    f.boite((8.3, 0.03, 0.02), (0, -0.62, 0.975), sombre())
    f.boite((8.2, 0.016, 0.012), (0, -0.625, 0.961), lueur())
    f.boite((8.6, 0.8, 0.05), (0, -0.35, 1.03), acier(), 0.012)
    f.boite((8.606, 0.806, 0.02), (0, -0.35, 1.022), gomme(), 0.006)
    f.rond(0.034, (-4.3, -0.742, 1.026), (4.3, -0.742, 1.026), cuir(), 14)
    # Côté cuisine : des portes de placard.
    for k in range(9):
        x = (k - 4) * (8.5 / 9)
        f.boite((8.5 / 9 - 0.03, 0.02, 0.8), (x, -0.008, 0.53), acier(), 0.006)
        f.boite((0.2, 0.02, 0.02), (x, 0.012, 0.82), sombre(), 0.004)
    return lisser(f.finir(), 35)


def rayonnage(nom, largeur, planches, prof=0.45):
    f = Forme(nom)
    haut = planches[-1]
    for s in (-1, 1):
        x = s * largeur / 2
        for y in (-0.03, -prof + 0.02):
            f.boite((0.05, 0.035, haut + 0.03), (x, y, (haut + 0.03) / 2), jaune(), 0.004)
            for k in range(int(haut / 0.2)):
                f.boite((0.052, 0.012, 0.03), (x, y, 0.1 + k * 0.2), gomme())
            f.boite((0.08, 0.07, 0.012), (x, y, 0.006), acier())
        for k in range(max(1, round(haut / 0.7))):
            z = 0.12 + k * 0.66
            f.fil([(x, -0.04, z), (x, -prof + 0.03, min(z + 0.5, haut - 0.05))], 0.008, acier(), 6)
    f.boite((largeur - 0.05, 0.012, haut), (0, -0.01, haut / 2), sombre())
    for z in planches:
        f.boite((largeur - 0.055, prof - 0.06, 0.012), (0, -0.24, z + 0.014), acier())
        f.boite((largeur - 0.055, 0.014, 0.045), (0, -prof + 0.036, z), acier(), 0.004)
        for k in range(max(1, int(largeur / 0.6))):
            f.boite((0.12, 0.003, 0.028), ((k + 0.5) * 0.6 - max(1, int(largeur / 0.6)) * 0.3, -prof + 0.0275, z), etiquette())
    return f.finir()


def etagere(nom, largeur, prof):
    """Planche murale, dessus à z = 0,02."""
    f = Forme(nom)
    f.boite((largeur, prof, 0.012), (0, -prof / 2, 0.014), acier())
    f.boite((largeur, 0.014, 0.05), (0, -prof + 0.007, 0.012), acier(), 0.004)
    for s in (-1, 1):
        x = s * (largeur / 2 - 0.12)
        f.profil([(0, 0.006), (-prof + 0.05, 0.006), (-prof + 0.05, -0.012), (-0.03, -prof * 0.6), (0, -prof * 0.6)], x - 0.012, x + 0.012, sombre(), moule=0.003)
    return f.finir()


def plan_de_travail():
    f = Forme("Plan_de_travail")
    l = 1.44
    f.boite((l - 0.04, 0.6, 0.09), (0, -0.31, 0.045), sombre())
    f.boite((l, 0.665, 0.78), (0, -0.3325, 0.48), coque())
    f.boite((l, 0.7, 0.05), (0, -0.35, 0.895), acier(), 0.01)
    f.boite((l, 0.02, 0.1), (0, -0.01, 0.96), acier(), 0.004)
    for k in range(3):
        x = (k - 1) * l / 3
        f.boite((l / 3 - 0.016, 0.022, 0.18), (x, -0.672, 0.76), acier(), 0.005)
        poignee(f, x, -0.682, 0.78, 0.18, sombre())
        f.boite((l / 3 - 0.016, 0.022, 0.55), (x, -0.672, 0.385), acier(), 0.005)
        poignee(f, x + 0.12, -0.682, 0.58, 0.12, sombre())
    # Planche et couteau. L'autre bout reste nu : le micro-ondes y est posé.
    f.boite((0.42, 0.28, 0.02), (-0.3, -0.38, 0.93), etiquette(), 0.004)
    f.boite((0.24, 0.035, 0.002), (-0.3, -0.36, 0.942), acier())
    f.boite((0.11, 0.026, 0.016), (-0.13, -0.36, 0.948), gomme(), 0.004)
    return f.finir()


def provisions():
    f = Forme("Caisse")
    f.boite((0.28, 0.25, 0.2), (0, 0, 0.1), plastique(), 0.012)
    f.boite((0.29, 0.26, 0.035), (0, 0, 0.215), coque(), 0.008)
    for s in (-1, 1):
        f.boite((0.29, 0.262, 0.012), (0, 0, 0.05 if s < 0 else 0.14), plastique(), 0.003)
    f.boite((0.12, 0.006, 0.05), (0, -0.13, 0.095), etiquette())
    f.boite((0.1, 0.02, 0.025), (0, -0.134, 0.205), jaune(), 0.004)
    f.finir()
    f = Forme("Bidon")
    f.boite((0.2, 0.16, 0.25), (0, 0, 0.125), bleu(), 0.025)
    f.boite((0.14, 0.166, 0.12), (0, 0, 0.11), etiquette(), 0.003)
    f.fil([(-0.06, 0, 0.245), (-0.05, 0, 0.29), (0.04, 0, 0.29), (0.05, 0, 0.245)], 0.012, bleu(), 8)
    f.rond(0.024, (0.07, 0, 0.24), (0.07, 0, 0.275), rouge(), 12)
    lisser(f.finir())
    f = Forme("Boites")
    for x, y, mat in ((-0.075, 0.02, rouge()), (0.075, 0.03, jaune()), (0.0, -0.08, plastique())):
        f.rond(0.055, (x, y, 0.004), (x, y, 0.146), mat, 18)
        for z in (0.0, 0.142):
            f.rond(0.058, (x, y, z), (x, y, z + 0.008), acier(), 18)
        f.rond(0.0556, (x, y, 0.05), (x, y, 0.1), etiquette(), 18)
    f.finir()
    f = Forme("Bonbonne")
    f.tour([(0.0, 0.0), (0.1, 0.0), (0.115, 0.015), (0.115, 0.17), (0.09, 0.21), (0.045, 0.225), (0.045, 0.25), (0.0, 0.25)], tuyau(), 24)
    f.rond(0.05, (0, 0, 0.245), (0, 0, 0.275), gomme(), 14)
    f.tour([(0.1155, 0.06), (0.117, 0.06), (0.117, 0.13), (0.1155, 0.13)], etiquette(), 24)
    lisser(f.finir())


def distributeur():
    """Machine à pâte et à jus : 1,6 x 1,9 x 0,9 m, façade plate à -Y, là où le jeu pose écran, boutons et trémie."""
    f = Forme("Distributeur")
    f.boite((1.56, 0.84, 0.1), (0, -0.43, 0.05), sombre())
    f.boite((1.54, 0.86, 1.78), (0, -0.45, 0.99), plastique(), 0.03)
    for s in (-1, 1):
        f.profil([(-0.01, 0.04), (-0.86, 0.04), (-0.895, 0.08), (-0.895, 1.84), (-0.84, 1.895), (-0.01, 1.895)], s * 0.8, s * 0.735, coque(), moule=0.01)
        for z in (0.2, 0.7, 1.2, 1.7):
            vis(f, s * 0.767, -0.893, z, 0.01)
    f.boite((1.47, 0.02, 0.05), (0, -0.885, 1.02), jaune(), 0.004)
    ouies(f, 0.33, -0.882, 0.22, 0.6, 8, 0.045)
    f.boite((0.2, 0.004, 0.07), (0.33, -0.882, 0.66), etiquette())
    # Cuve en dôme, cerclée, avec ses arrivées.
    f.tour([(0.0, 1.88), (0.46, 1.88), (0.46, 1.93), (0.43, 1.95), (0.43, 2.45), (0.4, 2.55), (0.3, 2.64), (0.12, 2.69), (0.0, 2.7)], acier(), 32, pose=Matrix.Translation((0, -0.47, 0)))
    for z in (2.05, 2.38):
        f.tour([(0.425, z), (0.445, z), (0.445, z + 0.04), (0.425, z + 0.04)], sombre(), 32, pose=Matrix.Translation((0, -0.47, 0)))
    f.rond(0.08, (0, -0.47, 2.66), (0, -0.47, 2.73), sombre(), 16)
    f.boite((0.1, 0.02, 0.36), (0.2, -0.86, 2.2), gomme(), 0.004, Matrix.Translation((0.2, -0.86, 0)) @ Matrix.Rotation(0.48, 4, "Z") @ Matrix.Translation((-0.2, 0.86, 0)))
    for s in (-1, 1):
        f.souple([(s * 0.62, -0.3, 1.88), (s * 0.63, -0.32, 2.1), (s * 0.55, -0.38, 2.25), (s * 0.4, -0.43, 2.28)], 0.035, gomme(), 10, 0.025, 0.14)
        f.rond(0.05, (s * 0.62, -0.3, 1.88), (s * 0.62, -0.3, 1.93), acier(), 14)
    return lisser(f.finir(), 35)


def armoire_froide():
    f = Forme("Armoire_froide")
    f.boite((1.4, 0.66, 0.08), (0, -0.35, 0.04), sombre())
    f.boite((1.46, 0.73, 0.8), (0, -0.375, 0.49), acier(), 0.012)
    f.boite((1.3, 0.02, 0.5), (0, -0.742, 0.42), coque(), 0.006)
    ouies(f, 0, -0.75, 0.24, 1.1, 10, 0.04)
    f.boite((1.47, 0.752, 0.03), (0, -0.375, 0.79), jaune(), 0.004)
    f.boite((1.36, 0.02, 1.06), (0, -0.012, 1.43), faience())
    f.boite((1.36, 0.62, 0.012), (0, -0.37, 1.428), acier())
    f.boite((1.36, 0.014, 0.04), (0, -0.675, 1.42), acier(), 0.004)
    for s in (-1, 1):
        f.boite((0.05, 0.75, 1.2), (s * 0.705, -0.375, 1.5), acier(), 0.008)
        f.boite((0.012, 0.03, 1.06), (s * 0.674, -0.735, 1.43), gomme())
    # Le bandeau coiffe les côtés : au même nu, les deux faces clignoteraient.
    f.boite((1.48, 0.765, 0.17), (0, -0.3825, 2.045), coque(), 0.02)
    return lisser(f.finir(), 35)


# --- Chambre ---

def lit():
    """Couchette de 2,05 x 0,95 m, l'oreiller vers +X."""
    f = Forme("Lit")
    f.boite((1.97, 0.8, 0.08), (0, -0.44, 0.04), sombre())
    f.boite((2.05, 0.9, 0.3), (0, -0.45, 0.23), coque(), 0.01)
    for k in range(2):
        x = -0.5 + k * 1.0
        f.boite((0.94, 0.03, 0.22), (x, -0.905, 0.21), plastique(), 0.01)
        poignee(f, x, -0.92, 0.25, 0.22)
        f.boite((0.1, 0.003, 0.03), (x - 0.35, -0.922, 0.27), etiquette())
    f.boite((2.05, 0.05, 0.13), (0, -0.925, 0.415), plastique(), 0.018)
    for s in (-1, 1):
        f.boite((0.05, 0.95, 0.36 if s > 0 else 0.2), (s * 1.0, -0.475, 0.53 if s > 0 else 0.45), plastique(), 0.02)
    coussin(f, (1.94, 0.86, 0.17), (0, -0.46, 0.44), drap())
    # Oreiller, et couverture froissée qui retombe un peu.
    coussin(f, (0.36, 0.62, 0.12), (0.74, -0.46, 0.565), faience(), Matrix.Identity(4))
    p = bmesh.new()
    nx, ny = 44, 26
    grille = []
    for i in range(nx + 1):
        rang = []
        for j in range(ny + 1):
            x = -0.95 + 1.32 * i / nx
            v = j / ny
            y = -0.05 - 0.87 * v
            plis = 0.010 * math.sin(x * 17 + v * 5) + 0.008 * math.sin(x * 9 - v * 13 + 1.0) + 0.006 * math.sin(v * 21 + x * 6)
            z = 0.545 + plis - 0.02 * abs(2 * v - 1) ** 6
            if i > nx - 5:
                z += 0.035 * math.sin(math.pi * (i - nx + 5) / 6)
            rang.append(p.verts.new((x + 0.02 * math.sin(v * 7 + 1) * (i / nx) ** 4, y, z)))
        grille.append(rang)
    for i in range(nx):
        for j in range(ny):
            p.faces.new((grille[i][j], grille[i][j + 1], grille[i + 1][j + 1], grille[i + 1][j])).smooth = True
    f._verser(p, tissu(), None)
    return f.finir()


def casier():
    f = Forme("Casier")
    f.boite((0.54, 0.44, 0.08), (0, -0.23, 0.04), sombre())
    f.boite((0.58, 0.47, 1.87), (0, -0.235, 1.015), coque(), 0.012)
    f.boite((0.52, 0.03, 1.78), (0, -0.476, 1.01), plastique(), 0.014)
    ouies(f, 0, -0.488, 1.62, 0.3, 6, 0.035)
    ouies(f, 0, -0.488, 0.22, 0.3, 4, 0.035)
    f.boite((0.16, 0.004, 0.05), (0, -0.492, 1.48), etiquette())
    f.boite((0.07, 0.02, 0.2), (0.18, -0.494, 1.05), sombre(), 0.006)
    f.boite((0.025, 0.03, 0.12), (0.18, -0.51, 1.05), acier(), 0.006)
    f.rond(0.012, (0.18, -0.5, 0.9), (0.18, -0.508, 0.9), acier(), 12)
    f.boite((0.52, 0.006, 0.05), (0, -0.491, 0.8), jaune())
    return lisser(f.finir(), 35)


def table_chambre():
    f = Forme("Table_chambre")
    f.boite((1.3, 0.55, 0.035), (0, -0.275, 0.757), plastique(), 0.012)
    f.boite((1.302, 0.552, 0.012), (0, -0.275, 0.748), gomme(), 0.003)
    f.boite((0.42, 0.48, 0.62), (0.4, -0.26, 0.42), coque(), 0.008)
    f.boite((0.38, 0.44, 0.1), (0.4, -0.25, 0.06), sombre())
    for z, h in ((0.64, 0.15), (0.46, 0.17), (0.24, 0.24)):
        f.boite((0.4, 0.024, h), (0.4, -0.505, z), plastique(), 0.007)
        poignee(f, 0.4, -0.516, z + 0.02, 0.14)
    for y in (-0.06, -0.49):
        f.fil([(-0.6, y, 0.0), (-0.6, y, 0.74)], 0.018, acier(), 10)
    f.fil([(-0.6, -0.06, 0.1), (-0.6, -0.49, 0.1)], 0.012, acier(), 8)
    # Un livret ouvert et un crayon.
    for s in (-1, 1):
        f.boite((0.13, 0.19, 0.008), (-0.12 + s * 0.066, -0.33, 0.781), etiquette(), pose=None)
    f.rond(0.004, (0.0, -0.42, 0.779), (0.09, -0.3, 0.779), jaune(), 6)
    return lisser(f.finir(), 35)


def lampe_bureau():
    """Lampe articulée : le pied à l'origine, l'abat-jour vers -X et -Y."""
    f = Forme("Lampe_bureau")
    f.tour([(0.0, 0.0), (0.075, 0.0), (0.075, 0.015), (0.03, 0.03), (0.0, 0.03)], coque(), 24)
    a, b, c = Vector((0, 0, 0.03)), Vector((0.07, 0.04, 0.27)), Vector((-0.06, -0.06, 0.42))
    for q, r in ((a, b), (b, c)):
        for s in (-1, 1):
            f.rond(0.005, q + Vector((0, s * 0.012, 0)), r + Vector((0, s * 0.012, 0)), jaune(), 6)
    for q in (a, b, c):
        f.rond(0.014, q + Vector((0, -0.02, 0)), q + Vector((0, 0.02, 0)), sombre(), 10)
    p = Matrix.Translation(c) @ Matrix.Rotation(math.radians(28), 4, "Y") @ Matrix.Rotation(math.radians(-14), 4, "X")
    f.tour([(0.02, 0.02), (0.035, 0.02), (0.05, -0.02), (0.085, -0.1), (0.08, -0.1), (0.045, -0.02), (0.02, 0.0)], jaune(), 24, pose=p)
    f.tour([(0.0, -0.09), (0.02, -0.085), (0.03, -0.06), (0.015, -0.02), (0.0, -0.02)], chaude(), 14, pose=p)
    return lisser(f.finir(), 50)


def effets():
    """Ce qui traîne sur les étagères et les consoles."""
    f = Forme("Livres")
    alea = random.Random(4)
    x = -0.3
    while x < 0.26:
        e, h, d = alea.uniform(0.018, 0.045), alea.uniform(0.17, 0.23), alea.uniform(0.12, 0.16)
        f.boite((e, d, h), (x + e / 2, -d / 2 - 0.01, h / 2), alea.choice((cuir(), coque(), plastique(), rouge(), bleu())), 0.003)
        f.boite((e * 0.7, 0.002, 0.04), (x + e / 2, -d - 0.0105, h * 0.7), etiquette())
        x += e + 0.002
    f.finir()
    f = Forme("Radiocassette")
    f.boite((0.42, 0.11, 0.2), (0, -0.07, 0.1), coque(), 0.012)
    f.boite((0.4, 0.008, 0.11), (0, -0.126, 0.07), acier(), 0.003)
    for s in (-1, 1):
        f.tour([(0.0, 0.0), (0.048, 0.0), (0.048, 0.006), (0.04, 0.01), (0.012, 0.003), (0.0, 0.006)], gomme(), 20, pose=Matrix.Translation((s * 0.14, -0.128, 0.07)) @ DEBOUT)
    f.boite((0.12, 0.01, 0.075), (0, -0.13, 0.072), plastique(), 0.004)
    f.boite((0.08, 0.004, 0.035), (0, -0.136, 0.078), gomme())
    f.boite((0.26, 0.004, 0.03), (-0.04, -0.126, 0.165), etiquette())
    f.boite((0.003, 0.004, 0.03), (-0.07, -0.129, 0.165), rouge())
    for k in range(5):
        f.boite((0.03, 0.03, 0.012), (-0.07 + k * 0.034, -0.08, 0.204), touche() if k else rouge(), 0.003)
    f.fil([(-0.2, -0.05, 0.18), (-0.2, -0.05, 0.245), (0.2, -0.05, 0.245), (0.2, -0.05, 0.18)], 0.008, acier(), 8)
    f.fil([(0.17, -0.03, 0.2), (0.3, -0.02, 0.42)], 0.002, acier(), 5)
    lisser(f.finir(), 35)
    f = Forme("Tasse")
    f.tour([(0.0, 0.0), (0.032, 0.0), (0.038, 0.01), (0.041, 0.09), (0.037, 0.09), (0.034, 0.02), (0.0, 0.015)], faience(), 20)
    f.tour([(0.0, 0.07), (0.036, 0.07), (0.0, 0.0701)], tuyau(), 20)
    f.tour([(0.0395, 0.05), (0.0405, 0.05), (0.041, 0.062), (0.04, 0.062)], jaune(), 20)
    f.fil([(0.037, 0, 0.075), (0.062, 0, 0.07), (0.064, 0, 0.035), (0.036, 0, 0.025)], 0.005, faience(), 8)
    lisser(f.finir(), 50)
    f = Forme("Papiers")
    for k in range(5):
        f.boite((0.21, 0.297, 0.002), (0.004 * k, 0, 0.001 + 0.0025 * k), etiquette(), pose=Matrix.Rotation(math.radians(k * 5 - 9), 4, "Z"))
    f.boite((0.06, 0.02, 0.008), (0, 0.13, 0.014), acier(), 0.002)
    f.rond(0.004, (-0.06, -0.08, 0.017), (0.05, -0.03, 0.017), bleu(), 6)
    f.finir()
    f = Forme("Cassettes")
    alea = random.Random(9)
    for k in range(5):
        p = Matrix.Translation((alea.uniform(-0.01, 0.01), 0, 0.009 + k * 0.0172)) @ Matrix.Rotation(alea.uniform(-0.25, 0.25), 4, "Z")
        f.boite((0.11, 0.07, 0.016), (0, 0, 0), alea.choice((coque(), plastique(), gomme())), 0.002, p)
        f.boite((0.09, 0.001, 0.011), (0, -0.0355, 0), etiquette(), pose=p)
    f.finir()


# --- Sanitaires ---

def contour(cx, cy, dx, dy, n=32, carre=1.0):
    """Contour ovale ; « carre » plus petit que 1 le rapproche d'un rectangle."""
    points = []
    for k in range(n):
        a = math.tau * k / n
        c, s = math.cos(a), math.sin(a)
        points.append((cx + dx * math.copysign(abs(c) ** carre, c), cy + dy * math.copysign(abs(s) ** carre, s)))
    return points


def cuve(f, anneaux, mat, fond=True, pose=None):
    """Surface qui relie des contours successifs, chacun avec sa hauteur."""
    p = bmesh.new()
    rangs = [[p.verts.new((x, y, z)) for x, y in points] for points, z in anneaux]
    n = len(rangs[0])
    for a, b in zip(rangs, rangs[1:]):
        for k in range(n):
            p.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    if fond:
        p.faces.new(rangs[-1])
        p.faces.new(rangs[0])
    bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
    f._verser(p, mat, pose)


def lavabo():
    f = Forme("Lavabo")
    c = -0.24
    cuve(f, [(contour(0, c, 0.16, 0.13, carre=0.7), 0.7), (contour(0, c, 0.28, 0.2, carre=0.5), 0.77), (contour(0, c, 0.31, 0.23, carre=0.35), 0.83),
        (contour(0, c, 0.31, 0.23, carre=0.35), 0.885), (contour(0, c, 0.3, 0.22, carre=0.35), 0.9), (contour(0, c - 0.03, 0.235, 0.15, carre=0.6), 0.9),
        (contour(0, c - 0.03, 0.22, 0.138, carre=0.6), 0.885), (contour(0, c - 0.03, 0.15, 0.09), 0.79), (contour(0, c - 0.03, 0.03, 0.03), 0.775)], faience())
    f.rond(0.024, (0, c - 0.03, 0.774), (0, c - 0.03, 0.781), acier(), 14)
    f.boite((0.5, 0.05, 0.12), (0, -0.025, 0.8), acier(), 0.006)
    f.fil([(0, -0.24, 0.71), (0, -0.24, 0.52), (0, -0.2, 0.47), (0, -0.15, 0.5), (0, -0.1, 0.52), (0, 0, 0.52)], 0.022, acier(), 12)
    f.rond(0.034, (0, -0.24, 0.53), (0, -0.24, 0.6), acier(), 14)
    # Robinet à bec courbe, le bout là où tombe la goutte.
    f.rond(0.03, (0, -0.045, 0.895), (0, -0.045, 0.915), acier(), 16)
    f.fil([(0, -0.045, 0.9), (0, -0.045, 1.05), (0, -0.065, 1.09), (0, -0.11, 1.105), (0, -0.165, 1.1), (0, -0.19, 1.075)], 0.014, acier(), 12)
    for s in (-1, 1):
        f.rond(0.016, (s * 0.12, -0.05, 0.895), (s * 0.12, -0.05, 0.94), acier(), 12)
        for k in range(2):
            f.boite((0.06, 0.014, 0.014), (s * 0.12, -0.05, 0.947), bleu() if s > 0 else rouge(), 0.004, Matrix.Translation((s * 0.12, -0.05, 0)) @ Matrix.Rotation(k * math.pi / 2 + 0.4, 4, "Z") @ Matrix.Translation((-s * 0.12, 0.05, 0)))
    f.boite((0.62, 0.14, 0.012), (0, -0.07, 1.176), acier(), 0.004)
    f.boite((0.62, 0.012, 0.03), (0, -0.134, 1.185), acier(), 0.003)
    f.tour([(0.0, 0.0), (0.03, 0.0), (0.033, 0.09), (0.03, 0.09), (0.027, 0.005), (0.0, 0.005)], bleu(), 16, pose=Matrix.Translation((-0.2, -0.07, 1.182)))
    for x, mat in ((-0.21, rouge()), (-0.19, etiquette())):
        f.fil([(x, -0.07, 1.19), (x + 0.02 * (1 if x > -0.2 else -1), -0.06, 1.35)], 0.004, mat, 6)
    f.boite((0.09, 0.055, 0.025), (0.2, -0.07, 1.196), jaune(), 0.01)
    return lisser(f.finir(), 45)


def cadre_miroir():
    f = Forme("Arche_miroir")
    d = [(-0.36, 0.40), (-0.30, 0.46), (0.30, 0.46), (0.36, 0.40), (0.36, -0.40), (0.30, -0.46), (-0.30, -0.46), (-0.36, -0.40)]
    i = [(-0.315, 0.37), (-0.27, 0.415), (0.27, 0.415), (0.315, 0.37), (0.315, -0.37), (0.27, -0.415), (-0.27, -0.415), (-0.315, -0.37)]
    f.cadre(d, i, 0.0, 0.055, coque(), DEBOUT, 0.008)
    for x in (-0.337, 0.337):
        for z in (-0.25, 0.25):
            vis(f, x, -0.053, z)
    return f.finir()


def toilettes():
    """Cuvette adossée : origine au mur, lunette à 0,45 m."""
    f = Forme("Toilettes")
    c = -0.46
    cuve(f, [(contour(0, c + 0.05, 0.13, 0.2, carre=0.6), 0.0), (contour(0, c + 0.05, 0.12, 0.19, carre=0.7), 0.12), (contour(0, c, 0.18, 0.22, carre=0.8), 0.32),
        (contour(0, c, 0.19, 0.235, carre=0.8), 0.41), (contour(0, c - 0.01, 0.13, 0.165, carre=0.9), 0.41), (contour(0, c - 0.01, 0.1, 0.13), 0.3), (contour(0, c, 0.04, 0.05), 0.24)], acier())
    # Lunette relevée contre le réservoir, abattant sombre.
    f.cadre(contour(0, c, 0.195, 0.24, carre=0.8), contour(0, c - 0.01, 0.12, 0.155, carre=0.9), 0.412, 0.44, gomme(), moule=0.0)
    f.boite((0.42, 0.18, 0.4), (0, -0.115, 0.75), plastique(), 0.025)
    f.boite((0.44, 0.2, 0.03), (0, -0.115, 0.955), coque(), 0.008)
    f.rond(0.03, (0, -0.115, 0.97), (0, -0.115, 0.985), acier(), 16)
    f.boite((0.14, 0.004, 0.05), (0, -0.206, 0.83), etiquette())
    f.boite((0.2, 0.14, 0.4), (0, -0.09, 0.36), plastique(), 0.02)
    # Dérouleur sur le côté du réservoir.
    f.rond(0.052, (0.225, -0.14, 0.72), (0.325, -0.14, 0.72), faience(), 18)
    f.rond(0.012, (0.2, -0.14, 0.72), (0.34, -0.14, 0.72), acier(), 8)
    return lisser(f.finir(), 45)


def douche():
    """Colonne de douche : origine au sol contre la paroi du mur, la pomme à 0,43 m, vers -Y."""
    f = Forme("Douche")
    f.boite((0.85, 1.35, 0.02), (0, -0.74, 0.01), faience())
    f.cadre([(-0.425, -1.415), (0.425, -1.415), (0.425, -0.065), (-0.425, -0.065)], [(-0.385, -1.375), (0.385, -1.375), (0.385, -0.105), (-0.385, -0.105)], 0.018, 0.045, faience(), moule=0.008)
    for k in range(9):
        f.boite((0.6, 0.016, 0.004), (0, -0.4 - k * 0.09, 0.022), gomme())
    f.tour([(0.0, 0.02), (0.07, 0.02), (0.07, 0.027), (0.0, 0.029)], acier(), 20, pose=Matrix.Translation((0, -0.68, 0)))
    f.boite((0.26, 0.04, 1.35), (0, -0.085, 1.5), acier(), 0.012)
    f.rond(0.022, (0, -0.105, 2.1), (0, -0.105, 2.19), acier(), 12)
    f.fil([(0, -0.1, 2.18), (0, -0.4, 2.2), (0, -0.43, 2.17)], 0.016, acier(), 12)
    f.tour([(0.0, 2.12), (0.11, 2.12), (0.115, 2.135), (0.04, 2.17), (0.0, 2.175)], acier(), 28, pose=Matrix.Translation((0, -0.43, 0)))
    f.tour([(0.0, 2.118), (0.1, 2.118), (0.0, 2.1181)], gomme(), 28, pose=Matrix.Translation((0, -0.43, 0)))
    for s in (-1, 1):
        f.rond(0.026, (s * 0.07, -0.105, 1.05), (s * 0.07, -0.15, 1.05), acier(), 14)
        f.boite((0.012, 0.014, 0.07), (s * 0.07, -0.155, 1.05), bleu() if s > 0 else rouge(), 0.004)
    f.boite((0.22, 0.09, 0.012), (0, -0.15, 1.3), acier(), 0.004)
    f.boite((0.06, 0.04, 0.14), (-0.05, -0.15, 1.376), bleu(), 0.008)
    f.boite((0.08, 0.05, 0.025), (0.05, -0.15, 1.32), jaune(), 0.01)
    return lisser(f.finir(), 40)


def radiateur():
    f = Forme("Radiateur")
    for k in range(9):
        x = -0.32 + k * 0.08
        f.profil([(-0.05, 0.2), (-0.14, 0.2), (-0.165, 0.23), (-0.165, 0.75), (-0.14, 0.78), (-0.05, 0.78)], x - 0.028, x + 0.028, plastique(), moule=0.008)
    for z in (0.24, 0.72):
        f.rond(0.024, (-0.4, -0.1, z), (0.4, -0.1, z), tuyau(), 12)
    for s in (-1, 1):
        f.boite((0.03, 0.1, 0.05), (s * 0.24, -0.05, 0.3), sombre())
    f.rond(0.028, (0.385, -0.1, 0.72), (0.43, -0.1, 0.72), jaune(), 12)
    return lisser(f.finir(), 40)


def pharmacie():
    f = Forme("Pharmacie")
    f.boite((0.62, 0.02, 0.68), (0, -0.01, 1.45), faience())
    for z in (1.12, 1.44):
        f.boite((0.6, 0.16, 0.014), (0, -0.09, z), acier())
        f.boite((0.6, 0.01, 0.035), (0, -0.17, z + 0.01), acier(), 0.003)
    f.cadre([(-0.35, 1.04), (0.35, 1.04), (0.35, 1.96), (-0.35, 1.96)], [(-0.3, 1.09), (0.3, 1.09), (0.3, 1.78), (-0.3, 1.78)], 0.0, 0.185, plastique(), DEBOUT, 0.012)
    return f.finir()


def kit():
    f = Forme("Kit_medical")
    f.boite((0.24, 0.1, 0.14), (0, 0, 0), faience(), 0.014)
    f.boite((0.244, 0.104, 0.008), (0, 0, 0.012), coque(), 0.002)
    f.fil([(-0.045, 0, 0.068), (-0.04, 0, 0.092), (0.04, 0, 0.092), (0.045, 0, 0.068)], 0.007, gomme(), 8)
    for s in (-1, 1):
        f.boite((0.022, 0.012, 0.03), (s * 0.08, -0.052, 0.012), acier(), 0.003)
    return lisser(f.finir(), 40)


# --- Atelier et fret ---

def etabli():
    f = Forme("Etabli")
    f.boite((1.8, 0.6, 0.05), (0, -0.3, 0.825), acier(), 0.006)
    f.boite((1.802, 0.602, 0.014), (0, -0.3, 0.806), gomme(), 0.003)
    for x in (-0.84, 0.84):
        for y in (-0.06, -0.54):
            f.boite((0.07, 0.07, 0.8), (x, y, 0.4), jaune(), 0.006)
            f.boite((0.11, 0.1, 0.012), (x, y, 0.006), acier())
    f.boite((1.68, 0.48, 0.02), (0, -0.3, 0.16), acier(), 0.004)
    f.boite((0.52, 0.5, 0.6), (0.5, -0.3, 0.48), coque(), 0.006)
    for z, h in ((0.68, 0.14), (0.52, 0.14), (0.31, 0.24)):
        f.boite((0.49, 0.024, h), (0.5, -0.555, z), plastique(), 0.006)
        poignee(f, 0.5, -0.566, z + 0.02, 0.2)
    f.boite((1.7, 0.02, 0.36), (0, -0.012, 1.03), sombre())
    # Étau, puis pièces rangées dessous.
    f.boite((0.14, 0.16, 0.04), (-0.72, -0.45, 0.87), sombre(), 0.006)
    f.boite((0.1, 0.05, 0.1), (-0.72, -0.42, 0.93), sombre(), 0.006)
    f.boite((0.1, 0.05, 0.1), (-0.72, -0.53, 0.93), sombre(), 0.006)
    f.rond(0.012, (-0.72, -0.64, 0.92), (-0.72, -0.4, 0.92), acier(), 10)
    f.rond(0.006, (-0.79, -0.635, 0.92), (-0.65, -0.635, 0.92), acier(), 8)
    f.boite((0.5, 0.36, 0.22), (-0.5, -0.3, 0.28), plastique(), 0.012)
    f.boite((0.52, 0.38, 0.03), (-0.5, -0.3, 0.4), coque(), 0.006)
    # Outils pendus au dosseret.
    for k in range(6):
        x = -0.35 + k * 0.17
        h = 0.14 + 0.03 * ((k * 5) % 3)
        f.rond(0.009, (x, -0.034, 1.17), (x, -0.034, 1.17 - h * 0.55), acier() if k % 2 else sombre(), 8)
        f.rond(0.015, (x, -0.036, 1.17 - h * 0.5), (x, -0.036, 1.17 - h), (rouge(), jaune(), bleu())[k % 3], 10)
    return lisser(f.finir(), 35)


def caisse_a_outils():
    f = Forme("Caisse_outils")
    f.boite((0.5, 0.28, 0.17), (0, 0, 0.085), rouge(), 0.012)
    f.profil([(-0.145, 0.165), (-0.09, 0.235), (0.09, 0.235), (0.145, 0.165)], -0.25, 0.25, rouge(), moule=0.008)
    f.boite((0.505, 0.292, 0.01), (0, 0, 0.168), gomme(), 0.002)
    f.fil([(-0.13, 0, 0.225), (-0.12, 0, 0.29), (0.12, 0, 0.29), (0.13, 0, 0.225)], 0.01, acier(), 8)
    for s in (-1, 1):
        f.boite((0.04, 0.014, 0.055), (s * 0.15, -0.144, 0.165), acier(), 0.004)
    return lisser(f.finir(), 40)


def ratelier():
    """Panneau mural de 2,2 m, rails jaunes à 0,72 et 2,18 m, tablette à tiroirs dessous."""
    f = Forme("Ratelier")
    f.boite((2.2, 0.03, 1.42), (0, -0.02, 1.45), sombre())
    for k in range(5):
        x = -1.08 + k * 0.54
        f.boite((0.045, 0.05, 1.44), (x, -0.027, 1.45), coque(), 0.006)
        for j in range(12):
            f.boite((0.012, 0.004, 0.045), (x, -0.0525, 0.85 + j * 0.108), gomme())
    for z in (0.72, 2.18):
        f.boite((2.3, 0.075, 0.07), (0, -0.0375, z), jaune(), 0.012)
        for k in range(6):
            vis(f, -1.05 + k * 0.42, -0.074, z, 0.011)
    f.boite((2.2, 0.36, 0.04), (0, -0.18, 0.63), acier(), 0.008)
    f.boite((2.08, 0.32, 0.5), (0, -0.165, 0.35), coque(), 0.006)
    f.boite((2.02, 0.28, 0.1), (0, -0.15, 0.05), sombre())
    for k in range(4):
        x = -0.78 + k * 0.52
        for z in (0.49, 0.25):
            f.boite((0.5, 0.022, 0.22), (x, -0.33, z), plastique(), 0.008)
            poignee(f, x, -0.34, z + 0.03, 0.18)
            f.boite((0.1, 0.003, 0.03), (x, -0.342, z - 0.045), etiquette())
    return f.finir()


def tablette_outils():
    """Petite étagère vissée au panneau à outils : plateau en tôle, tapis, rebord et deux équerres. Origine au milieu de
    l'arrière, sur le dessus du tapis."""
    f = Forme("Tablette_outils")
    f.boite((0.66, 0.29, 0.010), (0, -0.145, -0.009), acier(), 0.003)
    f.boite((0.62, 0.25, 0.004), (0, -0.142, -0.002), gomme(), 0.001)
    f.boite((0.66, 0.010, 0.026), (0, -0.287, -0.001), jaune(), 0.003)
    f.boite((0.66, 0.006, 0.060), (0, -0.003, -0.034), coque(), 0.002)
    for s in (-1, 1):
        f.boite((0.008, 0.29, 0.026), (s * 0.327, -0.145, -0.001), coque(), 0.002)
        f.profil([(0.0, -0.014), (-0.230, -0.014), (-0.226, -0.026), (-0.020, -0.120), (0.0, -0.120)], s * 0.25 - 0.004, s * 0.25 + 0.004, coque(), moule=0.0015)
        for z in (-0.050, -0.100):
            vis(f, s * 0.225, -0.002, z, 0.008)
    return f.finir()


def socle_extincteur():
    """Coupelle où l'extincteur est posé, vissée au mur. Origine : contre la plaque, sous la bouteille."""
    f = Forme("Socle_extincteur")
    f.tour([(0.0, -0.012), (0.086, -0.012), (0.086, 0.028), (0.081, 0.028), (0.081, -0.006), (0.0, -0.006)], acier(), 32, ferme=False, pose=Matrix.Translation((0, -0.11, 0)))
    f.boite((0.090, 0.040, 0.012), (0, -0.020, -0.006), acier(), 0.002)
    f.boite((0.110, 0.006, 0.090), (0, -0.003, -0.030), acier(), 0.002)
    for s in (-1, 1):
        vis(f, s * 0.038, -0.006, -0.055, 0.008)
    return f.finir()


def berceau():
    """Bras du râtelier où repose une arme : fourche garnie de caoutchouc. Origine sous l'arme, au fond de la fourche ;
    la platine est à 0,165 m derrière."""
    f = Forme("Berceau")
    f.boite((0.030, 0.200, 0.012), (0, 0.062, -0.013), coque(), 0.003)
    f.boite((0.024, 0.100, 0.008), (0, 0.0, -0.004), gomme(), 0.002)
    f.boite((0.030, 0.010, 0.052), (0, -0.045, 0.012), coque(), 0.003)
    f.boite((0.024, 0.006, 0.040), (0, -0.038, 0.016), gomme(), 0.002)
    f.boite((0.060, 0.008, 0.090), (0, 0.161, -0.013), acier(), 0.003)
    f.profil([(0.157, -0.018), (0.080, -0.018), (0.157, -0.055)], -0.005, 0.005, coque())
    for z in (-0.044, 0.018):
        vis(f, 0.0, 0.156, z, 0.008)
    return f.finir()


def fret():
    """Caisse de fret d'un mètre de côté, à étirer. Origine au milieu du dessous."""
    f = Forme("Fret")
    f.boite((0.94, 0.94, 0.94), (0, 0, 0.5), tuyau())
    for a in (-1, 1):
        for b in (-1, 1):
            f.boite((0.09, 0.09, 1.0), (a * 0.455, b * 0.455, 0.5), coque(), 0.012)
            f.boite((0.84, 0.07, 0.08), (0, a * 0.465, 0.5 + b * 0.46), coque(), 0.008)
            f.boite((0.07, 0.84, 0.08), (a * 0.465, 0, 0.5 + b * 0.46), coque(), 0.008)
    for q in range(4):
        p = Matrix.Rotation(q * math.pi / 2, 4, "Z")
        for k in range(5):
            f.boite((0.06, 0.02, 0.8), (-0.32 + k * 0.16, -0.475, 0.5), tuyau(), 0.006, p)
        f.boite((0.05, 0.02, 0.12), (-0.41, -0.503, 0.72), acier(), 0.004, p)
        f.boite((0.05, 0.02, 0.12), (0.41, -0.503, 0.72), acier(), 0.004, p)
        f.boite((0.2, 0.004, 0.1), (0.2, -0.488, 0.3), etiquette(), pose=p)
    return f.finir()


bpy.ops.wm.read_factory_settings(use_empty=True)
G, P, B, T = "genoux", "porte", "baie", "tiroirs"
console("Console_terminal", 2.9, 0.7, [(0.7, B), (0.7, T), (1.1, G), (0.7, T), (0.7, B)], dessus_terminal)
console("Console_fenetre", 2.9, 0.7, [(0.8, P), (0.7, T), (0.7, B), (0.7, T), (0.8, P)], dessus_fenetre)
console("Console_regie", 2.9, 0.7, [(0.9, G), (0.7, T), (0.7, B), (0.8, P)], dessus_regie)
console("Console_drones", 1.6, 0.6, [(0.45, T), (0.75, G), (0.45, B)], dessus_drones)
console("Console_poste", 1.3, 0.45, [(0.4, B), (0.6, P), (0.4, B)], dessus_poste)
# Posés sur les pupitres par « _console », dans tools/construire_scenes.gd.
clavier("Clavier_grand")
clavier("Clavier_court", complet=False)
clavier("Clavier_encastre", complet=False, cordon=False)
armoire_a_bandes()
siege()
tabouret("Tabouret_bas", 0.5)
tabouret("Tabouret_bar", 0.78)
table("Table_deux", 0.7)
table("Table_quatre", 1.3)
fauteuil()
banc()
comptoir()
rayonnage("Rayonnage_haut", 1.2, [0.1, 0.6, 1.1, 1.6, 2.1])
rayonnage("Rayonnage_bas", 2.8, [0.1, 0.6, 1.1])
etagere("Etagere_cuisine", 1.44, 0.35)
etagere("Etagere_chambre", 1.4, 0.25)
plan_de_travail()
casque()
cadre_ecran()
cadre_baie()
socle_extincteur()
tablette_outils()
berceau()
provisions()
distributeur()
armoire_froide()
lit()
casier()
table_chambre()
lampe_bureau()
effets()
lavabo()
cadre_miroir()
toilettes()
douche()
radiateur()
pharmacie()
kit()
etabli()
caisse_a_outils()
ratelier()
fret()
SORTIE = os.path.join(RACINE, "prototype-godot", "assets", "objets", "mobilier.glb")
bpy.ops.export_scene.gltf(filepath=SORTIE, export_format="GLB", export_apply=True, export_yup=True)
print("poids", os.path.getsize(SORTIE) // 1024, "ko")
