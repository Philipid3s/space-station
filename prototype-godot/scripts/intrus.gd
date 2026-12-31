class_name Intrus
extends RefCounted
## Règles du blob, sans affichage : où il apparaît, comment il gagne du terrain, ce qui le détruit. Expliquées
## dans tests/simulation.md, chiffrées dans data/simulation.json. Un seul blob à la fois, dans une seule pièce.

signal apparu(piece: String)
signal fini(piece: String)
## Un amas vient d'être détruit à cet endroit de la station.
signal eclate(piece: String, point: Vector3)

## Pièce envahie, ou texte vide.
var piece: String = ""
## Rang du point occupé -> grosseur de l'amas, de 0 à 1.
var amas: Dictionary[int, float] = {}
## Heures de la station avant le prochain blob.
var attente: float = 0.0
## Pièces où il ne peut pas apparaître en ce moment : des gens y passent.
var evitees: Array[String] = []

var _regles: Dictionary
var _simulation: Simulation
var _hasard: RandomNumberGenerator
## Pièce -> endroits du sol et des murs où un amas peut pousser, en mètres dans la station.
var _points: Dictionary[String, PackedVector3Array] = {}
var _pousse: float = 0.0


func _init(regles: Dictionary, simulation: Simulation, hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_simulation = simulation
	_hasard = hasard
	attente = _hasard.randf_range(_regles["premier_min"], _regles["premier_max"])


func exposer(id: String, points: PackedVector3Array) -> void:
	if not points.is_empty():
		_points[id] = points


## Fait passer le temps, en secondes réelles. « sans_air » : la pièce envahie est vidée de son oxygène.
func avancer(delta: float, sans_air: bool = false) -> void:
	var heures: float = _simulation.heures(delta)
	if piece == "":
		attente -= heures
		if attente <= 0.0:
			_choisir()
	elif sans_air:
		_reduire(amas.keys(), heures / float(_regles["heures_sans_air"]))
	else:
		for rang: int in amas:
			amas[rang] = minf(1.0, amas[rang] + heures / float(_regles["heures_grossir"]))
		_pousse += heures / float(_regles["heures_par_amas"])
		while _pousse >= 1.0:
			_pousse -= 1.0
			_gagner_du_terrain()


func _choisir() -> void:
	var possibles: Array = _points.keys().filter(func(id: String) -> bool: return id not in evitees)
	if not possibles.is_empty():
		declencher(possibles[_hasard.randi_range(0, possibles.size() - 1)])


func declencher(nouvelle: String) -> void:
	piece = nouvelle
	amas.clear()
	_pousse = 0.0
	amas[_hasard.randi_range(0, _points[piece].size() - 1)] = _regles["grosseur_depart"]
	for i: int in int(_regles["amas_depart"]) - 1:
		_gagner_du_terrain()
	apparu.emit(piece)


## Il disparaît sans bruit. Pour les essais.
func retirer() -> void:
	piece = ""
	amas.clear()
	attente = _hasard.randf_range(_regles["attente_min"], _regles["attente_max"])


## Le plus d'amas possible : il ne remplit jamais toute la pièce, et n'en sort pas.
func amas_au_plus() -> int:
	return mini(int(_regles["amas_au_plus"]), floori(_points[piece].size() * float(_regles["part_au_plus"])))


## Un nouvel amas pousse à côté d'un autre.
func _gagner_du_terrain() -> void:
	if amas.size() >= amas_au_plus():
		return
	var voisins: Array[int] = []
	for rang: int in _points[piece].size():
		if not amas.has(rang) and amas.keys().any(func(autre: int) -> bool:
				return position(rang).distance_to(position(autre)) < float(_regles["ecart"])):
			voisins.append(rang)
	if not voisins.is_empty():
		amas[voisins[_hasard.randi_range(0, voisins.size() - 1)]] = _regles["grosseur_depart"]


func position(rang: int) -> Vector3:
	return _points[piece][rang]


## Rayon d'un amas, en mètres.
func rayon(rang: int) -> float:
	return lerpf(_regles["rayon"][0], _regles["rayon"][1], amas[rang])


## Le feu touche ces amas pendant ce temps, en secondes réelles.
func bruler(rangs: Array[int], delta: float) -> void:
	_reduire(rangs, delta / float(_regles["duree_brulure"]))


func _reduire(rangs: Array, part: float) -> void:
	for rang: int in rangs:
		if amas.has(rang):
			amas[rang] -= part
			if amas[rang] <= 0.0:
				amas.erase(rang)
				eclate.emit(piece, position(rang))
	if piece != "" and amas.is_empty():
		var nettoyee: String = piece
		piece = ""
		attente = _hasard.randf_range(_regles["attente_min"], _regles["attente_max"])
		fini.emit(nettoyee)


## Vrai si quelqu'un debout ici, les pieds à ce point, touche un amas.
func touche(pieds: Vector3) -> bool:
	for rang: int in amas:
		var pres: Vector3 = Geometry3D.get_closest_point_to_segment(position(rang), pieds, pieds + Vector3.UP * 1.7)
		if pres.distance_to(position(rang)) < rayon(rang) + 0.3:
			return true
	return false
