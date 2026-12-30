extends CasTest
## Le terminal du bureau, avec les vrais réglages. Les règles sont expliquées dans simulation.md.

var _plan: PlanStation = PlanStation.new(Reglages.charger("res://data/modules.json"), Reglages.charger("res://data/station.json"))
var _s: Simulation = Simulation.new(_reglages(), {"colonne": "colonne", "bureau": "bureau", "culture": "culture", "technique": "technique", "hangar": "hangar"},
	{"colonne": "bas", "bureau": "sommet", "culture": "haut", "technique": "haut", "hangar": "bas"})
var _commandes: Commandes = Commandes.new(_reglages()["commandes"], _s)
var _ameliorations: Commandes = Commandes.new(_reglages()["ameliorations"], _s)
var _arrimage: Arrimage = Arrimage.new(_reglages()["arrimage"], _s, RandomNumberGenerator.new())
var _fuites: Fuites = Fuites.new(_reglages()["fuites"], _s, {"culture": 1}, RandomNumberGenerator.new())
var _journal: Journal = Journal.new()
var _chantier: Chantier = Chantier.new(_reglages()["extensions"], _s, _plan)
var _terminal: Terminal = Terminal.new(_s, _commandes, _ameliorations, _chantier, _arrimage, _fuites, _journal,
	_plan, "bureau")


func _reglages() -> Dictionary:
	return Reglages.charger("res://data/simulation.json")


func _choisir(page: Terminal.Page, action: String) -> void:
	while _terminal.page != page:
		_terminal.changer(1)
	for i: int in _terminal.lignes().size():
		if _action() != action:
			_terminal.choisir(1)
	verifier_egal(_action(), action, "la ligne existe")


## Entre dans le plan des modules et ouvre celui-ci, sur cette ligne.
func _ouvrir(module: String, action: String) -> void:
	while _terminal.revenir():
		pass
	_choisir(Terminal.Page.MODULES, "plan")
	_terminal.valider()
	_terminal.module = module
	verifier(_terminal.valider() and _terminal.profondeur == 2, "%s s'ouvre" % module)
	_choisir(Terminal.Page.MODULES, action)


func _action() -> String:
	return "" if _terminal.rang() < 0 else _terminal.lignes()[_terminal.rang()]["action"]


func _appeler() -> void:
	_arrimage.attente = 0.0
	_arrimage.avancer(0.01)


func test_chaque_amelioration_a_son_schema() -> void:
	_ouvrir("technique", "ameliorer:recycleur")
	verifier_egal(_terminal.article_choisi(), "recycleur", "le dessin suit la ligne")
	verifier_egal(_terminal.gains()[0]["valeur"], "50 > 65 %", "avant et après")
	verifier_egal(_terminal.gains()[1]["valeur"], "1 > 2 kW", "il demande plus de courant")
	_ouvrir("hangar", "ameliorer:drone")
	verifier_egal(_terminal.gains()[0]["valeur"], "1 > 2", "un drone de plus")
	for i: int in 2:
		_s.ameliorer("drone")
	verifier_egal(_terminal.gains()[0]["valeur"], "3", "au maximum, plus rien à gagner")
	for nom: String in _ameliorations.articles():
		var schema: Schema = _terminal.schemas[nom]
		verifier(schema.aretes.any(func(a: Dictionary) -> bool: return a["neuf"]), "%s : on voit ce qui est neuf" % nom)
		for angle: int in range(0, 360, 15):
			for arete: Dictionary in schema.aretes:
				verifier(schema.cadre().grow(0.001).has_point(CarteStation.projeter(arete["de"], angle)), "%s tient dans son cadre" % nom)
	_ouvrir("technique", "module:technique")
	verifier_egal(_terminal.article_choisi(), "", "sur le courant, on voit le module")


func test_les_pages_tournent() -> void:
	verifier_egal(_terminal.rang(), -1, "les messages ne font qu'informer")
	verifier(not _terminal.valider(), "rien à valider")
	_terminal.changer(-1)
	verifier_egal(_terminal.page, Terminal.Page.MODULES, "avant la première, la dernière")
	_terminal.changer(1)
	verifier_egal(_terminal.page, Terminal.Page.MESSAGES, "et retour")


func test_aucune_valeur_n_est_vide() -> void:
	for appel: bool in [false, true]:
		if appel:
			_appeler()
		for page: String in Terminal.TITRES:
			for ligne: Dictionary in _terminal.lignes():
				verifier(String(ligne["valeur"]).strip_edges() != "", "%s, %s" % [page, ligne["titre"]])
			_terminal.changer(1)


