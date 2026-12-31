"""Néons de la station : assets/objets/neons.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/neons.py -- [image.png]

À lancer depuis la racine du dépôt, puis « --import » et reconstruire les scènes. Avec un nom d'image, rend aussi
une photo de contrôle. Unité : le mètre. Une réglette pend sous z = 0, le plafond, sa longueur suivant X.
L'applique a son origine au mur, tournée vers -Y (+Z dans le jeu). Le jeu remplace les matières d'après leur nom :
voir « objet » dans tools/atelier.gd.
"""
import math
import os
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import Forme, acier, matiere, reflet, rouille, sombre, tole

RACINE = os.getcwd()
LONGUE, COURTE = 1.30, 0.56
# Place des deux tubes sous le caisson.
ECART, BAS, RAYON = 0.052, -0.092, 0.0155


def reglette(nom, longueur, abimee=False):
    f = Forme(nom)
    d = longueur / 2 + 0.045
    # Le caisson, plus étroit en bas, vissé au plafond par deux pattes.
    f.profil([(-0.062, -0.010), (0.062, -0.010), (0.062, -0.040), (0.040, -0.062), (-0.040, -0.062), (-0.062, -0.040)], -d, d, tole())
    for x in (-d * 0.72, d * 0.72):
        f.boite((0.05, 0.17, 0.010), (x, 0, -0.005), acier(), 0.002)
        for y in (-0.074, 0.074):
            f.rond(0.007, (x, y, -0.010), (x, y, -0.014), sombre(), 6)
    # Fentes d'aération et trappe du ballast.
    for i in range(6 if longueur > 1 else 3):
        for cote in (-1, 1):
            f.boite((0.030, 0.003, 0.005), (-0.10 + i * 0.040, cote * 0.0625, -0.026), sombre())
    f.boite((longueur * 0.32, 0.074, 0.006), (d * 0.30, 0, -0.064), tole(), 0.002)
    for x in (-1, 1):
        f.rond(0.005, (d * 0.30 + x * longueur * 0.14, 0, -0.066), (d * 0.30 + x * longueur * 0.14, 0, -0.070), acier(), 6)
    # Deux volets de tôle claire renvoient la lumière. Sur la réglette abîmée, l'un pend.
    volet = [(0.044, -0.058), (0.098, -0.076), (0.126, -0.108), (0.126, -0.118)]
    f.profil(volet, -d, d, reflet(), 0.0022)
    autre = [(-y, z) for y, z in volet]
    if abimee:
        charniere = Matrix.Translation((d, -0.044, -0.058))
        f.profil(autre, -d, d, reflet(), -0.0022, charniere @ Matrix.Rotation(math.radians(-7), 4, "Y") @ Matrix.Rotation(math.radians(16), 4, "X") @ charniere.inverted())
    else:
        f.profil(autre, -d, d, reflet(), -0.0022)
    # Les joues et les douilles.
    joue = [(-0.066, -0.006), (0.066, -0.006), (0.100, -0.060), (0.100, -0.100), (0.084, -0.118), (-0.084, -0.118), (-0.100, -0.100), (-0.100, -0.060)]
    for bout in (-1, 1):
        if abimee and bout < 0:
            f.profil(joue, bout * d, bout * (d + 0.012), rouille(), pose=Matrix.Translation((0, 0, -0.012)) @ Matrix.Rotation(math.radians(9), 4, "X"))
        else:
            f.profil(joue, bout * d, bout * (d + 0.012), tole())
        for y in (-ECART, ECART):
            f.boite((0.024, 0.036, 0.052), (bout * (longueur / 2 + 0.018), y, -0.082), sombre(), 0.004)
            tombe = abimee and bout < 0 and y > 0
            if not tombe:
                f.rond(0.0168, (bout * (longueur / 2 - 0.030), y, BAS), (bout * (longueur / 2 + 0.008), y, BAS), acier(), 14)
    # La gaine qui rejoint le plafond.
    b = -d - 0.012
    f.boite((0.075, 0.075, 0.034), (b - 0.115, 0, -0.017), tole(), 0.004)
    f.fil([(b, 0, -0.036), (b - 0.030, 0, -0.040), (b - 0.060, 0, -0.030), (b - 0.080, 0, -0.022)], 0.010, sombre(), 8)
    if abimee:
        # Les fils pendent du côté ouvert, et le bout du tube tombé reste accroché.
        for k, (y, mat) in enumerate([(0.02, sombre()), (0.036, matiere("fil_rouge", (0.45, 0.05, 0.03)))]):
            x = -d + 0.035
            f.fil([(x, y, -0.060), (x - 0.01, y + 0.01, -0.13 - k * 0.03), (x + 0.02, y + 0.015, -0.19 - k * 0.04), (x + 0.045, y + 0.004, -0.17 - k * 0.05)], 0.0028, mat)
    return f.finir()


