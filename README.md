# KM Halcyon

KM Halcyon (titre provisoire) est un jeu de gestion en 3D à la première personne, actuellement en **pré-alpha**. Le joueur tient une station-service spatiale en orbite autour d'une géante gazeuse, au bord de ses anneaux glacés : il récolte des ressources, les transforme, sert les vaisseaux de passage et agrandit sa station module par module.

La direction artistique suit le **cassette futurism**, une science-fiction low-tech inspirée de la technologie des années 1970 et 1980.

Le prototype est développé avec Godot 4.8 en GDScript typé. Le jeu est disponible en français et en anglais.

## Prérequis

- **Godot 4.8**, avec le rendu Forward+.
- **Git** et **Git LFS**, car une grande partie des assets est stockée avec Git LFS.
- Facultatif, pour le développement : Blender pour les modèles 3D, Python pour les scripts d'outillage, Node.js pour le serveur MCP Godot (sous Windows) et GitHub CLI pour le suivi des tickets.

## Cloner le dépôt

Ce dépôt est privé : il faut y avoir accès.

```sh
git lfs install
git clone https://github.com/Philipid3s/space-station.git
cd space-station
git lfs pull
```

## Ouvrir et lancer le jeu

Dans le gestionnaire de projets de Godot 4.8, importer `prototype-godot/project.godot`, ouvrir le projet et lancer la scène principale.

En ligne de commande, depuis la racine du dépôt (`godot` désigne l'exécutable de Godot 4.8) :

```sh
cd prototype-godot
godot --headless --path . --import
godot --path .
```

Échap ouvre le menu. F1 ouvre le panneau de test, qui permet de lancer des scénarios.

## Lancer les tests

Depuis `prototype-godot/` :

```sh
godot --headless --path . --script res://tests/lancer_tests.gd
```

La commande renvoie le code de sortie 1 si un test échoue. Les tests peuvent aussi être lancés en trois parties simultanées :

```sh
godot --headless --path . --script res://tests/lancer_tests.gd -- part=1/3
godot --headless --path . --script res://tests/lancer_tests.gd -- part=2/3
godot --headless --path . --script res://tests/lancer_tests.gd -- part=3/3
```

Visite automatique de la station, à lancer après chaque changement de la station ou du joueur :

```sh
godot --headless --fixed-fps 60 --path . --script res://tests/parcours.gd
```

Après l'ajout d'une classe `class_name` ou d'un modèle, relancer l'import (`godot --headless --path . --import`) avant les tests. Un test est une méthode `test_...` dans un fichier `prototype-godot/tests/test_*.gd` qui étend `CasTest`. Voir [CLAUDE.md](CLAUDE.md) pour les autres commandes.

## Structure du dépôt

| Chemin | Contenu |
| --- | --- |
| `.github/workflows/` | Workflow qui génère les voix de la station. |
| `.mcp.json` | Configuration du serveur MCP Godot pour Claude Code. |
| `docs/` | Concept, plan du prototype, moodboard et suivi des sources. |
| `prototype-godot/` | Projet Godot, distinct d'un éventuel futur projet Unreal. |
| `prototype-godot/assets/` | Modèles, textures, sons et autres ressources. |
| `prototype-godot/data/` | Données et réglages au format JSON. |
| `prototype-godot/scenes/` | Scènes Godot, construites par `prototype-godot/tools/construire_scenes.gd`. |
| `prototype-godot/scripts/` | Code GDScript du jeu. |
| `prototype-godot/shaders/` | Shaders. |
| `prototype-godot/tests/` | Tests et [documentation de la simulation](prototype-godot/tests/simulation.md). |
| `prototype-godot/tools/` | Outils de développement, scripts Blender et outil d'équilibrage. |

## Serveur MCP Godot

Le serveur MCP est configuré dans `.mcp.json` pour Windows. Il utilise la variable d'environnement `GODOT_PATH` lorsqu'elle est définie, sinon l'exécutable `%USERPROFILE%\Tools\Godot\Godot_v4.8-stable_win64.exe`. Pour les captures, `sh tools/captures.sh <dossier>` utilise la variable `GODOT` lorsqu'elle est définie.

## Documentation et crédits

- [docs/](docs/) : [concept du jeu](docs/concept.md), [plan du prototype](docs/plan-prototype.md), [moodboard](docs/moodboard/) et [suivi des sources](docs/suivi.md).
- [CLAUDE.md](CLAUDE.md) : règles de développement et commandes.
- [CREDITS.md](CREDITS.md) : sources et licences des modèles, textures et sons venus d'ailleurs.
