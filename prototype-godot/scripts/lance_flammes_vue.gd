class_name LanceFlammesVue
extends Node3D
## Le lance-flammes, l'extincteur ou le nettoyeur haute pression dans les mains du joueur : le jet, sa lumière et son bruit. Les règles sont
## dans LanceFlammes, Extincteur et Lavage.
##
## Enfants attendus : Flamme (CPUParticles3D), Lueur (OmniLight3D) et Son (AudioStreamPlayer3D).

## Un extincteur : ni feu ni lumière.
@export var mousse: bool = false
## Un jet d'eau.
@export var eau: bool = false

var tire: bool = false
## De 0 à 1 : le jet enlève de la saleté en ce moment. Le son devient plus grave et plus plein.
var decape: float = 0.0

@onready var _flamme: CPUParticles3D = $Flamme
@onready var _lueur: OmniLight3D = $Lueur
@onready var _son: AudioStreamPlayer3D = $Son


func bouche() -> Vector3:
	return _flamme.global_position


func _process(_delta: float) -> void:
	if _flamme.emitting != tire:
		_flamme.emitting = tire
	_lueur.visible = tire and not mousse and not eau
	_lueur.light_energy = randf_range(1.6, 2.6)
	if eau:
		_son.pitch_scale = lerpf(1.25, 0.8, decape)
		_son.volume_db = lerpf(-14.0, -6.0, decape)
	if tire and not _son.playing:
		_son.stream = Sons.lavage() if eau else (Sons.jet() if mousse else Sons.flamme())
		_son.play()
	elif not tire and _son.playing:
		_son.stop()


## Le jet d'eau part de la buse et finit là où le joueur vise.
func viser(point: Vector3) -> void:
	var vers: Vector3 = _flamme.to_local(point)
	_flamme.direction = vers.normalized()
	_flamme.lifetime = maxf(0.05, vers.length() / _flamme.initial_velocity_min)
