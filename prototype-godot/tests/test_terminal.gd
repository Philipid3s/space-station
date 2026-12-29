extends CasTest
## Le terminal du bureau, avec les vrais réglages. Les règles sont expliquées dans simulation.md.

const NOMS: Dictionary[String, String] = {"b": "Bureau", "c": "Culture", "t": "Local technique"}

var _s: Simulation = Simulation.new(_reglages(), {"b": "bureau", "c": "culture", "t": "technique"},
	{"b": "haut", "c": "haut", "t": "bas"})
var _commandes: Commandes = Commandes.new(_reglages()["commandes"], _s)
var _arrimage: Arrimage = Arrimage.new(_reglages()["arrimage"], _s, RandomNumberGenerator.new())
var _fuites: Fuites = Fuites.new(_reglages()["fuites"], _s, {"c": 1}, RandomNumberGenerator.new())
var _terminal: Terminal = Terminal.new(_s, _commandes, _arrimage, _fuites, NOMS, "b")


func _reglages() -> Dictionary:
	return Reglages.charger("res://data/simulation.json")


func _choisir(page: Terminal.Page, action: String) -> void:
	while _terminal.page != page:
		_terminal.changer_page(1)
	for i: int in _terminal.lignes().size():
		if _action() != action:
			_terminal.choisir(1)
	verifier_egal(_action(), action, "la ligne existe")


func _action() -> String:
	return "" if _terminal.rang() < 0 else _terminal.lignes()[_terminal.rang()]["action"]


func _appeler() -> void:
	_arrimage.attente = 0.0
	_arrimage.avancer(0.01)


func test_les_pages_tournent() -> void:
	verifier_egal(_terminal.rang(), -1, "la page de la station ne fait qu'informer")
	verifier(not _terminal.valider(), "rien à valider")
	_terminal.changer_page(-1)
	verifier_egal(_terminal.page, Terminal.Page.COMMANDES, "avant la première, la dernière")
	_terminal.changer_page(1)
	verifier_egal(_terminal.page, Terminal.Page.STATION, "et retour")


func test_aucune_valeur_n_est_vide() -> void:
	for appel: bool in [false, true]:
		if appel:
			_appeler()
		for page: String in Terminal.TITRES:
			for ligne: Dictionary in _terminal.lignes():
				verifier(String(ligne["valeur"]).strip_edges() != "", "%s, %s" % [page, ligne["titre"]])
			_terminal.changer_page(1)


func test_on_coupe_et_retablit_un_module() -> void:
	_choisir(Terminal.Page.MODULES, "module:c")
	verifier(_terminal.valider(), "coupé")
	verifier(not _s.est_alimente("c"), "la culture est éteinte")
	verifier(_terminal.valider() and _s.est_alimente("c"), "puis rétablie")
	_choisir(Terminal.Page.MODULES, "module:b")
	verifier(not _terminal.valider() and _s.est_alimente("b"), "le terminal ne se coupe pas lui-même")
	verifier(_terminal.message != "", "et dit pourquoi")


func test_on_commande() -> void:
	_s.reserves["argent"] = 50.0
	_choisir(Terminal.Page.COMMANDES, "commander:eau")
	verifier(_terminal.valider(), "payée")
	verifier_egal(_s.reserves["argent"], 10.0, "40 crédits")
	verifier(not _terminal.valider(), "une seule livraison à la fois")
	verifier(_terminal.message.contains("livraison"), "raison donnée")


func test_on_repond_a_un_vaisseau() -> void:
	_choisir(Terminal.Page.ARRIMAGE, "monter")
	_appeler()
	verifier_egal(_action(), "monter", "un appel ne change pas la ligne choisie")
	var argent: float = _s.reserves["argent"]
	_choisir(Terminal.Page.ARRIMAGE, "accepter")
	verifier(_terminal.valider(), "autorisé")
	verifier_egal(_s.reserves["argent"], argent + _arrimage.taxe_due, "la taxe est payée")
	verifier(_terminal.lignes().all(func(l: Dictionary) -> bool: return l["action"] != "accepter"), "plus rien à autoriser")


func test_la_taxe_s_arrete_au_maximum() -> void:
	_choisir(Terminal.Page.ARRIMAGE, "monter")
	while _terminal.valider():
		pass
	verifier_egal(_arrimage.taxe, float(_reglages()["arrimage"]["taxe"]["maximum"]), "au maximum")
	verifier(_terminal.message != "", "le terminal le dit")


func test_la_station_montre_ses_alertes() -> void:
	_s.couper_reacteur()
	_fuites.declencher("c")
	var alertes: Array = _terminal.lignes().filter(func(l: Dictionary) -> bool: return l["titre"] == "ALERTE")
	verifier_egal(alertes.map(func(l: Dictionary) -> String: return l["valeur"]), ["Fuite : Culture", "Réacteur arrêté"],
		"la fuite puis le réacteur")
