extends CasTest
## Le blob, le lance-flammes, l'isolement des modules et la vie du joueur. Règles dans simulation.md.

## Avec les vraies règles et une journée de 15 minutes, une heure de la station dure 37,5 secondes.
const HEURE: float = 37.5

var _regles: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = _neuve()
var _intrus: Intrus = _blob(1)
var _iso: Isolement = Isolement.new(_regles["isolement"], _s)
var _arme: LanceFlammes = LanceFlammes.new(_regles["lance_flammes"], _s)


func _neuve() -> Simulation:
	var s: Simulation = Simulation.new(_regles, {"bras": "bras", "hangar": "hangar"}, {"bras": "bas", "hangar": "bas"})
	s.minutes_par_journee = 15.0
	return s


## Un couloir de 3 m sur 12, un point tous les 60 cm.
func _blob(graine: int) -> Intrus:
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = graine
	var intrus: Intrus = Intrus.new(_regles["intrus"], _s, hasard)
	var points: PackedVector3Array = []
	for x: int in 5:
		for z: int in 20:
			points.append(Vector3(x * 0.6, 0, z * 0.6))
	intrus.exposer("bras", points)
	return intrus


func _heures(combien: float, sans_air: bool = false) -> void:
	for i: int in roundi(combien * 10.0):
		_intrus.avancer(HEURE / 10.0, sans_air)


func test_rare_et_jamais_les_premiers_jours() -> void:
	for graine: int in range(1, 30):
		var attente: float = _blob(graine).attente
		verifier(attente >= 96.0 and attente <= 168.0, "le premier entre le 5e et le 7e jour, ici %.0f h" % attente)


func test_il_grandit_sans_remplir_le_couloir() -> void:
	_intrus.declencher("bras")
	verifier_egal(_intrus.amas.size(), 4, "petit au départ")
	_heures(6.0)
	var apres: int = _intrus.amas.size()
	verifier(apres > 10 and apres < 20, "il gagne du terrain, ici %d amas" % apres)
	_heures(100.0)
	verifier_egal(_intrus.amas.size(), _intrus.amas_au_plus(), "puis il s'arrête")
	verifier(_intrus.amas.size() <= 40, "jamais plus de 40 % du couloir")
	for rang: int in _intrus.amas:
		verifier(_intrus.amas.size() == 1 or _intrus.amas.keys().any(func(autre: int) -> bool:
			return autre != rang and _intrus.position(rang).distance_to(_intrus.position(autre)) < 0.95), "d'un seul tenant")


func test_il_attend_un_couloir_vide() -> void:
	_intrus.attente = 0.1
	_intrus.evitees = ["bras"]
	_heures(5.0)
	verifier_egal(_intrus.piece, "", "des gens passent : il n'apparaît pas")
	_intrus.evitees = []
	_heures(0.2)
	verifier_egal(_intrus.piece, "bras", "le couloir vide, il apparaît")


func test_le_feu_le_detruit() -> void:
	_intrus.declencher("bras")
	_heures(8.0)
	var finis: Array[String] = []
	_intrus.fini.connect(func(piece: String) -> void: finis.append(piece))
	var secondes: float = 0.0
	while _intrus.piece != "" and secondes < 60.0:
		# Le joueur vise un amas, la flamme touche aussi ses voisins.
		var vise: Vector3 = _intrus.position(_intrus.amas.keys()[0])
		var oeil: Vector3 = vise + Vector3(0, 1.6, 2.0)
		var touches: Array[int] = []
		for rang: int in _intrus.amas:
			if _arme.atteint(oeil, (vise - oeil).normalized(), _intrus.position(rang), _intrus.rayon(rang)):
				touches.append(rang)
		verifier(touches.size() >= 1, "il touche ce qu'il vise")
		verifier(_arme.tirer(0.1), "un plein suffit à un blob de huit heures")
		_intrus.bruler(touches, 0.1)
		secondes += 0.1
	verifier_egal(finis, ["bras"] as Array[String], "détruit, il est signalé une fois")
	verifier(secondes > 2.0 and secondes < 14.0, "en quelques secondes, ici %.1f" % secondes)
	verifier(_intrus.attente >= 144.0, "le suivant est loin")


func test_portee_de_la_flamme() -> void:
	var devant: Vector3 = Vector3.FORWARD
	verifier(_arme.atteint(Vector3.ZERO, devant, Vector3(0, 0, -4), 0.2), "devant")
	verifier(not _arme.atteint(Vector3.ZERO, devant, Vector3(0, 0, -6), 0.2), "trop loin")
	verifier(not _arme.atteint(Vector3.ZERO, devant, Vector3(2, 0, -2), 0.2), "à côté")
	verifier(not _arme.atteint(Vector3.ZERO, devant, Vector3(0, 0, 2), 0.2), "derrière")