def etanche(nom, longueur):
    """Deuxième modèle : bac arrondi, fermé par un capot strié et des grenouillères, comme dans une cale."""
    f = Forme(nom)
    d = longueur / 2 + 0.05
    bac = [(-0.050, -0.004), (0.050, -0.004), (0.074, -0.022), (0.080, -0.050), (0.080, -0.066), (-0.080, -0.066), (-0.080, -0.050), (-0.074, -0.022)]
    f.profil(bac, -d, d, tole())
    f.profil([(-0.086, -0.056), (0.086, -0.056), (0.086, -0.070), (-0.086, -0.070)], -d - 0.006, d + 0.006, sombre())
    for bout in (-1, 1):
        f.profil([(y * 0.93, z * 0.93 - 0.003) for y, z in bac], bout * d, bout * (d + 0.022), tole())
        f.profil([(-0.074, -0.066), (-0.070, -0.104), (-0.046, -0.128), (0.046, -0.128), (0.070, -0.104), (0.074, -0.066)], bout * (d - 0.004), bout * (d + 0.010), sombre())
        for y in (-0.036, 0.036):
            f.boite((0.022, 0.034, 0.046), (bout * (longueur / 2 + 0.016), y, -0.086), sombre(), 0.004)
            f.rond(0.0168, (bout * (longueur / 2 - 0.030), y, BAS), (bout * (longueur / 2 + 0.006), y, BAS), acier(), 14)
        f.rond(0.020, (bout * (d + 0.022), 0, -0.034), (bout * (d + 0.040), 0, -0.034), sombre(), 6)
    f.fil([(-d - 0.036, 0, -0.034), (-d - 0.080, 0, -0.032), (-d - 0.100, 0, -0.016), (-d - 0.104, 0, 0)], 0.009, sombre(), 8)
    for i in range(4 if longueur > 1 else 2):
        x = -d * 0.78 + i * d * (0.52 if longueur > 1 else 1.56)
        for cote in (-1, 1):
            f.boite((0.026, 0.006, 0.050), (x, cote * 0.088, -0.066), acier(), 0.0015)
            f.boite((0.030, 0.012, 0.008), (x, cote * 0.086, -0.044), acier(), 0.0015)
    f.finir()
    c = Forme(nom + "_capot")
    verre = matiere("capot", (0.75, 0.80, 0.76), 0.0, 0.25)
    # Des stries dans la longueur, qui étirent la lumière.
    arc = []
    for i in range(33):
        t = math.pi * i / 32
        r = 1.0 + (0.018 if i % 2 else 0.0)
        arc.append((0.072 * math.cos(t) * r, -0.066 - 0.064 * math.sin(t) ** 0.7 * r))
    c.profil(arc, -d, d, verre, -0.002)
    c.finir()


