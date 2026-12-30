extends CasTest
## Achat de modules, avec les vrais réglages. Les règles sont expliquées dans simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _plan: PlanStation = PlanStation.depuis_fichiers()
var _s: Simulation = Simulation.new(_reglages, _plan.types, _plan.niveaux)
var _chantier: Chantier = Chantier.new(_reglages["extensions"], _s, _plan)
var _posees: Array[String] = []


func _place(sur: String, raccord: String) -> Dictionary:
	return {"sur": sur, "raccord": raccord}


func _batir(type: String, place: Dictionary) -> bool:
	_s.reserves["argent"] = 1000.0
	var fait: bool = _chantier.acheter(type, place)
	_chantier.attente = 0.0
	_chantier.avancer(0.01)
	return fait


func test_un_module_se_paie_puis_se_pose() -> void:
	_chantier.pose.connect(func(id: String) -> void: _posees.append(id))
	_s.reserves["argent"] = 130.0
	verifier(_chantier.acheter("energie", _place("colonne", "haut_1")), "acheté")
	verifier_egal(_s.reserves["argent"], 10.0, "payé tout de suite")
	verifier_egal(_chantier.manque("reserve", _place("colonne", "bas_1")), "chantier", "un seul chantier à la fois")
	var heure: float = 1.0 / _s.heures(1.0)
	_chantier.avancer(heure * 11.0)
	verifier(not _plan.pieces.has("energie_1"), "pas encore là")
	_chantier.avancer(heure * 1.1)
	verifier_egal(_posees, ["energie_1"] as Array[String], "posé au bout de 12 heures")
	verifier_egal(_plan.niveaux["energie_1"], "haut", "à l'étage choisi")
	verifier_egal(_plan.pieces["energie_1"]["numero"], "10", "il prend le numéro suivant")
	verifier_egal(_chantier.manque("energie", _place("colonne", "bas_1")), "argent", "le suivant attendra")


func test_les_emplacements_sont_ceux_qui_restent() -> void:
	for niveau: String in ["bas", "haut", "sommet"]:
		var libres: Array = _chantier.emplacements(niveau)
		verifier(not libres.is_empty(), "%s : il reste de la place" % niveau)
		for place: Dictionary in libres:
			verifier(_plan.est_libre(place["sur"], place["raccord"]), "%s : raccord libre" % niveau)
	var avant: int = _chantier.emplacements("haut").size()
	verifier(_batir("energie", _place("colonne", "haut_1")), "posé")
	var apres: Array = _chantier.emplacements("haut")
	verifier(not apres.any(func(p: Dictionary) -> bool: return p["sur"] == "colonne" and p["raccord"] == "haut_1"), "la place est prise")
	verifier(apres.any(func(p: Dictionary) -> bool: return p["sur"] == "energie_1"), "on peut bâtir derrière lui")
	verifier_egal(apres.size(), avant, "une place prise, une place offerte")


func test_un_module_qui_ne_tient_pas_est_refuse() -> void:
	verifier(not _chantier.acheter("energie", _place("colonne", "haut_0")), "raccord occupé")
	verifier(not _chantier.acheter("energie", {}), "aucun emplacement")
	verifier_egal(_s.reserves["argent"], 100.0, "rien n'est payé")


func test_le_module_d_energie_ajoute_du_courant() -> void:
	verifier(_batir("energie", _place("colonne", "sommet_0")), "posé")
	_s.avancer(60.0)
	verifier_egal(_s.production, 75.0, "25 kW de plus")
	_s.couper_module("energie_1")
	_s.avancer(60.0)
	verifier_egal(_s.production, 50.0, "coupé, il ne produit plus")


func test_la_reserve_agrandit_les_cuves() -> void:
	verifier(_batir("reserve", _place("colonne", "bas_1")), "posée")
	verifier_egal(_s.capacite("eau_propre"), 800.0, "deux fois plus d'eau propre")
	verifier_egal(_s.capacite("eau_usee"), 400.0, "et d'eau usée")
	verifier_egal(_s.reserves["eau_propre"], 200.0, "livrée vide")


func test_une_deuxieme_culture_a_son_nom() -> void:
	verifier(_batir("culture", _place("colonne", "bas_1")), "posée")
	verifier_egal(_plan.noms["culture_2"], "Culture 2", "son nom")
	verifier_egal(_plan.noms["culture"], "Culture", "la première garde le sien")
	verifier(_s.demande() > _s.production and not _s.est_alimente("sanitaire"), "il faut d'abord du courant")


## On peut remplir la station entière, module derrière module, sans rien superposer.
func test_on_batit_jusqu_au_bout() -> void:
	var poses: int = 0
	for tour: int in 60:
		var niveau: String = ["bas", "haut", "sommet"][tour % 3]
		var libres: Array = _chantier.emplacements(niveau)
		if libres.is_empty() or _plan.pieces.size() > 30:
			continue
		var place: Dictionary = libres[tour % libres.size()]
		verifier(_batir(_chantier.plus_simple(place), place), "tour %d" % tour)
		poses += 1
	verifier(poses >= 15, "beaucoup de place, ici %d" % poses)
	verifier_egal(_plan.noms.size(), _plan.pieces.size(), "chacun a un nom différent de clé")
