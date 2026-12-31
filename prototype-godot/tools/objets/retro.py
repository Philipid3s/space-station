"""Modèles de Poly Haven choisis par Julien, adaptés à la station : assets/objets/retro.glb.

    blender -b --factory-startup --python prototype-godot/tools/objets/retro.py -- <dossier>

Le dossier contient les modèles d'origine en glTF 1K, un sous-dossier par modèle, à prendre sur polyhaven.com
(licence CC0, liste dans CREDITS.md). Ils ne sont pas dans le dépôt. Ce que le script change : les marques et les
autocollants sont effacés, les antennes et les fils retirés, les formes allégées, la caméra repeinte aux couleurs de la
compagnie, et l'encadrement du téléviseur devient un cadre d'écran, étiré par Atelier.cadre_tele.
"""
import os
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

SOURCE = sys.argv[sys.argv.index("--") + 1]
RACINE = os.getcwd()


def charger(nom):
    """Un modèle d'origine, en un seul objet posé à plat."""
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SOURCE, nom, nom + ".gltf"))
    neufs = [o for o in bpy.data.objects if o not in avant]
    formes = [o for o in neufs if o.type == "MESH"]
    bm = bmesh.new()
    matieres = []
    for o in formes:
        o.data.transform(o.matrix_world)
        for i, m in enumerate(o.data.materials):
            if m not in matieres:
                matieres.append(m)
        rangs = [matieres.index(m) for m in o.data.materials]
        n = len(bm.faces)
        bm.from_mesh(o.data)
        bm.faces.ensure_lookup_table()
        for f in bm.faces[n:]:
            f.material_index = rangs[f.material_index]
    maille = bpy.data.meshes.new(nom)
    bm.to_mesh(maille)
    bm.free()
    for m in matieres:
        maille.materials.append(m)
    for o in neufs:
        bpy.data.objects.remove(o)
    objet = bpy.data.objects.new(nom, maille)
    bpy.context.scene.collection.objects.link(objet)
    return objet


def morceaux(bm):
    """Les pièces séparées d'un modèle : leurs sommets et leur boîte."""
    vus = set()
    for v in bm.verts:
        if v in vus:
            continue
        pile, piece = [v], []
        vus.add(v)
        while pile:
            a = pile.pop()
            piece.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in vus:
                    vus.add(b)
                    pile.append(b)
        bas = Vector([min(p.co[i] for p in piece) for i in range(3)])
        haut = Vector([max(p.co[i] for p in piece) for i in range(3)])
        yield piece, bas, haut


def modifier(objet, geste):
    bm = bmesh.new()
    bm.from_mesh(objet.data)
    # Le glTF coupe les sommets aux bords des textures : on les recolle pour retrouver les pièces.
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.00002)
    geste(bm)
    bm.to_mesh(objet.data)
    bm.free()


def retirer(objet, test):
    def geste(bm):
        partis = [v for piece, bas, haut in morceaux(bm) if test(bas, haut) for v in piece]
        print("RETIRE", objet.name, len(partis), "sommets")
        bmesh.ops.delete(bm, geom=partis, context="VERTS")
    modifier(objet, geste)


def alleger(objet, part):
    m = objet.modifiers.new("allege", "DECIMATE")
    m.ratio = part
    bpy.context.view_layer.objects.active = objet
    bpy.ops.object.modifier_apply(modifier=m.name)


def images(matiere):
    return {im.name: im for n in matiere.node_tree.nodes if n.type == "TEX_IMAGE" for im in [n.image]}


def pixels(image):
    p = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
    image.pixels.foreach_get(p)
    return p.reshape(image.size[1], image.size[0], 4)


def rendre(image, p):
    image.pixels.foreach_set(p.ravel())
    image.update()
    image.pack()


