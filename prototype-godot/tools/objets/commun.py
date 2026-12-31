"""Outils communs aux objets de la station faits dans Blender : matières et pièces simples.

Le jeu remplace les matières d'après leur nom : voir « objet » dans tools/atelier.gd.
"""
import math

import bpy
import bmesh
from mathutils import Matrix, Vector

MATIERES = {}


def matiere(nom, couleur, metal=0.0, rugueux=0.6, lueur=0.0):
    if nom not in MATIERES:
        m = bpy.data.materials.new(nom)
        m.use_nodes = True
        p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        p.inputs["Base Color"].default_value = (*couleur, 1)
        p.inputs["Metallic"].default_value = metal
        p.inputs["Roughness"].default_value = rugueux
        if lueur:
            p.inputs["Emission Color"].default_value = (*couleur, 1)
            p.inputs["Emission Strength"].default_value = lueur
        MATIERES[nom] = m
    return MATIERES[nom]


def tole():
    return matiere("caisson", (0.40, 0.38, 0.31), 0.3, 0.55)


def reflet():
    return matiere("reflecteur", (0.62, 0.62, 0.56), 0.1, 0.45)


def sombre():
    return matiere("sombre", (0.05, 0.05, 0.05), 0.2, 0.6)


def acier():
    return matiere("inox", (0.5, 0.5, 0.48), 0.85, 0.35)


def rouille():
    return matiere("rouille", (0.23, 0.10, 0.045), 0.3, 0.85)


