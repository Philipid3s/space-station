extends CasTest
## Pannes électriques et incendie, avec les vrais réglages. Voir simulation.md.

const HEURE: float = 37.5

var _regles: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_regles, PlanStation.types_livres(), PlanStation.depuis_fichiers().niveaux)
var _pannes: Pannes = _neuves(1)


func _neuves(graine: int) -> Pannes:
	_s.minutes_par_journee = 15.0
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = graine
	var pannes: Pannes = Pannes.new(_regles["pannes"], _s, hasard)
	for id: String in ["cuisine", "culture", "sanitaire"]:
		pannes.ajouter_piece(id)
	return pannes


func test_rares_et_jamais_les_premiers_jours() -> void:
	for graine: int in range(1, 30):
		var attente: float = _neuves(graine).attente
		verifier(attente >= 60.0 and attente <= 120.0, "la première entre le 3e et le 5e jour, ici %.0f h" % attente)


func test_un_boitier_grille_puis_se_repare() -> void:
	_pannes.declencher("cuisine")
	verifier(not _s.est_alimente("cuisine") and _s.est_alimente("culture"), "seul son module s'éteint")
	verifier(not _pannes.reparer(1.0, true), "sous tension, on n'y touche pas")
	_s.couper_module("cuisine")
	verifier(not _pannes.reparer(1.0, false), "ni sans la trousse d'électricien")
	verifier(_pannes.reparer(3.0, true) and _pannes.piece == "cuisine", "la réparation prend 5 secondes")
	_pannes.reparer(2.0, true)
	verifier_egal(_pannes.piece, "", "réparé")
	verifier(not _s.est_alimente("cuisine"), "il reste à remettre le courant")
	_s.retablir_module("cuisine")
	verifier(_s.est_alimente("cuisine"), "le module se rallume")
	verifier(_pannes.attente >= 120.0, "la suivante attend au moins cinq jours")


func test_le_disjoncteur_du_niveau_convient_aussi() -> void:
	_pannes.declencher("cuisine")
	_s.couper_etage("haut")
	verifier(not _pannes.sous_tension() and _pannes.reparer(5.0, true), "étage coupé, on répare")


func test_ni_chez_les_clients_ni_deux_fois_de_suite() -> void:
	_pannes.evitees = ["cuisine", "culture"]
	_pannes.attente = 0.1
	_pannes.avancer(HEURE)
	verifier_egal(_pannes.piece, "sanitaire", "les autres sont occupées")
	_pannes.arreter()
	_pannes.evitees = []
	for i: int in 6:
		var avant: String = _pannes._derniere
		_pannes.attente = 0.0
		_pannes.avancer(HEURE)
		verifier(_pannes.piece != avant and _pannes.piece != "", "jamais deux fois de suite la même")
		_pannes.arreter()


func test_un_extincteur_eteint_un_debut_d_incendie() -> void:
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 3
	var feu: Intrus = Intrus.new(_regles["incendie"], _s, hasard)
	verifier(feu.attente >= 120.0 and feu.attente <= 216.0, "rare")
	var points: PackedVector3Array = []
	for x: int in 6:
		for z: int in 10:
			points.append(Vector3(x * 0.7, 0, z * 0.7))
	feu.exposer("cuisine", points)
	feu.declencher("cuisine")
	for i: int in 20:
		feu.avancer(HEURE / 10.0)
	verifier(feu.amas.size() >= 5, "en deux heures il s'étend, ici %d foyers" % feu.amas.size())
	var extincteur: Extincteur = Extincteur.new(_regles["extincteur"], _s)
	var air: float = _s.taux_oxygene
	while feu.piece != "" and extincteur.tirer(0.1):
		feu.bruler(feu.amas.keys().slice(0, 2), 0.1)
	verifier(feu.piece == "" and extincteur.part() > 0.0, "un plein suffit, il en reste %d %%" % roundi(extincteur.part() * 100.0))
	verifier_egal(_s.taux_oxygene, air, "l'extincteur ne prend pas d'air")
	extincteur.charge = 0.0
	extincteur.recharger(30.0)
	verifier_egal(extincteur.part(), 1.0, "raccroché, il se recharge en 30 secondes")


func test_l_alarme_se_tire_et_s_arrete() -> void:
	var alarme: AlarmeIncendie = AlarmeIncendie.new(_regles["alarme"], _s)
	alarme.basculer()
	verifier(alarme.active and _s.alarme, "tirée, elle sonne dans toute la station")
	alarme.basculer()
	verifier(not _s.alarme, "tirée encore, elle se tait")
	alarme.basculer()
	alarme.avancer(float(_regles["alarme"]["duree"]) - 1.0)
	verifier(_s.alarme, "oubliée, elle sonne un moment")
	_s.incendie = "cuisine"
	alarme.avancer(500.0)
	verifier(_s.alarme, "avec un vrai feu, elle ne s'arrête pas seule")
	_s.incendie = ""
	alarme.avancer(2.0)
	verifier(not _s.alarme, "puis elle s'arrête")
