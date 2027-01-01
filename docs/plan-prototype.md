# Plan du prototype : station-service spatiale

Le prototype tient en une seule scène : le joueur récolte de la glace, produit son eau et son oxygène, cultive des algues, fabrique de la pâte et sert un premier vaisseau. Claude Code fait l’essentiel. Julien installe Unity au départ, puis joue et valide à chaque étape.

Le but est de répondre à une question : est-ce plaisant de tenir cette station ? L’essence, l’agrandissement, le pilotage et les droïdes viennent après.

## Découpage en modules

Le développement se découpe en huit modules pour le prototype. Chaque module se code et se teste à part, et chaque étape du plan en fait avancer un ou plusieurs.

| Module | Contenu | Étapes |
| --- | --- | --- |
| Socle | Projet Unity, règles, tests, Git | 0 |
| Joueur et station | Déplacement, interaction, plan de la station | 1 |
| Simulation | Ressources, consommation, coupures de courant | 2 |
| Cuisine | Bacs d’algues, machine à pâte | 3 |
| Terminal | Écran cathodique, gestion de la station | 4 |
| Eau et air | Drones, filtration, électrolyse | 5 |
| Clients | Amarrage, commandes, paiement, bilan de la journée | 6 |
| Usure et ambiance | Pannes, crasse, lumière, sons | 7 et 8 |

Après le prototype viennent la raffinerie, l’agrandissement, le pilotage et les droïdes.

## Ce que Julien fait une seule fois

1. Installer Unity Hub, puis la version LTS proposée, et activer la licence.
2. Créer un projet 3D avec le modèle HDRP, qui gère le brouillard et la lumière volumétrique.
3. Installer GitHub CLI, puis se connecter avec la commande gh auth login -s project, qui donne aussi accès aux tableaux.
4. Ouvrir Claude Code dans le dossier du projet.
5. Lui donner les liens du Concept du jeu et de ce plan, ou des copies exportées en Markdown.
6. Copier le texte de l’étape 0.

HDRP demande une carte graphique correcte. Si l’ordinateur peine, choisir le modèle URP, plus léger.

## Étape 0 : les règles du projet

```
Lis le document de concept du jeu. Crée un fichier CLAUDE.md à la racine avec ces règles :
- Unity, C#, HDRP, vue à la première personne.
- Tu travailles en autonomie. Tu ne me demandes que ce que tu ne peux pas faire ou décider seul.
- Les scènes et les prefabs sont construits par des scripts d'éditeur C#, relançables à volonté.
- La logique de gestion est en C# pur, séparée de l'affichage, pour être testable.
- Les valeurs de réglage (débits, prix, durées) sont dans des ScriptableObjects.
- Après chaque changement, lance les tests Unity en ligne de commande et corrige les erreurs.
- Un commit Git par étape terminée. Avant chaque commit ou push, vérifie qu'aucun mot de passe, aucune donnée personnelle et aucune information confidentielle ne part.
Trouve l'exécutable Unity sur cette machine, initialise Git avec un .gitignore pour Unity et Git LFS, puis vérifie qu'un test vide passe en ligne de commande. Avec GitHub CLI, crée ensuite un dépôt privé et un tableau GitHub Projects privé avec les colonnes À faire, En cours, À valider et Terminé. Lis le plan du prototype (je te donne le lien ou une copie), crée une étiquette par module et un ticket par étape, avec son critère « Terminé quand ». Ajoute à CLAUDE.md : passe le ticket en cours au début d'une étape, cite son numéro dans le commit, mets-le dans À valider quand les tests passent, et laisse-moi le fermer après avoir joué. Ajoute aussi cette règle : au début de chaque session, relis le concept et le plan, puis crée un ticket dans À faire pour chaque idée de la liste « Idées à développer » qui n'en a pas encore. Ne développe une idée que quand je choisis son ticket. Pour finir, vérifie que tu peux ouvrir les deux documents par leur lien, et dis-moi si tu n'y arrives pas.
```

**Terminé quand :** un test passe sans ouvrir l’éditeur, et le tableau GitHub contient un ticket par étape.

À savoir : Unity refuse de lancer les tests en ligne de commande si l’éditeur est ouvert sur le même projet. Il faut donc le fermer pendant que Claude Code travaille.

## Étape 1 : marcher dans la station

```
Crée la scène Station par script : un tronçon de colonne centrale sur deux niveaux. Au niveau du haut, trois modules en forme d'éventail sont branchés en cercle autour de la colonne : une salle de culture, une cuisine avec un comptoir et un local technique avec des toilettes. À la base, un bras part de la colonne et porte une baie d'arrimage avec son sas, avec la place d'en ajouter d'autres. Chaque module est un prefab indépendant avec des points de raccord. La scène assemble les modules à partir d'une liste (module, raccord, orientation), pour qu'on puisse en changer la disposition sans refaire la scène. Vérifie que deux modules ne se chevauchent pas. Dans la colonne, un ascenseur simple relie les deux niveaux. À côté, un tunnel d'échelle permet de monter et descendre à la main quand l'ascenseur est arrêté. Prévois un moyen de couper l'ascenseur pour tester ce cas. Le joueur ne déplace pas encore les modules. Utilise des formes simples aux bonnes dimensions. Ajoute un joueur à la première personne (marche, regard, interaction avec la touche E) et un indicateur discret quand un objet est utilisable. Écris les tests.
```

