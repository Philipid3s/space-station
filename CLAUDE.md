# KM Halcyon

Titre provisoire choisi par Julien le 31 décembre 2026, écrit à l'anglaise ; c'est aussi le nom de la station (le dépôt garde « space-station »). Jeu de gestion en 3D à la première personne : le joueur tient une station-service spatiale rétro-futuriste, crasseuse et modulaire. Réponds en français.

## À chaque nouvelle session : récupérer les idées de Julien

Julien note ses idées au fil de l'eau avec Claude, en dehors de Claude Code. Avant tout travail, au premier message de la session, relis les sources en ligne. Elles font foi ; les copies dans `docs/` servent à repérer ce qui a changé.

| Source | Lien | Copie locale |
| --- | --- | --- |
| Concept du jeu | https://claude.ai/artifact/49uKEn3tcxaj6HX61N1YEA | `docs/concept.md` |
| Plan du prototype | https://claude.ai/artifact/Jqt12UaqUect1yH2TD4ykN | `docs/plan-prototype.md` |
| Moodboard | https://claude.ai/artifact/DaXFAFPHgxW7jWGLJZ4cLY | `docs/moodboard/` |
| Channel « jeu station spatiale » | pas d'accès connu depuis Claude Code | aucune |

1. Compare les révisions en ligne à celles de `docs/suivi.md`.
   - Concept et plan : outils du connecteur Claude Docs (`read`, puis `export` en Markdown).
   - Moodboard : outils claude-artifacts (`db_list` sur la collection `elements`, `list_assets`, `read_asset` pour les images).
2. Si quelque chose a changé, mets à jour les copies locales et `docs/suivi.md`.
3. Résume à Julien les nouveautés en quelques lignes, ou dis qu'il n'y en a pas.
4. Channel : si un outil permet de le lire, lis-le aussi. Sinon, demande à Julien s'il y a mis une idée absente des documents. Ne dis jamais que tu l'as lu si ce n'est pas le cas.
5. Si une source est inaccessible, dis-le et continue avec la copie locale.
6. Vérifie que les outils sont à jour, demandé par Julien le 29 décembre 2026 : `python prototype-godot/tools/versions.py` (Godot, MCP, Blender, GitHub CLI, Git, Node.js, Python, et le robot GitHub de la voix). Annonce seulement ce qui est en retard.
   - Versions fixées dans le dépôt (`.mcp.json`, `.github/workflows/voix.yml`) : lis les notes de version, mets à jour, puis teste avant de commiter.
   - Programmes installés sur le PC : donne le nom, la source et la taille du téléchargement, et attends l'accord de Julien.
   - Une nouvelle version de Godot se teste avec tous les tests et la visite, sans jeter l'ancienne.

Ces sources se lisent seulement : ne les modifie que si Julien le demande. Une nouvelle idée n'est pas un ordre de la développer : Julien choisit celles à lancer.

## Moteur : Godot pour le prototype, Unreal ensuite

Le 28 décembre 2026, Julien a choisi de faire le prototype sous Godot, puis de passer à Unreal Engine s'il est concluant. Le concept et le plan en ligne parlent peut-être encore d'Unity : cette décision l'emporte. Garde le contenu et les critères « Terminé quand » de chaque étape, et transpose la technique ainsi :

| Dans le plan (Unity) | Prototype (Godot) | Plus tard (Unreal) |
| --- | --- | --- |
| C# | GDScript typé | C++ |
| HDRP | rendu Forward+, brouillard volumétrique | rendu d'Unreal |
| Scènes et prefabs construits par scripts d'éditeur | scènes `.tscn` construites par des scripts GDScript | niveaux construits par scripts Python ou C++ |
| ScriptableObjects | fichiers JSON dans `data/` | Data Tables importées des mêmes fichiers |
| Tests Unity en ligne de commande | tests lancés avec `godot --headless` | tests d'automatisation Unreal |

Le code, les scènes et l'interface seront à refaire dans Unreal. Pour que le reste se garde :