func test_on_ouvre_un_module_pour_le_couper() -> void:
	_ouvrir("culture", "module:culture")
	verifier(_terminal.valider(), "coupé")
	verifier(not _s.est_alimente("culture"), "la culture est éteinte")
	verifier(_terminal.valider() and _s.est_alimente("culture"), "puis rétablie")
	_ouvrir("bureau", "module:bureau")
	verifier(not _terminal.valider() and _s.est_alimente("bureau"), "le terminal ne se coupe pas lui-même")
	verifier(_terminal.message != "", "et dit pourquoi")
	verifier(_terminal.revenir() and _terminal.profondeur == 1, "Échap revient au plan")
	verifier(_terminal.revenir() and _terminal.profondeur == 0, "puis en sort")
	verifier(not _terminal.revenir(), "puis de l'écran")


func test_un_module_ouvert_ne_propose_que_ses_machines() -> void:
	_ouvrir("culture", "module:culture")
	verifier_egal(_actions(Terminal.Page.MODULES), ["module:culture"], "rien à améliorer dans la culture")
	_ouvrir("hangar", "module:hangar")
	verifier_egal(_actions(Terminal.Page.MODULES), ["module:hangar", "ameliorer:drone"], "les drones dans leur hangar")


func test_on_agrandit_la_station() -> void:
	_s.reserves["argent"] = 130.0
	_choisir(Terminal.Page.STATION, "plan")
	verifier_egal(_terminal.etage, "sommet", "on commence par l'étage du terminal")
	_terminal.valider()
	_terminal.choisir(-1)
	verifier_egal(_terminal.etage, "sommet", "il n'y a rien au-dessus")
	_terminal.choisir(1)
	verifier_egal(_terminal.etage, "haut", "on descend d'un étage")
	var place: int = _terminal.place_choisie()
	_terminal.changer(1)
	verifier(_terminal.place_choisie() != place, "la droite change d'emplacement")
	for i: int in _terminal.places().size():
		_terminal.changer(1)
	verifier(_terminal.place_choisie() in range(_terminal.places().size()), "et on en fait le tour")
	verifier(_terminal.valider() and _terminal.profondeur == 2, "les modules à vendre")
	verifier_egal(_actions(Terminal.Page.STATION), ["batir:energie", "batir:reserve", "batir:culture", "batir:traitement",
		"batir:raffinerie", "batir:soute", "batir:quai"], "tous")
	_choisir(Terminal.Page.STATION, "batir:culture")
	verifier(not _terminal.valider() and _terminal.message.contains("crédits"), "trop chère, et l'écran le dit")
	_choisir(Terminal.Page.STATION, "batir:energie")
	verifier(_terminal.valider(), "achetée")
	verifier_egal(_s.reserves["argent"], 10.0, "120 crédits")
	verifier_egal(_terminal.profondeur, 1, "retour à l'étage")
	verifier(not _terminal.contour_en_travaux().is_empty(), "le chantier se voit sur le plan")
	_chantier.attente = 0.0
	_chantier.avancer(0.01)
	verifier(_terminal.carte.volumes.has("energie_1"), "le nouveau module est sur le plan de Modules")


func test_on_va_partout_dans_le_plan() -> void:
	var vus: Array[String] = [PlanStation.COLONNE]
	for id: String in vus:
		for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var suivant: String = _terminal.carte.voisin(id, direction)
			if suivant not in vus:
				vus.append(suivant)
	verifier_egal(vus.size(), _plan.pieces.size(), "les quatre directions mènent à toutes les pièces")


func _actions(page: Terminal.Page) -> Array:
	while _terminal.page != page:
		_terminal.changer(1)
	return _terminal.lignes().map(func(l: Dictionary) -> String: return l["action"]).filter(
		func(action: String) -> bool: return action != "")


func test_chaque_page_a_son_role() -> void:
	verifier_egal(_actions(Terminal.Page.COMMANDES), ["commander:eau", "commander:uranium", "commander:dechets", "commander:carburant"],
		"les ressources")
	verifier_egal(Terminal.TITRES, ["MESSAGES", "ARRIMAGE", "COMMANDES", "ADMINISTRATION", "STATION", "MODULES"] as Array[String], "l'ordre du menu")
	verifier_egal(_actions(Terminal.Page.ADMINISTRATION), ["regler:taxe", "regler:pate", "regler:jus"], "la taxe et les prix")
	verifier_egal(_actions(Terminal.Page.ARRIMAGE), [], "sans vaisseau, rien à décider")
	_appeler()
	verifier_egal(_actions(Terminal.Page.ARRIMAGE), ["accepter", "refuser"], "oui ou non, rien d'autre")


