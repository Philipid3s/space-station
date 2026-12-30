"""Textures des tenues, teintées dans le jeu (shaders/personnage_corps.gdshader).

    blender -b --factory-startup --python prototype-godot/tools/personnages/tenues.py -- <dossier Rocketbox> <homme|femme> <tenue>...

- couleur_<tenue>.jpg : le tissu et la peau divisés par leur couleur moyenne, à moitié ; le reste en vraie couleur.
- masque_<tenue>.jpg : rouge, la peau ; vert, le haut ; bleu, le bas.
- relief_<tenue>.jpg : relief en rouge et vert, rugosité en bleu.

Les marques d'origine (badges, étiquettes, dessins) sont effacées. « uniforme » est celui de Kessler-Moriyama.
"""
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *

SOURCE, SEXE, *VOULUES = arguments()
hasard = np.random.default_rng(967)
LOGO = open(os.path.join(RACINE, "docs/moodboard/logo-kessler-moriyama.svg"), encoding="utf-8").read()
MAINS_HOMME = [(0, 858, 250, 1024), (774, 858, 1024, 1024)]
MAINS_FEMME = [(0, 0, 215, 258), (809, 0, 1024, 258)]


def zones(rectangles):
    m = np.zeros((N, N), bool)
    for r in rectangles:
        m |= zone(*r)
    return m


def rapiecer(images, rect, dx, dy):
    """Recouvre un rectangle avec le tissu pris un peu plus loin, sans couture."""
    m = flou(zone(*rect), 3)
    for k in range(len(images)):
        images[k] = fondre(images[k], np.roll(images[k], (-dy * 2, -dx * 2), (0, 1)), m, 5)


def reteindre(c, masque, couleur, contraste=1.0):
    l = clarte(c)
    milieu = np.median(l[masque > 0.5])
    neuf = (np.maximum(l / milieu, 0.02) ** contraste)[..., None] * np.array(couleur, np.float32)
    return c * (1 - masque[..., None]) + neuf * masque[..., None]


# --- Logo

def formes_du_logo():
    formes = [([tuple(map(float, p.split(","))) for p in points.split()], fond)
        for points, fond in re.findall(r"<polygon points='([^']+)' fill='(#\w+)'", LOGO)]
    station = LOGO[LOGO.index("id='station'"):LOGO.index("id='nom'")]
    for rx, ry, l, h, fond in re.findall(r"x='([\d.]+)' y='([\d.]+)' width='([\d.]+)' height='([\d.]+)' fill='(#\w+)'", station):
        rx, ry, l, h = float(rx), float(ry), float(l), float(h)
        formes.append(([(rx, ry), (rx + l, ry), (rx + l, ry + h), (rx, ry + h)], fond))
    return formes


def rgb(hexa, force=1.0):
    return np.array([int(hexa[k:k + 2], 16) / 255 * force for k in (1, 3, 5)], np.float32)


def ecusson(c, fixe, x, y, rayon, sens=1, fond=True):
    """Logo de Kessler-Moriyama, centre et rayon en 1024èmes. « sens » : -1 si le tissu est dessiné tête en bas."""
    x, y, r = int(x * 2), int(y * 2), int(rayon * 2)
    v, u = np.mgrid[y - r:y + r, x - r:x + r].astype(np.float32)
    # Le dessin du logo tient dans un cercle de 100 autour de ce point.
    px, py = 184 + (u - x) * sens / r * 108, 106 + (v - y) * sens / r * 108
    d = np.hypot(px - 184, py - 106)
    carre, pose = c[y - r:y + r, x - r:x + r], fixe[y - r:y + r, x - r:x + r]
    pli = np.clip(clarte(carre) / 0.5, 0.6, 1.25)[..., None]
    neuf, m = carre.copy(), np.zeros(d.shape, np.float32)
    if fond:
        neuf[d < 106], neuf[d < 100] = rgb("#e3b02c", 0.75), rgb("#2b3230", 0.8)
        m[d < 106] = 1
    for points, couleur in formes_du_logo():
        dedans = np.zeros(px.shape, bool)
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            if ay != by:
                dedans ^= ((ay > py) != (by > py)) & (px < (bx - ax) * (py - ay) / (by - ay) + ax)
        neuf[dedans] = rgb(couleur, 0.85)
        m[dedans] = 1
    carre[:] = carre * (1 - m[..., None]) + neuf * pli * m[..., None]
    pose[:] = np.maximum(pose, m)


