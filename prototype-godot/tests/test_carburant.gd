extends CasTest
## Raffinerie, pompe de la baie et quai des cargos, avec les vrais réglages. Les règles sont expliquées
## dans simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres())
var _hasard: RandomNumberGenerator = RandomNumberGenerator.new()
var _raffinerie: Raffinerie = null
var _pompe: Ravitaillement = Ravitaillement.new(_reglages["ravitaillement"], _s, "baie_a1", _hasard)
var _decroches: Array[float] = []


func _heure(part: float = 1.0) -> float:
	return part / _s.heures(1.0)


func _acheter_raffinerie(niveaux_du_reacteur: int = 1) -> void:
	for i: int in niveaux_du_reacteur:
		_s.ameliorer("reacteur")
	_s.avancer(20.0)
	_s.ajouter_module("raffinerie_1", "raffinerie", "bas")
	_raffinerie = Raffinerie.new(_reglages["raffinerie"], _s, "raffinerie_1")


func _raffiner(heures: float) -> void:
	for i: int in roundi(heures * 10.0):
		_raffinerie.avancer(_heure(0.1))


func test_l_eau_devient_du_carburant() -> void:
	_acheter_raffinerie()
	_raffiner(2.0)
	verifier(absf(_s.reserves["carburant"] - 6.0) < 0.01, "3 kg par heure, ici %.2f" % _s.reserves["carburant"])
	verifier(absf(200.0 - _s.reserves["eau_propre"] - 6.0) < 0.01, "un litre d'eau par kilogramme")
	verifier_egal(_raffinerie.etat(), Raffinerie.Etat.EN_MARCHE, "à plein débit")
	_s.reserves["eau_propre"] = 101.0
	_raffiner(2.0)
	verifier(absf(_s.reserves["eau_propre"] - 100.0) < 0.01, "elle laisse 100 L")
	verifier_egal(_raffinerie.etat(), Raffinerie.Etat.SANS_MATIERE, "et attend")
	verifier_egal(_s.courant_souple("raffinerie_1"), 0.0, "sans prendre de courant")


func test_le_methane_passe_en_premier() -> void:
	_acheter_raffinerie()
	_s.ajouter("methane", 6.0)
	_raffinerie.avancer(_heure(0.1))
	verifier_egal(_s.courant_souple("raffinerie_1"), 6.0, "trois fois moins de courant que l'eau")
	_raffiner(1.8)
	verifier_egal(_s.reserves["eau_propre"], 200.0, "l'eau n'est pas touchée")
	_raffiner(1.0)
	verifier(_s.reserves["eau_propre"] < 200.0, "puis c'est son tour")


func test_elle_ralentit_au_lieu_d_eteindre() -> void:
	_acheter_raffinerie(0)
	_s.couper_module("chambre")
	_s.couper_module("sanitaire")
	verifier(_s.est_alimente("raffinerie_1"), "elle tient dans le courant du départ, sans les pièces de confort")
	_raffinerie.avancer(_heure(0.1))
	verifier_egal(_raffinerie.etat(), Raffinerie.Etat.RALENTIE, "au ralenti")
	verifier(is_equal_approx(_s.demande_totale(), _s.production), "elle prend tout ce qui reste")
	var servi: float = _s.courant_souple("raffinerie_1")
	_s.regler_machine("technique", "essai", 2.0)
	verifier(is_equal_approx(_s.courant_souple("raffinerie_1"), servi - 2.0), "une autre machine passe devant, tout de suite")
	for id: String in _s.pieces():
		verifier(_s.est_alimente(id) or _s.module_coupe(id), "%s reste allumé" % id)


