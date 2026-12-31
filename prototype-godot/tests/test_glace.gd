extends CasTest
## Drone, fondoir et électrolyseur, avec les vrais réglages. Les règles sont expliquées dans simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres())
var _hangar: Hangar = Hangar.new(_reglages["drone"], _s, "hangar")
var _drone: Drone = _hangar.drones[0]
var _fondoir: Fondoir = Fondoir.new(_reglages["fondoir"], _s, "technique")
var _electrolyseur: Electrolyseur = Electrolyseur.new(_reglages["electrolyseur"], _s, "technique")
var _diffuseur: Diffuseur = Diffuseur.new(_reglages["diffuseur"], _s, "technique")
var _prets: Array[int] = []


## Fait passer des heures de la station, par pas de six minutes.
func _passer(heures: float) -> void:
	var pas: float = 0.1 / _s.heures(1.0)
	for i: int in roundi(heures * 10.0):
		_hangar.avancer(pas)
		_fondoir.avancer(pas)
		_electrolyseur.avancer(pas)


## Fait passer des secondes réelles dans le hangar, et vérifie les portes du sas à chaque instant.
func _manoeuvrer(secondes: float) -> void:
	for i: int in roundi(secondes * 20.0):
		_hangar.avancer(0.05)
		if _hangar.interieure > 0.0:
			verifier(_hangar.exterieure == 0.0 and _hangar.pression == 1.0, "porte intérieure ouverte : sas fermé et plein d'air")
		if _hangar.exterieure > 0.0:
			verifier(_hangar.interieure == 0.0 and _hangar.pression == 0.0, "porte extérieure ouverte : sas fermé et vide")


func test_un_voyage_rapporte_de_la_glace() -> void:
	_hangar.pret.connect(func(numero: int) -> void: _prets.append(numero))
	verifier(_hangar.envoyer(0), "parti")
	verifier(not _hangar.envoyer(0), "un voyage à la fois")
	_s.couper_module("technique")
	_passer(10.0)
	verifier_egal(_s.reserves["glace"], 0.0, "encore en vol")
	_passer(1.5)
	verifier_egal(_s.reserves["glace"], 60.0, "livrée, une fois le sas passé")
	verifier_egal(_drone.etat(), Drone.Etat.EN_CHARGE, "il se recharge")
	verifier(not _hangar.envoyer(0), "et ne repart pas encore")
	_passer(4.0)
	verifier_egal(_drone.etat(), Drone.Etat.PRET, "rechargé")
	verifier_egal(_prets, [1] as Array[int], "signalé une fois")
	_passer(5.0)
	verifier_egal(_drone.etat(), Drone.Etat.PRET, "en mode manuel, il attend")


func test_un_drone_autonome_repart_seul() -> void:
	_s.couper_module("technique")
	_drone.autonome = true
	_passer(12.0)
	verifier_egal(_s.reserves["glace"], 60.0, "premier voyage, sans ordre")
	verifier_egal(_drone.etat(), Drone.Etat.EN_CHARGE, "il se charge d'abord")
	_passer(5.0)
	verifier(_drone.etat() == Drone.Etat.EN_VOL and _drone.charge > 0.8, "puis repart, batterie pleine")
	_drone.autonome = false
	_passer(20.0)
	verifier_egal(_s.reserves["glace"], 120.0, "deuxième voyage")
	verifier_egal(_drone.etat(), Drone.Etat.PRET, "repassé en manuel, il reste")