func test_on_commande_et_on_ameliore_en_meme_temps() -> void:
	_s.reserves["argent"] = 100.0
	_choisir(Terminal.Page.COMMANDES, "commander:eau")
	verifier(_terminal.valider(), "payée")
	verifier_egal(_s.reserves["argent"], 60.0, "40 crédits")
	verifier(not _terminal.valider(), "une seule livraison à la fois")
	verifier(_terminal.message.contains("livraison"), "raison donnée")
	_ouvrir("technique", "ameliorer:recycleur")
	verifier(_terminal.valider(), "une livraison d'eau ne bloque pas une amélioration")
	verifier_egal(_s.reserves["argent"], 15.0, "45 crédits")
	verifier_egal(_ameliorations.article, "recycleur", "en route")


func test_on_repond_a_un_vaisseau() -> void:
	verifier_egal(_terminal.a_signaler(Terminal.Page.ARRIMAGE), "", "personne")
	_appeler()
	verifier_egal(_terminal.a_signaler(Terminal.Page.ARRIMAGE), "!", "la page appelle le joueur")
	var argent: float = _s.reserves["argent"]
	_choisir(Terminal.Page.ARRIMAGE, "accepter")
	verifier(_terminal.valider(), "autorisé")
	verifier_egal(_s.reserves["argent"], argent + _arrimage.taxe_due, "la taxe est payée")
	verifier_egal(_actions(Terminal.Page.ARRIMAGE), [], "plus rien à autoriser")


func test_on_regle_la_taxe() -> void:
	_choisir(Terminal.Page.ADMINISTRATION, "regler:taxe")
	_terminal.valider()
	verifier(_terminal.en_reglage, "la valeur se règle")
	_terminal.changer(1)
	verifier_egal(_arrimage.taxe, 15.0, "la droite monte la taxe")
	verifier_egal(_terminal.page, Terminal.Page.ADMINISTRATION, "sans changer de page")
	_terminal.choisir(1)
	verifier_egal(_arrimage.taxe, 10.0, "le bas la baisse")
	for i: int in 9:
		_terminal.changer(1)
	verifier_egal(_arrimage.taxe, float(_reglages()["arrimage"]["taxe"]["maximum"]), "jusqu'au maximum")
	verifier_egal(_terminal.message, "Pas plus loin", "le terminal le dit")
	_terminal.valider()
	verifier(not _terminal.en_reglage, "enregistré")


func test_on_regle_les_prix() -> void:
	_choisir(Terminal.Page.ADMINISTRATION, "regler:jus")
	_terminal.valider()
	_terminal.changer(1)
	verifier_egal(_arrimage.prix["jus"], 6.0, "le jus augmente")
	verifier_egal(_arrimage.prix["pate"], 4.0, "pas la pâte")
	_terminal.quitter()
	verifier(not _terminal.en_reglage and _arrimage.prix["jus"] == 6.0, "se lever garde la valeur")


func test_le_terminal_montre_les_alertes() -> void:
	_s.couper_reacteur()
	_fuites.declencher("culture")
	verifier_egal(_terminal.alertes(), PackedStringArray(["Fuite : Culture", "Réacteur arrêté"]), "la fuite puis le réacteur")


func test_un_terminal_d_etage_n_a_que_les_messages_et_l_arrimage() -> void:
	var etage: Terminal = Terminal.new(_s, _commandes, _ameliorations, _chantier, _arrimage, _fuites, _journal, _plan, "colonne",
		Terminal.PAGES_ETAGE)
	verifier_egal(etage.titre(), "MESSAGES", "il s'ouvre sur les messages")
	etage.changer(1)
	verifier_egal(etage.titre(), "ARRIMAGE", "puis l'arrimage")
	etage.changer(1)
	verifier_egal(etage.titre(), "MESSAGES", "et retour")
	etage.changer(-1)
	verifier_egal(etage.titre(), "ARRIMAGE", "dans les deux sens")
	verifier_egal(_terminal.page, Terminal.Page.MESSAGES, "celui du bureau ne suit pas")
	_appeler()
	verifier_egal(etage.a_signaler(Terminal.Page.ARRIMAGE), "!", "l'appel est signalé")
	verifier(etage.valider(), "on accepte le vaisseau d'ici")
	verifier_egal(_arrimage.etat, Arrimage.Etat.A_QUAI, "il s'arrime")
	verifier_egal(_terminal.a_signaler(Terminal.Page.ARRIMAGE), "", "et le bureau le sait")
