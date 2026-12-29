"""Prépare les personnages Microsoft Rocketbox (licence MIT) pour la station, avec Blender.

Refait les tenues (couleurs ternies, crasse, écusson Kessler-Moriyama, marques d'origine effacées), pose les
animations et exporte un fichier .glb par personnage. À lancer depuis la racine du dépôt, un personnage à la fois :

    blender -b --factory-startup --python prototype-godot/tools/personnages.py -- <dossier Rocketbox> <nom> <dossier de travail>

Le dossier Rocketbox contient, pour chaque modèle, « Export » et « Textures », et « Animations ».

Pour un nouveau personnage, après le premier import, passer « gltf/embedded_image_handling » à 2 dans son fichier
.glb.import : Godot garde alors les textures dans le modèle au lieu de les recopier à côté.
"""
import os
import re
import sys

import bpy
import numpy as np

SOURCE, NOM, TRAVAIL = sys.argv[sys.argv.index("--") + 1:]
RACINE = os.getcwd()
SORTIE = os.path.join(RACINE, "prototype-godot", "assets", "personnages")
N = 2048
# Nom -> modèle, préfixe de ses textures.
MODELES = {
    "ouvrier": ("Construction_Male_02", "m101"),
    "livreur": ("Delivery_Male_01", "m112"),
    "pilote": ("Pilot_Male_01", "m150"),
}
# Nom de l'animation -> fichier, images gardées, pas. « -loop » : Godot la joue en boucle.
ANIMATIONS = {
    "attente-loop": ("m_idle_neutral_01.max.fbx", 351, 3),
    "marche-loop": ("m_walk_neutral.max.fbx", 33, 1),
    "assis-loop": ("m_sit_chair_idle_neutral_01.max.fbx", 361, 3),
}
VISAGE = re.compile(r"Eye|Jaw|Lip|Tongue|Mouth|Masseter|Caninus|Cheek|Nose")
hasard = np.random.default_rng(967)


# --- Textures : tableaux (hauteur, largeur, 3), première ligne en haut

def charger(genre):
    image = bpy.data.images.load(os.path.join(SOURCE, MODELES[NOM][0], "Textures", f"{MODELES[NOM][1]}_{genre}.tga"))
    points = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(points)
    return points.reshape(image.size[1], image.size[0], -1)[::-1, :, :3].copy()


def enregistrer(tableau, nom, donnees=False):
    h, l = tableau.shape[:2]
    image = bpy.data.images.new(nom, l, h)
    points = np.ones((h, l, 4), np.float32)
    points[:, :, :3] = np.clip(tableau, 0, 1)[::-1]
    image.pixels.foreach_set(points.ravel())
    image.file_format = "JPEG"
    image.filepath_raw = os.path.join(TRAVAIL, f"{NOM}_{nom}.jpg")
    image.save(quality=90)
    image = bpy.data.images.load(image.filepath_raw)
    image.colorspace_settings.name = "Non-Color" if donnees else "sRGB"
    return image


def bruit(taches):
    """Bruit doux entre 0 et 1, avec environ « taches » taches par côté."""
    total = np.zeros((N, N), np.float32)
    for octave in range(4):
        n = taches * 2 ** octave + 1
        grille = hasard.random((n + 1, n + 1), np.float32)
        x = np.linspace(0, n - 0.001, N)
        i = x.astype(int)
        f = x - i
        f = f * f * (3 - 2 * f)
        haut = grille[i][:, i] * (1 - f) + grille[i][:, i + 1] * f
        bas = grille[i + 1][:, i] * (1 - f) + grille[i + 1][:, i + 1] * f
        total += (haut * (1 - f[:, None]) + bas * f[:, None]) / 2 ** octave
    return (total - total.min()) / (total.max() - total.min())


def marche(x, bas, haut):
    t = np.clip((x - bas) / (haut - bas), 0, 1)
    return t * t * (3 - 2 * t)


def teinte(c):
    """Teinte en degrés, saturation et clarté de chaque point."""
    haut, bas = c.max(2), c.min(2)
    e = np.maximum(haut - bas, 1e-5)
    r, v, b = c[..., 0], c[..., 1], c[..., 2]
    t = np.where(haut == r, (v - b) / e % 6, np.where(haut == v, (b - r) / e + 2, (r - v) / e + 4)) * 60
    return t, (haut - bas) / np.maximum(haut, 1e-5), c @ np.array([0.3, 0.6, 0.1], np.float32)


