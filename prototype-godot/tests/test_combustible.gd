extends CasTest
## L'uranium du réacteur, ses déchets et leur traitement, avec les vrais réglages. Les règles sont
## expliquées dans simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres())
var _combustible: Combustible = Combustible.new(_reglages["reacteur"], _s)
var _commandes: Commandes = Commandes.new(_reglages["commandes"], _s)
var _traitement: Traitement = null
var _diffuseur: Diffuseur = Diffuseur.new(_reglages["diffuseur"], _s, "technique")


## Fait passer des heures de la station, par pas de six minutes.
func _passer(heures: float) -> void:
	var pas: float = 0.1 / _s.heures(1.0)
	for i: int in roundi(heures * 10.0):
		_s.avancer(pas)
		_combustible.avancer(pas)
		_commandes.avancer(pas)
		_diffuseur.avancer(pas)
		if _traitement != null:
			_traitement.avancer(pas)


func _acheter_traitement() -> void:
	_s.ajouter_module("traitement_1", "traitement", "haut")
	_traitement = Traitement.new(_reglages["traitement"], _s, "traitement_1")


func test_le_reacteur_brule_ce_que_la_station_demande() -> void:
	var avant: float = _s.reserves["uranium"]
	var jours: float = _s.jours_d_uranium()
	verifier(jours > 12.0 and jours < 18.0, "la réserve de départ tient environ deux semaines, ici %.1f jours" % jours)
	_passer(24.0)
	var brule: float = avant - _s.reserves["uranium"]
	verifier(absf(brule - _s.demande() * 24.0 / 5000.0) < 0.001, "le courant d'une journée, ici %.3f barre" % brule)
	verifier(is_equal_approx(_s.reserves["dechets"], brule), "autant de déchets")
	_s.couper_reacteur()
	_passer(1.0)
	var arrete: float = _s.reserves["uranium"]
	_passer(24.0)
	verifier_egal(_s.reserves["uranium"], arrete, "à l'arrêt, il ne brûle rien")


func test_sans_uranium_il_s_eteint_petit_a_petit() -> void:
	_s.reserves["uranium"] = 0.0
	var avant: float = 50.0
	var eteints: Array[int] = []
	for heure: int in 23:
		_passer(1.0)
		verifier(_s.production < avant and _s.production > 0.0, "heure %d : %.1f kW, un peu moins" % [heure + 1, _s.production])
		avant = _s.production
		eteints.append(_s.pieces().filter(func(id: String) -> bool: return not _s.est_alimente(id)).size())
		if heure == 11:
			verifier(absf(_s.production - 25.0) < 0.5, "la moitié à mi-chemin")
			verifier(_s.est_alimente("bureau") and not _s.est_alimente("cuisine"), "le bureau tient plus longtemps que le réfectoire")
			verifier_egal(PupitreTechnique.reacteur(_s), "S'ÉTEINT, %d %%" % ceili(_s.elan * 100.0), "les écrans le disent")
			verifier("ralenti" in Annonces.alertes(_s) and "uranium" in Annonces.alertes(_s), "la voix aussi")
	var en_ordre: Array[int] = eteints.duplicate()
	en_ordre.sort()
	verifier(eteints == en_ordre and eteints[0] < eteints[6] and eteints[6] < eteints[-1], "les pièces s'éteignent l'une après l'autre")
	_passer(2.0)
	verifier_egal(_s.production, 0.0, "puis plus rien")
	verifier(_s.secours_actif and "reacteur" in Annonces.alertes(_s), "secours et alerte, comme pour un réacteur arrêté")
	verifier_egal(PupitreTechnique.reacteur(_s), "ÉTEINT", "les écrans aussi")
	verifier(_s.air_respirable(), "l'air tient encore")
	verifier(_commandes.passer("uranium"), "une barre se commande au bureau")
	_passer(13.0)
	verifier(_s.air_respirable() and not _s.a_sec and _s.production == 50.0 and _s.est_alimente("cuisine"), "livrée, tout repart avant l'asphyxie")


## Sans courant, plus de clients : sans ce crédit, un joueur ruiné serait bloqué pour toujours.
func test_a_sec_et_sans_argent_l_uranium_arrive_a_credit() -> void:
	_s.reserves["argent"] = 20.0
	verifier_egal(_commandes.manque("uranium"), "argent", "tant qu'il en reste, il faut payer")
	_s.reserves["uranium"] = 0.0
	_passer(0.1)
	verifier_egal(_commandes.manque("eau"), "argent", "seulement l'uranium")
	verifier(_commandes.passer("uranium"), "à crédit")
	verifier_egal(_s.reserves["argent"], -80.0, "le compte passe sous zéro")
	verifier_egal(_commandes.manque("uranium"), "livraison", "une seule barre à la fois")
	_passer(13.0)
	verifier(not _s.a_sec and _commandes.manque("eau") == "argent", "tout repart, et la dette bloque les achats")
	_s.ajouter("argent", 130.0)
	verifier_egal(_s.reserves["argent"], 50.0, "les recettes la remboursent")


