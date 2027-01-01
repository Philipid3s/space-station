extends CasTest
## Ce que disent les clients suit l'état réel de la station : voir « Discuter avec un client » dans tests/simulation.md.


func _avis() -> Avis:
	return Avis.new(Reglages.charger("res://data/paroles.json")["reponses"], Reglages.charger("res://data/simulation.json")["lavage"]["avis"])


## Une bonne station, avec ces différences.
func _etat(autrement: Dictionary = {}) -> Dictionary:
	var etat: Dictionary = {"entre": true, "danger": false, "gelee": false, "noir": false, "vue": false, "proprete": 0.95,
		"surcout": 0.0, "armoire": true, "envies": 0, "servi": {"pate": "armoire"}}
	etat.merge(autrement, true)
	return etat


func test_l_avis_suit_la_station() -> void:
	var a: Avis = _avis()
	for cas: Array in [[{}, "impeccable"], [{"proprete": 0.7}, "bien"], [{"vue": true}, "vue"], [{"proprete": 0.2}, "sale"],
			[{"noir": true}, "noir"], [{"servi": {"pate": "machine"}}, "machine"], [{"surcout": 2.0}, "cher"],
			[{"servi": {"pate": "armoire", "jus": "rien"}}, "faim"], [{"gelee": true}, "gelee"], [{"entre": false, "servi": {}}, "dehors"]]:
		verifier_egal(a.situation("station", _etat(cas[0])), cas[1], "avis avec %s" % [cas[0]])


func test_le_plus_grave_passe_d_abord() -> void:
	verifier_egal(_avis().situation("station", _etat({"danger": true, "gelee": true, "proprete": 0.1, "surcout": 3.0})), "danger", "le feu avant la saleté et les prix")


func test_le_repas() -> void:
	var a: Avis = _avis()
	for cas: Array in [[{}, "repas_bien"], [{"servi": {}, "envies": 1}, "pas_mange"], [{"servi": {}}, "repas_non"],
			[{"servi": {"pate": "machine"}}, "repas_machine"], [{"surcout": 1.0}, "repas_cher"], [{"servi": {"pate": "rien"}}, "repas_rien"]]:
		verifier_egal(a.situation("repas", _etat(cas[0])), cas[1], "repas avec %s" % [cas[0]])


func test_proprete_et_manques() -> void:
	var a: Avis = _avis()
	verifier_egal(a.situation("proprete", _etat({"proprete": 0.2})), "propre_sale", "sale")
	verifier_egal(a.situation("proprete", _etat({"proprete": 0.7})), "propre_moyen", "entre les deux")
	verifier_egal(a.situation("proprete", _etat()), "propre_oui", "propre")
	verifier_egal(a.situation("manque", _etat({"armoire": false, "surcout": 1.0})), "manque_plat", "l'armoire avant les prix")
	verifier_egal(a.situation("manque", _etat({"surcout": 1.0})), "manque_prix", "les prix avant la vue")
	verifier_egal(a.situation("manque", _etat()), "manque_vue", "pas d'observatoire")
	verifier_egal(a.situation("manque", _etat({"vue": true})), "manque_rien", "rien ne manque")


func test_une_personne_garde_sa_facon_de_parler() -> void:
	var a: Avis = _avis()
	verifier_egal(a.repondre("station", _etat(), 7), a.repondre("station", _etat(), 7), "deux fois la même phrase")
	verifier(a.repondre("station", _etat(), 6) != a.repondre("station", _etat(), 7), "une autre personne le dit autrement")


## Les plats d'un client sont retenus un par un, selon la façon dont il les a eus.
func test_chacun_se_souvient_de_son_repas() -> void:
	var regles: Dictionary = Reglages.charger("res://data/simulation.json")
	var plan: PlanStation = PlanStation.depuis_fichiers()
	var s: Simulation = Simulation.new(regles, plan.types, plan.niveaux)
	var a: Arrimage = Arrimage.new(regles["arrimage"], s, RandomNumberGenerator.new())
	a.preparer_visite(1, 3)
	var v: Visiteur = a.visiteurs[0]
	s.reserves["pate"] = 5.0
	s.reserves["jus"] = 0.0
	var plat: String = a.servir(v)
	a.oublier(v)
	verifier_egal(v.servi, {plat: "armoire", "jus": "rien"}, "un plat pris, l'autre introuvable")