def reteindre(c, masque, couleur, contraste=1.0):
    """Remplace la couleur d'un tissu en gardant ses plis."""
    clarte = teinte(c)[2]
    milieu = np.median(clarte[masque > 0.5])
    neuf = (np.maximum(clarte / milieu, 0.02) ** contraste)[..., None] * np.array(couleur, np.float32)
    c[:] = c * (1 - masque[..., None]) + neuf * masque[..., None]


def zone(x0, y0, x1, y1):
    """Rectangle, en 1024èmes de la texture."""
    m = np.zeros((N, N), bool)
    m[y0 * 2:y1 * 2, x0 * 2:x1 * 2] = True
    return m


def boucher(c, x0, y0, x1, y1):
    """Efface une marque en reprenant le tissu juste à gauche."""
    l = x1 - x0
    c[y0 * 2:y1 * 2, x0 * 2:x1 * 2] = c[y0 * 2:y1 * 2, (x0 - l) * 2:x0 * 2][:, ::-1]


def ecusson(c, x, y, rayon, sens=1):
    """Écusson rond de Kessler-Moriyama, tiré du logo : centre et rayon en 1024èmes. « sens » : -1 si le tissu
    est dessiné tête en bas."""
    logo = open(os.path.join(RACINE, "docs/moodboard/logo-kessler-moriyama.svg"), encoding="utf-8").read()
    formes = [([tuple(map(float, p.split(","))) for p in points.split()], fond)
              for points, fond in re.findall(r"<polygon points='([^']+)' fill='(#\w+)'", logo)]
    station = logo[logo.index("id='station'"):logo.index("id='nom'")]
    for rx, ry, l, h, fond in re.findall(r"x='([\d.]+)' y='([\d.]+)' width='([\d.]+)' height='([\d.]+)' fill='(#\w+)'", station):
        rx, ry, l, h = float(rx), float(ry), float(l), float(h)
        formes.append(([(rx, ry), (rx + l, ry), (rx + l, ry + h), (rx, ry + h)], fond))
    x, y, rayon = x * 2, y * 2, rayon * 2
    v, u = np.mgrid[y - rayon:y + rayon, x - rayon:x + rayon]
    # Le dessin du logo tient dans un cercle de 100 autour de ce point.
    px, py = 184 + (u - x) * sens / rayon * 108, 106 + (v - y) * sens / rayon * 108
    d = np.hypot(px - 184, py - 106)
    carre = c[y - rayon:y + rayon, x - rayon:x + rayon]
    carre[d < 106] = (0.62, 0.42, 0.12)
    carre[d < 100] = (0.13, 0.15, 0.14)
    for points, fond in formes:
        dedans = np.zeros(px.shape, bool)
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            coupe = (ay > py) != (by > py)
            dedans ^= coupe & (px < (bx - ax) * (py - ay) / (by - ay if by != ay else 1e-9) + ax)
        carre[dedans] = [int(fond[k:k + 2], 16) / 255 * 0.85 for k in (1, 3, 5)]


def salir(c, force):
    """Usure : tissu passé, crasse par plaques, petites taches d'huile. « force » : tableau de 0 à 1."""
    passe = marche(bruit(5), 0.45, 0.85) * 0.22 * force
    gris = teinte(c)[2][..., None] * np.array([1.12, 1.05, 0.9], np.float32) + 0.05
    c[:] = c * (1 - passe[..., None]) + gris * passe[..., None]
    crasse = marche(bruit(7), 0.42, 0.8) * (0.55 + 0.45 * bruit(60)) * 0.62 * force
    c[:] = c * (1 - crasse[..., None]) + c * np.array([0.34, 0.27, 0.19], np.float32) * crasse[..., None]
    huile = marche(bruit(26), 0.7, 0.98) * 0.6 * force
    c[:] = c * (1 - huile[..., None]) + np.array([0.05, 0.045, 0.04], np.float32) * huile[..., None]