func test_elle_s_ameliore_et_s_arrete_cuve_pleine() -> void:
	_acheter_raffinerie(2)
	var ventes: Commandes = Commandes.new(_reglages["ameliorations"], _s)
	verifier_egal(ventes.designation("raffinerie"), "Raffinerie 6 kg/h", "le niveau suivant")
	_s.ameliorer("raffinerie")
	_raffiner(1.0)
	verifier(absf(_s.reserves["carburant"] - 6.0) < 0.01, "deux fois plus vite")
	_s.ajouter("carburant", 1000.0)
	_raffiner(0.2)
	verifier_egal(_raffinerie.etat(), Raffinerie.Etat.CUVE_PLEINE, "cuve pleine")
	_s.ajouter_module("soute_1", "soute", "bas")
	verifier_egal(_s.capacite("carburant"), 520.0, "une soute l'agrandit")
	_raffinerie.basculer()
	verifier_egal(_raffinerie.etat(), Raffinerie.Etat.ARRETE, "le joueur peut l'arrêter")


func test_la_pompe_se_repare_d_abord() -> void:
	_pompe.demander(1.0, [40.0, 40.0])
	verifier(_pompe.voulu == 0.0 and _pompe.etat() == Ravitaillement.Etat.HORS_SERVICE, "en panne, personne ne demande rien")
	_s.ameliorer("pompe")
	_pompe.demander(1.0, [40.0, 40.0])
	verifier_egal(_pompe.voulu, 40.0, "réparée, un vaisseau veut 40 kg")
	verifier(not _pompe.brancher(10.0), "pas encore à quai")
	_pompe.a_quai = true
	verifier(not _pompe.brancher(10.0) and _pompe.etat() == Ravitaillement.Etat.CUVE_VIDE, "la station n'a rien à vendre")


func test_le_joueur_branche_et_le_vaisseau_paie() -> void:
	_pompe.decroche.connect(func(livre: float, _recette: float) -> void: _decroches.append(livre))
	_s.ameliorer("pompe")
	_s.ajouter("carburant", 100.0)
	_pompe.demander(1.0, [40.0, 40.0])
	_pompe.a_quai = true
	_pompe.brancher(1.0)
	_pompe.relacher(2.0)
	verifier_egal(_pompe.branchement, 0.0, "lâché trop tôt, le raccord retourne dans son étui")
	verifier(not _pompe.brancher(2.5) and _pompe.branchement == 0.5, "il faut visser le tuyau")
	_pompe.relacher(10.0)
	verifier_egal(_pompe.branchement, 0.5, "pris sur le filetage, il y reste")
	verifier(_pompe.brancher(2.5), "branché")
	var argent: float = _s.reserves["argent"]
	_pompe.avancer(10.0)
	verifier(_pompe.livre == 20.0 and _s.reserves["argent"] == argent + 20.0, "2 kg par seconde, un crédit le kilogramme")
	_s.couper_module("baie_a1")
	_pompe.avancer(10.0)
	verifier_egal(_pompe.livre, 20.0, "sans courant, la pompe s'arrête")
	_s.retablir_module("baie_a1")
	_pompe.avancer(20.0)
	verifier(not _pompe.branche and _decroches == ([40.0] as Array[float]), "le plein fait, le tuyau se décroche")
	verifier_egal(_s.reserves["carburant"], 60.0, "pris dans la cuve")


func test_une_cuve_vide_libere_le_vaisseau() -> void:
	_s.ameliorer("pompe")
	_s.ajouter("carburant", 10.0)
	_pompe.demander(1.0, [40.0, 40.0])
	_pompe.a_quai = true
	_pompe.brancher(5.0)
	_pompe.avancer(10.0)
	verifier(not _pompe.branche and _pompe.livre == 10.0, "il prend ce qu'il y a")
	_s.ajouter("carburant", 50.0)
	verifier_egal(_pompe.etat(), Ravitaillement.Etat.DEMANDE, "et le reste si le joueur revient à temps")


