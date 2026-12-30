# Règles de la simulation

Ces règles sont codées dans `scripts/simulation.gd` et vérifiées par `test_simulation.gd`. Les chiffres sont dans `data/simulation.json`. La simulation ne connaît ni les scènes ni l'affichage : on lui dit combien de secondes passent, puis on lui demande l'état de la station.

## Temps

Une journée dans la station dure 15 minutes réelles au départ (`minutes_par_journee`), soit 37,5 secondes par heure. Le joueur la règle entre 5 et 60 minutes dans le menu, ouvert par Échap, et son choix est gardé. Les quantités et les délais « par heure » suivent cette horloge. Les durées du réacteur et de l'asphyxie sont en secondes réelles, car le joueur les vit en direct.

## Réserves

Glace, eau propre, eau usée, oxygène, hydrogène, algues, pâte, jus protéiné, uranium, déchets, minerai, méthane gelé, carburant et argent.

- Une réserve ne passe jamais sous zéro et ne dépasse jamais sa capacité. L'argent n'a pas de limite.
- Un retrait ou un ajout renvoie la quantité vraiment déplacée. Une machine sait ainsi si elle a eu tout ce qu'il lui fallait.

L'électricité n'est pas une réserve : ce qui est produit est consommé tout de suite, il n'y a pas de batterie.

## Courant

- Le réacteur produit 50 kW, puis 75 et 100 une fois amélioré au bureau, dans Modules, pour 250 puis 500 crédits. Coupé, il ne s'arrête pas d'un coup : la production descend jusqu'à zéro en quelques secondes. Relancé, elle remonte, plus lentement.
- Chaque pièce posée demande une puissance fixe, selon son type.
- Le courant est distribué par ordre de priorité, 1 en premier. À priorité égale, la première pièce posée passe devant.
- Dès qu'une pièce ne peut pas être servie en entier, elle s'éteint, et toutes les suivantes aussi, même si le reste de courant suffirait à une petite. Une pièce secondaire ne tourne donc jamais à la place d'une pièce importante.
- La raffinerie passe après toutes les autres : elle ne prend que le courant dont personne n'a besoin, et ralentit au lieu d'éteindre une pièce (`regler_souple`).
- Une pièce coupée à la main ne demande plus rien. Son courant profite aux suivantes.
- Chaque étage a un tableau électrique dans la colonne. Son disjoncteur général coupe d'un coup toutes les pièces de l'étage, y compris celles branchées derrière une autre. Quand on le remet, les pièces coupées une par une le restent.
- La colonne traverse tous les étages : aucun tableau ne la coupe. Son éclairage et les ascenseurs restent donc en marche, et le joueur voit le tableau pour le remettre.
- Un étage coupé à son tableau reste dans le noir : le groupe électrogène ne démarre que si le réacteur s'arrête.
- Une pièce branchée est reliée d'office au courant, à l'eau et à l'air : il n'y a pas de câble ni de tuyau à poser.

## Uranium et déchets

Règles dans `scripts/combustible.gd` et `scripts/traitement.gd`, vérifiées par `test_combustible.gd`, chiffres dans « reacteur » et « traitement ».

- Le réacteur brûle de l'uranium, compté en barres de 5 000 kWh, selon le courant vraiment pris : une station économe le garde plus longtemps. La réserve de départ, 3,2 barres, tient environ deux semaines de la station. À l'arrêt, il ne brûle rien.
- Chaque barre brûlée laisse une barre de déchets dans une cuve de quatre barres.
- Cuve de déchets pleine, il tourne au ralenti : 35 kW, sans rien brûler. Les pièces vitales, le local technique et le bureau restent allumés.
- Sans uranium, il continue sur sa lancée, mais ses kilowatts baissent petit à petit et tombent à zéro en 24 heures de la station, soit 15 minutes réelles. Les pièces s'éteignent une par une, les moins importantes d'abord ; le bureau tient environ 15 heures. À zéro, c'est un arrêt complet : lampes de secours et alerte « réacteur arrêté ». Dès qu'une barre arrive, il repart tout seul.
- Le joueur peut toujours repartir : le terminal du bureau passe alors sur le groupe électrogène, et une barre met 12 heures à venir. L'air tient assez si elle est commandée avant l'arrêt complet ; deux heures plus tard, le joueur s'asphyxie avant qu'elle arrive. S'il n'a pas de quoi payer, Kessler-Moriyama livre la barre à crédit : son compte passe sous zéro, et il n'achète plus rien avant d'avoir remboursé.
- Au bureau, dans Commandes : une barre d'uranium coûte 100 crédits, faire évacuer une barre de déchets 30 crédits. Les délais sont ceux des autres commandes.
- Le module de traitement, 300 crédits, fait les deux à la fois. Il retraite les déchets, dont 60 % redeviennent de l'uranium et le reste part en cendres. Il enrichit aussi le minerai que rapportent les drones : 60 kg donnent 0,8 barre. Il demande 1 kW, et 5 de plus en marche. Avec un voyage de minerai de temps en temps, le joueur n'achète plus rien.
- Une jauge sur le réacteur montre l'uranium et les jours qu'il tient. Le poste de commande du local technique donne aussi la cuve de déchets.
- Sous 20 % d'uranium, ou au-dessus de 85 % de déchets, la voix prévient une fois et les écrans d'alertes le montrent.

## Raffinerie et carburant

Règles dans `scripts/raffinerie.gd`, vérifiées par `test_carburant.gd`, chiffres dans « raffinerie ».

