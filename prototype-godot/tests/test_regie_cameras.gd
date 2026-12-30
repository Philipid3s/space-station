extends CasTest
## Le choix des caméras de surveillance. Les règles sont expliquées dans simulation.md.

var _regie: RegieCameras = RegieCameras.new(["Baie", "Bureau", "Cuisine", "Culture", "Hangar"], 4)


func test_chaque_ecran_a_sa_camera() -> void:
	verifier_egal(_regie.choix, [0, 1, 2, 3] as Array[int], "les premières caméras au départ")
	verifier_egal(_regie.lignes().size(), 4, "une ligne par écran")


func test_on_change_la_camera_d_un_ecran() -> void:
	var changes: Array[int] = []
	_regie.change.connect(func(ecran: int) -> void: changes.append(ecran))
	_regie.choisir(1)
	_regie.changer(1)
	verifier_egal(_regie.choix, [0, 2, 2, 3] as Array[int], "seul le deuxième écran change")
	verifier_egal(changes, [1] as Array[int], "et il est prévenu")
	_regie.choisir(-1)
	_regie.changer(-1)
	verifier_egal(_regie.choix[0], 4, "avant la première caméra, la dernière")
	verifier(_regie.valider() and _regie.choix[0] == 0, "valider passe à la suivante")


func test_plus_d_ecrans_que_de_cameras() -> void:
	verifier_egal(RegieCameras.new(["Baie", "Bureau"], 3).choix, [0, 1, 0] as Array[int], "on recommence au début")
