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


## Entre dans la page Station, ouvre ce module puis le sous-menu voulu.
func _ouvrir(module: String, menu: String, action: String) -> void:
	while _terminal.revenir():
		pass
	_choisir(Terminal.Page.STATION, "plan")
	_terminal.valider()
	_viser(module)
	verifier(_terminal.valider() and _terminal.profondeur == 2, "%s s'ouvre" % module)
	_choisir(Terminal.Page.STATION, "menu:" + menu)
	verifier(_terminal.valider() and _terminal.profondeur == 3, "%s : sous-menu %s" % [module, menu])
	_choisir(Terminal.Page.STATION, action)


## Va à un module avec les touches : l'étage d'abord, puis le tour de la colonne.
func _viser(module: String) -> void:
	for sens: int in [-1, -1, 1, 1]:
		if _plan.niveaux.get(module, _terminal.etage) != _terminal.etage:
			_terminal.choisir(sens)
	for i: int in _terminal.cibles().size():
		if _terminal.module != module:
			_terminal.changer(1)
	verifier_egal(_terminal.module, module, "les touches mènent à « %s »" % module)


func _action() -> String:
	return "" if _terminal.rang() < 0 else _terminal.lignes()[_terminal.rang()]["action"]


func _appeler() -> void:
	_arrimage.attente = 0.0
	_arrimage.avancer(0.01)


func test_chaque_amelioration_a_son_schema() -> void:
	_ouvrir("technique", Terminal.AMELIORATIONS, "ameliorer:recycleur")
	verifier_egal(_terminal.article_choisi(), "recycleur", "le dessin suit la ligne")
	verifier_egal(_terminal.gains()[0]["valeur"], "50 > 65 %", "avant et après")
	verifier_egal(_terminal.gains()[1]["valeur"], "1 > 2 kW", "il demande plus de courant")
	_ouvrir("hangar", Terminal.AMELIORATIONS, "ameliorer:drone")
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
	_ouvrir("technique", Terminal.COURANT, "module:technique")
	verifier_egal(_terminal.article_choisi(), "", "sur le courant, on voit le module")


func test_les_pages_tournent() -> void:
	verifier_egal(_terminal.rang(), -1, "les messages ne font qu'informer")
	verifier(not _terminal.valider(), "rien à valider")
	_terminal.changer(-1)
	verifier_egal(_terminal.page, Terminal.Page.STATION, "avant la première, la dernière")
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
	_ouvrir("culture", Terminal.COURANT, "module:culture")
	verifier(_terminal.valider(), "coupé")
	verifier(not _s.est_alimente("culture"), "la culture est éteinte")
	verifier(_terminal.valider() and _s.est_alimente("culture"), "puis rétablie")
	_ouvrir("bureau", Terminal.COURANT, "module:bureau")
	verifier(not _terminal.valider() and _s.est_alimente("bureau"), "le terminal ne se coupe pas lui-même")
	verifier(_terminal.message != "", "et dit pourquoi")
	verifier(_terminal.revenir() and _terminal.profondeur == 2 and _action() == "menu:courant", "Échap revient au module, sur le même sous-menu")
	verifier(_terminal.revenir() and _terminal.profondeur == 1, "puis au plan")
	verifier(_terminal.revenir() and _terminal.profondeur == 0, "puis en sort")
	verifier(not _terminal.revenir(), "puis de l'écran")


