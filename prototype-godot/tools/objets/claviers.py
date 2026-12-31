"""Claviers mécaniques à l'ancienne, pour mobilier.py : châssis beige en coin, touches hautes et creusées, lettres gravées,
touches de fonction en biais, grille d'aération et cordon en spirale.

Repère : X vers la droite, Y vers le mur, posé sur Z = 0. Les lettres viennent de la police des écrans, tools/police.py.
"""
import ast
import math
import os

import bmesh
from mathutils import Matrix, Vector

from commun import Forme, acier, matiere

PAS = 0.0235
RANGS = 5
# Du fond vers l'avant : hauteur des touches, et leur pente. Le creux d'une rangée à l'autre suit les doigts.
HAUTEURS = (0.0165, 0.0150, 0.0138, 0.0142, 0.0146)
PENTES = (13, 8, 2, -4, -7)
# Rangées : largeur de chaque touche et ce qui y est gravé. « : » : teinte foncée, « ! » : touche orange, vide : la place
# de la touche Entrée, None : le châssis.
LETTRES = [
    [(1, "!ECH")] + [(1, c) for c in "1234567890°+"] + [(2, ":EFFACE")],
    [(1.5, ":TAB")] + [(1, c) for c in "AZERTYUIOP("] + [(1.25, ")"), (1.25, "")],
    [(1.75, ":CTRL")] + [(1, c) for c in "QSDFGHJKLM%*"] + [(1.25, "")],
    [(1.25, ":MAJ")] + [(1, c) for c in "<WXCVBN,;:!"] + [(2.75, ":MAJ")],
    [(1.5, None), (1.75, ":ALT"), (8.25, " "), (1.75, ":VERR"), (1.75, None)],
]
FLECHES = [[(1.5, ":AIDE"), (1.5, ":ANNUL")], [(1, ":INS"), (1, "^"), (1, ":DEB")], [(1, "<"), (1, "v"), (1, ">")]]
PAVE = [[(1, ":("), (1, ":)"), (1, ":/"), (1, ":*")], [(1, "7"), (1, "8"), (1, "9"), (1, ":-")], [(1, "4"), (1, "5"), (1, "6"), (1, ":+")],
    [(1, "1"), (1, "2"), (1, "3"), (1, None)], [(2, "0"), (1, "."), (1, None)]]


def _glyphes():
    source = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "police.py"), encoding="utf-8").read()
    for n in ast.parse(source).body:
        if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") == "GLYPHES":
            return ast.literal_eval(n.value)


GLYPHES = _glyphes()
GLYPHES["^"] = "..... ..#.. .###. #.#.# ..#.. ..#.. ....."
GLYPHES["v"] = "..... ..#.. ..#.. #.#.# .###. ..#.. ....."


def beige():
    return matiere("plastique", (0.50, 0.46, 0.36), 0.0, 0.55)


def creme():
    return matiere("touche", (0.62, 0.58, 0.46), 0.0, 0.5)


def grise():
    return matiere("touche_grise", (0.36, 0.33, 0.26), 0.0, 0.5)


def orange():
    return matiere("touche_orange", (0.62, 0.22, 0.06), 0.0, 0.5)


def encre():
    return matiere("encre", (0.03, 0.03, 0.028), 0.0, 0.7)


def fond():
    return matiere("gomme", (0.02, 0.02, 0.02), 0.0, 0.4)