def nom_de_la_compagnie(c, fixe, x, y, largeur, sens=1, couleur="#ddd8c4", trait=3.6):
    """KESSLER-MORIYAMA en toutes lettres, avec le tracé du logo ; x et y : centre."""
    lignes = [[tuple(map(float, p.split(","))) for p in pts.split()]
        for pts in re.findall(r"<polyline points='([^']+)'", LOGO[LOGO.index("id='nom'"):])]
    # Le « O » est un rectangle vide.
    for rx, ry, l, h in re.findall(r"<rect x='([\d.]+)' y='([\d.]+)' width='([\d.]+)' height='([\d.]+)' stroke=", LOGO[LOGO.index("id='nom'"):]):
        a, b = (float(rx), float(ry)), (float(rx) + float(l), float(ry) + float(h))
        lignes.append([a, (b[0], a[1]), b, (a[0], b[1]), a])
    tous = np.array([p for l in lignes for p in l])
    x0, x1, y0, y1 = tous[:, 0].min(), tous[:, 0].max(), tous[:, 1].min(), tous[:, 1].max()
    e = largeur * 2 / (x1 - x0)
    h, l = int((y1 - y0 + 8) * e / 2) + 1, int(largeur) + 4
    cx, cy = int(x * 2), int(y * 2)
    v, u = np.mgrid[cy - h:cy + h, cx - l:cx + l].astype(np.float32)
    px, py = (x0 + x1) / 2 + (u - cx) * sens / e, (y0 + y1) / 2 + (v - cy) * sens / e
    d = np.full(px.shape, 99.0, np.float32)
    for ligne in lignes:
        for (ax, ay), (bx, by) in zip(ligne, ligne[1:]):
            t = np.clip(((px - ax) * (bx - ax) + (py - ay) * (by - ay)) / max((bx - ax) ** 2 + (by - ay) ** 2, 1e-6), 0, 1)
            d = np.minimum(d, np.hypot(px - ax - t * (bx - ax), py - ay - t * (by - ay)))
    m = marche(d, trait / 2 + 0.6 / e, trait / 2 - 0.4 / e)
    carre, pose = c[cy - h:cy + h, cx - l:cx + l], fixe[cy - h:cy + h, cx - l:cx + l]
    carre[:] = carre * (1 - m[..., None]) + rgb(couleur, 0.85) * m[..., None]
    pose[:] = np.maximum(pose, m)


def ecusson_de_fret(c, fixe, x, y, rayon, motif, sens=1):
    """Écusson d'une petite compagnie de transport : des formes simples, sans texte."""
    x, y, r = int(x * 2), int(y * 2), int(rayon * 2)
    v, u = np.mgrid[y - r:y + r, x - r:x + r].astype(np.float32)
    a, b = (u - x) * sens / r, (v - y) * sens / r
    d = np.hypot(a, b)
    fond, encre = {"planete": ((0.10, 0.17, 0.26), (0.72, 0.52, 0.24)), "fleche": ((0.45, 0.16, 0.08), (0.75, 0.70, 0.58)),
        "barres": ((0.60, 0.44, 0.12), (0.10, 0.10, 0.09))}[motif]
    if motif == "planete":
        dessin = (np.hypot(a, b) < 0.42) | (np.abs(np.hypot(a * 0.95 + b * 0.3, (b - a * 0.3) * 3.2) - 0.8) < 0.09)
    elif motif == "fleche":
        dessin = (np.abs(a) < (b + 0.62) * 0.55) & (b < 0.5) & ~((np.abs(a) < (b + 0.1) * 0.6) & (b > -0.1))
    else:
        dessin = (np.abs(a) < 0.62) & (np.mod(b + 0.62, 0.42) < 0.24) & (np.abs(b) < 0.62)
    carre, pose = c[y - r:y + r, x - r:x + r], fixe[y - r:y + r, x - r:x + r]
    neuf = np.where(dessin[..., None], np.array(encre), np.where((d > 0.88)[..., None], np.array(encre), np.array(fond)))
    m = (d < 0.98).astype(np.float32)
    carre[:] = carre * (1 - m[..., None]) + neuf * m[..., None]
    pose[:] = np.maximum(pose, m)


