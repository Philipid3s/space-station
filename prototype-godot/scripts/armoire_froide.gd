class_name ArmoireFroide
extends Node3D
## Armoire réfrigérée : ses portes vitrées s'ouvrent quand le joueur est devant.
##
## Enfants attendus : Devant (Area3D), Porte_gauche et Porte_droite, qui tournent autour de leur bord.

var _duree: float
var _angle: float
## 0 fermée, 1 ouverte.
var _ouverture: float = 0.0

@onready var _devant: Area3D = $Devant
@onready var _gauche: Node3D = $Porte_gauche
@onready var _droite: Node3D = $Porte_droite


func _ready() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")["armoire"]
	_duree = reglages["duree"]
	_angle = deg_to_rad(reglages["angle"])


func _physics_process(delta: float) -> void:
	_ouverture = move_toward(_ouverture, 1.0 if _devant.has_overlapping_bodies() else 0.0, delta / _duree)
	_gauche.rotation.y = -_ouverture * _angle
	_droite.rotation.y = _ouverture * _angle


func est_ouverte() -> bool:
	return _ouverture == 1.0
