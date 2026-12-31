class_name Ambiance
extends Node
## Ce que la station fait entendre et voir sans que rien ne se passe : la ventilation de chaque pièce, qui se tait
## sans courant, la vapeur des machines, les gouttes, et la tôle qui travaille. Réglages : data/ambiance.json.

var _station: Station
var _joueur: Joueur
var _regles: Dictionary
## Module -> ses ventilations, une par étage pour la colonne.
var _airs: Dictionary[String, Array] = {}
var _vapeurs: Dictionary[String, Array] = {}
var _bandes: Dictionary[String, Array] = {}
var _ventilateurs: Dictionary[String, Array] = {}
var _gouttes: Array[GoutteVue] = []
## Module -> force de sa ventilation, de 0 à 1 : elle met quelques secondes à s'arrêter.
var _souffles: Dictionary[String, float] = {}
var _tole: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _rythme_tole: Rythme


func _init(station: Station, joueur: Joueur) -> void:
	name = "Ambiance"
	_station = station
	_joueur = joueur
	_regles = Reglages.charger("res://data/ambiance.json")
	_rythme_tole = Rythme.new(_regles["tole"]["attente"], randi())
	_tole.name = "Tole"
	_tole.volume_db = _regles["tole"]["volume"]
	_tole.max_distance = 40.0
	add_child(_tole)
	for id: String in station.plan.pieces:
		ajouter(id)


## Un module vient d'être posé.
func ajouter(id: String) -> void:
	var module: Node3D = _station.get_node(id)
	var type: String = _station.plan.types.get(id, id)
	var reglage: Array = _regles["ventilation"]["modules"].get(type, _regles["ventilation"]["defaut"])
	var hauteurs: Array = [0.0]
	if id == PlanStation.COLONNE:
		hauteurs = (_station.plan.pieces[id]["niveaux"] as Dictionary).values()
	_ventilateurs[id] = module.find_children("*", "VentilateurVue", true, false)
	# Le souffle vient du ventilateur, si la pièce en a un.
	var centre: Vector3 = _milieu(module) if _ventilateurs[id].is_empty() else (_ventilateurs[id][0] as Node3D).position
	_airs[id] = []
	for hauteur: float in hauteurs:
		var air: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		air.name = "Ventilation"
		air.stream = Sons.ventilation()
		air.position = Vector3(centre.x, hauteur + 2.8, centre.z)
		air.unit_size = _regles["ventilation"]["portee"][0]
		air.max_distance = _regles["ventilation"]["portee"][1]
		air.set_meta("reglage", reglage)
		module.add_child(air, true)
		_airs[id].append(air)
	_souffles[id] = 0.0
	_bandes[id] = module.find_children("*", "BandesVue", true, false) + module.find_children("*", "RadarVue", true, false)
	_vapeurs[id] = module.find_children("*", "VapeurVue", true, false)
	for goutte: Node in module.find_children("*", "GoutteVue", true, false):
		_gouttes.append(goutte as GoutteVue)


## Force de la ventilation d'une pièce, de 0 à 1.
func souffle(id: String) -> float:
	return _souffles[id]


func _process(delta: float) -> void:
	for id: String in _airs:
		var courant: bool = _station.simulation.est_alimente(id)
		_souffles[id] = move_toward(_souffles[id], 1.0 if courant else 0.0, delta / float(_regles["ventilation"]["duree_arret"]))
		for air: AudioStreamPlayer3D in _airs[id]:
			_souffler(air, _souffles[id])
		for ventilateur: VentilateurVue in _ventilateurs[id]:
			ventilateur.vivre(delta, _souffles[id])
		for appareil: Node3D in _bandes[id]:
			appareil.call("vivre", delta, courant)
		for vapeur: VapeurVue in _vapeurs[id]:
			if not vapeur.continue_:
				vapeur.marche = courant
			vapeur.vivre(delta)
	for goutte: GoutteVue in _gouttes:
		goutte.vivre(delta)
	if _rythme_tole.avancer(delta):
		_grincer()


## La ventilation ralentit et devient plus grave avant de se taire.
func _souffler(air: AudioStreamPlayer3D, force: float) -> void:
	if air.playing != (force > 0.0):
		if force > 0.0:
			# Chaque pièce part d'un autre endroit du son : deux voisines ne battent pas ensemble.
			air.play(randf() * air.stream.get_length())
		else:
			air.stop()
	if force > 0.0:
		var reglage: Array = air.get_meta("reglage")
		air.volume_db = float(reglage[0]) + linear_to_db(force)
		air.pitch_scale = float(reglage[1]) * lerpf(0.45, 1.0, force)


## Un grincement de tôle, quelque part au-dessus du joueur.
func _grincer() -> void:
	var loin: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * float(_regles["tole"]["distance"])
	_tole.global_position = _joueur.global_position + loin + Vector3.UP * 3.0
	_tole.stream = Sons.tole(randi() % 3)
	_tole.pitch_scale = randf_range(0.75, 1.1)
	_tole.play()


## Milieu du sol d'un module, dans son repère.
func _milieu(module: Node3D) -> Vector3:
	var sol: MeshInstance3D = null
	for image: Node in module.find_children("*", "MeshInstance3D", true, false):
		if (image.get_parent() as Node).name.begins_with("Sol") or image.name.begins_with("Sol"):
			sol = image
			break
	return sol.get_aabb().get_center() if sol != null else Vector3(0, 0, -3)
