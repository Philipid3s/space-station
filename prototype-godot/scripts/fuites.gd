class_name Fuites
extends RefCounted
## Règles des fuites d'eau, sans affichage. Expliquées dans tests/simulation.md, chiffrées dans
## data/simulation.json. Une seule fuite à la fois.

## Pièce qui fuit, ou texte vide.
var piece: String = ""
## Numéro du raccord qui fuit dans cette pièce.
var point: int = 0
## Avancement de la soudure, de 0 à 1.
var soudure: float = 0.0
## Heures de la station avant la prochaine fuite.
var attente: float = 0.0

var _regles: Dictionary
var _simulation: Simulation
var _points: Dictionary[String, int]
var _hasard: RandomNumberGenerator
var _derniere: String = ""


## « points » : pièce -> nombre de raccords qui peuvent y fuir.
func _init(regles: Dictionary, simulation: Simulation, points: Dictionary[String, int], hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_simulation = simulation
	_points = points
	_hasard = hasard
	attente = _hasard.randf_range(_regles["premiere_min"], _regles["premiere_max"])


## Une nouvelle pièce, avec ses raccords.
func ajouter_piece(nouvelle: String, raccords: int) -> void:
	_points[nouvelle] = raccords


func avancer(delta: float) -> void:
	if piece == "":
		attente -= _simulation.heures(delta)
		if attente <= 0.0:
			_choisir()
	elif coule():
		_simulation.utiliser_eau(_simulation.heures(delta) * float(_regles["litres_par_heure"]), _regles["eau_rendue"])


## Une fuite n'arrive que là où l'eau arrive, et pas deux fois de suite dans la même pièce si une
## autre est possible. La pièce est tirée avant le raccord : en avoir beaucoup n'attire pas les fuites.
func _choisir() -> void:
	var possibles: Array[String] = []
	for candidate: String in _points:
		if _simulation.eau_arrive(candidate):
			possibles.append(candidate)
	if possibles.size() > 1:
		possibles.erase(_derniere)
	if not possibles.is_empty():
		var choisie: String = possibles[_hasard.randi_range(0, possibles.size() - 1)]
		declencher(choisie, _hasard.randi_range(0, _points[choisie] - 1))


func declencher(nouvelle: String, raccord: int = 0) -> void:
	piece = nouvelle
	point = raccord
	_derniere = nouvelle
	soudure = 0.0


## Vrai si l'eau s'échappe en ce moment. Vanne fermée, la fuite est toujours là, mais à sec.
func coule() -> bool:
	return piece != "" and _simulation.eau_arrive(piece)


## Soude pendant ce temps, en secondes réelles, plus vite avec le poste à souder. Renvoie faux si l'eau coule encore.
func souder(delta: float, outil: bool = false) -> bool:
	if piece == "" or coule():
		return false
	soudure += delta / float(_regles["duree_avec_outil" if outil else "duree_soudure"])
	if soudure >= 1.0 - Simulation.ARRONDI:
		arreter()
	return true


## La fuite n'est plus là. La suivante viendra plus tard.
func arreter() -> void:
	piece = ""
	soudure = 0.0
	attente = _hasard.randf_range(_regles["attente_min"], _regles["attente_max"])
