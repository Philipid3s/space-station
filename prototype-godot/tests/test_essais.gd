extends CasTest
## Le panneau de test : chaque scénario existe pour de bon, et rien de ce qui arrive dans le jeu n'est oublié.

var _groupes: Array = Reglages.charger("res://data/essais.json")["groupes"]


func _scenarios() -> Array:
	var liste: Array = []
	for groupe: Dictionary in _groupes:
		liste.append_array(groupe["scenarios"])
	return liste


func test_chaque_scenario_a_son_effet() -> void:
	var effets: Array = (load("res://scripts/essais.gd") as Script).get_script_method_list().map(
		func(m: Dictionary) -> String: return m["name"])
	var vus: Array[String] = []
	for scenario: Dictionary in _scenarios():
		verifier("_" + scenario["id"] in effets, "« %s » a son effet dans essais.gd" % scenario["id"])
		verifier(scenario["id"] not in vus, "« %s » n'est là qu'une fois" % scenario["id"])
		vus.append(scenario["id"])
		verifier(scenario["nom"] != "" and scenario["detail"] != "", "« %s » dit ce qu'il fait" % scenario["id"])


## Une nouvelle alerte ou un nouvel événement doit avoir son scénario, demandé par Julien.
func test_chaque_alerte_et_evenement_a_son_scenario() -> void:
	var couverts: Array = []
	for scenario: Dictionary in _scenarios():
		couverts.append_array(scenario["couvre"])
	var annonces: Dictionary = Reglages.charger("res://data/annonces.json")
	var connus: Array = annonces["alertes"].keys() + annonces["evenements"].keys()
	for nom: String in connus:
		verifier(nom in couverts, "« %s » manque dans data/essais.json : ajouter un scénario au panneau de test" % nom)
	for nom: String in couverts:
		verifier(nom in connus, "« %s », dans data/essais.json, n'existe plus" % nom)


func test_les_places_sont_dans_leur_module() -> void:
	var definitions: Dictionary = Reglages.charger("res://data/modules.json")["modules"]
	for scenario: Dictionary in _scenarios():
		if not scenario.has("place") or scenario["module"] == PlanStation.COLONNE:
			continue
		var place: Array = scenario["place"]
		verifier(Geometry2D.is_point_in_polygon(Vector2(place[0], place[2]), PlanStation.contour(definitions[scenario["module"]])),
			"« %s » place le joueur dans le module" % scenario["id"])


func test_lumieres_gardees_puis_oubliees() -> void:
	var avant: String = Ajustements.fichier
	Ajustements.fichier = "user://lumieres-test-%d.json" % OS.get_process_id()
	var a: Ajustements = Ajustements.new()
	verifier_egal(a.de("cuisine"), Ajustements.NEUTRE, "un module jamais réglé garde sa lumière")
	a.regler("cuisine", {"force": 1.5, "teinte": -0.2, "ambiante": 2.0, "remarque": "un spot sur le bar"})
	verifier(a.enregistrer(), "le fichier s'écrit")
	verifier_egal(Ajustements.new().de("cuisine"), {"force": 1.5, "teinte": -0.2, "ambiante": 2.0, "remarque": "un spot sur le bar"},
		"les réglages sont relus à la partie suivante")
	a.regler("cuisine", Ajustements.NEUTRE)
	a.enregistrer()
	verifier(not Reglages.charger(Ajustements.fichier)["modules"].has("cuisine"), "revenu à l'origine, il n'est plus dans le fichier")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustements.fichier))
	Ajustements.fichier = avant
