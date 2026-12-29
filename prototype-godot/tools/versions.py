"""Compare les outils installés à leur dernière version publiée. Ne met rien à jour.

    python prototype-godot/tools/versions.py

Sans accès au réseau, la dernière version est notée « ? » : le script n'échoue pas.
"""
import json
import re
import subprocess
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

RACINE = Path(__file__).resolve().parents[2]
OUTILS = Path.home() / "Tools"
sys.stdout.reconfigure(encoding="utf-8")


def lire(url):
    demande = urllib.request.Request(url, headers={"User-Agent": "versions.py"})
    with urllib.request.urlopen(demande, timeout=15) as reponse:
        return json.load(reponse)


def sortie(*commande):
    return subprocess.run(commande, capture_output=True, text=True, timeout=30).stdout


def trouver(motif, texte):
    return re.search(motif, texte).group(1)


def github(depot):
    return lambda: lire(f"https://api.github.com/repos/{depot}/releases/latest")["tag_name"]


def cycle(outil, garder=lambda c: True):
    return lambda: next(c["latest"] for c in lire(f"https://endoflife.date/api/{outil}.json") if garder(c))


def nombres(version):
    return [int(n) for n in re.findall(r"\d+", version)]


def a_jour(ici, publiee):
    """Compare avec la précision de la version installée : « v7 » vaut toutes les 7.x."""
    a, b = nombres(ici), nombres(publiee)
    return a >= b[: len(a)]


def python_installe():
    return "%d.%d.%d" % sys.version_info[:3]


def blender():
    dossier = max(Path("C:/Program Files/Blender Foundation").glob("Blender *"), key=lambda d: nombres(d.name))
    return trouver(r"Blender ([\d.]+)", sortie(str(dossier / "blender.exe"), "--version"))


def godot():
    return max((trouver(r"_v([\d.]+)-stable", f.name) for f in (OUTILS / "Godot").glob("*_console.exe")), key=nombres)


MCP = (RACINE / ".mcp.json").read_text(encoding="utf-8")
ROBOT = (RACINE / ".github/workflows/voix.yml").read_text(encoding="utf-8")

# Nom, version ici, dernière version publiée.
LISTE = [
    ("Godot", godot, github("godotengine/godot")),
    ("MCP Godot (.mcp.json)", lambda: trouver(r"godot-mcp-runtime@([\d.]+)", MCP),
        lambda: lire("https://registry.npmjs.org/godot-mcp-runtime/latest")["version"]),
    ("Blender", blender, cycle("blender")),
    ("GitHub CLI", lambda: trouver(r"version ([\d.]+)", sortie(str(OUTILS / "gh/bin/gh.exe"), "--version")), github("cli/cli")),
    ("Git", lambda: trouver(r"version (\S+)", sortie("git", "--version")), github("git-for-windows/git")),
    ("Node.js (LTS)", lambda: sortie("node", "--version").strip(),
        lambda: next(v["version"] for v in lire("https://nodejs.org/dist/index.json") if v["lts"])),
    # La branche installée suffit : changer de branche se décide à part.
    ("Python", python_installe, cycle("python", lambda c: c["cycle"] == "%d.%d" % sys.version_info[:2])),
    ("Piper (voix, sur GitHub)", lambda: trouver(r"piper-tts==([\d.]+)", ROBOT),
        lambda: lire("https://pypi.org/pypi/piper-tts/json")["info"]["version"]),
] + [
    (action, lambda v=version: v, github(action))
    for action, version in re.findall(r"uses: (\S+)@(\S+)", ROBOT)
]


def comparer(ligne):
    nom, ici, publiee = ligne
    versions = []
    for chercher in (ici, publiee):
        try:
            versions.append(chercher().lstrip("v"))
        except Exception:
            versions.append("?")
    etat = "INCONNU" if "?" in versions else ("à jour" if a_jour(*versions) else "EN RETARD")
    return f"{etat:<10} {nom:<26} {versions[0]:<20} dernière : {versions[1]}"


with ThreadPoolExecutor(6) as equipe:
    print("\n".join(equipe.map(comparer, LISTE)))
