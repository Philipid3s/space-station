"""Fabrique la police pixelisée des écrans, dessinée pour le jeu : assets/polices/ecran.fnt et .png.

A lancer depuis prototype-godot/ : python tools/police.py, puis reimporter le projet.
Une lettre tient dans 5 x 7 carrés ; les accents des majuscules passent au-dessus, les jambages dessous.
"""
import struct
import zlib

HAUT, CORPS, BAS = 2, 7, 2
LARGEUR, HAUTEUR = 5, HAUT + CORPS + BAS
CASE_X, CASE_Y, COLONNES = 8, 12, 16

GLYPHES = {
    "A": ".###. #...# #...# ##### #...# #...# #...#",
    "B": "####. #...# #...# ####. #...# #...# ####.",
    "C": ".###. #...# #.... #.... #.... #...# .###.",
    "D": "####. #...# #...# #...# #...# #...# ####.",
    "E": "##### #.... #.... ####. #.... #.... #####",
    "F": "##### #.... #.... ####. #.... #.... #....",
    "G": ".###. #...# #.... #.### #...# #...# .####",
    "H": "#...# #...# #...# ##### #...# #...# #...#",
    "I": ".###. ..#.. ..#.. ..#.. ..#.. ..#.. .###.",
    "J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
    "K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
    "L": "#.... #.... #.... #.... #.... #.... #####",
    "M": "#...# ##.## #.#.# #.#.# #...# #...# #...#",
    "N": "#...# ##..# ##..# #.#.# #..## #..## #...#",
    "O": ".###. #...# #...# #...# #...# #...# .###.",
    "P": "####. #...# #...# ####. #.... #.... #....",
    "Q": ".###. #...# #...# #...# #.#.# #..#. .##.#",
    "R": "####. #...# #...# ####. #.#.. #..#. #...#",
    "S": ".#### #.... #.... .###. ....# ....# ####.",
    "T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
    "U": "#...# #...# #...# #...# #...# #...# .###.",
    "V": "#...# #...# #...# #...# .#.#. .#.#. ..#..",
    "W": "#...# #...# #...# #.#.# #.#.# ##.## #...#",
    "X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
    "Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..",
    "Z": "##### ....# ...#. ..#.. .#... #.... #####",
    "a": "..... ..... .###. ....# .#### #...# .####",
    "b": "#.... #.... ####. #...# #...# #...# ####.",
    "c": "..... ..... .#### #.... #.... #.... .####",
    "d": "....# ....# .#### #...# #...# #...# .####",
    "e": "..... ..... .###. #...# ##### #.... .###.",
    "f": "..##. .#..# .#... ###.. .#... .#... .#...",
    "g": "..... ..... .#### #...# #...# #...# .#### ....# .###.",
    "h": "#.... #.... ####. #...# #...# #...# #...#",
    "i": "..#.. ..... .##.. ..#.. ..#.. ..#.. .###.",
    "j": "...#. ..... ..##. ...#. ...#. ...#. ...#. #..#. .##..",
    "k": "#.... #.... #..#. #.#.. ##... #.#.. #..#.",
    "l": ".##.. ..#.. ..#.. ..#.. ..#.. ..#.. .###.",
    "m": "..... ..... ##.#. #.#.# #.#.# #.#.# #.#.#",
    "n": "..... ..... ####. #...# #...# #...# #...#",
    "o": "..... ..... .###. #...# #...# #...# .###.",
    "p": "..... ..... ####. #...# #...# #...# ####. #.... #....",
    "q": "..... ..... .#### #...# #...# #...# .#### ....# ....#",
    "r": "..... ..... #.##. ##..# #.... #.... #....",
    "s": "..... ..... .#### #.... .###. ....# ####.",
    "t": ".#... .#... ###.. .#... .#... .#..# ..##.",
    "u": "..... ..... #...# #...# #...# #...# .####",
    "v": "..... ..... #...# #...# #...# .#.#. ..#..",
    "w": "..... ..... #...# #.#.# #.#.# #.#.# .#.#.",
    "x": "..... ..... #...# .#.#. ..#.. .#.#. #...#",
    "y": "..... ..... #...# #...# #...# #...# .#### ....# .###.",
    "z": "..... ..... ##### ...#. ..#.. .#... #####",
    "0": ".###. #...# #..## #.#.# ##..# #...# .###.",
    "1": "..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.",
    "2": ".###. #...# ....# ...#. ..#.. .#... #####",
    "3": "####. ....# ....# .###. ....# ....# ####.",
    "4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.",
    "5": "##### #.... ####. ....# ....# #...# .###.",
    "6": ".###. #.... #.... ####. #...# #...# .###.",
    "7": "##### ....# ...#. ..#.. ..#.. ..#.. ..#..",
    "8": ".###. #...# #...# .###. #...# #...# .###.",
    "9": ".###. #...# #...# .#### ....# ....# .###.",
    " ": "..... ..... ..... ..... ..... ..... .....",
    ".": "..... ..... ..... ..... ..... .##.. .##..",
    ",": "..... ..... ..... ..... ..... .##.. .##.. ..#.. .#...",
    ":": "..... .##.. .##.. ..... .##.. .##.. .....",
    ";": "..... .##.. .##.. ..... .##.. .##.. ..#.. .#...",
    "!": "..#.. ..#.. ..#.. ..#.. ..#.. ..... ..#..",
    "?": ".###. #...# ....# ...#. ..#.. ..... ..#..",
    "'": "..#.. ..#.. .#... ..... ..... ..... .....",
    '"': ".#.#. .#.#. ..... ..... ..... ..... .....",
    "-": "..... ..... ..... .###. ..... ..... .....",
    "+": "..... ..#.. ..#.. ##### ..#.. ..#.. .....",
    "=": "..... ..... ##### ..... ##### ..... .....",
    "/": "....# ....# ...#. ..#.. .#... #.... #....",
    "%": "##..# ##..# ...#. ..#.. .#... #..## #..##",
    "(": "...#. ..#.. .#... .#... .#... ..#.. ...#.",
    ")": ".#... ..#.. ...#. ...#. ...#. ..#.. .#...",
    "[": ".###. .#... .#... .#... .#... .#... .###.",
    "]": ".###. ...#. ...#. ...#. ...#. ...#. .###.",
    "<": "...#. ..#.. .#... #.... .#... ..#.. ...#.",
    ">": ".#... ..#.. ...#. ....# ...#. ..#.. .#...",
    "_": "..... ..... ..... ..... ..... ..... #####",
    "*": "..... #.#.# .###. ##### .###. #.#.# .....",
    "«": "..... ..#.# .#.#. #.#.. .#.#. ..#.# .....",
    "»": "..... #.#.. .#.#. ..#.# .#.#. #.#.. .....",
    "°": ".##.. #..#. .##.. ..... ..... ..... .....",
    "œ": "..... ..... .#.#. #.#.# #.### #.#.. .#.##",
}
ACCENTS = {"´": "...#. ..#..", "`": ".#... ..#..", "^": "..#.. .#.#.", "¨": ".#.#. ....."}
COMPOSES = {
    "é": "e´", "è": "e`", "ê": "e^", "ë": "e¨", "à": "a`", "â": "a^", "î": "i^", "ï": "i¨", "ô": "o^",
    "ù": "u`", "û": "u^", "ü": "u¨", "É": "E´", "È": "E`", "Ê": "E^", "À": "A`", "Â": "A^", "Î": "I^",
    "Ô": "O^", "Û": "U^",
}


