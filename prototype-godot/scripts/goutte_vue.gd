class_name GoutteVue
extends Node3D
## Une goutte d'eau qui se forme, tombe d'un tuyau et tinte en bas. Sans courant, elle tombe toujours.
##
## Enfants attendus : Goutte (MeshInstance3D), à l'origine, et Son (AudioStreamPlayer3D), là où elle tombe.

const PESANTEUR: float = 9.8
## Secondes que met la goutte à grossir avant de se détacher.
const FORMATION: float = 1.4

## Hauteur de chute, en mètres.
@export var chute: float = 1.0

var _rythme: Rythme
var _temps: float = -1.0

@onready var _goutte: MeshInstance3D = $Goutte
@onready var _son: AudioStreamPlayer3D = $Son


func _ready() -> void:
	_rythme = Rythme.new(Reglages.charger("res://data/ambiance.json")["gouttes"]["attente"], hash(global_position))
	_goutte.visible = false


func vivre(delta: float) -> void:
	if _temps < 0.0:
		if _rythme.avancer(delta):
			_temps = 0.0
		return
	_temps += delta
	_goutte.visible = true
	_goutte.scale = Vector3.ONE * clampf(_temps / FORMATION, 0.1, 1.0)
	var tombe: float = maxf(0.0, _temps - FORMATION)
	_goutte.position.y = -0.5 * PESANTEUR * tombe * tombe
	if -_goutte.position.y >= chute:
		_goutte.visible = false
		_temps = -1.0
		_son.stream = Sons.goutte()
		_son.pitch_scale = randf_range(0.8, 1.25)
		_son.play()
