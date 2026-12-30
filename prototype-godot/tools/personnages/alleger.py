"""Allège les animations d'un .glb : Blender écrit toutes les images, une sur quelques-unes suffit pour des gestes lents."""
import json
import struct

import numpy as np


def alleger(fichier, pas):
    """« pas » : nom de l'animation -> écart entre deux images gardées."""
    donnees = open(fichier, "rb").read()
    n = struct.unpack("<I", donnees[12:16])[0]
    gltf = json.loads(donnees[20:20 + n])
    blob = donnees[28 + n:]
    vues, acces = gltf["bufferViews"], gltf["accessors"]
    taille = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}

    def lire(i):
        a = acces[i]
        debut = vues[a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)
        k = taille[a["type"]]
        return np.frombuffer(blob, np.float32, a["count"] * k, debut).reshape(-1, k)

    neufs = {}  # Numéro d'accès -> nouvelles valeurs.
    ajoutes = []
    for animation in gltf["animations"]:
        saut = pas.get(animation["name"], 1)
        for s in animation["samplers"]:
            temps, valeurs = lire(s["input"]), lire(s["output"])
            if len(temps) != len(valeurs):
                continue
            garde = np.unique(np.append(np.arange(0, len(temps), saut), len(temps) - 1))
            if np.abs(valeurs - valeurs[0]).max() < 2e-4:
                garde = np.array([0, len(temps) - 1])
            cle = (s["input"], len(garde), saut)
            deja = next((k for k, (c, _, _) in enumerate(ajoutes) if c == cle), None)
            if deja is None:
                deja = len(ajoutes)
                ajoutes.append((cle, temps[garde], "SCALAR"))
            ajoutes.append((None, valeurs[garde], acces[s["output"]]["type"]))
            s["input"], s["output"] = ("neuf", deja), ("neuf", len(ajoutes) - 1)
    # On ne recopie que ce qui sert encore.
    utiles = set()

    def marquer(x):
        if isinstance(x, int):
            utiles.add(x)
    for m in gltf["meshes"]:
        for p in m["primitives"]:
            marquer(p.get("indices"))
            for i in p["attributes"].values():
                marquer(i)
            for cible in p.get("targets", []):
                for i in cible.values():
                    marquer(i)
    for peau in gltf.get("skins", []):
        marquer(peau.get("inverseBindMatrices"))
    sortie, vues2, acces2, ancien = bytearray(), [], [], {}

    def vue(octets, modele=None):
        while len(sortie) % 4:
            sortie.append(0)
        v = {"buffer": 0, "byteOffset": len(sortie), "byteLength": len(octets)}
        if modele and "target" in modele:
            v["target"] = modele["target"]
        sortie.extend(octets)
        vues2.append(v)
        return len(vues2) - 1

    def copier(i):
        v = vues[i]
        d = v.get("byteOffset", 0)
        return vue(blob[d:d + v["byteLength"]], v)
    for i in sorted(utiles):
        a = dict(acces[i])
        if "bufferView" in a:
            a["bufferView"] = copier(a["bufferView"])
        if "sparse" in a:
            a["sparse"] = json.loads(json.dumps(a["sparse"]))
            for k in ("indices", "values"):
                a["sparse"][k]["bufferView"] = copier(a["sparse"][k]["bufferView"])
        ancien[i] = len(acces2)
        acces2.append(a)
    place = []
    for cle, valeurs, genre in ajoutes:
        a = {"bufferView": vue(valeurs.astype(np.float32).tobytes()), "componentType": 5126, "count": len(valeurs), "type": genre}
        if genre == "SCALAR":
            a["min"], a["max"] = [float(valeurs.min())], [float(valeurs.max())]
        place.append(len(acces2))
        acces2.append(a)
    for animation in gltf["animations"]:
        for s in animation["samplers"]:
            for k in ("input", "output"):
                if isinstance(s[k], tuple):
                    s[k] = place[s[k][1]]
                else:
                    a = dict(acces[s[k]])
                    a["bufferView"] = copier(a["bufferView"])
                    acces2.append(a)
                    s[k] = len(acces2) - 1
    for m in gltf["meshes"]:
        for p in m["primitives"]:
            if "indices" in p:
                p["indices"] = ancien[p["indices"]]
            p["attributes"] = {k: ancien[i] for k, i in p["attributes"].items()}
            if "targets" in p:
                p["targets"] = [{k: ancien[i] for k, i in c.items()} for c in p["targets"]]
    for peau in gltf.get("skins", []):
        if "inverseBindMatrices" in peau:
            peau["inverseBindMatrices"] = ancien[peau["inverseBindMatrices"]]
    while len(sortie) % 4:
        sortie.append(0)
    gltf["bufferViews"], gltf["accessors"], gltf["buffers"] = vues2, acces2, [{"byteLength": len(sortie)}]
    texte = json.dumps(gltf, separators=(",", ":")).encode()
    texte += b" " * (-len(texte) % 4)
    with open(fichier, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(texte) + len(sortie)))
        f.write(struct.pack("<II", len(texte), 0x4E4F534A) + texte)
        f.write(struct.pack("<II", len(sortie), 0x004E4942) + bytes(sortie))