- La raffinerie est un module à acheter, 250 crédits. Elle remplit la cuve de carburant de la station, 120 kg. Chaque soute, 200 crédits, en ajoute 400.
- Elle transforme d'abord le méthane gelé que rapportent les drones, sinon l'eau propre, séparée en hydrogène et en oxygène liquides. Un kilogramme de l'un ou de l'autre donne un kilogramme de carburant. L'eau demande trois fois plus de courant.
- Elle laisse toujours 100 L d'eau propre, pour boire, cultiver et respirer.
- Elle a trois niveaux : 3, 6 puis 9 kg par heure, pour 400 puis 700 crédits. Chaque amélioration ajoute une colonne.
- Avec le réacteur du départ, elle tourne au ralenti : c'est ce qui rend utiles l'énergie et le réacteur amélioré.
- Au bureau, 100 kg de carburant s'achètent aussi, 70 crédits : de quoi commencer avant d'avoir la raffinerie.

## Ravitaillement des vaisseaux

Règles dans `scripts/ravitaillement.gd` et `scripts/quai_cargo.gd`, vérifiées par `test_carburant.gd`, chiffres dans « ravitaillement », « arrimage » et « quai_cargo ».

- La pompe de la baie A1 est en panne au départ. Sa réparation se commande au bureau, dans Modules, en ouvrant la baie, pour 60 crédits.
- Ensuite, sept vaisseaux sur dix demandent de 20 à 60 kg de carburant, en plus de leur visite. La demande d'arrimage le dit.
- Le joueur branche le tuyau à la main : il tient la touche d'interaction 4 secondes devant la pompe, les mains libres. Le plein se fait ensuite tout seul, à 2 kg par seconde, et le tuyau se décroche à la fin. Le joueur peut partir.
- Le vaisseau paie ce qu'il reçoit, au fur et à mesure. Si la cuve se vide, il paie ce qu'il a eu ; si elle se remplit avant son départ, le joueur peut rebrancher.
- Il attend son plein même si ses clients ont fini, jusqu'à la fin de sa visite. Il ne part jamais pendant le plein.
- Le prix se règle au bureau, dans Administration : 1 crédit le kilogramme est le prix normal. Chaque dixième de plus fait renoncer 15 % des vaisseaux. Monter le prix ne rapporte donc pas plus, sauf quand le carburant manque.
- Le quai des cargos, 600 crédits, a sa propre pompe. Un cargo automatique, sans équipage, y vient toutes les 12 à 22 heures et prend de 100 à 240 kg. Il attend 12 heures, sans gêner les vaisseaux de la baie A1. C'est lui qui rend la soute et les niveaux de la raffinerie rentables.

## Groupe électrogène

- Il démarre 3 secondes après l'arrêt complet du réacteur. La station passe donc par un court noir total.
- Il n'alimente que les lampes de secours rouges, dans toutes les pièces sans courant, et le terminal du bureau. Les machines et les ascenseurs restent arrêtés. L'issue de secours, vers l'échelle, s'ouvre à la main par sa barre et son panneau vert reste allumé.
- Il s'arrête quand le réacteur suffit de nouveau à toute la station. Pendant le redémarrage, chaque pièce quitte le rouge dès qu'elle retrouve son courant.
- Il ne consomme rien pour l'instant.
- Si le réacteur tourne mais ne suffit pas, les pièces non servies restent dans le noir : le groupe ne démarre pas.

## Eau

- Chaque étage a une vanne générale dans la colonne, ouverte au départ. Fermée, l'eau n'arrive plus dans aucune pièce de l'étage.
- Les bacs d'algues et la machine à pâte s'en servent. Sans eau, les bacs arrêtent de pousser et la machine refuse de démarrer. Une réserve d'eau propre vide a le même effet qu'une vanne fermée.
- Une part de l'eau utilisée revient en eau usée (`eau_rendue`) : 98 % de ce que boivent les bacs, 90 % de l'eau de la machine à pâte, et 60 % de ce que perd une fuite, repris par les siphons du sol. Le reste est perdu, comme ce qui déborde de la réserve d'eau usée.

## Glace, fonte et électrolyse

Règles dans `scripts/drone.gd`, `scripts/fondoir.gd` et `scripts/electrolyseur.gd`, vérifiées par `test_glace.gd`, chiffres dans « drone », « fondoir » et « electrolyseur ».

