class_name LanceFlammesVue
extends Node3D
## Le lance-flammes dans les mains du joueur : la flamme, sa lumière et son bruit. Les règles sont dans LanceFlammes.
##
## Enfants attendus : Flamme (CPUParticles3D), Lueur (OmniLight3D) et Son (AudioStreamPlayer3D).

var tire: bool = false

@onready var _flamme: CPUParticles3D = $Flamme
@onready var _lueur: OmniLight3D = $Lueur
@onready var _son: AudioStreamPlayer3D = $Son


func bouche() -> Vector3:
	return _flamme.global_position


func _process(_delta: float) -> void:
	if _flamme.emitting != tire:
		_flamme.emitting = tire
	_lueur.visible = tire
	_lueur.light_energy = randf_range(1.6, 2.6)
	if tire and not _son.playing:
		_son.stream = Sons.flamme()
		_son.play()
	elif not tire and _son.playing:
		_son.stop()