def cellule(glyphe):
    lignes = glyphe.split()
    assert all(len(l) == LARGEUR for l in lignes) and CORPS <= len(lignes) <= CORPS + BAS, glyphe
    return ["....."] * HAUT + lignes + ["....."] * (CORPS + BAS - len(lignes))


def fusion(a, b):
    return "".join("#" if "#" in paire else "." for paire in zip(a, b))


def dessiner():
    cases = {signe: cellule(g) for signe, g in GLYPHES.items()}
    for signe, (lettre, accent) in COMPOSES.items():
        case = list(cases[lettre])
        # L'accent d'une minuscule tient dans le haut de la lettre, celui d'une majuscule au-dessus.
        debut = HAUT if lettre.islower() else 0
        for k, ligne in enumerate(ACCENTS[accent].split()):
            case[debut + k] = ligne if lettre == "i" else fusion(case[debut + k], ligne)
        if lettre == "i" and accent == "^":
            case[debut + 1] = ".#.#."
        cases[signe] = case
    for signe, lettre in {"ç": "c", "Ç": "C"}.items():
        case = list(cases[lettre])
        case[HAUT + CORPS] = "..#.."
        case[HAUT + CORPS + 1] = ".#..."
        cases[signe] = case
    return cases


def ecrire(chemin, cases):
    signes = sorted(cases)
    largeur = CASE_X * COLONNES
    hauteur = CASE_Y * -(-len(signes) // COLONNES)
    points = [bytearray(b"\xff\xff\xff\x00" * largeur) for _ in range(hauteur)]
    lignes = ['info face="Ecran" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 '
              'padding=0,0,0,0 spacing=1,1 outline=0' % HAUTEUR,
              "common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0 alphaChnl=0 redChnl=4 "
              "greenChnl=4 blueChnl=4" % (HAUTEUR, HAUT + CORPS, largeur, hauteur),
              'page id=0 file="ecran.png"', "chars count=%d" % len(signes)]
    for rang, signe in enumerate(signes):
        x, y = rang % COLONNES * CASE_X, rang // COLONNES * CASE_Y
        for dy, ligne in enumerate(cases[signe]):
            for dx, point in enumerate(ligne):
                if point == "#":
                    points[y + dy][(x + dx) * 4 + 3] = 255
        lignes.append("char id=%d x=%d y=%d width=%d height=%d xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15"
                      % (ord(signe), x, y, LARGEUR, HAUTEUR, LARGEUR + 1))
    with open(chemin + ".fnt", "w", encoding="utf-8", newline="\n") as fichier:
        fichier.write("\n".join(lignes) + "\n")

    def bloc(nom, donnees):
        return struct.pack(">I", len(donnees)) + nom + donnees + struct.pack(">I", zlib.crc32(nom + donnees))
    brut = b"".join(b"\x00" + bytes(ligne) for ligne in points)
    with open(chemin + ".png", "wb") as fichier:
        fichier.write(b"\x89PNG\r\n\x1a\n" + bloc(b"IHDR", struct.pack(">IIBBBBB", largeur, hauteur, 8, 6, 0, 0, 0))
                      + bloc(b"IDAT", zlib.compress(brut, 9)) + bloc(b"IEND", b""))
    print("%d signes" % len(signes))


if __name__ == "__main__":
    ecrire("assets/polices/ecran", dessiner())