- les valeurs de réglage et les règles chiffrées vivent dans les fichiers JSON, jamais dans le code ;
- les modèles sont faits dans Blender et exportés en glTF (`.glb`), à l'échelle 1 unité = 1 mètre ; les sources `.blend` ou les scripts qui les génèrent sont conservés ;
- la logique de gestion est documentée en français à côté de ses tests, pour être réécrite sans la redécouvrir.

Visual Studio 2022 est prévu d'avance pour Unreal. À part ça, n'installe et ne crée rien pour Unreal avant que Julien ne décide de la migration.

## Règles de développement

- Godot 4.8, GDScript, comme les projets Karavan et Warship Survivor de Julien. Vue à la première personne.
- Le projet Godot vit dans `prototype-godot/`, pour laisser la place à un futur projet Unreal à côté.
- Travaille en autonomie. Ne demande à Julien que ce que tu ne peux pas faire ou décider seul.
- Les scènes sont construites par des scripts, relançables à volonté.
- La logique de gestion est dans des classes sans nœud ni affichage (`RefCounted`), testables sans charger de scène.
- Après chaque changement, lance les tests en ligne de commande et corrige les erreurs. Les commandes sont dans « Commandes ».
- Blender se pilote en ligne de commande avec des scripts Python (`blender --background --python`). Commence par des formes simples aux bonnes dimensions.
- Suis les étapes de `docs/plan-prototype.md` dans l'ordre. Une étape est finie quand son critère « Terminé quand » est rempli.

## Commandes

À lancer depuis `prototype-godot/` (Git Bash), avec `G="$HOME/Tools/Godot/Godot_v4.8-stable_win64_console.exe"` :

