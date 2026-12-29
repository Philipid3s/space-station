class_name EcranSalle
extends Node3D
## Écran du réfectoire, pour les clients : passe en boucle les programmes de data/programmes.json.
## Sans courant, l'image disparaît et le programme attend.
##
## Enfant attendu : Image, avec Titre et Replique (Label3D) et Vaisseau, qui traverse l'image.

## Demi-largeur parcourue par le vaisseau, en mètres, et durée d'une traversée, en secondes.
const COURSE: float = 0.72
const TRAVERSEE: float = 24.0

var _simulation: Simulation
var _piece: String
var _duree: float
## Chaque réplique avec son titre, dans l'ordre.
var _repliques: Array[PackedStringArray] = []
var _temps: float = 0.0

@onready var _image: Node3D = $Image
@onready var _titre: Label3D = $Image/Titre
@onready var _replique: Label3D = $Image/Replique
@onready var _vaisseau: Node3D = $Image/Vaisseau


func relier(simulation: Simulation, piece: String) -> void:
	_simulation = simulation
	_piece = piece
	var regles: Dictionary = Reglages.charger("res://data/programmes.json")
	_duree = regles["duree"]
	for programme: Dictionary in regles["programmes"]:
		for replique: String in programme["repliques"]:
			_repliques.append(PackedStringArray([programme["titre"], replique]))


func _process(delta: float) -> void:
	if _simulation == null:
		return
	_image.visible = _simulation.est_alimente(_piece)
	if not _image.visible:
		return
	_temps += delta
	var texte: PackedStringArray = _repliques[floori(_temps / _duree) % _repliques.size()]
	_titre.text = texte[0]
	_replique.text = texte[1]
	_vaisseau.position.x = lerpf(-COURSE, COURSE, fmod(_temps, TRAVERSEE) / TRAVERSEE)
