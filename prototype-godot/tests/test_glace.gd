extends CasTest
## Drone, fondoir et électrolyseur, avec les vrais réglages. Les règles sont expliquées dans simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres())
var _drone: Drone = Drone.new(_reglages["drone"], _s, "hangar")
var _fondoir: Fondoir = Fondoir.new(_reglages["fondoir"], _s, "technique")
var _electrolyseur: Electrolyseur = Electrolyseur.new(_reglages["electrolyseur"], _s, "technique")
var _prets: Array[bool] = []


## Fait passer des heures de la station, par pas de six minutes.
func _passer(heures: float) -> void:
	var pas: float = 0.1 / _s.heures(1.0)
	for i: int in roundi(heures * 10.0):
		_drone.avancer(pas)
		_fondoir.avancer(pas)
		_electrolyseur.avancer(pas)


func test_un_voyage_rapporte_de_la_glace() -> void:
	_drone.pret.connect(func() -> void: _prets.append(true))
	verifier(_drone.envoyer(), "parti")
	verifier(not _drone.envoyer(), "un voyage à la fois")
	_s.couper_module("technique")
	_passer(9.5)
	verifier_egal(_s.reserves["glace"], 0.0, "encore en vol")
	_passer(1.0)
	verifier_egal(_s.reserves["glace"], 60.0, "livrée")
	verifier_egal(_drone.etat(), Drone.Etat.EN_CHARGE, "il se recharge")
	verifier(not _drone.envoyer(), "et ne repart pas encore")
	_passer(4.0)
	verifier_egal(_drone.etat(), Drone.Etat.PRET, "rechargé")
	verifier_egal(_prets.size(), 1, "signalé une fois")


func test_la_batterie_baisse_pendant_le_vol() -> void:
	_drone.envoyer()
	verifier_egal(_drone.charge, 1.0, "pleine au départ")
	_passer(5.0)
	verifier(is_equal_approx(_drone.charge, 0.55), "à moitié du voyage")
	_passer(4.9)
	verifier(_drone.charge > 0.1 and _drone.charge < 0.12, "il rentre avec une réserve")
	_passer(2.1)
	verifier(_drone.etat() == Drone.Etat.EN_CHARGE and _drone.charge > 0.5, "puis elle remonte à quai")


func test_le_drone_attend_du_courant_et_de_la_place() -> void:
	_s.couper_module("technique")
	_drone.envoyer()
	_s.ajouter("glace", 480.0)
	_s.couper_module("hangar")
	_passer(20.0)
	verifier_egal(_drone.etat(), Drone.Etat.SANS_COURANT, "pas de recharge sans courant")
	verifier(is_equal_approx(_drone.soute, 40.0), "le reste attend dans la soute")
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
	verifier(_drone.envoyer(), "le drone peut encore partir")
	for tour: int in 240:
		_vivre(pas)
	verifier(_s.air_respirable() and _s.reserves["eau_propre"] > 0.0, "un voyage ramène l'eau et l'air")


## Un drone relancé dès qu'il est prêt couvre un joueur actif, mais ne remplit pas la cuve sans fin.
func test_le_drone_couvre_les_besoins() -> void:
	var pas: float = 0.1 / _s.heures(1.0)
	for tour: int in 10 * 240:
		_drone.envoyer()
		_vivre(pas)
	verifier(_s.reserves["eau_propre"] > 200.0, "l'eau remonte : %d L" % int(_s.reserves["eau_propre"]))
	verifier(_s.air_respirable(), "l'air tient")


func _vivre(pas: float) -> void:
	_s.prelever("eau_propre", 40.0 / 240.0)
	if _s.reserves["oxygene"] < 1.0 and not _electrolyseur.actif:
		_electrolyseur.basculer()
	_s.avancer(pas)
	_drone.avancer(pas)
	_fondoir.avancer(pas)
	_electrolyseur.avancer(pas)


func test_l_ecran_du_hangar_envoie_le_drone() -> void:
	var pupitre: PupitreDrone = PupitreDrone.new(_drone, _s)
	verifier_egal(pupitre.lignes()[pupitre.rang()]["action"], "envoyer", "une seule action")
	verifier(pupitre.valider(), "parti")
	verifier_egal(_drone.etat(), Drone.Etat.EN_VOL, "en vol")
	verifier(not pupitre.valider() and pupitre.message.contains("en vol"), "un seul voyage à la fois, et l'écran dit pourquoi")


func test_le_son_du_depart_s_arrete() -> void:
	var son: AudioStreamWAV = Sons.depart()
	verifier_egal(son.loop_mode, AudioStreamWAV.LOOP_DISABLED, "il ne tourne pas en boucle")
	verifier_egal(son.data.decode_s16(son.data.size() - 2), 0, "il finit en silence")
	verifier(son.get_length() < 4.0, "et ne dure que quelques secondes")