func test_les_drones_autonomes_attendent_quand_l_eau_suffit() -> void:
	_s.couper_module("technique")
	for i: int in 2:
		_s.ameliorer("drone")
	_hangar.avancer(0.0)
	_s.ajouter("eau_propre", _s.capacite("eau_propre"))
	_s.prelever("eau_propre", 130.0)
	for drone: Drone in _hangar.drones:
		drone.autonome = true
	_hangar.avancer(0.05)
	var partis: Array[Drone] = _hangar.drones.filter(func(d: Drone) -> bool: return d.etat() == Drone.Etat.AU_DEPART)
	verifier_egal(partis.size(), 2, "il manque 130 L : deux voyages de 60 kg, pas trois")
	_passer(40.0)
	verifier_egal(_s.reserves["glace"], 120.0, "la glace en réserve compte aussi : personne ne repart")
	var pupitre: PupitreDrone = PupitreDrone.new([_hangar], _s)
	verifier_egal(pupitre.lignes()[0]["valeur"], "attend, assez d'eau", "l'écran dit pourquoi")
	verifier(_hangar.envoyer(2), "à la main, on peut toujours en envoyer un")
	_s.prelever("eau_propre", 120.0)
	_hangar.avancer(0.05)
	verifier_egal(_hangar.drones[0].etat(), Drone.Etat.AU_DEPART, "la cuve baisse : il repart seul")


func test_le_sas_ne_s_ouvre_jamais_des_deux_cotes() -> void:
	_hangar.envoyer(0)
	_manoeuvrer(5.0)
	verifier(_hangar.interieure > 0.0 and _drone.hauteur == 0.0, "descendu, la porte intérieure s'ouvre")
	_manoeuvrer(17.0)
	verifier(_drone.etat() == Drone.Etat.EN_VOL and _hangar.en_manoeuvre == null, "dehors, sas refermé")
	verifier_egal(_hangar.pression, 1.0, "et de nouveau plein d'air")
	_drone.attente = 0.001
	_manoeuvrer(23.0)
	verifier(_drone.lieu == Drone.Lieu.RACK and _drone.hauteur == 1.0, "revenu à sa place")


func test_sans_courant_le_sas_se_bloque() -> void:
	_hangar.envoyer(0)
	_manoeuvrer(14.0)
	verifier(_hangar.exterieure > 0.0, "porte extérieure ouverte")
	_s.couper_module("hangar")
	var ouverture: float = _hangar.exterieure
	_manoeuvrer(10.0)
	verifier(_hangar.exterieure == ouverture and _hangar.interieure == 0.0, "rien ne bouge")
	verifier_egal(PupitreDrone.sas(_hangar), "bloqué, pas de courant", "l'écran le dit")
	_s.retablir_module("hangar")
	_manoeuvrer(12.0)
	verifier_egal(_drone.etat(), Drone.Etat.EN_VOL, "il reprend où il en était")


func test_trois_drones_au_plus() -> void:
	verifier(_hangar.drones.size() == 1 and _hangar.places() == 3, "un drone fourni, trois places")
	verifier(not _hangar.envoyer(1), "la place 2 est vide")
	for i: int in 4:
		_s.ameliorer("drone")
		_hangar.avancer(0.05)
	verifier_egal(_hangar.drones.size(), 3, "le rack est plein")
	for i: int in 3:
		verifier(_hangar.envoyer(i), "drone %d envoyé" % (i + 1))
	_manoeuvrer(20.0)
	verifier(_hangar.drones[0].etat() == Drone.Etat.EN_VOL and _hangar.drones[1].hauteur == 1.0, "un seul passe à la fois")
	_manoeuvrer(45.0)
	verifier_egal(_hangar.drones[2].etat(), Drone.Etat.EN_VOL, "les autres suivent")


func test_la_batterie_baisse_pendant_le_vol() -> void:
	_hangar.envoyer(0)
	_manoeuvrer(16.4)
	verifier_egal(_drone.charge, 1.0, "pleine au départ")
	_passer(5.0)
	verifier(absf(_drone.charge - 0.55) < 0.01, "à moitié du voyage")
	_passer(4.8)
	verifier(_drone.charge > 0.1 and _drone.charge < 0.14, "il rentre avec une réserve")
	_passer(3.0)
	verifier(_drone.etat() == Drone.Etat.EN_CHARGE and _drone.charge > 0.4, "puis elle remonte dans le rack")


