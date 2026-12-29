class_name Fuites
extends RefCounted
## Règles des fuites d'eau, sans affichage. Expliquées dans tests/simulation.md, chiffrées dans
## data/simulation.json. Une seule fuite à la fois.

## Pièce qui fuit, ou texte vide.
var piece: String = ""
## Avancement de la soudure, de 0 à 1.
var soudure: float = 0.0
## Secondes réelles avant la prochaine fuite.
var attente: float = 0.0

var _regles: Dictionary
var _simulation: Simulation
var _pieces: Array[String]
var _hasard: RandomNumberGenerator
var _derniere: String = ""


## « pieces » : celles qui ont un point de fuite.
func _init(regles: Dictionary, simulation: Simulation, pieces: Array[String], hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_simulation = simulation
	_pieces = pieces
	_hasard = hasard
	attente = _hasard.randf_range(_regles["premiere_min"], _regles["premiere_max"])


func avancer(delta: float) -> void:
	if piece == "":
		attente -= delta
		if attente <= 0.0:
			_choisir()
	elif coule():
		_simulation.prelever("eau_propre", _simulation.heures(delta) * float(_regles["litres_par_heure"]))


## Une fuite n'arrive que là où l'eau arrive, et pas deux fois de suite dans la même pièce si une
## autre est possible.
func _choisir() -> void:
	var possibles: Array[String] = _pieces.filter(_simulation.eau_arrive)
	if possibles.size() > 1:
		possibles.erase(_derniere)
	if not possibles.is_empty():
		declencher(possibles[_hasard.randi_range(0, possibles.size() - 1)])


func declencher(nouvelle: String) -> void:
	piece = nouvelle
	_derniere = nouvelle
	soudure = 0.0


## Vrai si l'eau s'échappe en ce moment. Vanne fermée, la fuite est toujours là, mais à sec.
func coule() -> bool:
	return piece != "" and _simulation.eau_arrive(piece)


## Soude pendant ce temps, en secondes réelles. Renvoie faux si l'eau coule encore.
func souder(delta: float) -> bool:
	if piece == "" or coule():
		return false
	soudure += delta / float(_regles["duree_soudure"])
	if soudure >= 1.0 - Simulation.ARRONDI:
		piece = ""
		soudure = 0.0
		attente = _hasard.randf_range(_regles["attente_min"], _regles["attente_max"])
	return true
