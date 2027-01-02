# Règles de la simulation

Ces règles sont codées dans `scripts/simulation.gd` et vérifiées par `test_simulation.gd`. Les chiffres sont dans `data/simulation.json`. La simulation ne connaît ni les scènes ni l'affichage : on lui dit combien de secondes passent, puis on lui demande l'état de la station.

## Temps

Une journée dans la station dure 15 minutes réelles au départ (`minutes_par_journee`), soit 37,5 secondes par heure. Le joueur la règle entre 5 et 60 minutes dans le menu, ouvert par Échap, et son choix est gardé. Les quantités et les délais « par heure » suivent cette horloge. Les durées du réacteur et de l'asphyxie sont en secondes réelles, car le joueur les vit en direct.

## Réserves

Glace, eau propre, eau usée, oxygène, hydrogène, algues, Nutri-G (pâte d'algues), Flux (boisson), uranium, déchets, minerai, méthane gelé, carburant et argent.

- Une réserve ne passe jamais sous zéro et ne dépasse jamais sa capacité. L'argent n'a pas de limite.
- Un retrait ou un ajout renvoie la quantité vraiment déplacée. Une machine sait ainsi si elle a eu tout ce qu'il lui fallait.

L'électricité n'est pas une réserve : ce qui est produit est consommé tout de suite, il n'y a pas de batterie.

## Courant

- Le réacteur produit 50 kW, puis 75 et 100 une fois amélioré au bureau, dans Station, pour 250 puis 500 crédits. Coupé, il ne s'arrête pas d'un coup : la production descend jusqu'à zéro en quelques secondes. Relancé, elle remonte, plus lentement.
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

- La pompe de la baie A1 est en panne au départ. Sa réparation se commande au bureau, dans Station, en ouvrant la baie, pour 60 crédits.
- Ensuite, sept vaisseaux sur dix demandent de 20 à 60 kg de carburant, en plus de leur visite. La demande d'arrimage le dit.
- Le joueur branche le tuyau à la main : il tient la touche d'interaction 5 secondes devant la pompe, les mains libres. On le voit sortir le raccord de son étui, l'enfiler sur la prise et visser la bague en trois tours de poignet (`scripts/pompe_vue.gd`, `scripts/tuyau_souple.gd`). Lâché avant la moitié, le raccord retourne dans son étui ; après, il tient sur le filetage. Le plein se fait ensuite tout seul, à 2 kg par seconde, et le tuyau se décroche à la fin. Le joueur peut partir.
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

- Le hangar, au niveau 0, est un module d'entrée de gamme (`scripts/hangar.gd`) : un rack de trois places, livré avec un seul drone. Les deux autres s'achètent au bureau, dans Station, en ouvrant le hangar, pour 80 puis 120 crédits.
- Le joueur envoie un drone depuis l'écran du hangar (`scripts/pupitre_drone.gd`). Il part vers les anneaux et revient 10 heures de la station plus tard, soit 6 min 15 réelles, avec 60 kg de glace.
- Le terminal des drones, 120 crédits, s'achète pour le bureau : le même écran que celui du hangar, pour commander tous les drones de la station sans descendre. S'il y a plusieurs hangars, chacun a sa page, avec gauche et droite ; l'écran d'un hangar ne montre que le sien.
- Les drones ont un numéro unique dans la station. Un drone acheté va dans le premier rack qui a de la place, et un drone autonome compte les voyages de tous les hangars avant de partir. Pour l'instant, un seul hangar existe : les modules plus grands sont le ticket 28.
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
- Il regroupe les commandes techniques de la station en cinq pages : énergie (réacteur, disjoncteur de chaque niveau), machines (électrolyseur, diffuseur d'air, fondoir, filtration), eau (vanne de chaque niveau), modules (courant de chaque pièce) et entretien (encrassement de chaque machine, sans rien à commander).
- Le réacteur ne se commande qu'ici.
- Les autres commandes sur place marchent toujours, et les deux restent d'accord : fermer une vanne au poste tourne son volant.
- Il reste allumé sans courant, sur pile : le joueur peut relancer le réacteur ou le local technique d'ici.
- Le fondoir et la filtration ne s'arrêtent qu'au poste. Sinon, ils travaillent seuls.

## Écrans d'alertes

Règles dans `Moniteur` (`scripts/moniteur.gd`), vérifiées par `test_pupitre_technique.gd`.

- Il y en a un à chaque niveau de la colonne, face à l'ascenseur du personnel, et un dans la chambre. L'écran des alertes du bureau montre la même liste, en plus large. Ils restent allumés sans courant.
- En rouge, les dangers : fuite, réacteur, générateur de secours, air, réserves d'oxygène et d'eau, et manque de courant quand le réacteur tourne. La barre du titre clignote.
- En vert, ce qui attend le joueur : une demande d'arrimage, et le stock d'algues sous son seuil (« alertes » dans `data/simulation.json`). La pâte et le jus n'ont pas d'alerte : ils se font avec les algues.
- La voix n'annonce pas le stock bas.

## Terminal du bureau

Règles dans `scripts/terminal.gd`, vérifiées par `test_terminal.gd`. Ce que tous les écrans où l'on s'assoit ont en commun est dans `scripts/poste.gd`.

- Toute la gestion passe par cet écran. Le joueur s'assoit : ses touches font défiler l'écran, et la station continue de vivre. Les écrans autour ne servent qu'à surveiller : jauges du courant, de l'eau et de l'oxygène (`scripts/suivi.gd`, vérifié par `test_suivi.gd`), alertes et quatre caméras. À gauche, une baie vitrée à mi-hauteur, aux angles coupés comme les sas, donne sur la géante gazeuse et ses anneaux (« fenetre » dans `data/modules.json`, image dans `shaders/espace.gdshader`).
- Tous les écrans de la station dorment quand le joueur ne peut pas les voir : autre étage, trop loin, ou dans son dos (`scripts/veille.gd`, « ecrans » dans `data/prototype.json`). Ils gardent leur image et la refont dès qu'il se tourne vers eux.
- Six pages, une par sujet :
  - Messages : les dix derniers, datés (`scripts/journal.gd`, vérifié par `test_journal.gd`). Une alerte y est notée à son début et à sa fin.
  - Arrimage : autoriser ou refuser le vaisseau qui appelle, rien d'autre.
  - Ressources : tout ce que la station a en réserve, avec une barre. En rouge, l'eau et l'oxygène sous 20 %. On y lit seulement.
  - Commandes : acheter des ressources.
  - Administration : la taxe d'arrimage et le prix de chaque produit. Valider ouvre le réglage, gauche et droite changent la valeur.
  - Station : un étage à la fois, vu de dessus. Haut et bas changent d'étage ; gauche et droite font le tour de la colonne, d'un module ou d'une place libre à l'autre. Une place libre sert à agrandir la station, voir « Agrandir la station ». Valider sur un module zoome dessus : il apparaît en fil de fer avec ses meubles, ce qu'il apporte et trois sous-menus. Échap remonte d'un cran à chaque fois.
    - Électricité : couper ou rétablir son courant.
    - Oxygène, sas : fermer ses sas, puis couper son arrivée d'oxygène. Absent pour la colonne et la pièce du terminal.
    - Améliorations : le réacteur et le recycleur au local technique, les drones au hangar, la pompe dans la baie, les deux écrans muraux et le terminal des drones au bureau. L'appareil à améliorer se dessine alors à la place du module (« schema » de l'article), avec dessous ce qui change : « 50 > 65 % ». Absent si le module n'a rien à améliorer.
- La ligne choisie suit son action, même si la liste change pendant que le joueur lit.
- Une action refusée dit pourquoi.
- À chaque niveau, un petit terminal est dans le mur de l'anneau, face à l'ascenseur du personnel. Il n'a que deux pages, Messages et Arrimage, avec les mêmes messages et le même vaisseau que le bureau : ce qui est lu ou décidé à l'un l'est partout. Il est branché sur la colonne : le disjoncteur de l'étage ne l'éteint pas, l'arrêt du réacteur si.
- Le terminal ne coupe pas le courant de sa propre pièce, sinon rien ne permettrait de le rétablir. Sans courant au bureau, il s'éteint et rend la main au joueur, sauf si le réacteur est arrêté ou à sec : le groupe électrogène le garde alors allumé, pour commander.
- Le réacteur, les vannes et les disjoncteurs d'étage ne se commandent pas d'ici.

## Plan mural du bureau

Règles dans `Terminal.defauts` (`scripts/terminal.gd`), vérifiées par `test_terminal.gd`. L'écran est `scripts/ecran_plan.gd`, son dessin `scripts/image_plan.gd`.

- C'est une amélioration du bureau, 90 crédits, comme l'écran de l'air à côté, 60 crédits. Au départ, le mur est nu ; chaque écran apparaît à la livraison (« apparait » dans « ameliorations »).
- Sur le mur de gauche du bureau, à gauche de l'écran de l'air, toute la station en fil de fer. On le lit, on n'y agit pas.
- Une pièce qui a un défaut est en rouge, avec un symbole par défaut : sas fermés, sans oxygène (coupé, ou sous le taux d'alerte), sans courant. Une pièce qui fuit ou envahie par le blob est aussi en rouge, sans symbole : l'écran des alertes dit laquelle.
- L'image est fixe, pour ménager les performances : elle n'est refaite que si l'état d'une pièce change ou si un module s'ajoute.
- Il reste allumé sans courant.

## Agrandir la station

Règles dans `scripts/chantier.gd`, vérifiées par `test_chantier.gd`, chiffres dans « extensions ».

- Dans la page Station, valider sur une place libre ouvre la liste des modules à vendre, avec leur prix, ce qu'ils apportent et le courant qu'ils demandent.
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
- Cinq articles : 100 litres d'eau propre pour 40 crédits, une barre d'uranium pour 100, et l'évacuation d'une barre de déchets pour 30 (« Uranium et déchets »), 100 kg de carburant pour 70, et un kit médical pour 35. D'autres s'ajoutent dans « articles ».
- Les améliorations suivent les mêmes règles, à part, dans « ameliorations » : le niveau suivant du réacteur ou de la machine de recyclage, un drone de plus, ou un écran au bureau, livrés 12 heures plus tard.
- Une seule livraison à la fois. Ce qui ne tient pas dans la cuve attend à quai et se vide dès qu'il y a de la place : rien n'est perdu.
- Bureau coupé à la main, on ne peut pas commander, mais une livraison déjà payée arrive quand même.
- La citerne de 400 litres d'eau (130 crédits) demande le module Réserve d'eau : sans ses cuves, elle ne tiendrait pas. Les 100 litres ordinaires s'achètent toujours.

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
- Cette note baisse avec la saleté des pièces où ils passent, jusqu'à 60 % de moins dans une station tout à fait sale (« lavage », « avis »). Elle perd 8 points par crédit au-dessus du prix normal, et en gagne autant en dessous.
- En partant, ils disent ce qui leur a déplu : la saleté, les prix, devoir se servir à la machine, ne pas trouver ce qu'ils voulaient.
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

## Discuter avec un client

Le joueur vise un client et le fait parler (ticket 59). On peut aborder quelqu'un qui marche, mange ou attend, mais pas au portail, en ascenseur ou devant ses portes, ni les mains dans l'armoire (`Clientele.abordable`). Seul ce client s'arrête ; le temps de la station et les autres clients continuent.

Le joueur a trois choix, les uns sous les autres, demandé par Julien le 1er janvier 2027 : l'avis sur la station, ce qui manque, et « Bonne route » pour partir. Les réponses viennent de `scripts/avis.gd`, sans rien inventer, et le plus gênant passe d'abord :

- **la station** : danger en cours, gelée, saleté, pièce sans courant, portail encore fermé, plat introuvable, prix au-dessus du normal, repas fait à la machine ; sinon la vue de l'observatoire, puis la propreté ;
- **ce qui manque** : lumière, plats dans l'armoire, prix plus bas, observatoire, ou rien.

Chaque personne garde sa façon de parler. Textes et cadrage : `data/paroles.json` ; vue et panneau : `scripts/discussion.gd`.

## Où se trouve la station

Décidé par Julien le 29 décembre 2026. La station est au bord des anneaux de glace de **VX-967**, une géante gazeuse du système **Halden 3**, loin du système solaire. Les noms affichés sont dans `data/programmes.json` (« lieu ») ; `test_chaine.gd` refuse les noms de notre système solaire dans les textes.

Lunes et avant-postes de Halden 3, d'où viennent les visiteurs (`data/visiteurs.json`) : Skarn, Calder, Varga, Ostrel, Morne, Lysk, Tessier, Port-Halden, Mine 14, Dernier Quai, Corvane et Noroît. La Terre existe, mais elle est très loin.

## Autour de la station

Demandé par Julien le 31 décembre 2026 : par les vitres, on voit en temps réel la géante gazeuse, ses anneaux, des blocs de glace, le soleil et les étoiles. Règles dans `scripts/orbite.gd` (sans affichage), chiffres dans `data/espace.json`, affichage dans `scripts/ciel.gd`. Vérifié par `test_orbite.gd`.

- **Premier mouvement : la station autour de la planète.** Un tour dure 24 heures de la station, soit une journée de 15 minutes réelles. La station montre toujours le même côté à la planète, comme la Lune à la Terre : par la vitre, la planète reste donc à sa place et c'est le soleil qui fait le tour du ciel. La planète passe de pleine à croissant, et la lumière entre dans le bureau sous un angle qui change.
- **Éclipse.** Une fois par tour, la planète cache le soleil pendant une à deux heures et demie de la station, soit 30 à 90 secondes réelles : plus de lumière par la vitre, blocs et anneaux dans l'ombre.
- **Second mouvement : la planète autour du soleil.** Une année dure 28 jours de la station. Le soleil monte jusqu'à 10° au-dessus des anneaux, puis descend autant en dessous : l'angle de la lumière et la durée de l'éclipse changent lentement.
- La planète tourne aussi sur elle-même en 90 heures de la station : ses nuages défilent.
- Ces mouvements n'ont aucun effet sur les ressources : c'est de l'ambiance.
- **Ce qui est vrai et ce qui est peint.** Planète, anneaux lointains, soleil et étoiles sont calculés par un shader, avec les bonnes directions et les bonnes proportions, mais pas en objets de milliers de kilomètres. Les blocs à moins de 3 200 mètres sont de vrais objets en 3D, qui dérivent et tournent.

Seul ce que le joueur peut voir est dessiné (`scripts/veille.gd`) :

- l'espace, les blocs et la lumière du soleil, seulement si une vitre ou un sas vers l'extérieur est devant lui, au même étage, à moins de 30 mètres ;
- les modules de son étage ; les deux étages voisins quand il est entre les deux ; toute la station quand il voit dehors. Chaque étage a son calque d'affichage, à partir du 13e. Les caméras de sécurité, elles, montrent toujours l'étage qu'elles filment.

## Néons et ambiance

Ce que la station fait voir et entendre quand il ne se passe rien. Réglages : `data/ambiance.json`. Rien ici ne change les ressources ni l'opinion des visiteurs.

**Néons.** Trois modèles, choisis par Julien le 31 décembre 2026 : le caisson étanche dans les pièces humides (sanitaire, culture), la rampe à lamelles dans les pièces industrielles (technique, arrimage, hangar, salle d'armes, modules de production), la réglette à deux tubes nus ailleurs. Chaque néon a deux tubes. Le premier est toujours sain ; le second peut être :

- mort : grillé, il reste éteint ;
- clignotant : allumé presque tout le temps, il a deux à quatre ratés brefs toutes les 18 à 70 secondes, avec un petit claquement de relais ;
- faible : en fin de vie, sa lumière monte et descend lentement, sans jamais s'éteindre.

La lumière de la pièce suit la moyenne des deux tubes, mais garde toujours au moins 45 % de sa force. Une coupure ne dépasse jamais trois éclairs par seconde, le seuil à partir duquel une lumière peut déclencher une crise d'épilepsie ; un test le vérifie. La plupart des néons sont blancs ; quelques vieux tubes tournent au jaune, un sur trois au plus. Le réglage de lumière du panneau F1 s'applique par-dessus.

**Ventilation.** Chaque pièce a la sienne, plus grave dans les pièces de machines, presque inaudible dans la chambre. Quand le courant tombe, elle ralentit et se tait en quatre secondes : le silence fait partie de la panne.

**Ventilateurs.** Le réfectoire, la chambre et les toilettes-douches ont un ventilateur encastré au plafond, éclairé par-dessus : l'ombre de ses pales tourne au sol. Il suit la ventilation de la pièce et s'arrête avec elle. Il tourne assez lentement pour que moins de trois pales par seconde passent devant la lampe.

**Vapeur.** Le circuit de refroidissement et la raffinerie lâchent une bouffée toutes les 14 à 40 secondes tant qu'ils ont du courant. La machine à pâte fume pendant qu'elle cuit. Une fuite, elle, crache de l'eau, siffle sans arrêt et fait une flaque : on ne peut pas les confondre.

**Flammes.** Chaque foyer d'incendie superpose trois nappes de flammes, des lambeaux qui s'arrachent, des braises, une fumée noire qui monte au plafond et une tache de suie aux veines rouges. La lueur du feu danse sans à-coups : jamais d'éclairs. Vingt foyers, le pire cas, coûtent environ 1,2 milliseconde par image sur le PC de Julien. Dessin : `shaders/incendie.gdshader` et `_flammes` dans `tools/construire_scenes.gd`.

**Gouttes.** Elles tombent du robinet, de la pomme de douche et de quelques tuyaux, toutes les 4 à 15 secondes, avec ou sans courant. Ce n'est pas une fuite : elles ne coûtent pas d'eau.

**Tôle.** La coque grince au loin toutes les 80 à 240 secondes.

## Bruits de pas

Un pas tous les 1,35 mètre en marchant, tous les 2,05 mètres en courant : la cadence reste presque la même, et le son monte à peine, car Julien les veut discrets. Un seul coup par pas, à intervalles égaux : le talon puis la semelle s'entendaient comme deux pas, puis un silence. Ils suivent la distance vraiment parcourue au sol : ni pousser un mur, ni l'ascenseur, ni l'échelle n'en font. Sur un caillebotis (« fosses » de `data/modules.json`), le pas sonne plus clair. Le timbre, un choc puis une plaque qui résonne un tiers de seconde, est réglé d'après les mesures d'un enregistrement choisi par Julien (youtube.com/watch?v=IVAJqF6jYe0, à 1 min 54) ; aucun son n'en est repris. Le joueur les baisse ou les coupe dans les options (« Bruits de pas »). Longueurs et volumes : « joueur », « pas » dans `data/prototype.json` ; rythme dans `scripts/foulee.gd`, sons dans `Sons.pas`.

## Image, reflets et charpente

Demandé par Julien le 31 décembre 2026 : un rendu qui impressionne, avec trois références, le cassette futurisme, Alien et Blade Runner. Rien ici ne change les règles du jeu.

- **Pellicule.** L'image passe par `shaders/pellicule.gdshader` : halo chaud autour des lumières, ombres froides et clartés ambrées, grain, bords assombris. Elle se pose sous l'interface : la barre, les menus et les textes restent nets. Chaque effet se règle dans « image » de `data/ambiance.json`, et disparaît à 0.
- **Reflets.** Le sol a des plaques grasses, presque lisses, où se voient les néons. Chaque module porte une sonde qui donne au métal le reflet de sa propre pièce ; Eclairage la baisse quand le courant tombe, sinon le métal brillerait dans le noir. Un test le vérifie.
- **Charpente.** Poutrelles et échelles à câbles au plafond, gaines dans les angles (« charpente » dans `data/ambiance.json`). Rien de tout cela ne se heurte. Un test vérifie qu'une poutrelle ne traverse ni un néon, ni un ventilateur, ni une lampe de secours.
- **Machines.** Réacteur, groupe électrogène, cuve d'eau, filtration, fondoir, électrolyseur, diffuseur et cuves d'algues sont modélisés par `tools/objets/machines.py`. Comme pour le mobilier, on heurte toujours le volume simple d'avant.
- **Arêtes.** Toutes les boîtes de métal et de plastique ont leurs arêtes cassées (`scripts/biseau.gd`), pour accrocher la lumière. Leurs faces ne bougent pas.
- **Enseigne du bar.** Un néon annonce au-dessus du comptoir le Nutri-G n° 4, une pâte d'algues visqueuse et peu ragoûtante, demandé par Julien. Dessin choisi par lui : une buse qui pousse la pâte en boudin. Il s'éteint avec le courant de la pièce, et ne clignote pas.

## Entrée dans une pièce

Demandé par Julien le 31 décembre 2026 : à chaque nouvelle pièce, l'impression d'entrer dans un film. Réglages : « mise_en_scene » dans `data/ambiance.json`. Rien ici ne change les règles du jeu.

- **Projecteurs.** Chaque pièce a un à trois faisceaux dans la brume, placés pour être vus du seuil, souvent un froid contre un chaud. Un seul par pièce fait des ombres, car elles coûtent cher ; un test le vérifie. Ils suivent le courant de la pièce.
- **Néons en veille.** Quand personne n'est dans une pièce depuis 12 secondes, ses néons dorment : il ne reste que les projecteurs, les écrans et les petites lampes. Dès que le joueur ou un client entre, ils se rallument un par un, du plus proche au plus lointain, avec un claquement, en 1,6 seconde au plus. Aucun ne clignote. La veille n'économise pas de courant : c'est de l'image, pas une règle.
- **Sans courant,** entrer n'allume rien. Un test vérifie le tout.

## Observatoire

Module à acheter au bureau (220 crédits, un seul), demandé par Julien, fait le 1er janvier 2027. Une baie sur tout le mur du fond, deux bancs, presque pas de lumière.

- Le joueur s'assoit sur un banc : plus rien à l'écran, il tourne la tête librement, et se lève en marchant (`scripts/banc_vue.gd`, `Joueur.se_poser`).
- Éclairé, il ajoute 0,15 au contentement des clients (« avis », « vue », dans `data/simulation.json`), sans faire oublier la saleté. Vérifié par `test_arrimage.gd`. Les clients n'y montent pas encore.

## Radar d'approche

Dans un tube rond encastré au mur de la salle de contrôle (`scripts/radar_vue.gd`). Écran vide sans vaisseau, écho au bord quand un vaisseau appelle, écho près du centre quand il est à quai. Il s'éteint avec le courant. Réglages : « radar » dans `data/ambiance.json`.

## Verre des clients

À table, un verre ne bouge que tenu : la main se tourne, se referme dessus, le porte à la bouche, l'incline, puis le repose. Deux bouchées, une gorgée. La visite automatique (partie `machine`) mesure à chaque image qu'il reste dans la main quand il est tenu, et immobile quand il est posé.

## Entrée de la machine à Nutri-G

Demandé par Julien le 31 décembre 2026 : pas d'étiquette « algues », trop générique. Un « IN » au pochoir, une flèche et de la pâte séchée qui a débordé montrent où entre la matière. L'écran de la machine dit laquelle et combien. Modèle « Tremie » dans `tools/objets/machines.py`.

## Couloirs, sas et tôles

Demandé par Julien le 31 décembre 2026 : du métal industriel partout, et surtout dans les couloirs et les sas. Pièces modélisées par `tools/objets/couloirs.py`, relief des tôles dessiné par `tools/toles.gd`.

- **Bras d'arrimage.** Il fait 4,6 m de large, dont 0,8 m de paroi technique de chaque côté (« doublure » dans `data/modules.json`) : on y marche sur 2,7 m, comme avant. La saleté, le blob et le jet ne comptent que cette partie-là. Les deux raccords latéraux s'ouvrent au fond d'un renfoncement.
- **Fosses.** Les pièces techniques ont une bande de caillebotis au-dessus d'une fosse à tuyaux (« fosses » : position et taille, longueur en mètres entiers). On marche à plat dessus, elle se salit et se lave comme le reste du sol. Un test vérifie qu'aucun meuble n'y est posé. Le réfectoire, le bureau, la chambre et les sanitaires gardent un sol plein.
- **Lumière.** Sous les grilles, elle est orange, verte dans la culture, bleue là où passe l'eau (« fosses » et « couloirs » dans `data/ambiance.json`). Elle s'éteint avec le courant de la pièce, comme les claustras, les tubes et les feux ambre des portes.
- **Portes.** Toutes les portes sont à lames et remontent dans un caisson. Les mêmes dimensions qu'avant, donc les mêmes règles de passage.
- **Bouches d'aération.** Çà et là au pied des murs, une petite grille ; de certaines sort une bouffée de vapeur, au même rythme que les machines et seulement avec du courant (« bouches » dans `data/ambiance.json`). Rares et irrégulières, exprès.
- **Tôles.** Les joints, vis et larmes des murs, sols, plafonds et capotages suivent la pièce posée : ils restent d'aplomb sur un mur en biais.

## Mobilier

Demandé par Julien le 31 décembre 2026, dans l'esthétique cassette futurisme : plastique crème, vinyle orange brûlé, claviers mécaniques, lecteurs de cassettes, de disquettes et de bandes. Modèles faits par `tools/objets/mobilier.py`.

- **Volumes solides.** Un modèle ne fait qu'habiller le volume simple d'avant (« habiller » dans `tools/atelier.gd`). On heurte toujours ce volume : les trajets des clients et les places assises ne changent pas quand on redessine un meuble, tant que ses dimensions restent les mêmes.
- **Claviers.** De vrais claviers mécaniques à l'ancienne (`tools/objets/claviers.py`), d'après la référence de Julien : châssis beige en coin, touches crème hautes et creusées, lettres AZERTY gravées, touches de fonction en biais, grille d'aération, cordon en spirale. Aucune marque. Trois modèles : un grand au terminal du bureau, un court à la régie et aux drones, un court sans cordon aux postes étroits (`CLAVIERS` dans `tools/construire_scenes.gd`).
- **Consoles.** Leurs boutons ne s'allument pas : ils ne disent rien au joueur, seuls les écrans et les voyants des machines comptent.
- **Armoires à bandes.** Une dans le bureau, une au local technique, deux au contrôle. Leurs bobines avancent par à-coups tant que la pièce a du courant (« bandes » dans `data/ambiance.json`). C'est un décor, sans effet sur le jeu.

## Canal K-M

Règles dans `scripts/chaine.gd`, vérifiées par `test_chaine.gd`. Textes et durées dans `data/programmes.json`.

- Le grand écran du réfectoire et celui de la chambre, face au lit, passent en boucle la chaîne du conglomérat, un peu plus de deux minutes et demie : indicatif, informations de la station, journal présenté, propagande, publicités, consignes de sécurité, météo des anneaux avec la place de la station, client du jour, classement des stations, horoscope, marchés et ciné-club. Dans chaque genre, tout passe avant de se répéter.
- Une partie est vraie : le menu avec les prix et les portions qui restent, le vaisseau à quai et son départ, le taux d'oxygène, ce que le dernier vaisseau a dépensé, et le nombre de personnes admises et refusées au portail. Ces nouvelles reviennent dans le bandeau qui défile, entre deux dépêches.
- Les présentateurs sont des personnages comme les autres, toujours les mêmes, et leur bouche bouge quand ils parlent. Le client du jour est la dernière personne admise au portail, avec son visage. Tant qu'il n'y en a pas, la chaîne diffuse un avis de recherche inventé, sans effet au portail.
- Le classement range la station parmi six autres selon ses crédits. Les autres ne bougent pas : c'est un repère, pas un concurrent.
- Quand la station a un problème, un flash remplace les affiches : le conglomérat assure que tout va bien.
- Les deux écrans montrent la même émission au même moment. Sans courant dans sa pièce, un écran s'éteint, et la chaîne continue sans lui.
- La chaîne n'a pas d'effet sur les clients.

## Usure et entretien

Règles dans `scripts/usure.gd`, vérifiées par `test_usure.gd` et la partie « depannage » de la visite. Les chiffres sont dans « usure » de chaque machine.

- Le treuil de chaque ascenseur se graisse à la manivelle, sur la trappe à côté des portes, à n'importe quel étage. Une cabine en route finit son trajet : personne ne reste enfermé.
- Quatre autres machines s'encrassent en travaillant : chaque cuve d'algues, la machine à pâte, la filtration et le refroidissement du réacteur. Arrêtées, elles ne se salissent pas.
- Ce que montre une machine : une aiguille, une couleur ou un mot, jamais un pourcentage. Le réacteur a un cadran de pression dont l'aiguille va du vert au rouge ; le lance-flammes a le sien et se dit plein, entamé, presque vide ou vide. Les vrais écrans d'ordinateur gardent leurs mesures.
- Tout geste maintenu se suit sur un anneau autour du viseur, sans chiffre.
- Jusqu'à la moitié, rien ne change. Au-delà, le nettoyage est proposé et le rendement baisse peu à peu.
- Nettoyer : mains libres, maintenir la touche d'interaction quelques secondes sur la machine. Interrompu, l'avancement reste. La machine repart à neuf.
- Une machine complètement encrassée est en crise :

| Machine | Tient environ | Négligée |
| --- | --- | --- |
| Cuve d'algues | 240 heures de pousse | elle pousse à 40 % de sa vitesse |
| Machine à pâte | 160 plats | bouchée, elle ne prépare plus rien |
| Filtration | 1 200 litres | elle ne rend plus que la moitié de l'eau |
| Ascenseur des clients | 170 trajets | grippé, il s'arrête : les clients ne montent plus au réfectoire |
| Ascenseur du personnel | 420 trajets | grippé, il s'arrête : restent les échelles |
| Refroidissement du réacteur | 14 000 kWh | surchauffe : arrêt d'urgence, toute la station s'éteint |
| Grille de vapeur du réacteur | 10 000 kWh | bouchée, la pression du réacteur monte 40 % plus vite |

- Grille de vapeur : voir ci-dessous.
- Après une surchauffe, le réacteur ne repart pas tant que le circuit n'est pas purgé, au volant posé sur le réacteur. La purge marche sans courant.
- Les départs sont décalés, pour que tout ne soit pas sale le même jour.
- L'écran des cuves signale celles qui sont à nettoyer. La page Entretien du poste technique donne l'état de toutes les machines.

### Grille de vapeur

Règles dans `scripts/echappement.gd`, vérifiées par `test_echappement.gd` et la partie « depannage » de la visite. Chiffres dans « echappement » du réacteur.

- La vapeur du refroidissement suit un gros conduit et sort dans le local technique par une grille à quatre volets, d'après une photo de Julien.
- Elle sort par jets, tant que le réacteur tourne. Pression basse : un jet faible d'une seconde, toutes les 24 à 40 secondes. Pression au plus haut : un jet fort de trois secondes, toutes les 2 à 4 secondes. On entend donc le danger sans regarder le cadran.
- La vapeur encrasse le grillage derrière les volets. Jusqu'à la moitié, elle passe bien. Au-delà, elle sort étouffée et la pression monte plus vite, jusqu'à 40 % de plus.
- Nettoyer : mains libres, maintenir la touche d'interaction cinq secondes. Le joueur relève les volets, et les mailles se dégagent sous ses yeux. Aucun jet pendant ce temps.
- Même bouchée, elle laisse plus de deux jours entre l'avertissement du réacteur et l'arrêt d'urgence.
- Chaque volet est un petit pendule (`scripts/grille_vue.gd`) : il bat à son rythme, retombe sur sa butée et claque plus ou moins fort selon sa vitesse.

## Crasse et jet haute pression

Règles dans `scripts/crasse.gd` (la saleté d'une pièce) et `scripts/depot.gd` (où elle se dépose), vérifiées par `test_crasse.gd` et la partie « lavage » de la visite. Chiffres dans « lavage » de `data/simulation.json`.

- Le sol se salit surtout là où l'on marche (de chaque porte vers le milieu de la pièce, et tout le tour des ascenseurs dans la colonne) et au pied des murs. Un mur ne se salit que près du sol, à une hauteur irrégulière, moins d'un mètre. Le haut des murs et le plafond restent propres.
- Une pièce propre devient tout à fait sale en 320 heures (le réfectoire) à 640 heures (le bureau et la chambre) : deux à quatre semaines. La station commence déjà un peu sale ; un module neuf est propre.
- La saleté vient par petites zones d'un mètre et demi environ, chacune à son tour (« zones »), demandé par Julien le 1er janvier 2027. Une zone se salit en un jour ou deux, pendant que les autres restent comme elles sont : il y a chaque jour un petit coin à laver, jamais toute la pièce d'un coup. Pour finir, tout se salit en autant de temps qu'avant, et chaque zone une seule fois par cycle.
- Chaque surface est découpée en cases de 4 centimètres. Une case se souvient du « niveau » de saleté de la pièce quand le jet l'a lavée ; sa saleté est ce qui est tombé sur sa zone depuis, multipliée par ce qui se dépose à cet endroit. Le temps ne coûte donc aucun calcul.
- Le nettoyeur haute pression est au râtelier d'outils. Clic gauche tenu : le jet lave un rond de 20 centimètres de rayon de près, 48 au bout de ses 5 mètres, d'un coup ou presque. Il lave les deux côtés d'un angle, jamais derrière une cloison.
- Il prend 0,15 litre d'eau propre par seconde ; 85 % revient en eau usée, que la filtration recycle. Sans eau propre, il ne marche pas.
- Une seule jauge, en haut à gauche, montre la propreté de la pièce qu'on nettoie. Seul compte ce que le joueur peut atteindre : ce qui est caché derrière un meuble est laissé de côté. À 95 %, le reste part tout seul, la surface brille et une note sonne ; quand la pièce entière est finie, c'est un petit air.
- Clic droit tenu : ce qui reste à laver ressort en jaune, et la souris guide le jet sans tourner la tête, jusqu'au bord de la vue (« jet_libre » dans `data/prototype.json`). Relâché, le jet revient devant.
- Un blob détruit, au feu ou privé d'air, éclate : chaque amas laisse une flaque de gelée verte de 40 à 80 centimètres au sol et au pied des murs. Elle ne part pas toute seule, et il faut insister quatre fois plus longtemps au jet. Tant qu'il en reste, les écrans d'alertes indiquent la pièce, et les clients qui y passent s'en plaignent.
- La propreté des pièces où passent les clients change leur avis (« Vaisseaux et ventes »).

## Pannes électriques

Règles dans `scripts/pannes.gd`, vérifiées par `test_pannes.gd`, chiffres dans « pannes ». Pour essayer sans attendre, lancer le jeu avec `-- panne`.

- Le boîtier électrique d'un module grille, et le module s'éteint. La première panne arrive entre le 3e et le 5e jour, les suivantes 5 à 9 jours après la réparation.
- Chaque boîtier est près de l'entrée : réfectoire, culture, local sanitaire, chambre, contrôle, hangar. Le local technique, la colonne, le bureau et la salle d'armes n'en ont pas : le joueur garde toujours de quoi réparer.
- Pour réparer : prendre la trousse d'électricien à la salle d'armes, couper le module ou son niveau, maintenir la touche d'interaction 5 secondes sur le boîtier, puis remettre le courant. Sous tension, le boîtier fait des étincelles et refuse la réparation.
- Une seule panne à la fois, jamais deux de suite au même endroit, jamais là où des clients passent.

## Incendie

Mêmes règles que le blob (`scripts/intrus.gd`), avec les réglages d'« incendie » et d'« extincteur ». Vérifié par `test_pannes.gd`. Pour essayer, lancer le jeu avec `-- incendie`.

- Le feu prend au réfectoire, à la culture ou au local technique. Le premier entre le 6e et le 9e jour, les suivants tous les 8 à 14 jours.
- Il part de deux foyers et en gagne un toutes les 20 minutes de la station environ, 20 au plus. Il ne sort pas du module.
- Il consomme l'oxygène de l'air et brûle le joueur. L'alarme sonne et les lampes rouges clignotent.
- Négligé jusqu'au bout, il grille le boîtier électrique du module : il faudra aussi réparer la panne. Au local technique, qui n'en a pas, il ne prend que de l'air.
- Un extincteur est accroché dans la colonne à chaque niveau. Clic gauche tenu : 14 secondes de jet, à 4 mètres. Raccroché, il se recharge en 30 secondes.
- À côté de chaque extincteur, une alarme se tire à la main (`scripts/alarme_incendie.gd`, « alarme »), demandée par Julien le 1er janvier 2027. Sirène et lampes rouges dans toute la station, plus aucun vaisseau reçu, et un message dit où est le feu, ou qu'il n'y en a pas. On la tire encore pour l'arrêter ; sans feu, elle s'arrête seule au bout de 90 secondes.
- Couper l'oxygène du module l'étouffe aussi, comme le blob.
- Un seul malheur à la fois : ni incendie ni panne pendant une fuite, un blob, ou l'un de l'autre.

Le jet de l'extincteur est dessiné en couches par `_poudre` (`tools/construire_scenes.gd`) et `shaders/poudre.gdshader` : un souffle serré, des volutes qui freinent, un nuage qui retombe, et la poudre qui roule sur ce qu'elle frappe. Elle prend la lumière de la pièce : une couleur fixe faisait un halo blanc, ou noir.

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

- Il est à la salle d'armes, au niveau 2, dès le début. Le joueur le décroche, les mains libres. Clic gauche tenu : il tire, à 4,5 m.
- Un plein donne 14 secondes de feu. Un gros amas brûle en 0,8 seconde, et la flamme en touche plusieurs à la fois.
- Reposé au râtelier, il se remplit en 20 secondes avec l'hydrogène de la cuve, si la salle a du courant. Un plein prend 0,2 kg. Il est plein au début de la partie.
- Le feu brûle aussi l'oxygène de l'air : un plein entier coûte environ 0,7 point de taux.
- Il ne s'allume pas vers une personne.

### Les outils

- Le poste à souder est au râtelier d'en face. Avec lui, une fuite se soude en 2 secondes au lieu de 4. À mains nues, on peut toujours.

### Isoler un module

- Au bureau, page Station, le sous-menu « Oxygène, sas » d'un module montre son oxygène et permet de fermer ses sas, puis de couper son arrivée d'oxygène. Tous les modules se ferment, sauf la colonne et le bureau, d'où l'on commande.
- On n'enferme personne : refus si le joueur est dedans, ou si un vaisseau est là et que ses clients passent par ce module.
- L'air du module part en 2 heures. Sous 5 % d'oxygène, le blob s'éteint en 6 heures. C'est plus long que le feu, mais sans danger.
- Pour rouvrir : rétablir l'oxygène, attendre que l'air revienne (2 heures), puis ouvrir les sas. Remplir le module prend 0,3 kg d'oxygène dans la réserve.
- Le passage des clients fermé, aucun vaisseau n'appelle. Le hangar fermé, aucun drone ne part.

### La vie du joueur

- Elle s'affiche en bas à gauche dès qu'elle n'est plus entière. Elle revient seule en 36 heures de la station, ou en 5 heures dans la chambre.
- Sous 35 %, la voix envoie le joueur dans sa chambre.
- Un kit médical rend 60 % de vie : le prendre à la pharmacie du local sanitaire, puis maintenir le clic gauche 2,5 secondes. Il ne sert qu'une fois. La station en a un au départ, en garde quatre au plus, et les suivants se commandent au bureau pour 35 crédits.
- À zéro, il perd connaissance et se réveille dans sa chambre avec la moitié de sa vie. L'arme est revenue au râtelier. La partie continue.

## Air

Vérifié par `test_air.gd`.

- L'air de la station contient 21 % d'oxygène, comme sur Terre. Le joueur en consomme en continu.
- L'oxygène de l'électrolyseur est stocké, comprimé, dans le réservoir du local technique. Son écran montre le niveau, les heures d'air et la pression, 200 bars quand il est plein. Il passe au rouge sous 20 %, et reste allumé sans courant.
- L'hydrogène de l'électrolyseur a sa propre cuve, dans l'autre coin : 5 kg, 350 bars quand elle est pleine. Son écran montre le niveau, les kilogrammes et la pression, et signale « cuve pleine » sans rouge : ce n'est pas un danger.
- Le diffuseur d'air puise dans le réservoir d'oxygène pour garder les 21 %. Il marche dès le départ, demande 1 kW et repart seul après une coupure de courant. Le joueur l'arrête avec un levier. Voyant vert : il marche. Rouge fixe : il est arrêté. Rouge clignotant : il manque de courant ou d'oxygène.
- Sans diffuseur, faute de courant ou de réserve, le taux baisse d'un point toutes les 4 heures de la station : alerte sous 19,5 %, soit 6 heures (moins de 4 minutes réelles), et air irrespirable sous 16 %, soit 20 heures (plus de 12 minutes réelles). Dans une vraie station, ce serait beaucoup plus lent.
- De retour, le diffuseur remonte le taux peu à peu, de plus de 2 points par heure.
- L'écran au-dessus du diffuseur trace les 24 dernières heures : le taux et l'oxygène stocké. Le même s'achète pour le mur de gauche du bureau, 60 crédits ; il montre dès sa pose les 24 dernières heures. Il reste allumé sans courant.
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
- Elle a deux recettes, au choix du joueur. Le **Nutri-G**, nom que le joueur lit pour la pâte d'algues (« pate » dans les données), demande 1 kg d'algues, 1,5 L d'eau et 12 secondes. Le **Flux**, nom de sa boisson protéinée (« jus » dans les données), demande 0,5 kg d'algues, 4 L d'eau et 6 secondes. Une récolte de 2 kg donne donc deux pâtes ou quatre jus : le jus économise les algues et le temps, mais coûte bien plus d'eau.
- Elle prend les algues et l'eau au démarrage. Sans courant, elle attend et reprend où elle en était.
- Elle fait un plat à la fois et ne redémarre pas tant que le plateau est occupé.

## Sac à dos et barre rapide

Règles dans `scripts/mains.gd`, vérifiées par `test_sac.gd` et la partie « sac » de la visite. Chiffres dans `data/prototype.json`, « inventaire ».

- Le sac a 20 cases, 5 sur 4. Chaque objet en prend un rectangle : lance-flammes 4 × 2, extincteur 2 × 3, panier d'algues 3 × 2, poste à souder et trousse d'électricien 2 × 2, nettoyeur haute pression 4 × 1, kit médical 2 × 1, pâte et jus 1 × 1.
- Un objet peut se coucher. Plein, le sac refuse : il faut reposer quelque chose.
- Le joueur ne tient qu'un objet à la fois. Ce qu'il tient garde sa place dans le sac. Il faut les mains libres pour en prendre un autre, nettoyer ou souder à la main.
- Six touches de barre rapide, 1 à 6. Un objet pris va sur la première libre. Sa touche le met en main ou le range.
- Tab ou I ouvre le sac : glisser un objet dans les cases ou sur la barre, cliquer pour le prendre en main, R ou clic droit pour le tourner. Le temps continue, le joueur ne marche pas.
- Une jauge montre ce qu'il reste dans le lance-flammes et l'extincteur.
- Un outil se repose à son râtelier même s'il est rangé dans le sac. Si le joueur perd connaissance, le sac se vide et les outils reviennent à leur place.
- Les pâtes et les jus se rangent chacun à leur étage de l'armoire froide, derrière le bar, où ils forment leur réserve. On peut les reprendre. Le joueur ouvre l'armoire avec la touche d'interaction ; elle se referme quand il s'éloigne. Le comptoir reste libre pour les clients.

## Date et heure

La partie commence le 21 octobre 2179 à 00:00 (« calendrier » dans `data/prototype.json`). Les écrans montrent la date et l'heure de la station, calculées par `scripts/journal.gd` à partir des heures de jeu, changements de mois et d'année compris. Vérifié par `test_journal.gd`.

## Début de partie

Après l'écran-titre, la lettre de bienvenue du groupe s'écrit sur un écran cathodique, sous le logo : le travail, la dette d'un million de crédits, la station promise. Entrée, la touche d'interaction ou un clic finit de l'écrire, puis lance la partie ; Échap revient à l'écran-titre. Le joueur ouvre alors les yeux dans son lit et se lève ; interagir ou cliquer accélère. La dette n'est pour l'instant qu'un texte : aucune règle ne la compte. Vérifié par la partie « menu » de la visite.

## Tutoriel

Une leçon courte la première fois qu'une situation technique se présente : une fiche en haut à droite dit quoi faire, et un repère montre où. Les leçons sont dans `data/lecons.json`, les règles dans `scripts/lecons.gd`. Vérifié par `test_lecons.gd` et la partie « lecons » de la visite.

- Chaque leçon a son déclencheur, un état de la station (« fuite », « machine_vide »…), et cinq étapes au plus. Une étape finit quand son état est atteint ; sans état, elle reste affichée 9 secondes.
- Une leçon finie, ou masquée avec la touche X, ne revient plus, même à la partie suivante. « Conseils du débutant », dans les options, les refuse toutes ; les redemander les fait toutes revenir.
- Une seule leçon à la fois. Une urgence (feu, blob, fuite, panne, réacteur, blessure) interrompt une leçon ordinaire, qui reviendra plus tard. Tant qu'une urgence dure, même déjà apprise, aucune leçon ordinaire ne commence.
- Le repère vise l'objet utile le plus proche, à travers les murs, avec sa distance ; hors de la vue, une flèche au bord de l'écran. Si l'objet est à un autre étage, il montre l'ascenseur du personnel et le niveau. Assis devant un écran, il disparaît.
- Rien ne vient seul pendant le réveil, une perte de connaissance ou la visite libre.
- Chaque leçon se lance depuis F1, onglet Tutoriel : la situation est préparée, et le joueur a les mains vides, car trouver le bon outil fait partie de la leçon.
- Toute nouvelle mécanique doit avoir sa leçon.

## Panneau de test

Ouvert par F1, seulement dans les versions de travail du jeu. Il arrête le temps. Vérifié par `test_essais.gd` et la partie « essais » de la visite.

- Onglet Scénarios : la liste est dans `data/essais.json`, les effets dans `scripts/essais.gd`. Un scénario remet d'abord toute la station en ordre, place le joueur au bon endroit, puis déclenche la situation. L'argent, les modules achetés et les plats en réserve restent, sauf quand le scénario en a besoin.
- Visite libre, en haut de l'onglet Scénarios : la station est remise en ordre, puis plus rien n'arrive (panne, fuite, blob, feu, vaisseau, cargo, usure du réacteur), les réserves ne descendent plus jusqu'à une alerte et la voix se tait. Arrêtée, les délais reprennent où ils en étaient. Lancer un scénario l'arrête aussi.
- Chaque nouvelle boucle de jeu, alerte ou événement doit y avoir son scénario : un test échoue si une alerte ou un événement de `data/annonces.json` n'est couvert par aucun.
- Onglet Salles, demandé par Julien le 1er janvier 2027 : chaque salle, étage par étage, et les modules pas encore posés, qui se posent alors sans frais. La station continue sa vie. En jeu, Page préc. et Page suiv. passent d'une salle à l'autre, et F2 relance le dernier scénario.
- Onglet Outils : chaque bouton change une seule chose sans remettre la station en ordre. Passer 1, 6 ou 24 heures fait vivre la station d'un coup, événements compris ; les autres règlent les réserves, l'argent, l'objet en main, la saleté de la pièce, la vie du joueur et l'affichage.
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

## Langues et menu

Le jeu écrit tout en français. Quand une autre langue est choisie, chaque texte est traduit au moment de s'afficher : les règles, le journal et les tests ne changent jamais de langue.

- Un texte se cherche d'abord tel quel, puis sans tenir compte des majuscules, puis par son modèle : « Cuve 3 : 45 % » répond à « Cuve %d : %d %% », et chaque valeur trouvée est traduite à son tour. Le modèle le plus précis passe en premier. Un texte inconnu reste en français et se note dans `Langue.manquants`.
- La langue change en pleine partie, écrans et panneaux compris. La voix prend les fichiers de `assets/voix/en/` ; une phrase absente se dit en français.
- Première partie : la langue de l'ordinateur, sauf dans les versions de travail, toujours en français au départ.
- Menu : écran-titre au lancement, pause avec Échap. Échap revient d'abord d'une page, puis ferme le menu ; à l'écran-titre, il ne fait rien. Quitter ou revenir au titre demande confirmation, car la partie n'est pas sauvegardée. Perdre connaissance recommence sans repasser par le titre.
- L'écran-titre arrête le temps après « allumage » secondes, une fois les néons du bureau allumés : rien ne se consomme.
