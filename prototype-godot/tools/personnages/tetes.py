"""Textures des têtes, en couches qui se combinent dans le jeu (shaders/personnage_tete.gdshader).

    blender -b --factory-startup --python prototype-godot/tools/personnages/tetes.py -- <dossier Rocketbox> <homme|femme|commun>

- peau_<visage>.jpg : la peau divisée par sa couleur moyenne, à moitié. Le jeu la multiplie par le teint voulu.
- relief_<visage>.jpg : son relief en rouge et vert, sa rugosité en bleu.
- cheveux_<coiffure>.jpg : rouge, mèches ; vert, où il y a des cheveux ; bleu, où il y a du tissu.
- relief_cheveux_<coiffure>.jpg, meches_<coiffure>.webp : relief, et mèches découpées dans la transparence.
- commun : barbes, zones de la barbe, cicatrices, taches et tatouages.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *

SOURCE, PARTIE = arguments()[:2]
hasard = np.random.default_rng(967)

BAS = polygone([(0, 610), (165, 630), (365, 760), (365, 1024), (0, 1024)])  # Bouche et yeux.
VISAGE = flou(polygone(miroir([(512, 205), (430, 212), (372, 240), (352, 300), (350, 370), (366, 430), (410, 480), (470, 505), (512, 510)])), 5)
BAS_VISAGE = flou(polygone(miroir([(512, 372), (470, 372), (440, 385), (400, 370), (300, 330), (285, 420), (300, 500), (400, 590), (512, 610)])), 4)
CRANE = flou(polygone(miroir([(512, 0), (0, 0), (0, 440), (190, 470), (215, 290), (300, 262), (345, 235), (400, 205), (512, 200)])), 5)

# Contour de l'implantation des cheveux (moitié gauche), et force du tri par couleur.
IMPLANTATION = {
    "homme": {
        "massif": ([(512, 60), (430, 130), (350, 170), (345, 250), (330, 330), (290, 300), (200, 300), (190, 400), (120, 460), (0, 330), (0, 0), (512, 0)], 0.0),
        "sombre": ([(512, 85), (470, 110), (400, 135), (350, 200), (335, 335), (280, 300), (215, 330), (170, 440), (0, 460), (0, 0), (512, 0)], 1.0),
        "jeune": ([(512, 135), (400, 150), (360, 230), (325, 335), (280, 310), (215, 320), (170, 450), (0, 440), (0, 0), (512, 0)], 0.8),
        "ancien": ([(512, 100), (470, 135), (340, 150), (345, 260), (330, 340), (280, 300), (210, 320), (175, 425), (0, 425), (0, 0), (512, 0)], 1.0),
        "creuse": ([(512, 170), (400, 210), (330, 300), (300, 350), (200, 350), (180, 480), (0, 460), (0, 0), (512, 0)], 1.0),
        "mat": ([(512, 170), (350, 170), (335, 330), (280, 310), (215, 330), (180, 470), (0, 480), (0, 0), (512, 0)], 1.0),
    },
    "femme": {
        "ronde": ([(512, 80), (440, 130), (380, 240), (330, 350), (250, 345), (180, 420), (150, 520), (0, 540), (0, 0), (512, 0)], 0.8),
        "nette": ([(512, 110), (400, 130), (320, 190), (300, 300), (210, 270), (150, 350), (60, 480), (0, 480), (0, 0), (512, 0)], 0.9),
        "fine": (None, 1.0),
        "franche": ([(512, 150), (400, 170), (350, 230), (320, 330), (215, 330), (180, 430), (120, 520), (0, 520), (0, 0), (512, 0)], 1.0),
        "douce": (None, 1.0),
    },
}


def couleur_peau(c):
    nez = c[620:760, 850:1200].reshape(-1, 3)
    return np.median(nez, 0)


def dans_le_patron(c):
    """Partie dessinée de la texture ; le reste est noir."""
    plein = flou(clarte(c) > 0.004, 2) > 0.98
    return plein


def aplanir(c, masque, niveaux, force):
    """Retire les grandes ombres peintes, comme celle d'un casque de chantier."""
    grand = flou_dans(c, dans_le_patron(c), niveaux)
    milieu = np.median(grand[masque > 0.5].reshape(-1, 3), 0)
    plat = c / np.maximum(grand, 0.02) * milieu
    m = (masque * force)[..., None]
    return c * (1 - m) + plat * m