**Terminé quand :** Julien visite les trois modules, rejoint la baie d’arrimage par l’ascenseur, puis remonte par l’échelle, sans rester bloqué.

## Étape 2 : l’eau, l’électricité et l’oxygène

```
Crée la simulation des ressources : glace, eau propre, eau usée, électricité, oxygène, algues, pâte, argent. La station démarre avec une réserve d'eau et d'oxygène. Le joueur consomme de l'oxygène en continu, et l'air devient irrespirable si la réserve se vide. Un réacteur produit du courant, chaque module en consomme. Si le courant manque, les modules s'éteignent par ordre de priorité, lumières comprises. Tout doit être testé sans scène.
```

**Terminé quand :** couper le réacteur plonge la station dans le noir.

## Étape 3 : des algues à la pâte

```
Ajoute le bac d'algues (pousse avec eau et courant, rejette un peu d'oxygène, récolte à la main) et la machine à pâte (transforme les algues en portions). Le joueur porte un seul objet à la fois. Chaque machine montre son état par un voyant et un son.
```

**Terminé quand :** le joueur produit une portion de pâte de bout en bout.

## Étape 4 : le terminal cathodique

```
Crée un terminal où le joueur s'assoit. Écran à phosphore vert, lignes de balayage, léger scintillement, clavier. Il affiche les ressources, l'état des modules et les vaisseaux en approche, et permet de couper ou rétablir un module. Invente ta propre interface, sans reprendre celle d'un film.
```

**Terminé quand :** toute la gestion se fait au terminal, sans menu flottant.

## Étape 5 : la glace, l’eau et l’air

```
Ajoute les drones, lancés depuis le terminal : un drone part vers les anneaux, revient après un délai et livre de la glace. Ajoute dans le local technique une installation qui fait fondre la glace et filtre l'eau. Elle récupère et filtre aussi l'eau usée des toilettes, avec une petite perte. Ajoute un électrolyseur qui transforme l'eau propre en oxygène et consomme beaucoup de courant. Stocke l'hydrogène produit sans l'utiliser pour l'instant. Chaque machine montre son état par un voyant et un son. Écris les tests.
```

**Terminé quand :** sans drone, l’eau puis l’oxygène finissent par manquer, et un voyage de drone rétablit la situation.

## Étape 6 : le premier client

```
Un vaisseau envoie une demande d'arrimage, affichée au terminal avec l'identité du client, l'objet de sa visite, le nom du vaisseau et le nombre de personnes à bord. Un voyant et un son préviennent le joueur. Aucun vaisseau ne s'arrime sans autorisation : le joueur accepte ou refuse, et sans réponse le vaisseau repart. Le client arrive au comptoir, commande, attend, paie, puis repart. S'il attend trop longtemps, il part sans payer. Il monte de la baie d'arrimage au comptoir par l'ascenseur. Si l'ascenseur est arrêté, il ne prend pas l'échelle : il attend en bas et perd patience. Enchaîne plusieurs clients avec une difficulté qui monte doucement.
```

**Terminé quand :** une journée complète se joue, avec un bilan à la fin.

## Étape 7 : l’usure et la crasse

```
Ajoute l'usure : le circuit du réacteur chauffe, les tuyaux de la machine à pâte se bouchent, les bacs s'encrassent, les filtres à eau se colmatent, l'ascenseur tombe parfois en panne. La saleté est visible sur les surfaces et augmente avec le temps. Ajoute un nettoyeur haute pression que le joueur prend en main : la crasse des parois et des sols s'efface exactement là où passe le jet, avec un son satisfaisant. Le jet consomme l'eau propre de la station, et une partie revient en eau usée. Une seule buse suffit, sans améliorations ni court-circuit pour l'instant. Chaque panne a un geste de réparation à la main. Règle les valeurs pour deux ou trois incidents par journée, pas plus.
```

**Terminé quand :** négliger l’entretien provoque une vraie crise, sans que l’entretien devienne une corvée, et nettoyer un mur au jet est plaisant.

## Étape 8 : l’ambiance

```
Travaille l'ambiance décrite dans le concept : couloirs sombres, néons fatigués, brouillard volumétrique, vapeur, condensation, métal gras. La pierre angulaire de la direction artistique est le cassette futurism : un futur imaginé avec la technologie des années 1970 et 1980 (écrans cathodiques, grosses touches, bandes, cassettes, disquettes 3,5 pouces). Rien de tactile, d'holographique ou de lisse. Le style est industriel, lourd et utilitaire : panneaux boulonnés, tuyaux et grilles apparents, marquages au pochoir, bandes jaune et noir, numéros de module. Certaines pièces, comme le bureau et la chambre du joueur, sont chaleureuses (lumière chaude, tissus, livres, objets personnels) ; le réfectoire est entre les deux (banquettes et lumière chaude, mais du gras sur les murs) ; le reste est crasseux et industriel. La station appartient à la compagnie fictive Kessler-Moriyama : prends le fichier logo-kessler-moriyama.svg que je te donne et place-le sur les murs, les machines et les objets. N'utilise aucun nom ni logo de film. Ajoute les sons : ventilation, gouttes, tôle, relais. Place un hublot sur la géante gazeuse et ses anneaux de glace. N'utilise que des modèles, textures et sons dont la licence permet un usage commercial, et tiens leur liste dans CREDITS.md.
```