def empreinte(objet, bas, haut, rang=None):
    """Les points de la texture dont la surface tombe dans cette boîte."""
    m = objet.data
    m.calc_loop_triangles()
    uv = m.uv_layers[0].data
    image = next(iter(images(m.materials[rang or 0]).values()))
    l, h = image.size
    masque = np.zeros((h, l), dtype=bool)
    for t in m.loop_triangles:
        if rang is not None and t.material_index != rang:
            continue
        s = np.array([m.vertices[i].co for i in t.vertices])
        if (s.min(0) > haut).any() or (s.max(0) < bas).any():
            continue
        c = np.array([uv[i].uv for i in t.loops]) * (l, h)
        x0, y0 = np.floor(c.min(0)).astype(int)
        x1, y1 = np.ceil(c.max(0)).astype(int)
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        a, b, d = c
        aire = (b[0] - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (b[1] - a[1])
        if abs(aire) < 1e-9:
            continue
        v = ((gx - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (gy - a[1])) / aire
        w = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / aire
        u = 1 - v - w
        dedans = (u > -0.02) & (v > -0.02) & (w > -0.02)
        p = u[..., None] * s[0] + v[..., None] * s[1] + w[..., None] * s[2]
        dedans &= ((p >= bas) & (p <= haut)).all(-1)
        masque[(gy[dedans].astype(int)) % h, (gx[dedans].astype(int)) % l] = True
    return masque


def effacer(objet, bas, haut, rang=None):
    """Efface un dessin : dans cette boîte, chaque image prend sa teinte la plus courante."""
    masque = empreinte(objet, np.array(bas), np.array(haut), rang)
    print("EFFACE", objet.name, int(masque.sum()), "points")
    for im in images(objet.data.materials[rang or 0]).values():
        p = pixels(im)
        # Le fond autour du dessin, plus sombre que lui : la moitié basse des teintes.
        zone = p[masque]
        clarte = zone[:, :3].sum(1)
        fond = np.median(zone[clarte <= np.median(clarte)], axis=0) if "nor" not in im.name else np.array([0.5, 0.5, 1.0, 1.0])
        grain = np.random.default_rng(1).normal(0, 0.008, (len(zone), 1))
        p[masque] = np.clip(fond + grain * np.array([1, 1, 1, 0]), 0, 1)
        rendre(im, p)


def couleur(matiere):
    return next(im for nom, im in images(matiere).items() if "diff" in nom)


def exporter(objet, nom, taille=512):
    # Arêtes vives franches, le reste lisse.
    bm = bmesh.new()
    bm.from_mesh(objet.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.00002)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0.0) < 0.6
    bm.to_mesh(objet.data)
    bm.free()
    if "custom_normal" in objet.data.attributes:
        objet.data.attributes.remove(objet.data.attributes["custom_normal"])
    objet.name = nom
    objet.data.name = nom
    for m in objet.data.materials:
        for im in images(m).values():
            if im.size[0] > taille:
                im.scale(taille, taille)
                im.pack()
    print("PIECE", nom, sum(len(p.vertices) - 2 for p in objet.data.polygons), [round(v, 3) for v in objet.dimensions])


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Radiocassette : sans antenne ni autocollants.
    o = charger("boombox")
    retirer(o, lambda bas, haut: haut.z > 0.34 or (bas.y > 0.045 and haut.y > 0.062 and haut.x - bas.x < 0.35 and bas.z > 0.22))
    effacer(o, (0.355, -0.2, 0.1), (0.4, 0.2, 0.3), 0)
    effacer(o, (0.12, -0.2, 0.262), (0.4, 0.2, 0.275), 0)
    effacer(o, (-0.135, -0.2, 0.152), (-0.05, -0.05, 0.172), 0)
    alleger(o, 0.55)
    exporter(o, "Boombox")

    # Lecteur de cassettes : sans antenne ni marque.
    o = charger("cassette_player")
    retirer(o, lambda bas, haut: haut.z > 0.122 and haut.x - bas.x < 0.03)
    for rang in range(len(o.data.materials)):
        if "body" in o.data.materials[rang].name or "flap" in o.data.materials[rang].name:
            effacer(o, (-0.055, -0.06, 0.016), (0.02, -0.02, 0.0245), rang)
    exporter(o, "Lecteur_cassettes")

    # Four : sans marque, sans fil ni prise.
    o = charger("vintage_microwave")
    retirer(o, lambda bas, haut: bas.z > 0.47 or haut.x > 0.51)
    effacer(o, (-0.42, -0.5, 0.035), (-0.18, -0.3, 0.075), 0)
    alleger(o, 0.5)
    exporter(o, "Micro_ondes")

    o = charger("retro_multimeter")
    alleger(o, 0.4)
    exporter(o, "Multimetre")

    o = charger("vintage_spacecraft_instrument")
    alleger(o, 0.4)
    exporter(o, "Instrument")

    exporter(charger("fire_alarm"), "Alarme_feu")

    o = charger("worn_metal_rack")
    alleger(o, 0.55)
    exporter(o, "Rack_use")

    # Caméra : beige de la compagnie, une bande orange, la crasse d'origine gardée. Le bras et la tête sont séparés,
    # pour incliner l'une sans l'autre.
    o = charger("security_camera_01")
    im = couleur(o.data.materials[0])
    p = pixels(im)
    gris = p[..., :3].mean(-1, keepdims=True)
    gris = np.clip(gris / np.percentile(gris, 90), 0, 1.15)
    p[..., :3] = np.clip(gris ** 1.5 * np.array([0.70, 0.60, 0.42]), 0, 1)
    bande = empreinte(o, np.array([-1, -0.06, 0.11]), np.array([1, 0.0, 0.3]), 0)
    p[bande, :3] = np.clip(gris[bande] ** 1.5 * np.array([0.72, 0.24, 0.05]), 0, 1)
    rendre(im, p)
    alleger(o, 0.3)
    bras = o.copy()
    bras.data = o.data.copy()
    bpy.context.scene.collection.objects.link(bras)
    PIVOT = Vector((0, 0.06, 0.075))
    retirer(o, lambda bas, haut: (bas.z + haut.z) / 2 < PIVOT.z)
    retirer(bras, lambda bas, haut: (bas.z + haut.z) / 2 >= PIVOT.z)
    for piece in (o, bras):
        piece.data.transform(Matrix.Translation(-PIVOT))
    exporter(o, "Camera_tete")
    exporter(bras, "Camera_bras")

    # Encadrement du téléviseur : la façade seule, son verre ôté, centrée sur l'écran. Une version garde les boutons ;
    # l'autre est symétrique, faite de sa moitié gauche.
    MILIEU, BAS, FOND = -0.0575, 0.062, -0.15
    for nom in ("Cadre_tele_boutons", "Cadre_tele"):
        o = charger("Television_01")
        effacer(o, (0.15, -0.3, 0.395), (0.3, -0.15, 0.45), 0)

        def geste(bm, entier=nom == "Cadre_tele_boutons"):
            def couper(point, normale):
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=point, plane_no=normale, clear_outer=True)
            couper((0, 0, BAS), (0, 0, -1))
            couper((0, FOND, 0), (0, 1, 0))
            verre = [f for f in bm.faces if all(abs(v.co.x - MILIEU) < 0.1985 and 0.108 < v.co.z < 0.402 for v in f.verts)
                and f.normal.y < -0.8 and f.calc_center_median().y > -0.195]
            print("VERRE", len(verre))
            bmesh.ops.delete(bm, geom=verre, context="FACES")
            if not entier:
                couper((MILIEU, 0, 0), (1, 0, 0))
            bmesh.ops.translate(bm, verts=bm.verts[:], vec=(-MILIEU, -FOND, -0.2555))
            if not entier:
                double = bmesh.ops.duplicate(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:])["geom"]
                bmesh.ops.scale(bm, verts=[g for g in double if isinstance(g, bmesh.types.BMVert)], vec=(-1, 1, 1))
                bmesh.ops.reverse_faces(bm, faces=[g for g in double if isinstance(g, bmesh.types.BMFace)])
        modifier(o, geste)
        exporter(o, nom)

    for o in bpy.data.objects:
        o.select_set(True)
    fichier = os.path.join(RACINE, "prototype-godot", "assets", "objets", "retro.glb")
    bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88, export_apply=True)
    print("poids", os.path.getsize(fichier) // 1024, "ko")


main()