class Forme:
    """Un objet fait de plusieurs pièces, chacune avec sa matière."""

    def __init__(self, nom):
        self.nom, self.bm, self.matieres = nom, bmesh.new(), []
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def _verser(self, piece, mat, pose, moule=0.0):
        """« moule » : arrondit les arêtes vives, comme une pièce moulée."""
        if moule:
            vives = [e for e in piece.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > 0.5]
            bmesh.ops.bevel(piece, geom=vives, offset=moule, segments=2, affect="EDGES", profile=0.5, clamp_overlap=True)
        if mat not in self.matieres:
            self.matieres.append(mat)
        if pose is not None:
            piece.transform(pose)
        for f in piece.faces:
            f.material_index = self.matieres.index(mat)
        maille = bpy.data.meshes.new("piece")
        piece.to_mesh(maille)
        piece.free()
        self.bm.from_mesh(maille)
        bpy.data.meshes.remove(maille)

    def boite(self, taille, centre, mat, chanfrein=0.0, pose=None):
        p = bmesh.new()
        bmesh.ops.create_cube(p, size=1.0)
        p.transform(Matrix.Translation(centre) @ Matrix.Diagonal((*taille, 1)))
        if chanfrein:
            bmesh.ops.bevel(p, geom=p.edges[:], offset=chanfrein, segments=2, affect="EDGES", profile=0.5)
        self._verser(p, mat, pose)

    def profil(self, points, x0, x1, mat, epais=0.0, pose=None, moule=0.0):
        """Profil (y, z) tiré de x0 à x1. Fermé, ou tôle ouverte de cette épaisseur."""
        p = bmesh.new()
        if epais:
            dessous = []
            for i, (y, z) in enumerate(points):
                a, b = Vector(points[max(i - 1, 0)]), Vector(points[min(i + 1, len(points) - 1)])
                n = (b - a).normalized()
                dessous.append((y - n.y * epais, z + n.x * epais))
            points = list(points) + dessous[::-1]
        a = [p.verts.new((x0, y, z)) for y, z in points]
        b = [p.verts.new((x1, y, z)) for y, z in points]
        n = len(points)
        for i in range(n):
            p.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        for bout in (a[::-1], b):
            f = p.faces.new(bout)
            if not moule:
                bmesh.ops.triangulate(p, faces=[f])
        bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
        self._verser(p, mat, pose, moule)

    def rond(self, rayon, bout_a, bout_b, mat, cotes=12, rayon_b=None, pose=None):
        a, b = Vector(bout_a), Vector(bout_b)
        p = bmesh.new()
        bmesh.ops.create_cone(p, cap_ends=True, segments=cotes, radius1=rayon, radius2=rayon if rayon_b is None else rayon_b,
            depth=(b - a).length)
        p.transform(Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4())
        for f in p.faces:
            f.smooth = len(f.verts) == 4
        self._verser(p, mat, pose)

    def fil(self, chemin, rayon, mat, cotes=6, pose=None):
        points = [Vector(c) for c in chemin]
        for a, b in zip(points, points[1:]):
            self.rond(rayon, a, b, mat, cotes, pose=pose)
        for c in points[1:-1]:
            p = bmesh.new()
            bmesh.ops.create_uvsphere(p, u_segments=cotes, v_segments=4, radius=rayon)
            p.transform(Matrix.Translation(c))
            for f in p.faces:
                f.smooth = True
            self._verser(p, mat, pose)

    def tour(self, profil, mat, cotes=40, ferme=True, pose=None):
        """Profil (rayon, z) qui tourne autour de Z. « ferme » : le dernier point rejoint le premier."""
        p = bmesh.new()
        n = len(profil)
        anneaux = [[p.verts.new((r * math.cos(math.tau * k / cotes), r * math.sin(math.tau * k / cotes), z)) for r, z in profil] for k in range(cotes)]
        for k in range(cotes):
            a, b = anneaux[k], anneaux[(k + 1) % cotes]
            for i in range(n if ferme else n - 1):
                p.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
        bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
        self._verser(p, mat, pose)

    def cadre(self, dehors, dedans, z0, z1, mat, pose=None, moule=0.0, ouvert=False):
        """Plaque percée : deux contours du même nombre de points, le même départ et le même sens. « ouvert » : une
        arche, dont le dernier point ne rejoint pas le premier."""
        p = bmesh.new()
        n = len(dehors)
        coins = [[p.verts.new((x, y, z)) for x, y in contour] for contour, z in ((dehors, z0), (dehors, z1), (dedans, z1), (dedans, z0))]
        for a, b in zip(coins, coins[1:] + coins[:1]):
            for k in range(n - 1 if ouvert else n):
                p.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
        if ouvert:
            for k in (0, n - 1):
                p.faces.new([rang[k] for rang in coins])
        bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
        self._verser(p, mat, pose, moule)

    def souple(self, passages, rayon, mat, cotes=8, pas=0.05, anneaux=0.0, pose=None):
        """Câble ou gaine qui passe par ces points en courbe. « anneaux » : relief d'une gaine annelée."""
        c = [Vector(q) for q in passages]
        c = [c[0] * 2 - c[1]] + c + [c[-1] * 2 - c[-2]]
        points = []
        for k in range(1, len(c) - 2):
            nombre = max(2, round((c[k + 1] - c[k]).length / pas))
            for i in range(nombre):
                t = i / nombre
                points.append(0.5 * (2 * c[k] + (c[k + 1] - c[k - 1]) * t + (2 * c[k - 1] - 5 * c[k] + 4 * c[k + 1] - c[k + 2]) * t ** 2
                    + (3 * c[k] - c[k - 1] - 3 * c[k + 1] + c[k + 2]) * t ** 3))
        points.append(c[-2])
        p = bmesh.new()
        rangs, haut = [], Vector((0, 0, 1))
        for i, q in enumerate(points):
            sens = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            if abs(sens.dot(haut)) > 0.95:
                haut = Vector((1, 0, 0)) if abs(sens.x) < 0.9 else Vector((0, 1, 0))
            u = sens.cross(haut).normalized()
            haut = u.cross(sens).normalized()
            r = rayon * (1.0 + (anneaux if i % 2 else 0.0))
            rangs.append([p.verts.new(q + (u * math.cos(math.tau * k / cotes) + haut * math.sin(math.tau * k / cotes)) * r) for k in range(cotes)])
        for a, b in zip(rangs, rangs[1:]):
            for k in range(cotes):
                p.faces.new((a[k], a[(k + 1) % cotes], b[(k + 1) % cotes], b[k])).smooth = not anneaux
        p.faces.new(rangs[0])
        p.faces.new(rangs[-1])
        bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
        self._verser(p, mat, pose)

    def pale(self, angle, r0, r1, corde0, corde1, calage0, calage1, mat, epais=0.004, fleche=0.0):
        """Pale vrillée, du moyeu (r0) au bout (r1). « calage » : inclinaison en degrés. « fleche » : recul du bout."""
        p = bmesh.new()
        sections = []
        for i in range(7):
            t = i / 6
            r, corde = r0 + (r1 - r0) * t, corde0 + (corde1 - corde0) * t
            cale = math.radians(calage0 + (calage1 - calage0) * t)
            points = []
            for u, bombe in ((-0.5, 0), (-0.2, 0.9), (0.15, 1.0), (0.5, 0)):
                points.append((u, bombe * 0.10 * corde + epais / 2))
            for u, bombe in ((0.5, 0), (0.15, 1.0), (-0.2, 0.9), (-0.5, 0)):
                points.append((u, bombe * 0.10 * corde - epais / 2))
            sections.append([p.verts.new((r, u * corde * math.cos(cale) - h * math.sin(cale) + fleche * t * t, u * corde * math.sin(cale) + h * math.cos(cale)))
                for u, h in points])
        for a, b in zip(sections, sections[1:]):
            for k in range(8):
                p.faces.new((a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k]))
        p.faces.new(sections[0])
        p.faces.new(sections[-1][::-1])
        bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
        self._verser(p, mat, Matrix.Rotation(math.radians(angle), 4, "Z"))

    def finir(self):
        maille = bpy.data.meshes.new(self.nom)
        self.bm.to_mesh(maille)
        self.bm.free()
        for m in self.matieres:
            maille.materials.append(m)
        o = bpy.data.objects.new(self.nom, maille)
        bpy.context.scene.collection.objects.link(o)
        print("%-18s %5d triangles" % (self.nom, sum(len(f.vertices) - 2 for f in maille.polygons)))
        return o