- Ne bloque jamais l'écran de Julien : mets `timeout 60` devant chaque commande Godot, car un script en erreur laisse Godot ouvert sans fin. Lance d'abord les tests sans fenêtre, et n'ouvre une fenêtre que s'ils passent, hors de l'écran (`--position -4000,-4000`), sauf si Julien demande à voir le jeu.
- Tests : `"$G" --headless --path . --script res://tests/lancer_tests.gd` (code de sortie 1 si un test échoue). Ajouter `-- part=1/3`, `2/3` et `3/3` pour les lancer en trois parties en même temps.
- Visite automatique, à lancer aussi après chaque changement de la station ou du joueur : `"$G" --headless --fixed-fps 60 --path . --script res://tests/parcours.gd` (joue tout le trajet, coupe le courant et pousse le joueur contre les murs). Ajouter `-- visite`, `-- etage`, `-- courant`, `-- coupures`, `-- algues`, `-- fuites`, `-- glace`, `-- poste`, `-- terminaux`, `-- chantier`, `-- carburant`, `-- machine`, `-- intrus`, `-- depannage`, `-- sac`, `-- lavage`, `-- essais`, `-- lecons`, `-- menu`, `-- discussion` ou `-- murs` n'en joue qu'une partie, pour les lancer en même temps.
- Panneau de test : F1 en jeu ouvre la liste des scénarios (`data/essais.json`, effets dans `scripts/essais.gd`), la visite libre, sans aucun événement, les salles où aller (Page préc. et Page suiv. en jeu, F2 relance le dernier scénario), des outils (temps, réserves, objet en main, saleté, invincible) et le réglage de la lumière de la pièce. Chaque nouvelle boucle de jeu, alerte ou événement doit y avoir son scénario, demandé par Julien le 30 décembre 2026. Ses réglages de lumière et ses remarques sont dans `data/eclairages.json` : les relire quand il parle d'éclairage.
- Tutoriel : `data/lecons.json` (textes, déclencheurs, repères), états et repères dans `scripts/tutoriel.gd`. **Toute nouvelle mécanique ou nouveau gameplay arrive avec sa leçon**, courte, demandé par Julien le 31 décembre 2026 ; elle apparaît seule dans l'onglet Tutoriel de F1. Son geste s'ajoute à la partie `-- lecons` de la visite.
- Essayer une fuite sans attendre des jours : lancer le jeu avec `-- fuite`, la première arrive au bout de 30 secondes.
- Essayer le blob sans attendre des jours : lancer le jeu avec `-- blob`, il apparaît au bout de 30 secondes au niveau 0.
- Essayer une panne électrique ou un incendie sans attendre des jours : lancer le jeu avec `-- panne` ou `-- incendie`, au bout de 30 secondes.
- Essayer l'achat de modules : lancer le jeu avec `-- chantier`, qui donne 2 000 crédits et pose chaque module en 30 secondes.
- Reconstruire les scènes : `"$G" --headless --path . --script res://tools/construire_scenes.gd`. Modifie ce script, pas les `.tscn`.
- Après l'ajout d'une classe (`class_name`) ou d'un modèle : `"$G" --headless --path . --import`, avant les tests.
- Photographier chaque pièce : `sh tools/captures.sh <dossier>` (hors écran, sans prendre la souris), puis regarder `planche.png`, `planche-secours.png` (réacteur coupé) et `9-ensemble.png`. Ajouter `modules` pour les modules à vendre, `intrus` pour la salle d'armes, le blob et le feu, ou `essais` pour le panneau de test et ses scénarios.
- Changer ce que dit la voix de la station : `data/annonces.json`, puis pousser les fichiers sur la branche `voix` ; GitHub refait les sons (`.github/workflows/voix.yml`), à récupérer avec `gh run download` dans `assets/voix/` (l'anglais dans `assets/voix/en/`). Ne pas lancer `tools/voix.py` sur ce PC : Windows bloque Piper.
- Textes et langues : tout s'écrit en français dans le code et les données. L'anglais est dans `data/textes_en.json` (textes) et `data/annonces_en.json` (voix), appliqué à l'affichage par `scripts/langue.gd`. **Tout nouveau texte visible y ajoute sa ligne**, modèle avec `%d` et `%s` compris ; un texte dessiné à la main passe par `tr()`. Contrôle : ajouter `en` à une partie de la visite (`-- visite en`), qui liste les textes « NON TRADUIT ».
- Écran-titre et menu (Échap) : `scripts/menu.gd` ; vue derrière le titre dans `data/prototype.json`, « accueil ». La mention « pré-alpha » y montre la version du jeu (`config/version` dans `project.godot`). Les outils, les tests et les lancements avec `-- option` passent directement au jeu.
- Début de partie : la lettre du groupe Kessler-Moriyama sur un écran cathodique (`scripts/lettre.gd`), puis le réveil dans le lit (« reveil » dans `data/prototype.json`, scénario F1 « Réveil »). Trois textes dans `data/bienvenue.json` ; « choisi » dit lequel est montré.
- Logo du jeu, le martin-pêcheur : `docs/moodboard/logo-km-halcyon.svg` ; au pochoir bleu dans la station, `assets/textures/oiseau_pochoir.png`, posé par `Atelier.oiseau`.
- Changer la police des écrans : dessins dans `tools/police.py`, à lancer avec `python tools/police.py`, puis `--import`. Sa taille doit rester un multiple de 11.
- Refaire ou ajouter un personnage : scripts de `prototype-godot/tools/personnages/` (mode d'emploi en tête de chacun), à lancer avec Blender depuis la racine : `tetes.py` et `tenues.py` pour les images, `modeles.py` pour les corps et les animations, `accessoires.py` pour les lunettes et les plats. Puis `--import`, `python tools/personnages/regler_import.py`, et encore `--import`. Ils partent des modèles Microsoft Rocketbox, à télécharger depuis GitHub : ils ne sont pas dans le dépôt.
- Mains du joueur : prises de chaque objet porté, taille et aspect des mains dans « corps » de `data/prototype.json` (rien à reconstruire), calcul dans `scripts/bras.gd` et `scripts/corps_joueur.gd`, peau dans `shaders/personnage_corps.gdshader`. Poignets presque droits, doigts refermés sur la poignée ; la partie `-- sac` de la visite vérifie chaque prise.
- Outils en main, boîtiers, panneaux, radar, raccords de tuyau et de carburant : `tools/objets/outils.py` ; portion de Nutri-G et verre de Flux, ceux des clients compris : `tools/objets/repas.py`. Mêmes étapes que ci-dessous.
- Refaire ou ajouter un objet modélisé (néons, ventilateurs, couloirs et portes, mobilier, machines et charpente) : scripts de `prototype-godot/tools/objets/`, à lancer avec Blender depuis la racine (`blender -b --factory-startup --python prototype-godot/tools/objets/neons.py`), puis `--import`, reconstruire les scènes, et encore `--import`.
- Grille de vapeur du réacteur : modèle dans `tools/objets/grilles.py`, acier et grillage qui s'encrassent dans `shaders/acier_use.gdshader` et `shaders/grillage.gdshader`, règles dans « echappement » de `data/simulation.json`. Flammes d'incendie : `shaders/incendie.gdshader` et `_flammes` dans `tools/construire_scenes.gd`.
- Adapter les modèles de Poly Haven (radiocassette, téléviseur, caméra…) : `tools/objets/retro.py -- <dossier des modèles d'origine>`, sources à reprendre sur polyhaven.com (liste dans `CREDITS.md`). Puis comme ci-dessus.
- Régler l'entrée dans les pièces (projecteurs, néons qui se rallument) : « mise_en_scene » dans `data/ambiance.json`, puis reconstruire les scènes pour les projecteurs.
- Régler l'image (grain, halos, couleurs, exposition, brume : « image ») et ce qui court au plafond (« charpente ») : `data/ambiance.json`, puis reconstruire les scènes.
- Régler l'ambiance (modèle et usure de chaque néon, ventilation, vapeur, bouches au pied des murs, armoires à bandes, gouttes, tôle) : `data/ambiance.json` ; un changement de modèle ou d'usure demande de reconstruire les scènes.
- Refaire le relief des tôles (murs, sols, plafonds, capotages) : `"$G" --headless --path . --script res://tools/toles.gd`, puis `--import`. Une nouvelle image demande aussi `mipmaps/generate=true`, `compress/mode=2` et, pour le relief, `compress/normal_map=1` dans son `.import`.
- Métal usé (peinture écaillée, tôle nue, rouille, rayures) : pièces concernées et dosage dans « metal_use » de `data/ambiance.json`, rendu dans `shaders/tole_usee.gdshader`, puis reconstruire les scènes, jamais quand le shader est en erreur (elles perdraient leurs textures). Ses masques d'usure et ses rayures sont dessinés par `tools/toles.gd`. À l'essai au réfectoire seulement.
- Placer les sols en caillebotis : « fosses » dans `data/modules.json`, leur lumière dans `data/ambiance.json`, puis reconstruire les scènes.
- Refaire le logo usé des murs et des machines, et les symboles au pochoir (douche, toilettes) : `"$G" --headless --path . --script res://tools/logo.gd`, puis `--import`.
- Plaques des appareils (symbole et repère, jamais de phrase) : `data/signaletique.json`, puis `"$G" --headless --path . --script res://tools/signaletique.gd`, `--import`, et reconstruire les scènes. Elles se posent par `_enseigne` dans `tools/construire_scenes.gd`.
- Police au pochoir de tout ce qui est peint sur la station : dessins dans `tools/police_pochoir.gd`, à relancer puis `--import`.
- Icônes du sac et de la barre, en fil de fer : `data/icones.json`. Tout nouvel objet à porter y a son dessin.
- Trouver ce qui scintille (deux faces au même endroit) : `"$G" --headless --path . --script res://tools/scintillement.gd -- bras [autres modules]`, à lancer après un nouveau modèle.
- Refaire la photo d'Ève collée dans la chambre : `tools/photo_eve.gd` (mode d'emploi en tête), puis `--import`.
- Vieillir l'affiche « Kestrel 512 » du bureau : `tools/affiche_kestrel.gd` (mode d'emploi en tête), puis `--import`. Ses coins décollés sont dans `Atelier.affiche`.
- Ce que disent les clients quand on leur parle : `data/paroles.json` (questions, réponses, cadrage), choisi par `scripts/avis.gd` d'après l'état réel de la station.
- Régler qui vient : `data/personnages.json` (visages, coiffures, tenues, couleurs), `data/visiteurs.json` (identités), `data/clients.json` (trajet et durées).
- Photographier des personnages dans la station : `godot --path . --position -4000,-4000 --script res://tools/studio.gd -- <dossier> visages 60` ; aussi `corps`, `poses`, `gros`, `cols`, et `trajet <graine> tout|service|table` avec `--fixed-fps 30`.
- Changer les règles chiffrées des ressources, du courant et de l'air : `data/simulation.json`, expliqué dans `tests/simulation.md`.
- Vérifier l'équilibre sur des semaines de jeu, à relancer après chaque nouveau module, prix ou client : `"$G" --headless --path . --script res://tools/equilibre.gd -- jours=28 graine=1` (vraies règles, joueur imité ; autres réglages en tête du script ; environ une minute, avec `timeout 170` ; lancer plusieurs parties en même temps).
- Changer la disposition : `data/station.json` (rien à reconstruire). Changer les dimensions : `data/modules.json`, puis reconstruire les scènes.