def rampe(longueur):
    """Troisième modèle : un châssis massif à pans coupés, tubes au fond, lumière tranchée par des lamelles."""
    f = Forme("Rampe")
    d = longueur / 2 + 0.05
    for cote in (-1, 1):
        joue = [(cote * y, z) for y, z in [(0.092, -0.004), (0.150, -0.036), (0.150, -0.076), (0.136, -0.094), (0.116, -0.094), (0.118, -0.076), (0.118, -0.044), (0.080, -0.020)]]
        f.profil(joue, -d, d, tole())
        f.profil([(cote * y, z) for y, z in [(0.1505, -0.058), (0.156, -0.058), (0.156, -0.070), (0.1505, -0.070)]], -d * 0.86, d * 0.86, sombre())
    f.profil([(-0.092, -0.004), (0.092, -0.004), (0.080, -0.022), (-0.080, -0.022)], -d, d, reflet())
    bout_profil = [(-0.092, -0.002), (0.092, -0.002), (0.156, -0.034), (0.156, -0.104), (0.130, -0.142), (-0.130, -0.142), (-0.156, -0.104), (-0.156, -0.034)]
    for bout in (-1, 1):
        f.profil(bout_profil, bout * d, bout * (d + 0.045), matiere("jaune", (0.55, 0.36, 0.05), 0.1, 0.65))
        f.profil([(y * 0.80, z * 0.78 - 0.016) for y, z in bout_profil], bout * (d + 0.045), bout * (d + 0.056), sombre())
        for y in (-0.105, 0.105):
            f.rond(0.008, (bout * (d + 0.045), y, -0.070), (bout * (d + 0.052), y, -0.070), acier(), 6)
        for y in (-ECART, ECART):
            f.boite((0.024, 0.036, 0.060), (bout * (longueur / 2 + 0.020), y, -0.094), sombre(), 0.004)
            f.rond(0.0168, (bout * (longueur / 2 - 0.030), y, -0.106), (bout * (longueur / 2 + 0.010), y, -0.106), acier(), 14)
    nombre = 11
    for i in range(nombre):
        x = -d + 2 * d * (i + 0.5) / nombre
        f.boite((0.0035, 0.226, 0.018), (x, 0, -0.131), sombre(), pose=Matrix.Translation((x, 0, -0.112)) @ Matrix.Rotation(math.radians(18), 4, "Y") @ Matrix.Translation((-x, 0, 0.112)))
    f.rond(0.0035, (-d, 0, -0.138), (d, 0, -0.138), acier(), 6)
    f.finir()


def tube(nom, longueur):
    """Seul objet avec un dépliage utile : U suit la longueur, pour noircir les bouts."""
    f = Forme(nom)
    d = longueur / 2 - 0.028
    f.rond(RAYON, (-d, 0, 0), (d, 0, 0), matiere("tube", (0.9, 0.95, 1.0), 0.0, 0.3, 3.0), 14)
    for face in f.bm.faces:
        for coin in face.loops:
            coin[f.uv].uv = ((coin.vert.co.x + d) / (2 * d), 0.5)
    return f.finir()


def applique():
    """Hublot rond, protégé par deux barreaux."""
    f = Forme("Applique")
    f.rond(0.125, (0, 0, 0), (0, -0.018, 0), tole(), 28)
    f.rond(0.108, (0, -0.018, 0), (0, -0.050, 0), tole(), 28, 0.100)
    for k in range(6):
        t = math.tau * (k + 0.5) / 6
        f.rond(0.007, (0.115 * math.cos(t), -0.018, 0.115 * math.sin(t)), (0.115 * math.cos(t), -0.023, 0.115 * math.sin(t)), acier(), 6)
    for angle in (0, 90):
        tour = Matrix.Rotation(math.radians(angle), 4, "Y")
        f.fil([(0.103, -0.040, 0), (0.094, -0.082, 0), (0.055, -0.104, 0), (-0.055, -0.104, 0), (-0.094, -0.082, 0), (-0.103, -0.040, 0)], 0.0045, sombre(), 8, tour)
    f.finir()
    v = Forme("Applique_verre")
    p = bmesh.new()
    bmesh.ops.create_uvsphere(p, u_segments=24, v_segments=12, radius=0.084)
    bmesh.ops.delete(p, geom=[s for s in p.verts if s.co.y > 0.001], context="VERTS")
    p.transform(Matrix.Translation((0, -0.046, 0)) @ Matrix.Diagonal((1, 0.52, 1, 1)))
    for face in p.faces:
        face.smooth = True
    v._verser(p, matiere("tube", (0.9, 0.95, 1.0)), None)
    for face in v.bm.faces:
        for coin in face.loops:
            coin[v.uv].uv = (0.5, 0.5)
    v.finir()