func test_le_drone_attend_du_courant_et_de_la_place() -> void:
	_s.couper_module("technique")
	_hangar.envoyer(0)
	_s.ajouter("glace", 480.0)
	_passer(1.0)
	_s.couper_module("hangar")
	_passer(20.0)
	verifier_egal(_drone.etat(), Drone.Etat.AU_RETOUR, "sans courant, le sas ne le laisse pas rentrer")
	_s.retablir_module("hangar")
	_passer(1.0)
	verifier(is_equal_approx(_drone.soute, 40.0), "le reste attend dans la soute")
	_s.couper_module("hangar")
	_passer(5.0)
	verifier(_drone.etat() == Drone.Etat.SANS_COURANT and _drone.charge < 0.3, "pas de recharge sans courant")
	_s.retablir_module("hangar")
	_passer(5.0)
	verifier_egal(_drone.etat(), Drone.Etat.SOUTE_PLEINE, "il attend de la place")
	_s.prelever("glace", 100.0)
	_passer(0.2)
	verifier_egal(_drone.etat(), Drone.Etat.PRET, "rien n'est perdu")


func test_la_glace_devient_de_l_eau() -> void:
	var avant: float = _s.reserves["eau_propre"]
	var demande: float = _s.demande()
	_s.ajouter("glace", 20.0)
	_passer(1.0)
	verifier(is_equal_approx(_s.reserves["glace"], 10.0), "10 kg par heure")
	verifier_egal(_s.demande(), demande + 1.0, "un kilowatt en marche")
	_passer(2.0)
	verifier(is_equal_approx(_s.reserves["eau_propre"], avant + 19.0), "un peu de perte dans les filtres")
	verifier_egal(_fondoir.etat(), Fondoir.Etat.SANS_GLACE, "plus rien à fondre")
	verifier_egal(_s.demande(), demande, "et plus de courant demandé")


func test_la_fonte_s_arrete_cuve_pleine() -> void:
	_s.ajouter("glace", 20.0)
	_s.ajouter("eau_propre", 1000.0)
	_passer(2.0)
	verifier_egal(_fondoir.etat(), Fondoir.Etat.CUVE_PLEINE, "cuve pleine")
	verifier_egal(_s.reserves["glace"], 20.0, "la glace attend")


func test_l_electrolyseur_refait_de_l_air() -> void:
	var oxygene: float = _s.reserves["oxygene"]
	var eau: float = _s.reserves["eau_propre"]
	verifier(_electrolyseur.basculer(), "démarré")
	_passer(2.0)
	verifier(is_equal_approx(_s.reserves["oxygene"], oxygene + 0.5), "un demi-kilo en deux heures")
	verifier(is_equal_approx(eau - _s.reserves["eau_propre"], 0.5625), "il boit peu")
	verifier(is_equal_approx(_s.reserves["hydrogene"], 0.0625), "l'hydrogène est stocké")
	_passer(10.0)
	verifier(is_equal_approx(_s.reserves["oxygene"], _s.capacite("oxygene")), "réserve pleine")
	verifier(not _electrolyseur.actif, "il s'arrête seul")
	verifier(not _electrolyseur.basculer(), "et ne redémarre pas pour rien")


func test_l_electrolyseur_prend_le_courant_des_autres() -> void:
	verifier(_electrolyseur.manque_de_courant(), "tout allumé, il n'y a pas assez de courant")
	_electrolyseur.basculer()
	verifier(not _s.est_alimente("sanitaire"), "le module le moins important s'éteint")
	verifier(_s.est_alimente("technique") and _s.est_alimente("culture"), "pas les autres")
	_electrolyseur.basculer()
	verifier(_s.est_alimente("sanitaire"), "il se rallume à l'arrêt")
	_s.couper_module("sanitaire")
	_s.couper_module("chambre")
	verifier(not _electrolyseur.manque_de_courant(), "ou le joueur choisit lui-même quoi couper")