func test_les_dechets_le_ralentissent_aussi() -> void:
	_s.reserves["dechets"] = 3.99
	verifier("dechets" in Annonces.alertes(_s), "la cuve presque pleine est annoncée")
	_passer(3.0)
	verifier(_s.ralenti and not _s.a_sec and _s.reserves["uranium"] > 3.0, "cuve pleine : au ralenti, malgré l'uranium")
	verifier_egal(_s.production, 35.0, "un peu de courant, sans baisser")
	verifier(_commandes.passer("dechets"), "évacuation payée")
	verifier_egal(_s.reserves["argent"], 70.0, "30 crédits")
	_passer(13.0)
	verifier(_s.reserves["dechets"] < 3.2 and not _s.ralenti, "le vaisseau en emporte une barre")
	_s.reserves["dechets"] = 0.5
	verifier_egal(_commandes.manque("dechets"), "vide", "il ne se déplace pas pour rien")


func test_le_reacteur_s_ameliore() -> void:
	var ventes: Commandes = Commandes.new(_reglages["ameliorations"], _s)
	verifier_egal(ventes.designation("reacteur"), "Réacteur 75 kW", "le niveau suivant")
	verifier_egal(ventes.gains("reacteur")[0]["valeur"], "50 > 75 kW", "avant et après")
	for attendu: float in [75.0, 100.0]:
		_s.ameliorer("reacteur")
		_passer(1.0)
		verifier_egal(_s.production, attendu, "il produit plus")
	verifier_egal(ventes.manque("reacteur"), "maximum", "puis c'est le meilleur")


func test_les_dechets_redeviennent_de_l_uranium() -> void:
	_acheter_traitement()
	_s.couper_reacteur()
	_s.reserves["dechets"] = 0.05
	_traitement.avancer(1.0)
	verifier_egal(_traitement.etat(), Traitement.Etat.SANS_COURANT if not _s.est_alimente("traitement_1")
		else Traitement.Etat.ATTENTE, "trop peu pour démarrer")
	_s.relancer_reacteur()
	_s.ameliorer("reacteur")
	_passer(1.0)
	_s.reserves["dechets"] = 1.0
	_s.reserves["uranium"] = 1.0
	var demande: float = _s.demande()
	_traitement.avancer(0.1)
	verifier_egal(_traitement.etat(), Traitement.Etat.EN_MARCHE, "elle démarre")
	verifier_egal(_s.demande(), demande + 5.0, "5 kW en marche")
	for i: int in 200:
		_traitement.avancer(0.1 / _s.heures(1.0))
	verifier_egal(_s.reserves["dechets"], 0.0, "la cuve se vide")
	verifier(is_equal_approx(_s.reserves["uranium"], 1.6), "60 % redeviennent de l'uranium")
	_traitement.avancer(0.1)
	verifier_egal(_s.demande(), demande, "puis elle s'arrête seule")


func test_le_minerai_s_enrichit() -> void:
	_acheter_traitement()
	_s.ameliorer("reacteur")
	_passer(1.0)
	_s.reserves["dechets"] = 0.0
	_s.reserves["uranium"] = 1.0
	_s.ajouter("minerai", 60.0)
	for i: int in 61:
		_traitement.avancer(0.1 / _s.heures(1.0))
	verifier(absf(_s.reserves["uranium"] - 1.798) < 0.01, "un voyage donne huit dixièmes de barre")
	_s.reserves["uranium"] = _s.capacite("uranium")
	_s.ajouter("minerai", 60.0)
	_traitement.avancer(1.0)
	verifier_egal(_traitement.etat(), Traitement.Etat.RESERVE_PLEINE, "réserve pleine")
	verifier_egal(_s.reserves["minerai"], 60.0, "le minerai attend")


func test_on_choisit_ce_que_rapporte_chaque_drone() -> void:
	_s.ameliorer("drone")
	var hangar: Hangar = Hangar.new(_reglages["drone"], _s, "hangar")
	var pupitre: PupitreDrone = PupitreDrone.new([hangar], _s)
	verifier_egal(hangar.chargements(), ["glace"] as Array[String], "au début, seulement de la glace")
	verifier(not hangar.changer_mission(0), "rien d'autre à choisir")
	_acheter_traitement()
	_s.ameliorer("reacteur")
	_passer(1.0)
	while pupitre.lignes()[pupitre.rang()]["action"] != "charge:1":
		pupitre.choisir(1)
	verifier(pupitre.valider() and hangar.drones[1].mission == "minerai", "le deuxième va au minerai")
	verifier_egal(hangar.drones[0].mission, "glace", "pas le premier")
	hangar.envoyer(0)
	hangar.envoyer(1)
	hangar.drones[1].mission = "glace"
	for i: int in 130:
		hangar.avancer(0.1 / _s.heures(1.0))
	verifier_egal(_s.reserves["minerai"], 60.0, "parti pour du minerai, il en rapporte")
	verifier_egal(_s.reserves["glace"], 60.0, "l'autre, de la glace")
	hangar.drones[1].mission = "minerai"
	_s.reserves["minerai"] = 130.0
	verifier(hangar.reserve_suffisante("minerai") and not hangar.reserve_suffisante("glace"), "autonome, il attend de la place")


## Avec le traitement et un drone au minerai de temps en temps, le joueur n'achète plus d'uranium.
func test_le_traitement_rend_presque_autonome() -> void:
	_acheter_traitement()
	_s.ameliorer("reacteur")
	_passer(14.0 * 24.0)
	var brule: float = _s.demande() * 14.0 * 24.0 / 5000.0
	var perdu: float = 3.2 - _s.reserves["uranium"] - _s.reserves["dechets"]
	verifier(_s.reserves["dechets"] < 0.5, "les déchets ne s'entassent plus")
	verifier(perdu > 0.0 and perdu < brule * 0.45, "il ne se perd que les cendres : %.2f sur %.2f barres" % [perdu, brule])