def relief_et_rugosite(modele):
    """Le bleu du relief se recalcule : il porte la rugosité à la place."""
    r = lire_image(SOURCE, modele, "*_head_normal.tga")[..., :3]
    r[..., 2] = np.clip(0.8 - 0.45 * lire_image(SOURCE, modele, "*_head_specular.tga")[..., :3].max(2), 0.3, 1.0)
    return r


def peaux(sexe):
    couleurs, reliefs, brutes = {}, {}, {}
    for nom, modele in MODELES[sexe].items():
        if nom == "jardin":
            continue
        brute = lire_image(SOURCE, modele, "*_head_color.tga")[..., :3]
        brutes[nom] = brute
        couleurs[nom] = brute / couleur_peau(brute) * 0.5
        reliefs[nom] = relief_et_rugosite(modele)
    # Tête de base : le crâne rasé, puis le cou, les oreilles et la nuque d'un modèle au cou long.
    cou, propre = ("jeune", "jeune") if sexe == "homme" else ("douce", "franche")
    if sexe == "homme":
        rase, rase_relief = couleurs["massif"], reliefs["massif"]
    else:
        brute = lire_image(SOURCE, MODELES["homme"]["massif"], "*_head_color.tga")[..., :3]
        rase = brute / couleur_peau(brute) * 0.5
        rase_relief = relief_et_rugosite(MODELES["homme"]["massif"])
    rase = aplanir(rase, np.ones((N, N), np.float32), 5, 1.0)
    rase = flou(rase, 2) + (rase - flou(rase, 2)) * 0.45
    rase = rase / np.median(rase[200:400, 200:600].reshape(-1, 3), 0) * np.array([0.47, 0.48, 0.48], np.float32)
    grand_cou = aplanir(couleurs[cou], np.ones((N, N), np.float32), 7, 0.6)
    # Sans ses cheveux, qui laisseraient une ombre autour des oreilles.
    sombre = flou(clarte(couleurs[cou]) < 0.27, 3) > 0.12
    oreille = des_deux_cotes([(190, 300), (290, 292), (290, 440), (205, 440)])
    dedans = dans_le_patron(brutes[cou]) & ~(sombre & ~oreille & (VISAGE < 0.05))
    grand_cou = np.where(dedans[..., None], grand_cou, flou_dans(grand_cou, dedans, 6 if sexe == "femme" else 8))
    base = fondre(grand_cou, rase, CRANE)
    base_relief = fondre(reliefs[cou], rase_relief, CRANE, 4)
    for nom in couleurs:
        c, r = couleurs[nom], reliefs[nom]
        if nom in ("creuse", "ancien", "mat"):
            # Barbe retirée : bas du visage d'un modèle rasé.
            c = fondre(c, couleurs[propre], BAS_VISAGE)
            r = fondre(r, reliefs[propre], BAS_VISAGE, 4)
        if nom == "creuse":
            # Son visage est barbouillé de suie : on ne garde que le grain et les traits.
            c = np.clip(c / np.maximum(flou(c, 4), 0.02) * flou(couleurs["lisse"], 4), 0, 1)
        if nom == "massif":
            c = aplanir(c, flou(zone(300, 0, 724, 236), 3), 5, 0.9)
        peau = fondre(base, c, VISAGE)
        relief = fondre(base_relief, r, VISAGE, 4)
        # L'œil du modèle à la casquette est rangé ailleurs dans son patron.
        yeux = "lisse" if nom == "mat" else nom
        peau[BAS] = brutes[yeux][BAS]
        relief[BAS] = reliefs[yeux][BAS]
        ecrire_image(peau, f"{SORTIE}/{sexe}/peau_{nom}.jpg", 1024, 90)
        ecrire_image(relief, f"{SORTIE}/{sexe}/relief_{nom}.jpg", 1024, 84)
    return brutes, reliefs