func test_un_module_ouvert_a_ses_sous_menus() -> void:
	_terminal.isolement = Isolement.new(_reglages()["isolement"], _s)
	_ouvrir("hangar", Terminal.AMELIORATIONS, "ameliorer:drone")
	verifier_egal(_actions(Terminal.Page.STATION), ["ameliorer:drone"], "les drones dans leur hangar")
	_terminal.revenir()
	verifier_egal(_actions(Terminal.Page.STATION), ["menu:courant", "menu:air", "menu:ameliorations"], "trois sous-menus")
	_ouvrir("culture", Terminal.COURANT, "module:culture")
	verifier_egal(_actions(Terminal.Page.STATION), ["module:culture"], "le courant, rien d'autre")
	_terminal.revenir()
	verifier_egal(_actions(Terminal.Page.STATION), ["menu:courant", "menu:air"], "rien à améliorer dans la culture")
	_ouvrir("bureau", Terminal.COURANT, "module:bureau")
	_terminal.revenir()
	verifier(not "menu:air" in _actions(Terminal.Page.STATION), "les sas de la pièce du terminal ne se ferment pas")


func test_le_bureau_s_ameliore_de_trois_ecrans() -> void:
	_ouvrir("bureau", Terminal.AMELIORATIONS, "ameliorer:ecran_air")
	verifier_egal(_actions(Terminal.Page.STATION), ["ameliorer:ecran_air", "ameliorer:ecran_plan", "ameliorer:ecran_drones"], "l'oxygène, le plan et les drones")
	verifier_egal(_terminal.article_choisi(), "ecran_air", "l'écran choisi se dessine")
	verifier_egal(_terminal.gains()[0]["valeur"], "0 > 1", "et on voit qu'il n'est pas là")


func test_on_isole_un_module_depuis_son_sous_menu() -> void:
	_terminal.isolement = Isolement.new(_reglages()["isolement"], _s)
	_ouvrir("hangar", Terminal.AIR, "sas:hangar")
	verifier_egal(_actions(Terminal.Page.STATION), ["sas:hangar"], "l'oxygène ne se coupe que sas fermés")
	verifier(_terminal.valider() and _terminal.isolement.fermee("hangar"), "sas fermés")
	_choisir(Terminal.Page.STATION, "air:hangar")
	verifier(_terminal.valider() and _terminal.isolement.air_coupe("hangar"), "oxygène coupé")
	verifier(_terminal.valider() and not _terminal.isolement.air_coupe("hangar"), "puis rétabli")


func test_on_agrandit_la_station() -> void:
	_s.reserves["argent"] = 130.0
	_choisir(Terminal.Page.STATION, "plan")
	verifier_egal(_terminal.etage, "sommet", "on commence par l'étage du terminal")
	_terminal.valider()
	_terminal.choisir(-1)
	verifier_egal(_terminal.etage, "sommet", "il n'y a rien au-dessus")
	_terminal.choisir(1)
	verifier_egal(_terminal.etage, "haut", "on descend d'un étage")
	verifier_egal(_terminal.module, PlanStation.COLONNE, "sur la colonne")
	var vues: Array[int] = []
	for i: int in _terminal.cibles().size():
		_terminal.changer(1)
		if _terminal.module == "":
			vues.append(_terminal.place_choisie())
	verifier_egal(vues, Array(range(_terminal.places().size()), TYPE_INT, "", null), "un tour passe par toutes les places libres")
	verifier_egal(_terminal.module, PlanStation.COLONNE, "et revient au départ")
	for i: int in _terminal.cibles().size():
		if _terminal.module != "":
			_terminal.changer(1)
	verifier(_terminal.valider() and _terminal.profondeur == 2, "les modules à vendre")
	verifier_egal(_actions(Terminal.Page.STATION), ["batir:energie", "batir:reserve", "batir:culture", "batir:traitement",
		"batir:raffinerie", "batir:soute", "batir:quai", "batir:observatoire"], "tous")
	_choisir(Terminal.Page.STATION, "batir:culture")
	verifier(not _terminal.valider() and _terminal.message.contains("crédits"), "trop chère, et l'écran le dit")
	_choisir(Terminal.Page.STATION, "batir:energie")
	verifier(_terminal.valider(), "achetée")
	verifier_egal(_s.reserves["argent"], 10.0, "120 crédits")
	verifier_egal(_terminal.profondeur, 1, "retour à l'étage")
	verifier(not _terminal.contour_en_travaux().is_empty(), "le chantier se voit sur le plan")
	_chantier.attente = 0.0
	_chantier.avancer(0.01)
	verifier(_terminal.carte.volumes.has("energie_1"), "le nouveau module est sur le plan mural")