# --- Tenues : modèle, peau, haut, bas, retouches

def bleu(t, s, l):
    return marche(s, 0.3, 0.5) * ((t > 190) & (t < 250))


def tenue(nom):
    """Renvoie couleur, relief, brillance, masques de la peau, du haut et du bas, et zones à ne pas teinter."""
    origine = {"uniforme": "Construction_Male_03", "combinaison": "Construction_Male_03", "veste": "Construction_Male_02",
        "salopette": "Construction_Male_04", "carreaux": "Delivery_Male_01", "chemise": "Wood_Male_01", "blouson": "Gardener_Male_01",
        "cuir": "Female_Adult_04", "maillot": "Female_Adult_08", "parka": "Medical_Female_03",
        "gilet": "Male_Adult_05" if SEXE == "homme" else "Construction_Female_01"}[nom]
    c = lire_image(SOURCE, origine, "*_body_color*.tga")[..., :3]
    r = lire_image(SOURCE, origine, "*_body_normal.tga")[..., :3]
    b = lire_image(SOURCE, origine, "*_body_specular.tga")[..., :3].max(2)
    t, s, l = teinte(c)
    plein = np.ones((N, N), bool)
    fixe = np.zeros((N, N), np.float32)
    peau = zones(MAINS_HOMME if SEXE == "homme" else MAINS_FEMME)
    couleur_de_peau = (t > 4) & (t < 32) & (s > 0.15) & (s < 0.7) & (l > 0.4)
    jambes_h = zone(0, 0, 316, 440) | zone(708, 0, 1024, 440)
    if nom in ("uniforme", "combinaison"):
        images = [c, r]
        rapiecer(images, (464, 626, 484, 656), -30, 0)
        rapiecer(images, (885, 120, 904, 150), -30, 0)
        c, r = images
        autre = lire_image(SOURCE, "Construction_Male_02", "*_body_color.tga")[..., :3]
        relief_autre = lire_image(SOURCE, "Construction_Male_02", "*_body_normal.tga")[..., :3]
        c[peau], r[peau] = autre[peau], relief_autre[peau]
        t, s, l = teinte(c)
        tissu = bleu(t, s, l) * ~peau
        haut, bas = tissu * ~jambes_h, tissu * jambes_h
        clair = (s < 0.2) & (l > 0.12) & zone(320, 0, 710, 900) & (tissu < 0.5) & ~zone(490, 520, 535, 740)
        c[clair] *= np.array([0.55, 0.52, 0.46], np.float32)
    elif nom == "veste":
        images = [c, r]
        rapiecer(images, (858, 124, 880, 158), -30, 0)
        rapiecer(images, (652, 572, 675, 606), -30, 0)
        c, r = images
        t, s, l = teinte(c)
        tissu = bleu(t, s, l) * ~peau
        haut, bas = tissu * ~jambes_h, tissu * jambes_h
        chaussures = zone(230, 730, 330, 1024) | zone(694, 730, 794, 1024)
        haut *= ~chaussures
        clair = (s < 0.35) & (tissu < 0.5) & ~peau
        c[clair] *= np.array([0.6, 0.55, 0.46], np.float32)
    elif nom == "salopette":
        rouge = flou(((t < 14) | (t > 346)) & (s > 0.65) & ~peau, 2) > 0.1
        c[rouge] = flou_dans(c, ~rouge & (l > 0.02), 4)[rouge]
        t, s, l = teinte(c)
        bras = zone(0, 590, 330, 1024) | zone(694, 590, 1024, 1024)
        peau = bras & (flou(couleur_de_peau, 2) > 0.5) & ~zone(210, 850, 820, 1024)
        peau |= zones(MAINS_HOMME) & ~zone(225, 720, 800, 1024)
        bas = bleu(t, s, l) * ~peau
        haut = ((s < 0.28) & (l > 0.25)).astype(np.float32) * ~peau * (1 - bas) * ~zone(230, 800, 800, 1024)
    elif nom == "gilet" and SEXE == "homme":
        haut = marche(s, 0.22, 0.34) * ((t > 24) & (t < 48)) * (l > 0.33) * zone(286, 0, 738, 770)
        bas = jambes_h.astype(np.float32) * zone(0, 0, 1024, 432)
    elif nom == "carreaux":
        haut = ((marche(s, 0.35, 0.55) * ((t < 16) | (t > 340))) > 0.3).astype(np.float32) * ~peau
        # Le tartan entier se teinte, lignes sombres et claires comprises.
        haut = np.maximum(haut, (zone(335, 0, 690, 800) | zone(0, 440, 330, 860) | zone(694, 440, 1024, 860)) * 1.0) * ~peau * ~zone(255, 745, 335, 1024) * ~zone(690, 745, 770, 1024) * ~zone(320, 800, 704, 1024)
        bas = (zone(0, 0, 316, 430) | zone(712, 0, 1024, 430)).astype(np.float32)
    elif nom == "chemise":
        bas = (zone(0, 26, 310, 435) | zone(712, 26, 1024, 435)) * (1 - marche(s, 0.55, 0.7) * ((t < 30) | (t > 340)))
        haut = (zone(335, 0, 690, 735) | zone(0, 440, 330, 850) | zone(694, 440, 1024, 850)).astype(np.float32) * ~peau
        haut *= ~((t < 40) & (s > 0.35)) & ~zone(230, 760, 335, 1024) & ~zone(690, 760, 794, 1024)
    elif nom == "blouson":
        images = [c, r]
        rapiecer(images, (646, 574, 668, 608), -34, 0)
        rapiecer(images, (858, 126, 880, 158), -30, 0)
        c, r = images
        t, s, l = teinte(c)
        # Bottes de caoutchouc jaunes et gants verts : du noir et du cuir.
        bottes = (((t > 32) & (t < 55) & (s > 0.55) & (l > 0.3)) | zone(20, 356, 260, 472) | zone(766, 356, 1004, 472)).astype(np.float32)
        bottes = np.clip(flou(bottes, 2) * 1.6, 0, 1) * ~peau
        c = reteindre(c, bottes, (0.075, 0.07, 0.065), 1.3)
        c = reteindre(c, peau.astype(np.float32), (0.27, 0.17, 0.10), 1.2)
        peau = np.zeros((N, N), bool)
        tissu = ((t > 12) & (t < 45) & (s > 0.25) & (l < 0.32) & (l > 0.02)).astype(np.float32) * (1 - bottes)
        tissu = np.clip(flou(tissu, 3) * 1.8 - 0.3, 0, 1) * (1 - bottes) * ~zones(MAINS_HOMME) * ~zone(230, 700, 330, 1024) * ~zone(690, 700, 790, 1024)
        haut, bas = tissu * ~zone(0, 0, 316, 360) * ~zone(708, 0, 1024, 360), tissu * (zone(0, 0, 316, 360) | zone(708, 0, 1024, 360))
        clair = (s < 0.18) & (l > 0.2) & zone(320, 400, 710, 850)
        c[clair] *= np.array([0.5, 0.46, 0.40], np.float32)
    elif nom == "gilet":
        images = [c, r]
        rapiecer(images, (862, 120, 884, 154), -30, 0)
        c, r = images
        c[zone(508, 902, 545, 924)] = (0.03, 0.04, 0.04)
        t, s, l = teinte(c)
        mains = zone(0, 816, 250, 1024) | zone(774, 816, 1024, 1024)
        c = reteindre(c, mains.astype(np.float32), (0.24, 0.16, 0.10), 0.7)
        haut = marche(s, 0.35, 0.55) * ((t > 38) & (t < 62)) * (l > 0.3) * ~mains
        haut = np.clip(flou(haut, 1) * 1.3, 0, 1) * zone(280, 0, 744, 760)
        bas = bleu(t, s, l)
        peau = np.zeros((N, N), bool)
        clair = (s < 0.2) & (l > 0.12) & (zone(330, 710, 706, 810) | zone(440, 0, 590, 64))
        c[clair] *= np.array([0.5, 0.46, 0.40], np.float32)
    elif nom == "cuir":
        peau = (peau | zone(455, 462, 570, 545)) & (flou(couleur_de_peau, 2) > 0.4)
        argent = zone(0, 238, 152, 320) | zone(920, 230, 1024, 320)
        peau &= ~argent
        haut = ((t < 22) & (s > 0.3) & (l > 0.02)).astype(np.float32) * ~peau * (zone(0, 80, 1024, 770) | zone(280, 830, 745, 1024)) * ~zone(150, 130, 330, 290) * ~zone(690, 130, 870, 290)
        haut = np.clip(flou(haut, 2) * 1.5 - 0.2, 0, 1) * ~peau
        bas = (zone(0, 578, 318, 912) | zone(706, 578, 1024, 912)).astype(np.float32)
    elif nom == "maillot":
        images = [c, r]
        rapiecer(images, (440, 490, 580, 632), 0, 146)
        c, r = images
        t, s, l = teinte(c)
        l_ = l
        peau = (peau | zone(0, 275, 348, 535) | zone(672, 275, 1024, 535)) & (flou((t > 4) & (t < 32) & (s > 0.12) & (l > 0.4), 2) > 0.5)
        haut = zone(345, 0, 680, 770).astype(np.float32) * ~peau
        bas = ((zone(0, 600, 345, 1024) | zone(680, 600, 1024, 1024)) & ~((t < 30) & (s > 0.45))).astype(np.float32)
    elif nom == "parka":
        images = [c, r]
        rapiecer(images, (398, 286, 618, 346), 0, -66)
        rapiecer(images, (563, 494, 614, 558), -62, 0)
        rapiecer(images, (848, 520, 902, 588), 50, 60)
        c, r = images
        t, s, l = teinte(c)
        peau = zone(0, 822, 262, 1024) | zone(762, 822, 1024, 1024)
        peau &= flou(l > 0.35, 2) > 0.5
        tissu = np.maximum(marche(s, 0.35, 0.55) * ((t > 205) & (t < 250)), zone(838, 512, 912, 562) | zone(555, 488, 622, 562)) * ~peau
        jambes = zone(0, 0, 310, 462) | zone(714, 0, 1024, 462)
        haut, bas = tissu * ~jambes, tissu * jambes
        bandes = (s < 0.15) & (l > 0.35) & ~peau
        c[bandes] *= np.array([0.62, 0.60, 0.54], np.float32)
        c[zone(326, 826, 700, 850) & ~(tissu > 0.5)] *= 0.4
    else:
        peau = (peau | zone(0, 240, 430, 560) | zone(594, 240, 1024, 560) | zone(430, 318, 594, 560)) & (flou((t > 4) & (t < 34) & (s > 0.15) & (l > 0.38), 2) > 0.5)
        haut = ((s < 0.09) & (l > 0.2)).astype(np.float32) * zone(340, 0, 690, 838) * ~peau
        haut = np.clip(flou(haut, 2) * 1.4, 0, 1) * ~peau
        bas = (zone(0, 530, 332, 1024) | zone(694, 530, 1024, 1024)).astype(np.float32)
    return c, r, b, peau.astype(np.float32), haut.astype(np.float32), bas.astype(np.float32), fixe