def touche(f, x, y, z, large, prof, haut, pente, mat, texte, pose, creuse=True):
    """Une touche : jupe évasée, dessus incliné et creusé, comme moulée. « texte » : gravé en haut à gauche."""
    tan = math.tan(math.radians(pente))
    a, avant, arriere = large / 2 - 0.0034, -prof / 2 + 0.0040, prof / 2 - 0.0022

    def dessus(px, py):
        u = min(1.0, abs(px) / a)
        # Une longue touche n'est pas creuse, la barre d'espace est même un peu bombée.
        creux = 0.0013 * (1 - u * u) if creuse else -0.0009 * (1 - (py / avant) ** 2)
        return haut + py * tan - creux

    p = bmesh.new()
    bas = [p.verts.new((x + s * large / 2, y + t * prof / 2, z)) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    n = 5 if creuse else 2
    colonnes = [-a + 2 * a * k / (n - 1) for k in range(n)]
    lignes = [avant, arriere] if creuse else [avant, 0.0, arriere]
    grille = [[p.verts.new((x + c, y + l, z + dessus(c, l))) for c in colonnes] for l in lignes]
    for r in range(len(lignes) - 1):
        for k in range(n - 1):
            p.faces.new((grille[r][k], grille[r][k + 1], grille[r + 1][k + 1], grille[r + 1][k])).smooth = True
    p.faces.new([bas[0], bas[1]] + grille[0][::-1])
    p.faces.new([bas[2], bas[3]] + grille[-1])
    p.faces.new([bas[1], bas[2]] + [l[-1] for l in lignes_inverses(grille)])
    p.faces.new([bas[3], bas[0]] + [l[0] for l in grille])
    f._verser(p, mat, pose)
    if texte in ("", " "):
        return
    # Lettres seules en grand, mots en petit : au moins un carré de marge tout autour.
    cote = 0.00115 if len(texte) == 1 else min(0.00072, (2 * a - 0.002) / (len(texte) * 6))
    p = bmesh.new()
    x0, y0 = -a + 0.0016, arriere - 0.0012
    for i, lettre in enumerate(texte):
        for r, rang in enumerate(GLYPHES[lettre].split()[:7]):
            c = 0
            while c < 5:
                fin = c
                while fin < 5 and rang[fin] == "#":
                    fin += 1
                if fin > c:
                    g, d = x0 + (i * 6 + c) * cote, x0 + (i * 6 + fin) * cote
                    h, b = y0 - r * cote, y0 - (r + 1) * cote
                    p.faces.new([p.verts.new((x + px, y + py, z + dessus(px, py) + 0.0003)) for px, py in ((g, b), (d, b), (d, h), (g, h))])
                c = max(fin, c + 1)
    f._verser(p, encre(), pose)


def lignes_inverses(grille):
    return grille[::-1]


def bloc(f, rangees, x0, y0, z, pose, premier=0):
    """Un groupe de touches : « x0, y0 », son coin du fond à gauche. Chaque rangée a son lit sombre."""
    for r, rangee in enumerate(rangees):
        x, cy = x0, y0 - (r + 0.5) * PAS
        pleines = [(sum(t[0] for t in rangee[:k]), t[0]) for k, t in enumerate(rangee) if t[1] is not None]
        g, d = x0 + pleines[0][0] * PAS, x0 + (pleines[-1][0] + pleines[-1][1]) * PAS
        f.boite((d - g + 0.004, PAS + 0.004, 0.0016), ((g + d) / 2, cy, z), fond(), pose=pose)
        for large, texte in rangee:
            l = large * PAS
            if texte:
                mat = grise() if texte[:1] == ":" and len(texte) > 1 else orange() if texte[:1] == "!" and len(texte) > 1 else creme()
                if len(texte) > 1:
                    texte = texte[1:]
                touche(f, x + l / 2, cy, z + 0.002, l - 0.0016, PAS - 0.0016, HAUTEURS[r + premier], PENTES[r + premier], mat, texte, pose, large < 4)
            x += l


def clavier(nom, complet=True, cordon=True):
    """« complet » : avec les flèches, le pavé de chiffres et la grille d'aération."""
    f = Forme(nom)
    marge = 0.016
    large = 2 * marge + PAS * (15 + (0.5 + 3 + 0.5 + 4 if complet else 0))
    touches = RANGS * PAS
    avant = -(touches + 0.075) / 2 if not complet else -(touches + 0.155) / 2
    y1 = avant + 0.014 + touches          # fond des touches
    y2 = y1 + 0.036                       # fond des touches de fonction
    y3 = y2 + (0.082 if complet else 0.012)
    pente = math.radians(5.5)
    haut = lambda y: 0.017 + (y - avant) * math.tan(pente)
    # Châssis en deux demi-coques, avec le joint entre les deux.
    f.profil([(avant + 0.004, 0.0), (avant, 0.004), (avant, 0.0085), (y3, 0.0085), (y3, 0.0)], -large / 2 + 0.002, large / 2 - 0.002, grise(), moule=0.0015)
    marche = 0.007 if complet else 0.0
    profil = [(avant, 0.0098), (avant + 0.001, haut(avant)), (y2, haut(y2))]
    if marche:
        profil += [(y2 + 0.005, haut(y2) + marche), (y3 - 0.004, haut(y3) + marche * 0.6)]
    profil += [(y3, haut(y3) - 0.002), (y3, 0.0098)]
    f.profil(profil, -large / 2, large / 2, beige(), moule=0.003)
    f.boite((large - 0.006, y3 - avant - 0.006, 0.002), (0, (avant + y3) / 2, 0.0092), fond())
    plan = Matrix.Translation((0, avant, haut(avant))) @ Matrix.Rotation(pente, 4, "X") @ Matrix.Translation((0, -avant, 0))
    x0 = -large / 2 + marge
    bloc(f, LETTRES, x0, y1, 0.0, plan)
    # Touche Entrée : une seule pièce sur deux rangées, par-dessus les deux emplacements laissés vides.
    entree(f, x0 + 13.75 * PAS, y1 - 3 * PAS, 1.25 * PAS, plan)
    if complet:
        x1 = x0 + 15.5 * PAS
        bloc(f, FLECHES, x1, y1, 0.0, plan)
        x2 = x1 + 3.5 * PAS
        bloc(f, PAVE, x2, y1, 0.0, plan)
        entree(f, x2 + 3 * PAS, y1 - 5 * PAS, PAS, plan, 3)
    # Touches de fonction, en biais, dans leur gouttière.
    nombre, fx = (10 if complet else 8), x0 + 0.012
    pas = 0.0415
    f.boite((nombre * pas + 0.018, 0.021, 0.0016), (fx + nombre * pas / 2 + 0.002, y1 + 0.018, 0.0), fond(), pose=plan)
    for k in range(nombre):
        biais(f, fx + k * pas, y1 + 0.009, pas - 0.0016, 0.018, 0.0075, 0.011, orange() if k == nombre - 1 else grise(), plan)
    # Plaque de marque vide et voyant éteint.
    fin = fx + nombre * pas + 0.02
    if complet:
        f.boite((0.075, 0.013, 0.0016), (large / 2 - marge - 0.045, y1 + 0.018, 0.0006), acier(), pose=plan)
        f.boite((0.016, 0.005, 0.0024), (large / 2 - marge - 0.094, y1 + 0.018, 0.0), orange(), pose=plan)
        nervures(f, -large / 2 + 0.03, large / 2 - 0.03, y2 + 0.012, y3 - 0.01, haut(y2) + marche + 0.0015)
    else:
        f.boite((0.012, 0.005, 0.0024), (min(fin, large / 2 - 0.016), y1 + 0.018, 0.0), orange(), pose=plan)
    for s in (-1, 1):
        for y in (avant + 0.007, ):
            f.rond(0.0022, (s * (large / 2 - 0.008), y, haut(y) - 0.001), (s * (large / 2 - 0.008), y, haut(y) + 0.0006), acier(), 8)
    if cordon:
        spirale(f, Vector((large / 2 - 0.05, y3, 0.012)))
    return f.finir()


def entree(f, x, y, large, pose, rang=1):
    """Haute de deux rangées, orange. « y » : son bord avant."""
    touche(f, x + large / 2, y + PAS, 0.0034 - 0.0014, large - 0.0016, 2 * PAS - 0.0016, HAUTEURS[rang] + 0.0006, 3, orange(), "", pose)


def biais(f, x, y, large, prof, decale, haut, mat, pose):
    """Touche en parallélogramme."""
    p = bmesh.new()
    def rang(retrait, z):
        return [p.verts.new((x + a, y + b, z)) for a, b in ((retrait, retrait), (large - retrait, retrait),
            (large + decale - retrait, prof - retrait), (decale + retrait, prof - retrait))]
    bas, milieu, sommet = rang(0.0, 0.0), rang(0.0004, haut - 0.0018), rang(0.0018, haut)
    for a, b in ((bas, milieu), (milieu, sommet)):
        for i in range(4):
            p.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]))
    p.faces.new(sommet)
    f._verser(p, mat, pose)