def photo(chemin):
    """Planche de contrôle : chaque modèle vu d'en dessous."""
    scene = bpy.context.scene
    for nom in ("Etanche", "Etanche_capot", "Rampe"):
        bpy.data.objects[nom].location = (0, 0, 5)
    poses = {"Reglette": (0, 0), "Reglette_abimee": (0, 0.42), "Reglette_courte": (-0.4, -0.40)}
    for o in list(bpy.data.objects):
        if o.name in poses:
            o.location = (*poses[o.name], 0)
    for source, x, y, tombe in (("Tube", 0, 0, 0), ("Tube", 0, 0.42, 1), ("Tube_court", -0.4, -0.40, 0)):
        for cote in (-ECART, ECART):
            t = bpy.data.objects.new("t", bpy.data.objects[source].data)
            scene.collection.objects.link(t)
            t.location = (x, y + cote, BAS)
            if tombe and cote > 0:
                t.location, t.rotation_euler = (x + 0.02, y + cote, BAS - 0.085), (0, math.radians(-8), 0)
    for nom in ("Tube", "Tube_court"):
        bpy.data.objects[nom].location = (0, 0, 5)
    for nom in ("Applique", "Applique_verre"):
        o = bpy.data.objects[nom]
        o.location, o.rotation_euler = (0.45, -0.42, -0.02), (math.radians(90), 0, 0)
    bpy.ops.mesh.primitive_plane_add(size=6)
    bpy.context.object.data.materials.append(matiere("plafond", (0.10, 0.10, 0.09), 0.2, 0.8))
    monde = bpy.data.worlds.new("m")
    scene.world = monde
    monde.use_nodes = True
    monde.node_tree.nodes["Background"].inputs[0].default_value = (0.25, 0.28, 0.3, 1)
    lampe = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA"))
    lampe.data.energy, lampe.data.size, lampe.location = 18, 1.0, (0.8, -1.2, -1.4)
    lampe.rotation_euler = (Vector((0, 0, 0)) - lampe.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(lampe)
    oeil = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    oeil.location = (-0.55, -1.35, -0.95)
    oeil.rotation_euler = (Vector((-0.05, 0.02, -0.06)) - oeil.location).to_track_quat("-Z", "Y").to_euler()
    oeil.data.lens = 38
    scene.collection.objects.link(oeil)
    scene.camera = oeil
    scene.render.resolution_x, scene.render.resolution_y = 1500, 950
    scene.render.engine = next(e.identifier for e in scene.render.bl_rna.properties["engine"].enum_items if "EEVEE" in e.identifier)
    scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    reglette("Reglette", LONGUE)
    reglette("Reglette_abimee", LONGUE, True)
    reglette("Reglette_courte", COURTE)
    tube("Tube", LONGUE)
    tube("Tube_court", COURTE)
    etanche("Etanche", LONGUE)
    etanche("Etanche_court", COURTE)
    rampe(LONGUE)
    applique()
    fichier = os.path.join(RACINE, "prototype-godot", "assets", "objets", "neons.glb")
    bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB")
    print("ÉCRIT", fichier, os.path.getsize(fichier) // 1000, "ko")
    suite = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if suite:
        photo(os.path.abspath(suite[0]))


main()