def uniforme(c, haut, fixe):
    """Combinaison Kessler-Moriyama : empiècement d'épaules rouge brique, liserés, logo sur la poche et dans le dos."""
    milieu = np.median(clarte(c)[haut > 0.5])
    pli = (clarte(c) / milieu)[..., None]
    rouge, creme, jaune = rgb("#b8432f", 0.62), rgb("#ddd8c4", 0.72), rgb("#e3b02c", 0.66)

    def bande(m, couleur):
        m = (m * (haut > 0.4)).astype(np.float32)
        c[:] = c * (1 - m[..., None]) + couleur * pli * m[..., None]
        fixe[:] = np.maximum(fixe, m)
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / 2
    col = polygone([(458, 548), (460, 470), (480, 450), (545, 450), (565, 470), (567, 548)])
    torse = (x > 330) & (x < 692) & ~col
    bande(torse & (y > 398) & (y < 546), rouge)
    bande(torse & (y > 391) & (y < 397), creme)
    bande(torse & (y > 547) & (y < 552), creme)
    manche = (x < 332) | (x > 692)
    # La couture de l'épaule est en arc : la bande la suit.
    arc = y - 0.0022 * np.minimum(np.abs(x - 150), np.abs(x - 874)) ** 2
    bande(manche & (y > 440) & (arc < 512), rouge)
    bande(manche & (y > 440) & (arc > 512) & (arc < 518), creme)
    bande(manche & (y > 440) & (y < 850) & (arc > 526) & (arc < 538), jaune)
    bande(manche & (y > 800) & (y < 850), rouge * 0.55)
    # Ceinture et bas de jambe plus sombres, comme renforcés.
    bande((x > 330) & (x < 692) & (y > 722) & (y < 742), rouge * 0.55)
    return c