def nervures(f, x0, x1, y0, y1, z):
    """Grille d'aération : des lames en biais sur un fond sombre."""
    f.boite((x1 - x0, y1 - y0, 0.0012), ((x0 + x1) / 2, (y0 + y1) / 2, z), fond())
    p = bmesh.new()
    glisse, l, h = 0.026, 0.0052, 0.0042
    x = x0 - glisse
    while x + l <= x1:
        # Aux deux bouts, la lame s'arrête au bord du cadre.
        bouts = [max(0.0, (x0 - x) / glisse), min(1.0, (x1 - l - x) / glisse)]
        x += 0.0102
        if bouts[1] - bouts[0] < 0.05:
            continue
        a = [p.verts.new((x - 0.0102 + dx, y0 + (y1 - y0) * t, z + dz)) for t, d in ((t, glisse * t) for t in bouts) for dx, dz in ((d, 0), (d + l * 0.2, h), (d + l * 0.8, h), (d + l, 0))]
        for i in range(3):
            p.faces.new((a[i + 1], a[i], a[i + 4], a[i + 5]))
        p.faces.new((a[0], a[1], a[2], a[3]))
        p.faces.new((a[7], a[6], a[5], a[4]))
    bmesh.ops.recalc_face_normals(p, faces=p.faces[:])
    f._verser(p, beige(), None)


def spirale(f, depart):
    """Cordon en spirale, comme celui d'un vieux téléphone, jusqu'à une prise ronde dans le pupitre."""
    f.rond(0.0065, depart, depart + Vector((0, 0.012, 0)), fond(), 10)
    chemin = [depart + Vector((0, 0.012, 0)), depart + Vector((-0.004, 0.026, -0.003))]
    tours, points = 13, 7
    a, b = depart + Vector((-0.012, 0.034, -0.003)), depart + Vector((-0.105, 0.05, -0.004))
    axe = (b - a).normalized()
    u = axe.cross(Vector((0, 0, 1))).normalized()
    v = u.cross(axe)
    for k in range(tours * points + 1):
        t, w = k / (tours * points), math.tau * k / points
        chemin.append(a.lerp(b, t) + (u * math.cos(w) + v * math.sin(w)) * 0.0062)
    chemin += [b + Vector((-0.012, 0.0, 0.004)), b + Vector((-0.022, 0.0, 0.002))]
    f.souple(chemin, 0.0019, fond(), 5, 1.0)
    prise = b + Vector((-0.03, 0.0, -0.008))
    f.rond(0.012, prise, prise + Vector((0, 0, 0.003)), acier(), 14)
    f.rond(0.008, prise, prise + Vector((0, 0, 0.012)), fond(), 12)
    f.rond(0.0045, prise + Vector((0, 0, 0.008)), b + Vector((-0.02, 0.0, 0.003)), fond(), 8)