def coiffures(sexe, brutes, reliefs):
    for nom, (contour, tri) in IMPLANTATION[sexe].items():
        c = brutes[nom]
        plein = dans_le_patron(c)
        l = clarte(c)
        peau = couleur_peau(c)
        tissu = np.zeros((N, N), np.float32)
        nuque = zone(0, 120, 170, 420) | zone(854, 120, 1024, 420)
        poil = np.median(c[nuque & plein].reshape(-1, 3), 0)
        if nom == "creuse":
            poil = np.median(c[zone(150, 390, 200, 430)].reshape(-1, 3), 0)
        # Un point ressemble-t-il plus aux cheveux qu'à la peau ?
        d_poil = np.linalg.norm(np.log(c + 0.03) - np.log(poil + 0.03), axis=2)
        d_peau = np.linalg.norm(np.log(c + 0.03) - np.log(peau + 0.03), axis=2)
        ressemble = marche(d_peau / np.maximum(d_peau + d_poil, 1e-3), 0.38, 0.62)
        if contour is None:
            large = polygone(miroir([(512, 60), (512, 250), (430, 270), (350, 330), (260, 330), (140, 560), (0, 560), (0, 0), (512, 0)]))
            region = flou(large, 3)
            force = ressemble * region
            fond = flou(ressemble > 0.6, 4) > 0.85
            force = np.maximum(force, fond * region)
        else:
            region = polygone(miroir(contour))
            bord = flou(region, 5)
            loin = marche(bord, 0.55, 0.95)
            force = np.maximum(loin, marche(bord, 0.12, 0.7) * (1 - tri + tri * ressemble))
            oreilles = flou(des_deux_cotes([(190, 300), (280, 292), (283, 430), (215, 430)]) & (~polygone(miroir(contour)) | (ressemble < 0.5)), 2)
            force *= 1 - oreilles
        if nom == "massif":
            grain = marche(l / np.maximum(flou(l, 3), 0.02), 1.12, 0.86)
            force = flou(region, 5) * (0.35 + 0.65 * grain)
        if nom == "creuse":
            t, s, _ = teinte(c)
            bonnet = polygone(miroir([(512, 178), (440, 190), (370, 240), (335, 290), (290, 340), (200, 380), (0, 385), (0, 0), (512, 0)]))
            tissu = flou(bonnet, 1)
            force *= 1 - tissu
        if nom == "mat":
            toile = zone(0, 0, 345, 285) | zone(680, 0, 1024, 285) | zone(205, 730, 1024, 1024)
            tissu = (flou(toile & (l > 0.2), 3) > 0.35).astype(np.float32)
            tissu[zone(205, 730, 1024, 1024)] = 1.0
            force *= 1 - tissu
        ajoute = zone(565, 610, 1024, 1024) & ~zone(565, 610, 1024, 720) if sexe == "femme" else None
        if sexe == "femme":
            # Queue de cheval, nuque et chignon : îlots à part, en bas à droite.
            bas = polygone([(560, 1024), (1024, 1024), (1024, 600), (900, 640), (700, 760), (560, 880)])
            if nom == "fine":
                bas = polygone([(130, 1024), (1024, 1024), (1024, 600), (900, 620), (700, 790), (600, 830), (512, 830), (420, 790), (300, 640), (140, 620)]) & ~zone(200, 850, 365, 1024)
            force = np.where(bas, 1.0, force)
        meche = l / np.maximum(np.median(l[(force > 0.6) & plein]), 0.01)
        if tissu.max() > 0:
            toile = np.median(l[(tissu > 0.6) & plein])
            meche = np.where(tissu > 0.5, l / toile, meche)
        grand = flou_dans(meche, plein & ((force + tissu) > 0.4), 6)
        # Au bord, la peau éclaircit la racine des cheveux : on y égalise davantage, sinon un liseré clair se voit.
        bord = np.clip(1.6 * (1 - flou(np.maximum(force, tissu), 5)), 0, 1)
        doux = 0.85 if nom in ("massif", "jeune") else 0.35
        meche = meche / np.maximum(grand, 0.2) ** (doux + (0.97 - doux) * bord)
        meche = np.where(tissu > 0.5, meche, np.minimum(meche, 2.2 - 1.0 * bord))
        meche = np.where(plein, meche, 1.0)
        # Contraste ramené à la même force pour toutes les couleurs de cheveux.
        meche = np.clip(meche, 0.05, 4.0) ** 0.8 * 0.4
        ecrire_image(np.dstack([meche, force, tissu]), f"{SORTIE}/{sexe}/cheveux_{nom}.jpg", 1024, 86)
        ecrire_image(reliefs[nom], f"{SORTIE}/{sexe}/relief_cheveux_{nom}.jpg", 512, 88)