func test_le_refectoire_garde_son_courant() -> void:
	# Même avec la meilleure machine de recyclage, le fondoir et le diffuseur en marche en même temps.
	_electrolyseur.basculer()
	_s.regler_machine("technique", "filtration", 3.0)
	_s.regler_machine("technique", "fondoir", 1.0)
	_s.regler_machine("technique", "diffuseur", 1.0)
	verifier(_s.est_alimente("cuisine"), "les clients peuvent toujours se servir")
	verifier(not _s.est_alimente("sanitaire") and not _s.est_alimente("chambre"), "les pièces de confort s'éteignent d'abord")


func test_l_electrolyseur_s_arrete_sans_eau_ou_sans_courant() -> void:
	_electrolyseur.basculer()
	_s.prelever("eau_propre", 1000.0)
	_passer(0.2)
	verifier_egal(_electrolyseur.etat(), Electrolyseur.Etat.SANS_EAU, "pas d'eau")
	_s.couper_module("technique")
	_passer(0.2)
	_s.retablir_module("technique")
	verifier_egal(_electrolyseur.etat(), Electrolyseur.Etat.ARRETE, "après une coupure, il faut le relancer")


## Critère de l'étape 5 : sans drone, l'eau puis l'oxygène finissent par manquer, et un voyage rétablit
## la situation. Le joueur perd 40 litres par jour et relance l'électrolyseur dès qu'il le peut.
func test_sans_drone_tout_finit_par_manquer() -> void:
	var fin_eau: int = -1
	var fin_air: int = -1
	var pas: float = 0.1 / _s.heures(1.0)
	for tour: int in 60 * 240:
		_vivre(pas)
		if fin_eau < 0 and _s.reserves["eau_propre"] <= 0.0:
			fin_eau = tour
		if fin_air < 0 and not _s.air_respirable():
			fin_air = tour
			break
	verifier(fin_eau > 3 * 240, "l'eau tient plus de trois jours, ici %.1f" % (fin_eau / 240.0))
	verifier(fin_air > fin_eau, "puis l'air manque, après %.1f jours" % (fin_air / 240.0))
	verifier(_hangar.envoyer(0), "le drone peut encore partir")
	for tour: int in 240:
		_vivre(pas)
	verifier(_s.air_respirable() and _s.reserves["eau_propre"] > 0.0, "un voyage ramène l'eau et l'air")


## Un drone relancé dès qu'il est prêt couvre un joueur actif, mais ne remplit pas la cuve sans fin.
func test_le_drone_couvre_les_besoins() -> void:
	var pas: float = 0.1 / _s.heures(1.0)
	for tour: int in 10 * 240:
		_hangar.envoyer(0)
		_vivre(pas)
	verifier(_s.reserves["eau_propre"] > 200.0, "l'eau remonte : %d L" % int(_s.reserves["eau_propre"]))
	verifier(_s.air_respirable(), "l'air tient")


func _vivre(pas: float) -> void:
	_s.prelever("eau_propre", 40.0 / 240.0)
	if _s.reserves["oxygene"] < 1.0 and not _electrolyseur.actif:
		_electrolyseur.basculer()
	_s.avancer(pas)
	_hangar.avancer(pas)
	_fondoir.avancer(pas)
	_electrolyseur.avancer(pas)
	_diffuseur.avancer(pas)