def habiller():
    corps, tete = charger("body_color"), charger("head_color")
    relief = charger("body_normal")
    mains = zone(0, 846, 256, 1024) | zone(768, 846, 1024, 1024)
    t, s, clarte = teinte(corps)
    force = np.where(mains, 0.35, 1.0).astype(np.float32)
    if NOM == "ouvrier":
        for marque in [(862, 128, 876, 154), (656, 576, 671, 602)]:
            boucher(corps, *marque)
            boucher(relief, *marque)
        t, s, clarte = teinte(corps)
        bleu = marche(s, 0.25, 0.45) * ((t > 180) & (t < 260))
        reteindre(corps, bleu, (0.40, 0.36, 0.25), 0.9)
        # Le tee-shirt et les chaussures étaient neufs.
        clair = (1 - bleu) * ~mains
        corps[:] = corps * (1 - clair[..., None] * (1 - np.array([0.62, 0.56, 0.47], np.float32)))
        ecusson(corps, 621, 556, 15)
        ecusson(corps, 512, 270, 52, -1)
    elif NOM == "livreur":
        rouge = marche(s, 0.35, 0.55) * ((t < 14) | (t > 340)) * ~mains
        reteindre(corps, rouge, (0.25, 0.185, 0.14), 0.85)
        jean = zone(0, 0, 312, 430) | zone(714, 0, 1024, 430)
        reteindre(corps, jean.astype(np.float32), (0.27, 0.27, 0.22), 0.8)
    else:
        dore = marche(s, 0.35, 0.5) * ((t > 35) & (t < 60)) * (clarte > 0.2) * ~mains
        drap = ((clarte < 0.24) & ~mains & ~zone(220, 870, 800, 1024)).astype(np.float32) * (1 - dore)
        reteindre(corps, drap, (0.21, 0.19, 0.125), 0.7)
        corps[zone(652, 462, 672, 482)] = (0.21, 0.19, 0.125)
        reteindre(corps, dore, (0.50, 0.24, 0.07))
        blanc = (clarte > 0.3) * (s < 0.12) * ~mains
        corps[:] = corps * (1 - blanc[..., None] * (1 - np.array([0.60, 0.54, 0.42], np.float32)))
        # Badge et ailes d'une vraie compagnie aérienne : remplacés par une plaque unie.
        plaque = zone(400, 945, 530, 1024)
        corps[plaque] = (0.22, 0.16, 0.08)
        relief[plaque] = (0.5, 0.5, 1.0)
        casquette = zone(480, 735, 1024, 1024)
        tt, ts, tc = teinte(tete)
        laiton = casquette & (ts > 0.35) & (tc > 0.15)
        reteindre(tete, (casquette & ~laiton).astype(np.float32), (0.17, 0.155, 0.10), 0.7)
        reteindre(tete, laiton.astype(np.float32), (0.36, 0.20, 0.07), 0.6)
    salir(corps, force)
    # Un teint moins rose, un peu de fatigue et de cambouis.
    tete[:] = tete * 0.82 + teinte(tete)[2][..., None] * 0.18 * np.array([1.05, 1.0, 0.92], np.float32)
    yeux = zone(0, 610, 365, 1024)
    tete[yeux] *= 0.72
    salir(tete, np.where(yeux, 0.0, 0.28).astype(np.float32))
    return {"body": (corps, relief, charger("body_specular"), 0.95), "head": (tete, charger("head_normal"), charger("head_specular"), 0.75)}


def matiere(mat, genre, couleur, relief, brillant, mat_max):
    rugueux = np.zeros_like(couleur)
    rugueux[..., 1] = np.clip(mat_max - 0.45 * brillant.max(2), 0.3, 1.0)
    mat.use_nodes = True
    noeuds, liens = mat.node_tree.nodes, mat.node_tree.links
    noeuds.clear()
    sortie, peau = noeuds.new("ShaderNodeOutputMaterial"), noeuds.new("ShaderNodeBsdfPrincipled")
    liens.new(peau.outputs[0], sortie.inputs[0])

    def image(tableau, nom, donnees):
        noeud = noeuds.new("ShaderNodeTexImage")
        noeud.image = enregistrer(tableau, f"{genre}_{nom}", donnees)
        return noeud.outputs[0]

    liens.new(image(couleur, "couleur", False), peau.inputs["Base Color"])
    normale = noeuds.new("ShaderNodeNormalMap")
    liens.new(image(relief, "relief", True), normale.inputs["Color"])
    liens.new(normale.outputs[0], peau.inputs["Normal"])
    canaux = noeuds.new("ShaderNodeSeparateColor")
    liens.new(image(rugueux, "rugueux", True), canaux.inputs[0])
    liens.new(canaux.outputs[1], peau.inputs["Roughness"])
    liens.new(canaux.outputs[2], peau.inputs["Metallic"])


