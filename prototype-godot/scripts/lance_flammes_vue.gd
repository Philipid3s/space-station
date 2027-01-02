class_name LanceFlammesVue
extends Node3D
## Le lance-flammes, l'extincteur ou le nettoyeur haute pression dans les mains du joueur : le jet, sa lumière et son bruit. Les règles sont
## dans LanceFlammes, Extincteur et Lavage.
##
## Enfants attendus : Flamme (CPUParticles3D), Lueur (OmniLight3D) et Son (AudioStreamPlayer3D). Le lance-flammes et
## l'extincteur ont en plus Eclat, ce qui s'écrase sur leur cible ; le lance-flammes, un Cadran ; ses autres particules suivent Flamme.

## Un extincteur : ni feu ni lumière.
@export var mousse: bool = false
## Un jet d'eau.
@export var eau: bool = false

var tire: bool = false
## De 0 à 1 : le jet enlève de la saleté en ce moment. Le son devient plus grave et plus plein.
var decape: float = 0.0

var _jets: Array[CPUParticles3D] = []
var _touche: bool = false
var _temps: float = 0.0
var _pousse: float = 0.0
var _place: Vector3

@onready var _flamme: CPUParticles3D = $Flamme
@onready var _lueur: OmniLight3D = $Lueur
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _eclat: CPUParticles3D = get_node_or_null("Eclat")
@onready var _cadran: Node3D = get_node_or_null("Cadran")


func bouche() -> Vector3:
	return _flamme.global_position


func _ready() -> void:
	ancrer()
	for enfant: Node in get_children():
		if enfant is CPUParticles3D and enfant != _eclat:
			_jets.append(enfant)


func _process(delta: float) -> void:
	for jet: CPUParticles3D in _jets:
		if jet.emitting != tire:
			jet.emitting = tire
	if _eclat != null and _eclat.emitting != (tire and _touche):
		_eclat.emitting = tire and _touche
	_lueur.visible = tire and not mousse and not eau
	# La lumière ondule sans clignoter.
	_temps += delta
	_lueur.light_energy = 2.6 + 0.35 * sin(_temps * 5.0) + 0.2 * sin(_temps * 8.3)
	if _cadran != null:
		# L'arme recule et vibre dans les mains.
		_pousse = move_toward(_pousse, 1.0 if tire else 0.0, delta * 7.0)
		position = _place + Vector3(sin(_temps * 71.0) * 0.0012, sin(_temps * 83.0) * 0.0015, 0.022) * _pousse
	if eau:
		_son.pitch_scale = lerpf(1.25, 0.8, decape)
		_son.volume_db = lerpf(-14.0, -6.0, decape)
	if tire and not _son.playing:
		_son.stream = Sons.lavage() if eau else (Sons.jet() if mousse else Sons.flamme())
		_son.play()
	elif not tire and _son.playing:
		_son.stop()


## Le feu part vers ce point. « touche » : quelque chose l'arrête là, et les flammes s'y écrasent.
func projeter(point: Vector3, normale: Vector3, touche: bool) -> void:
	var vers: Vector3 = _flamme.global_basis.inverse() * (point - _flamme.global_position)
	for jet: CPUParticles3D in _jets:
		jet.direction = vers.normalized()
	_touche = touche
	_eclat.global_transform = Transform3D(Basis.IDENTITY, point + normale * 0.08)
	_eclat.direction = (normale + Vector3.UP * 0.25).normalized()
	_lueur.global_position = _flamme.global_position.lerp(point, 0.6) + Vector3.UP * 0.1


## Aiguille du cadran de l'arme, tenue ou au râtelier : à gauche dans le rouge, vide ; à droite, pleine.
static func regler_cadran(arme: Node3D, part: float) -> void:
	(arme.get_node("Cadran/Aiguille") as Node3D).rotation.z = deg_to_rad(125.0 - 250.0 * part)


## Le jet d'eau part de la buse et finit là où le joueur vise.
func viser(point: Vector3) -> void:
	var vers: Vector3 = _flamme.to_local(point)
	for jet: CPUParticles3D in _jets:
		jet.direction = vers.normalized()
		jet.lifetime = maxf(0.05, vers.length() / jet.initial_velocity_min)


## Sa place au repos : le recul du jet part de là.
func ancrer() -> void:
	_place = position