def salir(c, force, tissu):
    """Usure : tissu passé, crasse par plaques, petites taches d'huile."""
    f = force[..., None]
    passe = (marche(bruit(hasard, 5), 0.45, 0.85) * 0.18)[..., None] * f
    gris = clarte(c)[..., None] * np.array([1.10, 1.04, 0.92], np.float32) + 0.03
    c = c * (1 - passe) + gris * passe
    crasse = (marche(bruit(hasard, 7), 0.45, 0.85) * (0.55 + 0.45 * bruit(hasard, 60)) * 0.5)[..., None] * f
    c = c * (1 - crasse) + c * np.array([0.42, 0.34, 0.25], np.float32) * crasse
    huile = (marche(bruit(hasard, 26), 0.74, 0.99) * 0.55)[..., None] * f
    return c * (1 - huile) + np.array([0.05, 0.045, 0.04], np.float32) * huile


def main(nom):
    c, r, b, peau, haut, bas, fixe = tenue(nom)
    if nom == "uniforme":
        c = uniforme(c, haut, fixe)
        ecusson(c, fixe, 579, 610, 21)
        ecusson(c, fixe, 512, 318, 62, -1, False)
        nom_de_la_compagnie(c, fixe, 512, 238, 150, -1, trait=4.2)
        nom_de_la_compagnie(c, fixe, 444, 584, 52, trait=4.6)
        # Écusson sur la manche gauche.
        ecusson(c, fixe, 874, 610, 26)
    elif nom == "combinaison":
        ecusson_de_fret(c, fixe, 579, 606, 19, "planete")
        ecusson_de_fret(c, fixe, 512, 330, 58, "planete", -1)
    elif nom == "parka":
        ecusson_de_fret(c, fixe, 588, 526, 21, "fleche")
        ecusson_de_fret(c, fixe, 875, 552, 23, "fleche")
    elif nom == "blouson":
        ecusson_de_fret(c, fixe, 640, 540, 16, "barres")
    elif nom == "salopette":
        ecusson_de_fret(c, fixe, 512, 690, 17, "barres")
    elif nom == "veste":
        ecusson_de_fret(c, fixe, 625, 556, 17, "fleche")
    haut, bas = haut * (1 - fixe), bas * (1 - fixe)
    sortie = c.copy()
    for m, haute in ((peau, False), (haut, True), (bas, True)):
        if (m > 0.5).sum() < 100:
            continue
        if haute:
            l = clarte(c)
            milieu = np.median(l[m > 0.5])
            ratio = np.repeat(np.clip(l / milieu, 0, 2.2)[..., None], 3, 2) * 0.5
        else:
            ratio = c / np.median(c[m > 0.5], 0) * 0.5
        sortie = sortie * (1 - m[..., None]) + ratio * m[..., None]
    propre = np.maximum(haut, bas)
    reste = np.clip(1 - propre - peau - fixe, 0, 1)
    sortie = sortie * (1 - reste[..., None]) + sortie * np.array([0.86, 0.82, 0.76], np.float32) * reste[..., None]
    sortie = salir(sortie, np.where(peau > 0.5, 0.25, 0.9).astype(np.float32), propre)
    rugueux = np.clip(0.97 - 0.5 * b, 0.3, 1.0)
    dossier = f"{SORTIE}/{SEXE}"
    # Le joueur voit ses manches et ses mains de près : son uniforme garde plus de détail.
    fin = nom == "uniforme"
    ecrire_image(sortie, f"{dossier}/couleur_{nom}.jpg", 2048 if fin else 1024, 84 if fin else 88)
    ecrire_image(np.dstack([peau, haut, bas]), f"{dossier}/masque_{nom}.jpg", 1024 if fin else 512, 90)
    ecrire_image(np.dstack([r[..., 0], r[..., 1], rugueux]), f"{dossier}/relief_{nom}.jpg", 1024, 84)


for voulue in VOULUES:
    main(voulue)