func test_on_va_partout_dans_la_station() -> void:
	_choisir(Terminal.Page.STATION, "plan")
	_terminal.valider()
	for id: String in _plan.pieces:
		_viser(id)


func _actions(page: Terminal.Page) -> Array:
	while _terminal.page != page:
		_terminal.changer(1)
	return _terminal.lignes().map(func(l: Dictionary) -> String: return l["action"]).filter(
		func(action: String) -> bool: return action != "")


func test_chaque_page_a_son_role() -> void:
	verifier_egal(_actions(Terminal.Page.COMMANDES), ["commander:eau", "commander:citerne", "commander:uranium", "commander:dechets", "commander:carburant", "commander:kit_medical"],
		"les ressources")
	verifier_egal(Terminal.TITRES, ["MESSAGES", "ARRIMAGE", "RESSOURCES", "COMMANDES", "ADMINISTRATION", "STATION"] as Array[String], "l'ordre du menu")
	verifier_egal(_actions(Terminal.Page.ADMINISTRATION), ["regler:taxe", "regler:pate", "regler:jus"], "la taxe et les prix")
	verifier_egal(_actions(Terminal.Page.ARRIMAGE), [], "sans vaisseau, rien à décider")
	verifier_egal(_actions(Terminal.Page.RESSOURCES), [], "les réserves se lisent")
	verifier(_terminal.lignes().any(func(l: Dictionary) -> bool: return l["titre"] == "Eau propre" and l["part"] > 0.0), "avec leur barre")
	_appeler()
	verifier_egal(_actions(Terminal.Page.ARRIMAGE), ["accepter", "refuser"], "oui ou non, rien d'autre")


func test_on_commande_et_on_ameliore_en_meme_temps() -> void:
	_s.reserves["argent"] = 100.0
	_choisir(Terminal.Page.COMMANDES, "commander:eau")
	verifier(_terminal.valider(), "payée")
	verifier_egal(_s.reserves["argent"], 60.0, "40 crédits")
	verifier(not _terminal.valider(), "une seule livraison à la fois")
	verifier(_terminal.message.contains("livraison"), "raison donnée")
	_ouvrir("technique", Terminal.AMELIORATIONS, "ameliorer:recycleur")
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


func test_defauts_de_chaque_piece_pour_le_plan_mural() -> void:
	verifier_egal(_terminal.defauts("culture"), [] as Array[String], "tout va bien")
	_terminal.isolement = Isolement.new(_reglages()["isolement"], _s)
	_terminal.isolement.basculer_sas("culture")
	verifier_egal(_terminal.defauts("culture"), [Terminal.SAS] as Array[String], "sas fermés")
	_terminal.isolement.basculer_air("culture")
	verifier_egal(_terminal.defauts("culture"), [Terminal.SAS, Terminal.AIR] as Array[String], "l'oxygène coupé se voit tout de suite")
	_s.couper_module("culture")
	verifier_egal(_terminal.defauts("culture"), [Terminal.SAS, Terminal.AIR, Terminal.COURANT] as Array[String], "et le courant aussi")
	verifier_egal(_terminal.defauts("hangar"), [] as Array[String], "les autres pièces n'ont rien")
	_s.taux_oxygene = _s.taux_alerte() - 0.5
	verifier_egal(_terminal.defauts("hangar"), [Terminal.AIR] as Array[String], "l'air manque partout : chaque pièce le dit")
	verifier(not _terminal.en_danger("culture"), "ni fuite ni blob")
	_fuites.declencher("culture", 0)
	verifier(_terminal.en_danger("culture") and not _terminal.en_danger("hangar"), "une fuite met la pièce en danger")