Un test est une méthode `test_...` dans un fichier `tests/test_*.gd` qui étend `CasTest`.

## Outils

- Godot : `%USERPROFILE%\Tools\Godot\Godot_v4.8-stable_win64_console.exe` en ligne de commande. Le MCP `godot` (`godot-mcp-runtime`, version fixée dans `.mcp.json`) sert à lancer le jeu, prendre des captures, simuler des touches et lire les erreurs. Il exécute du code avec les droits de l'utilisateur : ne l'utilise que sur ce projet, et ne désactive pas ses demandes de confirmation.
- Bibliothèques à regarder avant de modéliser de zéro : Poly Haven, ambientCG, Kenney, Quaternius, l'Asset Library de Godot, Freesound. Vérifie la licence de chaque fichier sur sa page et note-la dans `CREDITS.md`.

## Git et GitHub

- Un commit par étape terminée.
- Avant chaque commit ou push, vérifie qu'aucun mot de passe, aucune donnée personnelle et aucune information confidentielle ne part.
- Dépôt : https://github.com/Philipid3s/space-station, actuellement public.
- Tableau de suivi, privé : https://github.com/users/Philipid3s/projects/2 (colonnes À faire, En cours, À valider, Terminé). GitHub CLI est dans `%USERPROFILE%\Tools\gh\bin\gh.exe`, déjà connecté ; ne t'en sers que pour ce projet.
  - tickets : `gh issue list -R Philipid3s/space-station` ; une étiquette par module, plus `étape` ou `idée` ;
  - déplacer un ticket : `gh project item-list 2 --owner Philipid3s --format json` pour son identifiant, `gh project field-list 2 --owner Philipid3s --format json` pour ceux du champ `Status` et de ses colonnes, puis `gh project item-edit` ;
  - passe le ticket en cours au début d'une étape et cite son numéro dans le commit ;
  - mets-le dans À valider quand les tests passent, et laisse Julien le fermer après avoir joué ;
  - crée un ticket dans À faire pour chaque idée de la liste « Idées à développer » qui n'en a pas.

## Direction artistique

- La forme de la station suit `docs/moodboard/croquis-station.jpg`.
- Logo retenu de la compagnie Kessler-Moriyama : `docs/moodboard/logo-kessler-moriyama.svg`.
- Un pochoir est toujours au milieu d'une plaque de métal, jamais sur un joint, demandé par Julien le 1er janvier 2027 ; `tests/test_pochoirs.gd` le vérifie.
- `docs/moodboard/references/` contient des images de films, de jeux et d'artistes. Elles servent d'inspiration : rien n'en est repris dans le jeu, ni image, ni nom, ni logo, ni interface. Git ignore ce dossier.
- N'utilise que des modèles, textures et sons dont la licence permet un usage commercial, et tiens leur liste dans `CREDITS.md`.