# --- Animations

def importer(fichier):
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=fichier)
    return [o for o in bpy.data.objects if o not in avant]


def animer(perso, nom, fichier, images, pas):
    """Recopie l'orientation de chaque os, car la pose de repos n'est pas tout à fait la même."""
    dossier = next(d for d, _, f in os.walk(os.path.join(SOURCE, "Animations")) if fichier in f)
    objets = importer(os.path.join(dossier, fichier))
    source = next(o for o in objets if o.type == "ARMATURE")
    os_corps = [b for b in perso.data.bones if not VISAGE.search(b.name)]
    repos = {b.name: ((b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local).to_quaternion() for b in os_corps}
    scene = bpy.context.scene
    trajet = {}
    for image in (1, images):
        scene.frame_set(image)
        trajet[image] = source.matrix_world.translation.copy()
    action = bpy.data.actions.new(nom)
    perso.animation_data_create().action = action
    precedent = {}
    for image in range(1, images + 1, pas):
        scene.frame_set(image)
        lieu, sens, _ = source.matrix_world.decompose()
        # On avance dans le jeu, pas dans l'animation : la marche se fait sur place.
        part = (image - 1) / (images - 1)
        avance = trajet[1].lerp(trajet[images], part) if nom.startswith("marche") else trajet[1]
        perso.location = (lieu.x - avance.x, lieu.y - avance.y, lieu.z)
        perso.rotation_mode = "QUATERNION"
        perso.rotation_quaternion = sens
        perso.keyframe_insert("location", frame=image)
        perso.keyframe_insert("rotation_quaternion", frame=image)
        poses = {}
        for b in os_corps:
            voulu = source.pose.bones[b.name].matrix.to_quaternion()
            parent = poses[b.parent.name] if b.parent else None
            depart = parent @ repos[b.name] if parent else repos[b.name]
            tour = depart.inverted() @ voulu
            if b.name in precedent:
                tour.make_compatible(precedent[b.name])
            precedent[b.name] = tour
            poses[b.name] = voulu
            articulation = perso.pose.bones[b.name]
            articulation.rotation_mode = "QUATERNION"
            articulation.rotation_quaternion = tour
            articulation.keyframe_insert("rotation_quaternion", frame=image)
    case = perso.animation_data.action_slot
    perso.animation_data.action = None
    piste = perso.animation_data.nla_tracks.new()
    piste.name = nom
    bande = piste.strips.new(nom, 1, action)
    bande.action_slot = case
    piste.mute = True
    for o in objets:
        bpy.data.objects.remove(o)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    os.makedirs(SORTIE, exist_ok=True)
    os.makedirs(TRAVAIL, exist_ok=True)
    modele = MODELES[NOM][0]
    objets = importer(os.path.join(SOURCE, modele, "Export", modele + ".fbx"))
    perso = next(o for o in objets if o.type == "ARMATURE")
    corps = next(o for o in objets if o.type == "MESH")
    perso.animation_data_clear()
    for o in objets:
        if o.type == "EMPTY":
            bpy.data.objects.remove(o)
    # Pas de casque de chantier dans l'espace.
    casque = [i for i, m in enumerate(corps.data.materials) if "helmet" in m.name]
    if casque:
        import bmesh
        maillage = bmesh.new()
        maillage.from_mesh(corps.data)
        bmesh.ops.delete(maillage, geom=[f for f in maillage.faces if f.material_index in casque], context="FACES")
        maillage.to_mesh(corps.data)
        maillage.free()
        for i in reversed(casque):
            corps.data.materials.pop(index=i)
    textures = habiller()
    for mat in corps.data.materials:
        genre = mat.name.split("_")[1]
        matiere(mat, genre, *textures[genre])
    for nom, (fichier, images, pas) in ANIMATIONS.items():
        animer(perso, nom, fichier, images, pas)
    for piste in perso.animation_data.nla_tracks:
        piste.mute = False
    fichier = os.path.join(SORTIE, NOM + ".glb")
    bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB", export_animation_mode="NLA_TRACKS",
        export_image_format="JPEG", export_image_quality=88, export_force_sampling=False, export_optimize_animation_size=True)
    print("ÉCRIT", fichier, round(os.path.getsize(fichier) / 1e6, 1), "Mo")


main()