def meches(sexe):
    """Mèches découpées : clarté et transparence, avec les cils."""
    for nom, modele in MODELES[sexe].items():
        if not glob.glob(os.path.join(SOURCE, modele, "Textures", "*opacity_color.tga")) or nom == "jardin":
            continue
        c = lire_image(SOURCE, modele, "*opacity_color.tga")
        l, a = clarte(c), c[..., 3]
        # Chaque mèche est ramenée à la même clarté que la chevelure : sinon elle y fait une plaque.
        plein = a > 0.05
        l = np.where(plein, np.maximum(l, 0.004), 1.0)
        grand = flou_dans(l, plein, 6)
        l = np.where(plein, l / np.maximum(grand, 0.004), 1.0)
        l = np.clip(l, 0.35, 2.2) ** 0.7 * 0.36
        # La transparence garde un gris neutre dessous, pour des bords sans liseré.
        points = np.dstack([l, l, l, np.maximum(a, 0.004)]).astype(np.float32)
        points = moitie(moitie(points))
        image = bpy.data.images.new("meches", points.shape[1], points.shape[0], alpha=True)
        image.alpha_mode = "CHANNEL_PACKED"
        image.pixels.foreach_set(points[::-1].ravel())
        image.file_format = "WEBP"
        image.filepath_raw = f"{SORTIE}/{sexe}/meches_{nom}.webp"
        image.save(quality=85)
        print("ÉCRIT", image.filepath_raw[-24:], os.path.getsize(image.filepath_raw) // 1000, "ko", flush=True)


# --- Barbes, cicatrices, taches et tatouages, communs aux deux sexes

def trait(points, epaisseur, tremble=0.0):
    """Ligne souple passant par des points, en 1024èmes, plus fine aux bouts."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / 2
    p = np.array(points, np.float32)
    t = np.linspace(0, len(p) - 1, 50)
    courbe = np.stack([np.interp(t, range(len(p)), p[:, k]) for k in (0, 1)], 1)
    for _ in range(4):
        courbe[1:-1] = (courbe[:-2] + 2 * courbe[1:-1] + courbe[2:]) / 4
    courbe[1:-1] += hasard.normal(0, tremble, (len(courbe) - 2, 2))
    total = np.zeros((N, N), np.float32)
    marge = 14
    x0, y0 = np.maximum((courbe.min(0) - marge) * 2, 0).astype(int)
    x1, y1 = np.minimum((courbe.max(0) + marge) * 2, N).astype(int)
    X, Y = x[y0:y1, x0:x1], y[y0:y1, x0:x1]
    morceau = np.zeros(X.shape, np.float32)
    for k in range(len(courbe) - 1):
        a, b = courbe[k], courbe[k + 1]
        ab = b - a
        u = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1]) / max(ab @ ab, 1e-6), 0, 1)
        d = np.hypot(X - a[0] - u * ab[0], Y - a[1] - u * ab[1])
        e = epaisseur * (0.35 + 0.65 * np.sin(np.pi * (k + 0.5) / (len(courbe) - 1)) ** 0.6)
        morceau = np.maximum(morceau, marche(d, e * 1.25, e * 0.45))
    total[y0:y1, x0:x1] = morceau
    return total


def points_de_suture(points, nombre, longueur, epaisseur):
    total = np.zeros((N, N), np.float32)
    p = np.array(points, np.float32)
    for k in range(nombre):
        f = (k + 0.7) / (nombre + 0.4) * (len(p) - 1)
        i = min(int(f), len(p) - 2)
        c = p[i] + (p[i + 1] - p[i]) * (f - i)
        d = p[i + 1] - p[i]
        n = np.array([-d[1], d[0]]) / np.hypot(*d) * longueur
        total = np.maximum(total, trait([c - n, c + n], epaisseur))
    return total


def commun():
    def ecarts(modele, motif="*_head_color.tga"):
        c = lire_image(SOURCE, modele, motif)[..., :3]
        return c, c / couleur_peau(c)
    # Barbe claire et drue, puis barbe noire et serrée.
    couches = []
    for modele, clair in (("Male_Adult_05", True), ("Delivery_Male_01", False)):
        c, r = ecarts(modele)
        l = clarte(c)
        limite = miroir([(512, 372), (455, 368), (425, 400), (395, 395), (340, 345), (322, 325), (300, 330), (296, 420), (312, 500), (380, 560), (512, 596)]) if clair else \
            miroir([(512, 372), (455, 368), (425, 395), (380, 380), (330, 330), (300, 300), (285, 330), (285, 430), (300, 500), (380, 560), (512, 580)])
        region = polygone(limite) & ~polygone(miroir([(512, 398), (470, 404), (452, 412), (470, 428), (512, 436)]))
        bord = flou(region, 4)
        if clair:
            # Poils blancs : moins colorés que la peau.
            s = teinte(c)[1]
            poil = marche(s, 0.42, 0.18)
            poil = np.maximum(poil, marche(l / np.maximum(flou(l, 4), 0.02), 0.9, 0.7))
        else:
            poil = marche(clarte(r), 0.62, 0.3)
        serre = flou(poil, 2)
        force = marche(bord, 0.15, 0.8) * np.clip(np.maximum(poil, serre * 0.9) * 1.1, 0, 1)
        meche = l / np.maximum(flou_dans(l, region, 5), 0.02)
        couches += [np.clip(meche, 0.1, 2.4) * 0.4, force]
    ecrire_image(np.dstack([couches[0], couches[1], np.zeros((N, N))]), f"{SORTIE}/commun/barbe_drue.jpg", 1024, 86)
    ecrire_image(np.dstack([couches[2], couches[3], np.zeros((N, N))]), f"{SORTIE}/commun/barbe_serree.jpg", 1024, 86)
    # Zones : rouge, moustache ; vert, menton ; bleu, mâchoire et joues. Les favoris suivent la mâchoire.
    moustache = polygone(miroir([(512, 366), (462, 366), (434, 398), (424, 428), (438, 436), (456, 412), (512, 404)]))
    menton = polygone(miroir([(512, 426), (470, 424), (452, 412), (438, 436), (442, 480), (460, 540), (512, 600)]))
    joues = des_deux_cotes([(420, 300), (280, 280), (270, 460), (330, 560), (455, 610), (462, 540), (444, 480), (438, 436), (424, 428), (434, 398)])
    ecrire_image(np.dstack([flou(moustache, 3), flou(menton, 3), flou(joues, 3)]), f"{SORTIE}/commun/barbe_zones.jpg", 256, 92)
    # Cicatrices, une par couleur : trois par image.
    a = [(432, 214), (442, 250), (438, 300), (428, 345), (420, 372)]
    b = [(640, 330), (612, 362), (578, 384)]
    c = [(545, 385), (538, 408), (546, 440), (540, 470)]
    d = [(470, 200), (520, 214), (575, 196)]
    e = [(372, 452), (400, 432), (418, 398), (424, 370)]
    ecrire_image(np.dstack([
        np.maximum(trait(a, 5.2, 0.4), 0.55 * points_de_suture(a, 7, 6, 1.2)),
        np.maximum(trait(b, 4.6, 0.4), 0.8 * trait([(652, 346), (622, 378), (588, 402)], 4.0, 0.4)),
        trait(c, 4.4, 0.3)]), f"{SORTIE}/commun/cicatrices_1.jpg", 1024, 92)
    peau_brulee = flou(polygone([(600, 300), (690, 280), (720, 360), (700, 470), (650, 520), (600, 470), (622, 400)]), 4)
    peau_brulee = marche(peau_brulee * (0.55 + 0.9 * bruit(hasard, 26)), 0.42, 0.75)
    ecrire_image(np.dstack([
        np.maximum(trait(d, 4.4, 0.4), 0.55 * points_de_suture(d, 6, 5, 1.1)),
        np.maximum(trait(e, 5.0, 0.5), 0.5 * points_de_suture(e, 6, 6, 1.2)),
        peau_brulee]), f"{SORTIE}/commun/cicatrices_2.jpg", 1024, 92)
    # Taches de rousseur, grains de beauté, tatouage de cou et de tempe.
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / 2
    rousseur = np.zeros((N, N), np.float32)
    grains = np.zeros((N, N), np.float32)
    ou = flou(polygone(miroir([(512, 300), (450, 318), (385, 310), (370, 360), (430, 385), (512, 350)])), 5)
    for liste, nombre, tailles, carte in ((rousseur, 1500, (0.7, 1.9), ou), (grains, 9, (1.8, 3.0), None)):
        poses = 0
        while poses < nombre:
            px, py = hasard.uniform(330, 694), hasard.uniform(215, 520)
            if carte is not None and hasard.random() > carte[int(py * 2), int(px * 2)] + 0.02:
                continue
            r = hasard.uniform(*tailles)
            i, j, k = int(py * 2), int(px * 2), int(r * 2) + 3
            carre = np.s_[i - k:i + k, j - k:j + k]
            tache = marche(np.hypot(x[carre] - px, (y[carre] - py) * hasard.uniform(0.8, 1.2)), r, r * 0.4) * hasard.uniform(0.4, 1)
            liste[carre] = np.maximum(liste[carre], tache)
            poses += 1
    encre = np.zeros((N, N), np.float32)
    # Cou : trois barres et un losange, marque d'équipage ; tempe : deux chevrons.
    for k in range(3):
        encre = np.maximum(encre, trait([(300 + k * 13, 520), (312 + k * 13, 580)], 3.4))
    for p in ([(352, 530), (366, 550), (352, 572), (338, 550), (352, 530)],):
        for u, v in zip(p, p[1:]):
            encre = np.maximum(encre, trait([u, v], 2.6))
    for k in range(2):
        encre = np.maximum(encre, trait([(664 + k * 12, 262), (676 + k * 12, 276), (664 + k * 12, 290)], 2.4))
    ecrire_image(np.dstack([rousseur, grains, encre]), f"{SORTIE}/commun/taches.jpg", 1024, 92)


if PARTIE == "commun":
    commun()
else:
    # « meches » en plus à la fin ne refait que les mèches.
    if sys.argv[-1] != "meches":
        coiffures(PARTIE, *peaux(PARTIE))
    meches(PARTIE)
