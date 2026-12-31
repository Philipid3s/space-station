"""Fabrique les phrases de la voix de la station : un fichier son par phrase de data/annonces.json.

Le jeu est livré avec ces fichiers : le joueur n'a rien à installer. Ce script tourne sur GitHub, voir
.github/workflows/voix.yml. Usage : python voix.py <voix.onnx> <annonces.json> <dossier de sortie> [traductions.json]

Voix : « siwis » de Piper, faite à partir du SIWIS French Speech Synthesis Database (CC BY 4.0).
En anglais : « ljspeech » de Piper, faite à partir du LJ Speech Dataset (domaine public).
"""

import json
import sys
import wave
from pathlib import Path

import numpy as np
from piper_tts import PiperVoice, SynthesisConfig

SILENCE = 0.32  # secondes entre deux phrases d'une même annonce


def traduire(objet, textes: dict):
    """Remplace chaque « texte » par sa traduction. Une phrase oubliée arrête tout."""
    if isinstance(objet, dict):
        return {k: v if k in ("_note", "voix") else traduire(v, textes) for k, v in objet.items()}
    return textes[objet] if isinstance(objet, str) else objet


def phrases(regles: dict) -> dict[str, str]:
    """Nom du fichier -> texte. Les mêmes noms que dans scripts/annonces.gd."""
    liste = {nom: alerte["texte"] for nom, alerte in regles["alertes"].items()}
    liste |= {nom: evenement["texte"] for nom, evenement in regles["evenements"].items()}
    reste = regles["reste"]
    liste["reste_vide"] = reste["vide"]
    liste["reste_0"] = reste["presque_vide"]
    for part in range(reste["pas"], 101, reste["pas"]):
        liste[f"reste_{part}"] = reste["texte"] % part
    return liste


def couper_silences(son: np.ndarray, taux: int) -> np.ndarray:
    fort = np.flatnonzero(np.abs(son) > 0.01)
    marge = int(0.03 * taux)
    return son[max(0, fort[0] - marge) : fort[-1] + marge]


def haut_parleur(son: np.ndarray, taux: int) -> np.ndarray:
    """Son étroit et un peu métallique d'un vieux haut-parleur de station."""
    son = np.concatenate([son, np.zeros(int(0.15 * taux))])
    spectre = np.fft.rfft(son)
    f = np.fft.rfftfreq(len(son), 1 / taux)
    spectre *= 1 / (1 + (220 / np.maximum(f, 1)) ** 4) / (1 + (f / 4800) ** 6)
    son = np.fft.irfft(spectre, len(son))
    for retard, force in ((0.007, 0.28), (0.013, 0.16)):
        n = int(retard * taux)
        son = son + force * np.concatenate([np.zeros(n), son[:-n]])
    return son * 0.7 / np.abs(son).max()


def main() -> None:
    modele, fichier, sortie = sys.argv[1:4]
    regles = json.loads(Path(fichier).read_text(encoding="utf-8"))
    if len(sys.argv) > 4:
        regles = traduire(regles, json.loads(Path(sys.argv[4]).read_text(encoding="utf-8")))
    ton = regles["voix"]
    voix = PiperVoice.load(modele)
    # Peu de variation : une voix calme et sans émotion.
    config = SynthesisConfig(length_scale=ton["lenteur"] * ton["hauteur"], noise_scale=0.25, noise_w_scale=0.1)
    Path(sortie).mkdir(parents=True, exist_ok=True)
    for nom, texte in phrases(regles).items():
        morceaux = []
        for bloc in voix.synthesize(texte, config):
            taux = bloc.sample_rate
            son = couper_silences(np.asarray(bloc.audio_float_array).ravel(), taux)
            # Lue moins vite, la voix descend.
            place = np.arange(0, len(son) - 1, ton["hauteur"])
            morceaux += [np.interp(place, np.arange(len(son)), son), np.zeros(int(SILENCE * taux))]
        son = haut_parleur(np.concatenate(morceaux[:-1]), taux)
        with wave.open(str(Path(sortie) / f"{nom}.wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(taux)
            f.writeframes((son * 32767).astype("<i2").tobytes())
        print(f"{nom} : {len(son) / taux:.1f} s  {texte}")


if __name__ == "__main__":
    main()