func test_un_prix_haut_fait_renoncer() -> void:
	_s.ameliorer("pompe")
	verifier_egal(_pompe.preneurs(), 1.0, "au prix normal, tous en prennent")
	for i: int in 3:
		_pompe.changer_prix(1.0)
	verifier(is_equal_approx(_pompe.prix, 1.3) and is_equal_approx(_pompe.preneurs(), 0.55), "à 1,3 crédit, un peu plus de la moitié")
	for i: int in 10:
		_pompe.changer_prix(1.0)
	verifier(is_equal_approx(_pompe.prix, 1.6), "pas plus haut")
	_hasard.seed = 3
	var preneurs: int = 0
	for i: int in 200:
		_pompe.demander(1.0, [20.0, 60.0])
		preneurs += 1 if _pompe.voulu > 0.0 else 0
	verifier(preneurs > 5 and preneurs < 40, "presque personne à ce prix, ici %d sur 200" % preneurs)


func test_le_vaisseau_attend_son_plein() -> void:
	_s.ameliorer("pompe")
	_s.ajouter("carburant", 100.0)
	var arrimage: Arrimage = Arrimage.new(_reglages["arrimage"].merged({"part_carburant": 1.0}, true), _s, _hasard)
	arrimage.ravitaillement = _pompe
	arrimage.attente = 0.0
	arrimage.avancer(0.01)
	verifier(_pompe.voulu >= 20.0 and not _pompe.a_quai, "il annonce ce qu'il veut en appelant")
	arrimage.accepter()
	while not arrimage.visiteurs.is_empty():
		arrimage.refouler()
	arrimage.avancer(1.0)
	verifier_egal(arrimage.etat, Arrimage.Etat.A_QUAI, "sans clients, il reste pour le carburant")
	_pompe.brancher(5.0)
	arrimage.attente = 0.0
	arrimage.avancer(0.01)
	verifier_egal(arrimage.etat, Arrimage.Etat.A_QUAI, "l'heure passée, il finit son plein")
	_pompe.avancer(40.0)
	arrimage.avancer(0.01)
	verifier_egal(arrimage.etat, Arrimage.Etat.LIBRE, "puis il part")
	verifier(_pompe.voulu == 0.0 and not _pompe.a_quai, "la pompe est libre")


func test_un_cargo_vient_pour_le_carburant() -> void:
	_s.ajouter_module("soute_1", "soute", "bas")
	_s.ajouter_module("quai_1", "quai", "bas")
	_s.ameliorer("reacteur")
	_s.avancer(20.0)
	_s.ajouter("carburant", 500.0)
	var quai: QuaiCargo = QuaiCargo.new(_reglages["quai_cargo"], _s, "quai_1", _reglages["ravitaillement"], _hasard)
	quai.avancer(_heure(5.9), 1.0)
	verifier_egal(quai.cargo, "", "pas encore")
	quai.avancer(_heure(0.2), 1.0)
	verifier(quai.cargo != "" and quai.pompe.voulu >= 100.0, "il arrive seul et veut beaucoup")
	quai.pompe.brancher(5.0)
	var argent: float = _s.reserves["argent"]
	quai.avancer(200.0, 1.0)
	verifier(_s.reserves["argent"] >= argent + 100.0, "il paie bien")
	quai.avancer(0.01, 1.0)
	verifier_egal(quai.cargo, "", "servi, il repart")
	quai.avancer(_heure(22.1), 1.0)
	verifier(quai.cargo != "", "le suivant arrive dans la journée")
	quai.avancer(_heure(12.1), 1.0)
	verifier_egal(quai.cargo, "", "sans plein, il finit par repartir")


func test_le_tuyau_garde_sa_longueur() -> void:
	var tuyau: TuyauSouple = TuyauSouple.new()
	for cas: Array in [[Vector3(-0.55, 1.27, 0.36), Vector3.UP], [Vector3(-0.95, 1.0, 0.44), Vector3.BACK], [Vector3(-0.7, 1.2, 0.5), Vector3(0, 0.7, 0.7)]]:
		tuyau.tendre(Vector3(-0.546, 0.3, 0.25), Vector3.LEFT, cas[0], cas[1])
		verifier(absf(tuyau.mesure() - tuyau.longueur) < 0.12, "%.2f m au lieu de %.2f" % [tuyau.mesure(), tuyau.longueur])
		verifier(tuyau.mesh.get_aabb().position.y > -0.001, "il ne traverse pas le sol")
	tuyau.free()