- Le hangar, au niveau 0, est un module d'entrée de gamme (`scripts/hangar.gd`) : un rack de trois places, livré avec un seul drone. Les deux autres s'achètent au bureau, dans Modules, en ouvrant le hangar, pour 80 puis 120 crédits.
- Le joueur envoie un drone depuis l'écran du hangar (`scripts/pupitre_drone.gd`). Il part vers les anneaux et revient 10 heures de la station plus tard, soit 6 min 15 réelles, avec 60 kg de glace.
- Chaque drone a deux modes. Manuel, il fait un voyage puis attend. Autonome, il repart tout seul dès qu'il est chargé à 100 % et que sa soute est vide.
- Pour chaque drone, le joueur choisit ce qu'il rapporte (« chargements ») : de la glace, 60 kg de minerai d'uranium si la station a un module de traitement, ou 60 kg de méthane gelé si elle a une raffinerie. Le choix vaut à partir du prochain départ.
- Un drone autonome attend au hangar si la réserve ne peut pas recevoir un voyage de plus. Pour la glace, c'est la cuve d'eau qui compte, en comptant la glace en réserve, dans les soutes et en route. À la main, le joueur peut toujours l'envoyer.
- Il passe par un sas à deux portes : il descend du rack, entre dans le sas, la porte intérieure se ferme, l'air est retiré, puis la porte extérieure s'ouvre. Le retour se fait dans l'autre sens. La porte intérieure ne s'ouvre jamais sur le vide. Un départ dure environ 17 secondes réelles (« sas »).
- Un seul drone passe à la fois, les autres attendent leur tour. Sans courant au hangar, le sas se bloque où il est, et un drone qui rentre attend dehors.
- Sa batterie baisse pendant le vol, et il rentre avec 10 % (`charge_au_retour`).
- Il se recharge ensuite 4 heures dans le rack, s'il a du courant. La glace qui ne tient pas dans la réserve attend dans sa soute.
- Le fondoir travaille seul : 10 kg de glace par heure, 95 % rendus en eau propre, 1 kW en marche. Le réacteur suffit au fondoir et au meilleur recycleur ensemble, toutes les pièces allumées.
- L'électrolyseur se démarre et s'arrête à la main, sur place. Il fait 0,25 kg d'oxygène par heure, soit un jour de respiration en 3 h 20, avec très peu d'eau. L'hydrogène part dans sa cuve, sans usage pour l'instant ; le trop-plein part dans l'espace.
- L'oxygène s'affiche en heures d'air, jamais en kilogrammes : ce qui reste, sur ce que la réserve peut contenir. L'écran de l'électrolyseur ne le répète pas : il montre l'eau disponible, les jours d'air qu'elle donnerait en entier (« Oxygène à en tirer ») et l'hydrogène stocké. Il reste allumé sans courant.
- Il demande 6 kW, plus que ce qui reste libre : les modules les moins importants s'éteignent, sauf si le joueur en coupe d'autres avant. C'est le choix de cette boucle. Les pièces de confort s'éteignent d'abord, sanitaire puis chambre ; le réfectoire, qui fait vivre la station, garde son courant.
- Il s'arrête seul quand la réserve d'oxygène est pleine. Après une coupure de courant, il faut le relancer.
- Sans drone ni commande, l'eau finit par manquer, puis l'oxygène. Un voyage suffit à repartir.

## Filtration

Règles dans `scripts/filtration.gd`, vérifiées par `test_filtration.gd`, chiffres dans « filtration ».

- La machine du local technique recycle l'eau usée en eau propre : 10 litres par heure de la station. Elle travaille seule.
- Il y a trois niveaux de machine, qui rendent 50, 65 puis 80 % de l'eau usée. Le premier est là au départ, les suivants s'achètent au bureau, l'un après l'autre, pour 45 puis 90 crédits. La nouvelle machine se pose à la livraison.
- En marche, elle demande 1, 2 ou 3 kW de plus selon son niveau. Le réacteur suffit au meilleur, avec toutes les pièces allumées.
- Elle démarre quand il y a 5 litres d'eau usée, puis tourne jusqu'à la dernière goutte. Elle s'arrête sans courant ou quand la cuve d'eau propre est pleine ; l'eau usée attend.
- Elle ne dépend d'aucune vanne : la cuve est dans la même pièce.
- Le recyclage ralentit le manque d'eau sans l'empêcher. Avec cinq récoltes, six pâtes et six jus par jour, et deux fuites par semaine, la station perd environ 40, 31 ou 23 litres par jour selon le niveau : la cuve de départ tient 5, 6 ou 9 jours de la station. L'eau neuve vient de la glace, ou des commandes.

## Poste de commande du local technique

Règles dans `scripts/pupitre_technique.gd`, vérifiées par `test_pupitre_technique.gd`.

