extends CasTest
## Les règles vérifiées ici sont expliquées dans simulation.md.

const REGLES: Dictionary = {"delai": 1.0, "ecart": 5.0, "calme": 60.0, "alertes": {
	"air": {"repetition": 18.0}, "fuite_0": {"repetition": 18.0}, "reacteur": {"repetition": 0.0}, "eau": {"repetition": 0.0}}}

var _annonces: Annonces = Annonces.new(REGLES)


## Ce qui est dit pendant ce temps, dans l'ordre.
func _ecouter(secondes: float, en_cours: Array[String]) -> Array[String]:
	var dites: Array[String] = []
	for i: int in roundi(secondes * 10.0):
		var dite: String = _annonces.avancer(0.1, en_cours)
		if dite != "":
			dites.append(dite)
	return dites


func test_une_fuite_est_annoncee_puis_repetee() -> void:
	verifier_egal(_ecouter(10.0, []), [], "rien à dire")
	verifier_egal(_ecouter(0.8, ["fuite_0"]), [], "l'alarme sonne d'abord")
	verifier_egal(_ecouter(1.0, ["fuite_0"]), ["fuite_0"], "puis la voix")
	verifier_egal(_ecouter(16.0, ["fuite_0"]), [], "un répit")
	verifier_egal(_ecouter(4.0, ["fuite_0"]), ["fuite_0"], "puis elle insiste")
	verifier_egal(_ecouter(60.0, []), [], "vanne fermée, elle se tait")
	verifier_egal(_ecouter(2.0, ["fuite_0"]), ["fuite_0"], "vanne rouverte trop tôt, elle reprend")


func test_les_annonces_ne_se_chevauchent_pas() -> void:
	verifier_egal(_ecouter(3.0, ["reacteur", "fuite_0", "air"]), ["air"], "la plus urgente d'abord")
	verifier_egal(_ecouter(5.0, ["reacteur", "fuite_0", "air"]), ["fuite_0"], "puis la suivante")
	verifier_egal(_ecouter(5.0, ["reacteur", "fuite_0", "air"]), ["reacteur"], "puis la dernière")


func test_un_evenement_est_dit_une_fois_apres_les_alertes() -> void:
	_annonces.signaler("reparee")
	verifier_egal(_ecouter(0.2, []), ["reparee"], "dit tout de suite quand la voix est libre")
	verifier_egal(_ecouter(30.0, []), [], "une seule fois")
	_ecouter(2.0, ["air"])
	_annonces.signaler("reparee")
	verifier_egal(_ecouter(3.0, ["air"]), [], "il laisse finir l'alerte")
	verifier_egal(_ecouter(3.0, ["air"]), ["reparee"], "puis il est dit")
	_annonces.signaler("reparee")
	_annonces.annuler("reparee")
	verifier_egal(_ecouter(10.0, []), [], "annulé, il ne se dit plus")


func test_deux_evenements_se_suivent() -> void:
	_annonces.signaler("reparee")
	_annonces.signaler("vaisseau")
	_annonces.signaler("vaisseau")
	verifier_egal(_ecouter(30.0, []), ["reparee", "vaisseau"], "aucun n'est perdu ni dit deux fois")


func test_une_reserve_basse_n_est_dite_qu_une_fois() -> void:
	verifier_egal(_ecouter(120.0, ["eau"]), ["eau"], "une seule fois")
	_ecouter(5.0, [])
	verifier_egal(_ecouter(20.0, ["eau"]), [], "autour du seuil, elle ne radote pas")
	_ecouter(70.0, [])
	verifier_egal(_ecouter(5.0, ["eau"]), ["eau"], "revenue plus tard, elle est redite")


func test_le_generateur_est_annonce_apres_le_reacteur() -> void:
	_annonces = Annonces.new(Reglages.charger("res://data/annonces.json"))
	var plan: PlanStation = PlanStation.depuis_fichiers()
	var simulation: Simulation = Simulation.new(
		Reglages.charger("res://data/simulation.json"), PlanStation.types_livres(), plan.niveaux)
	simulation.couper_reacteur()
	var dites: Array[String] = []
	for i: int in 300:
		simulation.avancer(0.1)
		var dite: String = _annonces.avancer(0.1, Annonces.alertes(simulation))
		if dite != "":
			dites.append(dite)
			verifier(dite != "secours" or simulation.secours_actif, "pas avant que le générateur tourne")
	verifier_egal(dites, ["reacteur", "secours"], "le réacteur, puis le générateur, une fois chacun")


func test_une_fuite_donne_l_eau_restante() -> void:
	_annonces = Annonces.new(Reglages.charger("res://data/annonces.json"))
	verifier_egal(_annonces.phrases("fuite_0", 0.479), ["fuite_0", "reste_45"], "arrondie vers le bas")
	verifier_egal(_annonces.phrases("fuite_0", 0.45), ["fuite_0", "reste_45"], "pile sur le pas")
	verifier_egal(_annonces.phrases("fuite_0", 0.03), ["fuite_0", "reste_0"], "presque vide")
	verifier_egal(_annonces.phrases("fuite_0", 0.0), ["fuite_0", "reste_vide"], "vide")
	verifier_egal(_annonces.phrases("reacteur", 0.47), ["reacteur"], "les autres alertes n'en parlent pas")
	verifier_egal(_annonces.texte("fuite_0"), "Alerte. Fuite d'eau. Niveau zéro.", "le texte de la fuite")
	verifier_egal(_annonces.texte("reste_45"), "Réserve d'eau en baisse. Il reste 45 pour cent.", "celui de la réserve")


## Le jeu est livré avec toutes ses phrases, et la plus longue annonce tient avant la suivante.
func test_chaque_phrase_a_son_fichier_son() -> void:
	var regles: Dictionary = Reglages.charger("res://data/annonces.json")
	_annonces = Annonces.new(regles)
	for alerte: String in regles["alertes"].keys() + regles["evenements"].keys():
		for pour_cent: int in 101:
			var duree: float = 0.0
			for phrase: String in _annonces.phrases(alerte, pour_cent / 100.0):
				var son: AudioStream = null
				if ResourceLoader.exists(VoixStation.DOSSIER % phrase):
					son = load(VoixStation.DOSSIER % phrase)
				verifier(son != null and son.get_length() > 0.8, "fichier son : " + phrase)
				duree += son.get_length() if son != null else 0.0
			verifier(duree < regles["ecart"], "%s : %.1f s, trop long" % [alerte, duree])


func test_chaque_alerte_de_la_station_a_son_texte() -> void:
	var regles: Dictionary = Reglages.charger("res://data/annonces.json")
	var plan: PlanStation = PlanStation.depuis_fichiers()
	var attendues: Array[String] = ["reacteur", "secours", "air", "taux", "oxygene", "eau", "ralenti", "uranium", "dechets"]
	for id: String in plan.niveaux:
		attendues.append("fuite_%d" % plan.numero_niveau(id))
	var simulation: Dictionary = Reglages.charger("res://data/simulation.json")
	verifier_egal(Simulation.new(simulation, {}).taux_alerte(), 19.5, "le seuil que dit la voix")
	for alerte: String in attendues:
		verifier(regles["alertes"].has(alerte), "texte pour : " + alerte)
