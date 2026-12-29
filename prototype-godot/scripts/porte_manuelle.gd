class_name PorteManuelle
extends Node3D
## Porte battante qu'on pousse ou qu'on tire à la main par sa barre : elle marche sans courant, et reste
## comme on l'a laissée. Son origine est sur les gonds, le battant s'ouvre vers +Z.
##
## Enfants attendus : Battant (AnimatableBody3D, avec Barre_dehors et Barre_dedans, des Interactif qui
## contiennent chacun une Barre, et Zone, Area3D de la taille du battant), Seuil (Area3D) et Son.

@export var designation: String = "l'issue de secours"

var ouverte: bool = false

var _reglages: Dictionary
var _ouverture: float = 0.0
## Barre enfoncée : 1 au moment du geste, puis elle revient.
var _appui: float = 0.0
var _couche: int
var _barres: Array[Node3D] = []
var _repos: PackedVector3Array = []

@onready var _battant: AnimatableBody3D = $Battant
@onready var _seuil: Area3D = $Seuil
@onready var _zone: Area3D = $Battant/Zone
@onready var _son: AudioStreamPlayer3D = $Son


func _ready() -> void:
	_reglages = Reglages.charger("res://data/prototype.json")["issue_de_secours"]
	_couche = _battant.collision_layer
	_son.stream = Sons.verrou()
	for nom: String in ["Barre_dehors", "Barre_dedans"]:
		var commande: Interactif = _battant.get_node(nom)
		commande.utilise.connect(func(_joueur: Joueur) -> void: basculer())
		_barres.append(commande.get_node("Barre"))
		_repos.append(_barres[-1].position)
	_nommer()


func basculer() -> void:
	ouverte = not ouverte
	_appui = 1.0
	_son.play()
	_nommer()


func est_ouverte() -> bool:
	return _ouverture == 1.0


func est_fermee() -> bool:
	return _ouverture == 0.0


func _physics_process(delta: float) -> void:
	# Elle ne se referme pas sur quelqu'un.
	if not ouverte and _ouverture > 0.0 and _seuil.has_overlapping_bodies():
		ouverte = true
		_nommer()
	_ouverture = move_toward(_ouverture, 1.0 if ouverte else 0.0, delta / float(_reglages["duree"]))
	_battant.rotation.y = deg_to_rad(_reglages["angle"]) * smoothstep(0.0, 1.0, _ouverture)
	# En mouvement, le battant ne bouscule pas le joueur. Il redevient solide une fois arrêté, si la place est libre.
	if _ouverture > 0.0 and _ouverture < 1.0:
		_battant.collision_layer = 0
	elif _battant.collision_layer == 0 and not _zone.has_overlapping_bodies():
		_battant.collision_layer = _couche
	_appui = move_toward(_appui, 0.0, delta / 0.3)
	for i: int in _barres.size():
		_barres[i].position = _repos[i] + Vector3.FORWARD * float(_reglages["enfoncement"]) * _appui


func _nommer() -> void:
	for nom: String in ["Barre_dehors", "Barre_dedans"]:
		(_battant.get_node(nom) as Interactif).libelle = ("Fermer " if ouverte else "Ouvrir ") + designation
