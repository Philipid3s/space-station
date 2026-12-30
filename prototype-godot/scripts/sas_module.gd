class_name SasModule
extends Node3D
## Panneau qui ferme le passage entre deux modules, commandé du bureau. Ouvert, il disparaît dans la cloison.
##
## Enfant attendu : Panneau (AnimatableBody3D avec Collision et Son).

const COURSE: float = 2.3
const DUREE: float = 1.6

var _ferme: bool = false
var _part: float = 0.0

@onready var _panneau: AnimatableBody3D = $Panneau
@onready var _collision: CollisionShape3D = $Panneau/Collision
@onready var _son: AudioStreamPlayer3D = $Son


func _ready() -> void:
	_placer()


func regler(ferme: bool) -> void:
	if ferme != _ferme:
		_ferme = ferme
		_son.stream = Sons.air()
		_son.play()


func est_ferme() -> bool:
	return _part == 1.0


func _physics_process(delta: float) -> void:
	var but: float = 1.0 if _ferme else 0.0
	if _part != but:
		_part = move_toward(_part, but, delta / DUREE)
		_placer()


func _placer() -> void:
	_panneau.position.y = COURSE * (1.0 - _part)
	_panneau.visible = _part > 0.0
	_collision.disabled = _part == 0.0