- La pièce a trois zones marquées au sol : l'électricité à gauche, l'eau à droite, l'oxygène au fond.
- De chaque côté, un écran étroit (`scripts/moniteur.gd`) ne montre que l'essentiel : l'électricité à gauche ; l'eau, l'oxygène et la fuite à droite. Ce qui inquiète passe en rouge.
- Il regroupe les commandes techniques de la station en quatre pages : énergie (réacteur, disjoncteur de chaque niveau), machines (électrolyseur, diffuseur d'air, fondoir, filtration), eau (vanne de chaque niveau) et modules (courant de chaque pièce).
- Le réacteur ne se commande qu'ici.
- Les autres commandes sur place marchent toujours, et les deux restent d'accord : fermer une vanne au poste tourne son volant.
- Il reste allumé sans courant, sur pile : le joueur peut relancer le réacteur ou le local technique d'ici.
- Le fondoir et la filtration ne s'arrêtent qu'au poste. Sinon, ils travaillent seuls.

## Écrans d'alertes

Règles dans `Moniteur` (`scripts/moniteur.gd`), vérifiées par `test_pupitre_technique.gd`.

- Il y en a un à chaque niveau de la colonne, face à l'ascenseur du personnel, et un dans la chambre. L'écran des alertes du bureau montre la même liste, en plus large. Ils restent allumés sans courant.
- En rouge, les dangers : fuite, réacteur, générateur de secours, air, réserves d'oxygène et d'eau, et manque de courant quand le réacteur tourne. La barre du titre clignote.
- En vert, ce qui attend le joueur : une demande d'arrimage, et les stocks de pâte et d'algues sous leur seuil (« alertes » dans `data/simulation.json`).
- La voix n'annonce pas les stocks bas.

## Terminal du bureau

Règles dans `scripts/terminal.gd`, vérifiées par `test_terminal.gd`. Ce que tous les écrans où l'on s'assoit ont en commun est dans `scripts/poste.gd`.

- Toute la gestion passe par cet écran. Le joueur s'assoit : ses touches font défiler l'écran, et la station continue de vivre. Les écrans autour ne servent qu'à surveiller : jauges, réserves, modules et arrimage (`scripts/suivi.gd`, vérifié par `test_suivi.gd`), alertes et quatre caméras.
- Six pages, une par sujet :
  - Messages : les dix derniers, datés (`scripts/journal.gd`, vérifié par `test_journal.gd`). Une alerte y est notée à son début et à sa fin.
  - Arrimage : autoriser ou refuser le vaisseau qui appelle, rien d'autre.
  - Commandes : les ressources.
  - Administration : la taxe d'arrimage et le prix de chaque produit. Valider ouvre le réglage, gauche et droite changent la valeur.
  - Station : pour agrandir la station, voir « Agrandir la station ».
  - Modules : un plan de la station en fil de fer (`scripts/carte_station.gd`). On y entre, et les quatre directions mènent à la pièce voisine à l'écran. Valider zoome sur la pièce choisie : ses meubles apparaissent, avec son état, son courant, ce qu'elle apporte, et ce qu'on peut y faire. On y coupe ou rétablit son courant, et on y améliore ses machines : le réacteur et le recycleur au local technique, les drones au hangar, la pompe dans la baie. L'appareil à améliorer se dessine alors à la place du module (« schema » de l'article), avec dessous ce qui change : « 50 > 65 % ». Échap revient au plan, puis en sort. Une pièce sans courant est en rouge, une pièce qui fuit clignote.
- La ligne choisie suit son action, même si la liste change pendant que le joueur lit.
- Une action refusée dit pourquoi.
- Aux niveaux 0 et 1, un petit terminal est dans le mur de l'anneau, face à l'ascenseur du personnel. Il n'a que deux pages, Messages et Arrimage, avec les mêmes messages et le même vaisseau que le bureau : ce qui est lu ou décidé à l'un l'est partout. Il est branché sur la colonne : le disjoncteur de l'étage ne l'éteint pas, l'arrêt du réacteur si.
- Le terminal ne coupe pas le courant de sa propre pièce, sinon rien ne permettrait de le rétablir. Sans courant au bureau, il s'éteint et rend la main au joueur, sauf si le réacteur est arrêté ou à sec : le groupe électrogène le garde alors allumé, pour commander.
- Le réacteur, les vannes et les disjoncteurs d'étage ne se commandent pas d'ici.

## Agrandir la station

Règles dans `scripts/chantier.gd`, vérifiées par `test_chantier.gd`, chiffres dans « extensions ».

- La page Station montre un étage à la fois, vu de dessus : haut et bas changent d'étage, gauche et droite vont d'un emplacement libre à l'autre. Valider ouvre la liste des modules à vendre, avec leur prix, ce qu'ils apportent et le courant qu'ils demandent.
- Un emplacement est un raccord libre, sur la colonne ou au fond d'un autre module, où au moins un module à vendre tient. Un module trop grand pour la place s'affiche en rouge et ne s'achète pas.
- Le joueur paie tout de suite. Le module arrive 12 heures de la station plus tard et se branche tout seul, pendant que la partie continue : son raccord s'ouvre, et l'eau, l'air et le courant y arrivent. Un seul chantier à la fois, à part des livraisons et des améliorations.
- Les modules à vendre :
  - Énergie, 120 crédits : 25 kW de plus que le réacteur, pour 1 kW demandé. Il s'arrête avec le réacteur, ou si on coupe son courant.
  - Réserve d'eau, 90 crédits : 400 L d'eau propre et 200 L d'eau usée en plus, livrée vide.
  - Culture, 150 crédits : six cuves d'algues de plus. Elle demande 12 kW : sans module d'énergie, les pièces les moins importantes s'éteignent.
  - Raffinerie, 250 crédits, soute à carburant, 200 crédits, et quai des cargos, 600 crédits : voir « Raffinerie et carburant » et « Ravitaillement des vaisseaux ». La station ne peut avoir qu'une raffinerie et qu'un quai.
  - Traitement, 300 crédits : recycle les déchets du réacteur et enrichit le minerai (« Uranium et déchets »).
- Un module acheté prend le numéro suivant, peut fuir comme les autres, et sa caméra s'ajoute à la régie.
- Pour essayer sans attendre : lancer le jeu avec `-- chantier`, qui donne 2 000 crédits et pose chaque module en 30 secondes.

## Caméras de sécurité

Règles dans `scripts/regie_cameras.gd`, vérifiées par `test_regie_cameras.gd`.

- Il y a une caméra dans chaque pièce, sauf dans la colonne, la chambre et le local sanitaire. Une caméra ajoutée dans un module apparaît toute seule dans la liste.
- Quatre écrans du bureau les montrent. Un petit écran à côté choisit laquelle suit chaque écran.
- Leur image est bleutée, alors que les écrans de texte sont verts. Une ligne claire la traverse de temps en temps, sur un écran ou un autre, jamais à la même vitesse (« cameras » dans `data/prototype.json`).
- Une pièce sans courant ne se voit plus : son écran affiche « signal perdu ».
- Les clients et le joueur s'y voient. Le corps du joueur (`scripts/corps_joueur.gd`, « corps » dans `data/prototype.json`) marche, s'arrête, porte et tend la main comme lui. Dans sa propre vue, il ne voit pas sa tête, mais ses mains, ses bras et ses pieds.

## Commandes

Règles dans `scripts/commandes.gd`, vérifiées par `test_commandes.gd`, chiffres dans « commandes ».

- Le joueur commande au terminal de son bureau. Toutes les commandes passent par le conglomérat Kessler-Moriyama, qui gère l'approvisionnement de la station : il n'y a pas d'autre fournisseur. Le joueur paie tout de suite, et la livraison arrive 12 heures de la station plus tard, soit 7 min 30 réelles.
- Quatre articles : 100 litres d'eau propre pour 40 crédits, une barre d'uranium pour 100, et l'évacuation d'une barre de déchets pour 30 (« Uranium et déchets »), et 100 kg de carburant pour 70. D'autres s'ajoutent dans « articles ».
- Les améliorations suivent les mêmes règles, à part, dans « ameliorations » : le niveau suivant du réacteur ou de la machine de recyclage, ou un drone de plus, livrés 12 heures plus tard.
- Une seule livraison à la fois. Ce qui ne tient pas dans la cuve attend à quai et se vide dès qu'il y a de la place : rien n'est perdu.
- Bureau coupé à la main, on ne peut pas commander, mais une livraison déjà payée arrive quand même.

## Vaisseaux et ventes

Règles dans `scripts/arrimage.gd`, vérifiées par `test_arrimage.gd`, chiffres dans « arrimage ».

- Un vaisseau à la fois demande à s'arrimer. Un son s'entend partout, et le joueur répond au terminal du bureau ou à celui d'un étage. Sans réponse après 4 heures de la station, soit 2 min 30 réelles, il repart.
- Au contrôle, un écran donne le nom du vaisseau amarré, ses clients et l'heure de son départ. Avant l'accord du joueur, il montre celui qui attend, en rouge. Sans courant, il s'éteint.
- Accepté, il s'arrime : la porte du sas porte son nom, et ses clients se présentent au portail (section suivante).
- Il paie alors tout de suite la taxe affichée quand il a fait sa demande. La changer ensuite ne vaut que pour les vaisseaux suivants. Refusé, il ne paie rien et repart.
- Le joueur règle la taxe au terminal, de 0 à 30 crédits. Elle change le nombre de vaisseaux : quatre par jour sans taxe, un de moins tous les 10 crédits.
- Un vaisseau amène un à trois clients. Chacun veut une pâte (4 crédits) et un jus (5 crédits). Une fois autorisés au portail, ils montent se servir eux-mêmes dans l'armoire froide, et paient chaque plat au moment où ils le prennent (« Trajet des clients »).
- Le joueur choisit le prix de chaque produit, de 1 à 10 crédits. Au prix normal ou en dessous, tous les clients achètent ; chaque crédit de plus en fait renoncer 15 %. Comme la taxe, un nouveau prix ne vaut que pour les vaisseaux qui appellent ensuite.
- S'il manque un plat dans l'armoire, ils se le font à la machine. S'il n'y a plus d'algues non plus, ils attendent 70 secondes réelles au plus. Le vaisseau part 5 heures (un peu plus de 3 minutes réelles) après son arrivée ou après la dernière entrée, mais jamais sans ses clients : l'heure passée, ils rentrent à bord. Servis, ils repartent plus tôt.
- Ils montent par le grand ascenseur, qui ne va pas au niveau 2. Celui du personnel est indépendant. Si le leur est coupé, ou si le réfectoire n'a plus de courant, ils ne prennent rien.
- Avec la taxe de départ et une armoire toujours pleine, la station gagne environ 85 crédits par jour. Une taxe trop basse ou trop haute rapporte moins.
- Un serveur pourra plus tard remplir l'armoire d'avance et servir à table.

## Trajet des clients

Règles dans `scripts/clientele.gd` et `scripts/client.gd`, chemins dans `scripts/chemins.gd`, vérifiées par `test_clientele.gd`. Chiffres dans `data/clients.json`.

- Sas, guichet du portail, ascenseur des clients, armoire froide du réfectoire, table, puis retour au vaisseau. Le premier va au guichet, les autres attendent sur les bancs.
- Dans le bras d'arrimage, ils marchent en file, sans se doubler, et passent au large des murs.
- Un équipage monte ensemble : les premiers entrés dans la cabine attendent les autres, encore au portail, 30 secondes au plus après la dernière entrée, 90 si le joueur est au portail pour s'en occuper. Le panneau de l'ascenseur dit « attend l'équipage ». Les portes ne se ferment sur personne. Si le joueur n'a pas répondu d'ici là, ils montent sans eux. Il redescend de la même façon.
- Les places où l'on peut marcher sont relevées dans la station au démarrage. Un module acheté en jeu ne les change pas : les clients n'y vont pas encore. Chacun prend le chemin le plus court et contourne le joueur, les autres et les meubles.
- Devant l'armoire, on passe un par un. Le client ouvre, se penche, prend un plat à la fois et paie à ce moment-là. Avec un repas, il s'assoit à une table libre, mange et boit, puis se relève.
- Si l'armoire n'a pas ce qu'il veut, il va à la machine à pâte, appuie sur le bouton de sa recette, attend, prend son plat et paie le même prix. Il se sert des algues et de l'eau de la station. Un par un aussi, et avant ou après le joueur : la machine sert au premier qui la lance. Le plat d'un client ne se prend pas à sa place.
- Si la machine ne peut rien faire non plus, il attend devant l'armoire, puis renonce. Dès que le joueur remplit l'armoire, il y revient.
- Chaque plat laisse une note (« satisfaction ») : 0 s'il ne l'a pas eu, 60 % fait lui-même à la machine, 80 % trouvé dans l'armoire, 100 % quand quelqu'un le servira. La moyenne s'écrit dans les messages au départ du vaisseau. Elle n'a pas encore d'effet : elle servira à la réputation.
- Si des clients veulent monter et d'autres descendre, la cabine prend d'abord ceux qui attendent là où elle se trouve.
- La cabine a cinq places. Pleine, elle part ; les autres attendent devant les portes et prennent le voyage suivant, à la montée comme à la descente.
- On sort de la cabine un par un, le plus près des portes d'abord, et on passe à l'armoire dans l'ordre de sortie. Deux personnes debout trop proches s'écartent d'un pas.
- Celui qui a fini avant ses équipiers va s'asseoir au bar et regarde Canal K-M. S'ils finissent dans moins de 12 secondes, il les attend à table.
- Un client gêné plus d'une seconde cherche un autre chemin et fait un pas de côté.
- Chaque visage est tiré au hasard : traits mélangés entre plusieurs modèles, teint, cheveux, barbe, lunettes, cicatrices, tenue. Le même tirage donne la même personne, au portail comme dans la station.

## Contrôle des visiteurs

Règles dans `scripts/pupitre_visiteurs.gd` et `scripts/portail.gd`, vérifiées par `test_visiteurs.gd` et `test_portail.gd`. Identités dans `data/visiteurs.json`.

- Autoriser un vaisseau ne fait pas entrer ses clients : ils attendent au portail du contrôle. Quand la première personne arrive au guichet, un écran montre sa fiche et deux choix : autoriser ou refuser. Le portrait est son vrai visage, celui qu'on voit derrière la vitre.
- Autorisée, elle passe le portail, qui se verrouille derrière elle, puis elle achète au réfectoire. Refusée, elle retourne au vaisseau et n'achète rien ; la taxe reste payée.
- L'identité, le visage et le casier sont tirés au hasard. Un casier chargé s'affiche en rouge : pour l'instant, c'est une information, sans conséquence si le joueur laisse entrer la personne.
- Sans réponse au portail, le vaisseau repart avec ses clients, 5 heures après son arrivée. Si tous sont refusés, il repart aussitôt.
- Sans courant au contrôle, l'écran s'éteint et le portail reste verrouillé.
- Le joueur passe par la porte du personnel, à côté.

## Où se trouve la station

Décidé par Julien le 29 décembre 2026. La station est au bord des anneaux de glace de **VX-967**, une géante gazeuse du système **Halden 3**, loin du système solaire. Les noms affichés sont dans `data/programmes.json` (« lieu ») ; `test_chaine.gd` refuse les noms de notre système solaire dans les textes.

Lunes et avant-postes de Halden 3, d'où viennent les visiteurs (`data/visiteurs.json`) : Skarn, Calder, Varga, Ostrel, Morne, Lysk, Tessier, Port-Halden, Mine 14, Dernier Quai, Corvane et Noroît. La Terre existe, mais elle est très loin.

## Canal K-M

Règles dans `scripts/chaine.gd`, vérifiées par `test_chaine.gd`. Textes et durées dans `data/programmes.json`.

- Le grand écran du réfectoire et celui de la chambre, face au lit, passent en boucle la chaîne du conglomérat, un peu plus de deux minutes et demie : indicatif, informations de la station, journal présenté, propagande, publicités, consignes de sécurité, météo des anneaux avec la place de la station, client du jour, classement des stations, horoscope, marchés et ciné-club. Dans chaque genre, tout passe avant de se répéter.
- Une partie est vraie : le menu avec les prix et les portions qui restent, le vaisseau à quai et son départ, le taux d'oxygène, ce que le dernier vaisseau a dépensé, et le nombre de personnes admises et refusées au portail. Ces nouvelles reviennent dans le bandeau qui défile, entre deux dépêches.
- Les présentateurs sont des personnages comme les autres, toujours les mêmes, et leur bouche bouge quand ils parlent. Le client du jour est la dernière personne admise au portail, avec son visage. Tant qu'il n'y en a pas, la chaîne diffuse un avis de recherche inventé, sans effet au portail.
- Le classement range la station parmi six autres selon ses crédits. Les autres ne bougent pas : c'est un repère, pas un concurrent.
- Quand la station a un problème, un flash remplace les affiches : le conglomérat assure que tout va bien.
- Les deux écrans montrent la même émission au même moment. Sans courant dans sa pièce, un écran s'éteint, et la chaîne continue sans lui.
- La chaîne n'a pas d'effet sur les clients.

## Fuites

Règles dans `scripts/fuites.gd`, vérifiées par `test_fuites.gd`, chiffres dans « fuites ».

- Un raccord lâche dans une pièce au hasard, une à deux fois par semaine : les journées doivent rester calmes. La première fuite arrive entre le deuxième et le quatrième jour, puis il se passe 3,5 à 7 jours entre une réparation et la fuite suivante. Pour essayer sans attendre, lancer le jeu avec `-- fuite` : la première arrive au bout de 30 secondes.
- Les raccords sont sur les tuyaux qui mènent l'eau à ce qui s'en sert : la machine à pâte, chaque bac d'algues, la cuve, le lavabo, la douche, les WC, les radiateurs, et l'entrée du réfectoire et du local sanitaire. Le bras d'arrimage et le contrôle ont le leur sur la conduite qui les traverse. La pièce est tirée au hasard d'abord, puis le raccord.
- Il n'y a qu'une fuite à la fois, et jamais deux de suite dans la même pièce si une autre est possible.
- Elle vide la réserve d'eau propre : 30 litres par heure de la station, soit la réserve de départ en un peu plus de 4 minutes réelles. Les siphons en récupèrent une partie, que la filtration rend peu à peu.
- Fermer la vanne de l'étage arrête l'eau, mais aussi les bacs et la machine à pâte de cet étage. Les tuyaux d'une pièce sans eau ne lâchent pas.
- La soudure n'est possible que si l'eau ne coule plus. Elle demande 4 secondes, mains libres, et garde son avancement si le joueur s'interrompt.
- Rouvrir la vanne avant la fin fait couler la fuite de nouveau. Réparée, rien ne rouvre la vanne à la place du joueur.
- L'alarme s'entend partout tant que l'eau se perd, et la voix de la station donne le niveau. Chaque vanne affiche l'étage qui fuit, et l'écran des alertes du bureau donne la pièce.

## Intrus, armes et isolement

Vérifié par `test_intrus.gd`, réglé dans « intrus », « lance_flammes », « isolement » et « sante ».

- Un blob vert peut apparaître au niveau 0 : dans le bras d'arrimage, la baie ou le hangar. Le premier vient entre le 5e et le 8e jour, les suivants tous les 6 à 12 jours. Il n'apparaît jamais là où des clients passent, ni dans un module fermé.
- Il part de quatre petits amas et en gagne un toutes les demi-heures de la station, toujours à côté d'un autre, au sol et sur les murs. Il ne sort pas de sa pièce, ne dépasse pas 40 % des endroits où il peut pousser, et 60 amas au plus.
- Tant qu'il est là : la voix annonce la menace et son niveau, les lampes rouges clignotent dans toute la station (elles pulsent lentement pour une panne de courant), les écrans d'alertes le disent, et sa pièce clignote en rouge sur le plan du bureau.
- Dans le bras ou la baie, plus aucun vaisseau n'appelle : c'est la quarantaine. Au hangar, plus aucun drone ne part.
- Le toucher blesse le joueur : sa vie passe de 100 % à 0 en 9 secondes.

### Le lance-flammes

- Il est à la salle d'armes, au niveau 2, dès le début. Le joueur le décroche, et ne porte rien d'autre. Clic gauche tenu : il tire, à 4,5 m.
- Un plein donne 14 secondes de feu. Un gros amas brûle en 0,8 seconde, et la flamme en touche plusieurs à la fois.
- Reposé au râtelier, il se remplit en 20 secondes avec l'hydrogène de la cuve, si la salle a du courant. Un plein prend 0,2 kg. Il est plein au début de la partie.
- Le feu brûle aussi l'oxygène de l'air : un plein entier coûte environ 0,7 point de taux.
- Il ne s'allume pas vers une personne.

### Les outils

- Le poste à souder est au râtelier d'en face. Avec lui, une fuite se soude en 2 secondes au lieu de 4. À mains nues, on peut toujours.

### Isoler un module

- Au bureau, page Modules, un module ouvert montre son oxygène et permet de fermer ses sas, puis de couper son arrivée d'oxygène. Tous les modules se ferment, sauf la colonne et le bureau, d'où l'on commande.
- On n'enferme personne : refus si le joueur est dedans, ou si un vaisseau est là et que ses clients passent par ce module.
- L'air du module part en 2 heures. Sous 5 % d'oxygène, le blob s'éteint en 6 heures. C'est plus long que le feu, mais sans danger.
- Pour rouvrir : rétablir l'oxygène, attendre que l'air revienne (2 heures), puis ouvrir les sas. Remplir le module prend 0,3 kg d'oxygène dans la réserve.
- Le passage des clients fermé, aucun vaisseau n'appelle. Le hangar fermé, aucun drone ne part.

### La vie du joueur

- Elle s'affiche en bas à gauche dès qu'elle n'est plus entière. Elle revient seule en 36 heures de la station, ou en 5 heures dans la chambre.
- Sous 35 %, la voix envoie le joueur dans sa chambre.
- À zéro, il perd connaissance et se réveille dans sa chambre avec la moitié de sa vie. L'arme est revenue au râtelier. La partie continue.

## Air

Vérifié par `test_air.gd`.

- L'air de la station contient 21 % d'oxygène, comme sur Terre. Le joueur en consomme en continu.
- L'oxygène de l'électrolyseur est stocké, comprimé, dans le réservoir du local technique. Son écran montre le niveau, les heures d'air et la pression, 200 bars quand il est plein. Il passe au rouge sous 20 %, et reste allumé sans courant.
- L'hydrogène de l'électrolyseur a sa propre cuve, dans l'autre coin : 5 kg, 350 bars quand elle est pleine. Son écran montre le niveau, les kilogrammes et la pression, et signale « cuve pleine » sans rouge : ce n'est pas un danger.
- Le diffuseur d'air puise dans le réservoir d'oxygène pour garder les 21 %. Il marche dès le départ, demande 1 kW et repart seul après une coupure de courant. Le joueur l'arrête avec un levier. Voyant vert : il marche. Rouge fixe : il est arrêté. Rouge clignotant : il manque de courant ou d'oxygène.
- Sans diffuseur, faute de courant ou de réserve, le taux baisse d'un point toutes les 4 heures de la station : alerte sous 19,5 %, soit 6 heures (moins de 4 minutes réelles), et air irrespirable sous 16 %, soit 20 heures (plus de 12 minutes réelles). Dans une vraie station, ce serait beaucoup plus lent.
- De retour, le diffuseur remonte le taux peu à peu, de plus de 2 points par heure.
- L'écran au-dessus du diffuseur trace les 24 dernières heures : le taux et l'oxygène stocké. Le même est sur le mur de gauche du bureau. Il reste allumé sans courant.
- Sous 19,5 %, le joueur le ressent, de plus en plus fort jusqu'à 16 % : il marche moitié moins vite, sa tête se balance et sa vue se trouble. Réglages dans `data/prototype.json`, « vertige ».
- Sous 16 %, l'air est irrespirable dans toute la station. Le souffle du joueur passe de 1 à 0 en 40 secondes. À 0, il perd connaissance.
- Si le taux remonte, le souffle remonte plus vite qu'il n'est descendu.
- Les algues qui poussent rejettent un peu d'oxygène dans l'air ; à 21 %, le surplus part dans le réservoir. Les six bacs réunis ne couvrent pas la respiration du joueur : ils retardent le manque d'air, sans l'empêcher. L'électrolyseur fait le reste.

## Bacs d'algues

Règles dans `scripts/bac_algues.gd`, vérifiées par `test_culture.gd`, chiffres dans « culture ».

- Un bac pousse en 6 heures de la station, soit 3 min 45 réelles, tant qu'il a du courant et de l'eau. Il boit et rejette de l'oxygène pendant ce temps.
- Sans eau ou sans courant, la pousse attend. Rien n'est perdu.
- Mûr, il ne boit plus et ne rejette plus d'oxygène : le récolter le relance. Il ne se récolte que mûr.
- Deux écrans dans les murs, de chaque côté de l'entrée (`scripts/moniteur.gd`), donnent la pousse de chaque cuve de leur rangée, numérotée sur son socle, et disent laquelle récolter. Une cuve sans eau passe en rouge. En bas, les algues déjà récoltées. Sans courant, ils s'éteignent.
- Au départ, un bac est mûr et les autres sont à des stades différents.

## Machine à pâte

Règles dans `scripts/machine_pate.gd`, vérifiées par `test_culture.gd`, chiffres dans « machine_a_pate ».

- Sa trémie est la réserve d'algues de la station. Ce qui déborde de la trémie est perdu.
- Elle a deux recettes, au choix du joueur. La **pâte** demande 1 kg d'algues, 1,5 L d'eau et 12 secondes. Le **jus protéiné** demande 0,5 kg d'algues, 4 L d'eau et 6 secondes. Une récolte de 2 kg donne donc deux pâtes ou quatre jus : le jus économise les algues et le temps, mais coûte bien plus d'eau.
- Elle prend les algues et l'eau au démarrage. Sans courant, elle attend et reprend où elle en était.
- Elle fait un plat à la fois et ne redémarre pas tant que le plateau est occupé.

## Objet porté

- Le joueur porte un seul objet à la fois : une récolte d'algues, une portion de pâte ou un verre de jus.
- Les pâtes et les jus se rangent chacun à leur étage de l'armoire froide, derrière le bar, où ils forment leur réserve. On peut les reprendre. Le joueur ouvre l'armoire avec la touche d'interaction ; elle se referme quand il s'éloigne. Le comptoir reste libre pour les clients.

## Panneau de test

Ouvert par F1, seulement dans les versions de travail du jeu. Il arrête le temps. Vérifié par `test_essais.gd` et la partie « essais » de la visite.

- Onglet Scénarios : la liste est dans `data/essais.json`, les effets dans `scripts/essais.gd`. Un scénario remet d'abord toute la station en ordre, place le joueur au bon endroit, puis déclenche la situation. L'argent, les modules achetés et les plats en réserve restent, sauf quand le scénario en a besoin.
- Chaque nouvelle boucle de jeu, alerte ou événement doit y avoir son scénario : un test échoue si une alerte ou un événement de `data/annonces.json` n'est couvert par aucun.
- Onglet Lumière : force des lampes, teinte et clarté des ombres du module où se trouve le joueur, et une remarque écrite. Les modules du même type changent ensemble. Tout est gardé dans `data/eclairages.json`, relu à la partie suivante.

## Voix de la station

Règles dans `scripts/annonces.gd`, vérifiées par `test_annonces.gd`, textes et durées dans `data/annonces.json`.

- Une voix sans émotion annonce les alertes dans toute la station : fuite d'eau avec son niveau et l'eau restante, réacteur arrêté, passage sur le générateur de secours quand ses lampes s'allument, air irrespirable, taux d'oxygène sous 19,5 % (redit chaque minute), réserve d'oxygène ou d'eau basse. Le taux d'oxygène en baisse s'affiche sans être dit.
- Elle parle juste après l'alarme. Une fuite qui coule et l'air irrespirable sont répétés toutes les 20 secondes ; les autres alertes sont dites une seule fois.
- Quand un vaisseau accepté s'arrime, elle annonce ses visiteurs au portail de sécurité. L'écran donne leur nombre et le nom du vaisseau.
- Quand le joueur a fini de souder, elle annonce une fois la fin de l'alerte, après les alertes plus urgentes.
- Deux annonces ne se chevauchent jamais : la plus urgente passe d'abord, dans l'ordre du fichier.
- Les phrases sont des fichiers son livrés avec le jeu (`assets/voix/`) : le joueur n'a rien à installer. Elles sont fabriquées par `tools/voix.py`, sur GitHub, à partir des textes. L'eau restante est arrondie à 5 % vers le bas. Le texte s'affiche en même temps en haut de l'écran.
- Elle donne l'étage, jamais la pièce : la trouver reste le travail du joueur.
