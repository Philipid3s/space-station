class_name Pannes
extends RefCounted
## Règles des pannes électriques, sans affichage. Expliquées dans tests/simulation.md, chiffrées dans
## data/simulation.json. Une seule panne à la fois : le boîtier d'un module grille, et le module s'éteint.

signal apparue(piece: String)
signal reparee(piece: String)

## Pièce en panne, ou texte vide.
var piece: String = ""
## Avancement de la réparation, de 0 à 1.
var reparation: float = 0.0
## Heures de la station avant la prochaine panne.
var attente: float = 0.0
## Pièces où elle ne peut pas arriver en ce moment : des clients y passent.
var evitees: Array[String] = []

var _regles: Dictionary
var _simulation: Simulation
var _hasard: RandomNumberGenerator
## Pièces qui ont un boîtier.
var _pieces: Array[String] = []
var _derniere: String = ""


func _init(regles: Dictionary, simulation: Simulation, hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_simulation = simulation
	_hasard = hasard
	attente = _hasard.randf_range(_regles["premiere_min"], _regles["premiere_max"])


func ajouter_piece(id: String) -> void:
	_pieces.append(id)


func a_un_boitier(id: String) -> bool:
	return id in _pieces


## Un boîtier ne grille que sous tension, et pas deux fois de suite le même si un autre est possible.
func avancer(delta: float) -> void:
	if piece != "":
		return
	attente -= _simulation.heures(delta)
	if attente > 0.0:
		return
	var possibles: Array[String] = _pieces.filter(func(id: String) -> bool:
		return _simulation.est_alimente(id) and id not in evitees)
	if possibles.size() > 1:
		possibles.erase(_derniere)
	if not possibles.is_empty():
		declencher(possibles[_hasard.randi_range(0, possibles.size() - 1)])


func declencher(nouvelle: String) -> void:
	arreter()
	piece = nouvelle
	_derniere = nouvelle
	_simulation.griller(piece)
	apparue.emit(piece)


## Vrai si le boîtier fait encore des étincelles : son disjoncteur n'est pas coupé.
func sous_tension() -> bool:
	return piece != "" and not _simulation.hors_tension(piece)


## Répare pendant ce temps, en secondes réelles, avec la trousse d'électricien. Renvoie faux si c'est impossible.
func reparer(delta: float, outil: bool) -> bool:
	if piece == "" or not outil or sous_tension():
		return false
	reparation += delta / float(_regles["duree_reparation"])
	if reparation >= 1.0 - Simulation.ARRONDI:
		var finie: String = piece
		arreter()
		reparee.emit(finie)
	return true


## La panne n'est plus là. La suivante viendra plus tard.
func arreter() -> void:
	if piece != "":
		_simulation.degriller(piece)
	piece = ""
	reparation = 0.0
	attente = _hasard.randf_range(_regles["attente_min"], _regles["attente_max"])