**Terminé quand :** une capture d’écran donne envie de jouer.

## Bilan du prototype

Après l’étape 7, Julien joue trois journées de suite et répond à trois questions :

- Ai-je envie de lancer une quatrième journée ?
- Quel moment était ennuyeux ?
- Quelle panne était la plus tendue ?

Si la première réponse est non, on corrige la boucle avant d’ajouter la raffinerie.

## Idées à développer

Les nouvelles idées de Julien arrivent ici, avec leur date et leur module. Claude Code crée un ticket GitHub pour chacune, et Julien choisit celles à lancer.

| Date | Idée | Module |
| --- | --- | --- |
| 28 décembre 2026 | Construction modulaire : le joueur branche de nouveaux modules et choisit librement leur position, leur orientation et leur imbrication. Ils s’emboîtent sur des raccords, en cercle autour d’une colonne centrale avec des ascenseurs entre les niveaux. Détails dans le concept, section « Construction modulaire ». | Joueur et station |
| 28 décembre 2026 | Réputation : la station a une réputation, et refuser une demande d’arrimage la fait baisser. Une mauvaise réputation attire surtout les clients louches. Détails dans le concept, section « Réputation ». | Clients |
| 28 décembre 2026 | Paiement : les clients paient en crédits galactiques, et certains proposent de payer en matières premières. Détails dans le concept, section « Paiement ». | Clients |
| 28 décembre 2026 | Marché : un écran affiche les cours fluctuants des matières premières. Détails dans le concept, section « Marché des matières premières ». | Terminal |
| 28 décembre 2026 | Catalogue : un panel de matières premières à échanger, dont certaines se raffinent dans la station. Détails dans le concept, section « Catalogue des matières premières ». | Simulation |
| 28 décembre 2026 | Chambre : le joueur a une chambre personnalisable, avec un lit indispensable pour dormir et récupérer de l’énergie. Détails dans le concept, section « Chambre du joueur ». | Joueur et station |
| 28 décembre 2026 | Bureau : une pièce réunit les écrans de surveillance et de monitoring, et peut-être des caméras de surveillance. Détails dans le concept, section « Poste de commande ». | Terminal |
| 28 décembre 2026 | Droïdes : le joueur achète des droïdes d’apparence humaine et les affecte à des tâches précises. Des équipiers humains pourront s’ajouter plus tard. Détails dans le concept, section « Droïdes ». | Équipage (après le prototype) |
| 28 décembre 2026 | Nettoyage : le joueur s’équipe d’un nettoyeur haute pression pour décrasser parois et sols, comme dans PowerWash Simulator. Une version simple est déjà prévue à l’étape 7 ; restent les buses, les courts-circuits et les améliorations. Détails dans le concept, section « Nettoyage au jet haute pression ». | Usure et ambiance |
| 28 décembre 2026 | Baies d’arrimage : une seule au début, puis le joueur en achète de nouvelles pour développer son activité. Détails dans le concept, section « Construction modulaire ». | Clients |
| 31 décembre 2026 | Lecteur de bandes : un appareil à bobines, à modéliser d’après les photos du moodboard, pour lire des bandes et écouter de la musique dans la station. Détails dans le concept, section « Lecteur de bandes magnétiques ». | Usure et ambiance |
| 31 décembre 2026 | Supports physiques : les bandes portent la musique, les cassettes les messages enregistrés, les disquettes 3,5 pouces les programmes du terminal. Détails dans le concept, section « Supports physiques ». | Terminal |
| 1er janvier 2027 | Plaques rivetées : des plaques signalétiques en métal, à modéliser d’après les photos du moodboard, sur les appareils et le mobilier. Le joueur y lit le modèle de l’appareil pour commander la bonne pièce de rechange. Détails dans le concept, section « Plaques métalliques rivetées ». | Usure et ambiance |
| 1er janvier 2027 | Échappements de vapeur : des grilles à volets au bout des tuyaux, à modéliser d’après la photo du moodboard. Un jet trop fort signale une pression trop haute, souvent à cause d’une grille bouchée à nettoyer. Détails dans le concept, section « Échappements de vapeur ». | Usure et ambiance |
| 1er janvier 2027 | Nuancier crème et orange : cinq couleurs de référence avec leurs codes. Détails dans le concept, section « Nuancier crème et orange ». | Usure et ambiance |

## Ce que Claude Code ne pourra pas faire seul

- Juger si le jeu est plaisant et si l’ambiance est réussie.
- Créer de beaux modèles 3D : il faudra en choisir dans des bibliothèques existantes.
- Installer Unity, activer la licence ou acheter des ressources.
