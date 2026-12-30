"""Règle l'import Godot des textures des personnages : compressées pour la carte graphique, avec des tailles réduites pour
la distance. À lancer depuis prototype-godot/ après un premier « --import », puis relancer « --import »."""
import glob
import re

for fichier in glob.glob("assets/personnages/*/*.import"):
    texte = open(fichier, encoding="utf-8").read()
    neuf = texte
    for cle, valeur in (("compress/mode", "2"), ("mipmaps/generate", "true"), ("detect_3d/compress_to", "0")):
        neuf = re.sub(rf"^{cle}=.*$", f"{cle}={valeur}", neuf, flags=re.M)
    if neuf != texte:
        open(fichier, "w", encoding="utf-8", newline="\n").write(neuf)
        print("réglé", fichier)