func test_l_ecran_du_hangar_gere_les_drones() -> void:
	var pupitre: PupitreDrone = PupitreDrone.new([_hangar], _s)
	verifier_egal(pupitre.lignes()[pupitre.rang()]["action"], "envoyer:0", "le premier drone")
	verifier(pupitre.valider(), "parti")
	verifier_egal(_drone.etat(), Drone.Etat.AU_DEPART, "au départ")
	verifier(not pupitre.valider() and pupitre.message.contains("au départ"), "un seul voyage à la fois, et l'écran dit pourquoi")
	pupitre.choisir(1)
	verifier(pupitre.valider() and _drone.autonome, "la ligne suivante change son mode")
	verifier(pupitre.valider() and not _drone.autonome, "dans les deux sens")
	_s.ameliorer("drone")
	_hangar.avancer(0.05)
	pupitre.choisir(1)
	verifier(not pupitre.valider() and pupitre.message.contains("glace"), "sans module pour le traiter, pas d'autre chargement")
	pupitre.choisir(1)
	verifier_egal(pupitre.lignes()[pupitre.rang()]["action"], "envoyer:1", "puis le drone acheté")


func test_le_terminal_du_bureau_gere_plusieurs_hangars() -> void:
	var reglages: Dictionary = _reglages.duplicate(true)
	for i: int in 2:
		reglages["drone"]["niveaux"].append({"appareils": 4 + i, "prix": 0.0})
	var s: Simulation = Simulation.new(reglages, PlanStation.types_livres())
	var flotte: Array[Drone] = []
	var hangars: Array[Hangar] = [Hangar.new(reglages["drone"], s, "hangar", flotte)]
	var bureau: PupitreDrone = PupitreDrone.new(hangars, s)
	verifier(bureau.titre() == "DRONES" and bureau.gestes()["cotes"] == "", "un seul hangar : une seule page")
	bureau.changer(1)
	verifier_egal(bureau.titre(), "DRONES", "rien à côté")
	s.ajouter_module("hangar_2", "hangar", "niveau_0")
	hangars.append(Hangar.new(reglages["drone"], s, "hangar_2", flotte))
	verifier(bureau.titre() == "DRONES, HANGAR 1 / 2" and bureau.gestes()["cotes"] == "hangar", "le nouveau hangar a sa page")
	bureau.changer(1)
	verifier(bureau.rang() == -1 and not bureau.gestes().has("valider"), "vide, il n'y a rien à y faire")
	bureau.changer(-1)
	for i: int in 4:
		s.ameliorer("drone")
	for hangar: Hangar in hangars:
		hangar.avancer(0.0)
	verifier_egal([hangars[0].drones.size(), hangars[1].drones.size(), flotte.size()], [3, 2, 5], "le premier rack se remplit d'abord")
	bureau.changer(1)
	verifier_egal(bureau.lignes()[bureau.rang()]["titre"], "Drone 4", "chaque drone a son numéro dans la station")
	verifier(bureau.valider() and bureau.message.begins_with("Drone 4 au départ"), "il part d'ici")
	hangars[1].avancer(0.05)
	verifier(hangars[0].en_manoeuvre == null and hangars[1].en_manoeuvre == flotte[3], "par le sas de son hangar")
	bureau.changer(1)
	verifier_egal(bureau.titre(), "DRONES, HANGAR 1 / 2", "puis on revient au premier")
	# La cuve d'eau est commune : les voyages des autres hangars comptent.
	var place: float = s.capacite("eau_propre") - s.reserves["eau_propre"]
	verifier_egal(hangars[0].reserve_suffisante("glace"), place < 60.0 * 2, "un voyage en route, d'un autre hangar")
	verifier(PupitreDrone.new([hangars[1]] as Array[Hangar], s).titre() == "DRONES", "l'écran d'un hangar ne montre que le sien")


func test_les_sons_du_sas_s_arretent() -> void:
	for son: AudioStreamWAV in [Sons.depart(), Sons.air()]:
		verifier_egal(son.loop_mode, AudioStreamWAV.LOOP_DISABLED, "il ne tourne pas en boucle")
		verifier_egal(son.data.decode_s16(son.data.size() - 2), 0, "il finit en silence")
		verifier(son.get_length() < 4.0, "et ne dure que quelques secondes")