func test_le_reservoir_se_remplit_a_la_cuve() -> void:
	var taux: float = _s.taux_oxygene
	var secondes: float = 0.0
	while _arme.tirer(0.1):
		secondes += 0.1
	verifier(absf(secondes - 14.0) < 0.3, "14 secondes de feu, ici %.1f" % secondes)
	verifier(_s.taux_oxygene < taux and _s.taux_oxygene > 20.0, "il a pris un peu d'air, ici %.2f %%" % _s.taux_oxygene)
	_arme.recharger(30.0)
	verifier_egal(_arme.charge, 0.0, "sans hydrogène à bord, il reste vide")
	_s.reserves["hydrogene"] = 1.0
	for i: int in 250:
		_arme.recharger(0.1)
	verifier(is_equal_approx(_arme.part(), 1.0), "plein en vingt secondes")
	verifier(is_equal_approx(_s.reserves["hydrogene"], 0.8), "avec l'hydrogène de la cuve")


func test_isoler_un_module() -> void:
	verifier(_iso.basculer_air("bras") != "" and not _iso.air_coupe("bras"), "d'abord les sas")
	verifier(_iso.basculer_sas(PlanStation.COLONNE) != "", "pas la colonne")
	_iso.occupation = func(_id: String) -> String: return "Quelqu'un"
	verifier_egal(_iso.basculer_sas("bras"), "Quelqu'un", "on n'enferme personne")
	_iso.occupation = func(_id: String) -> String: return ""
	verifier(_iso.basculer_sas("bras") == "" and _iso.fermee("bras"), "les sas se ferment")
	verifier(_iso.basculer_air("bras") == "" and _iso.air_coupe("bras"), "puis l'air se coupe")
	_iso.avancer(HEURE)
	verifier(absf(_iso.taux("bras") - 10.5) < 0.1 and not _iso.sans_air("bras"), "en une heure, la moitié de l'air est partie")
	_iso.avancer(HEURE)
	verifier(_iso.sans_air("bras") and _s.taux_oxygene > 20.0, "en deux heures, tout, sans toucher à la station")
	verifier(_iso.basculer_sas("bras") != "", "on ne rouvre pas sur le vide")
	_s.reserves["oxygene"] = 1.0
	_iso.basculer_air("bras")
	verifier(_iso.basculer_sas("bras") != "", "ni avant que l'air soit revenu")
	for i: int in 30:
		_iso.avancer(HEURE / 10.0)
	verifier(absf(_s.reserves["oxygene"] - 0.7) < 0.01, "il faut 0,3 kg d'oxygène, reste %.2f" % _s.reserves["oxygene"])
	verifier(_iso.basculer_sas("bras") == "" and not _iso.fermee("bras"), "puis les sas s'ouvrent")
	verifier_egal(_iso.taux("bras"), _s.taux_oxygene, "l'air redevient celui de la station")


func test_le_manque_d_air_l_etouffe() -> void:
	_intrus.declencher("bras")
	_heures(20.0)
	_heures(3.0, true)
	verifier(_intrus.piece == "bras", "c'est plus lent que le feu")
	_heures(4.0, true)
	verifier_egal(_intrus.piece, "", "mais il finit par mourir")


func test_il_blesse_au_contact() -> void:
	_intrus.declencher("bras")
	var rang: int = _intrus.amas.keys()[0]
	verifier(_intrus.touche(_intrus.position(rang)), "les pieds dedans")
	verifier(not _intrus.touche(_intrus.position(rang) + Vector3(20, 0, 0)), "pas de loin")
	verifier(not _intrus.touche(_intrus.position(rang) + Vector3(0, 9, 0)), "ni d'un autre étage")


func test_la_vie_revient_plus_vite_dans_la_chambre() -> void:
	_s.blesser(0.8)
	verifier("sante" in Annonces.alertes(_s), "la voix l'envoie se reposer")
	_s.avancer(HEURE)
	var debout: float = _s.sante - 0.2
	_s.repos = true
	_s.avancer(HEURE)
	verifier(_s.sante - 0.2 - debout > 5.0 * debout and debout > 0.0, "le repos soigne bien plus vite")
	for i: int in 6:
		_s.avancer(HEURE)
	verifier_egal(_s.sante, 1.0, "jusqu'à la guérison")
	_s.blesser(5.0)
	verifier_egal(_s.sante, 0.0, "jamais sous zéro")


func test_l_alerte_dit_le_niveau() -> void:
	verifier(not Annonces.alertes(_s).any(func(a: String) -> bool: return a.begins_with("intrus")), "rien d'abord")
	_s.intrusion = 0
	verifier("intrus_0" in Annonces.alertes(_s), "puis le niveau 0")
	verifier(Terminal.ALERTES.has("intrus_0") and ResourceLoader.exists("res://assets/voix/intrus_0.wav"), "à l'écran et à la voix")
