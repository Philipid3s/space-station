class_name PointFuite
extends Node3D
## Raccord de tuyau d'une pièce, qui peut fuir et se soude à la main. Les règles sont dans Fuites.
##
## Enfants attendus : Commande (Interactif à maintenir), Jet (CPUParticles3D, et d'autres en enfants), Flaque (Node3D) et
## Son (AudioStreamPlayer3D).

## Secondes pour que la flaque atteigne sa taille, puis pour qu'elle sèche.
const DUREE_FLAQUE: float = 20.0

## Rang de ce raccord dans sa pièce.
var numero: int = 0

var _fuites: Fuites
var _mains: Mains
var _piece: String
var _numero_niveau: int = 0
var _flaque_part: float = 0.0
var _soude: bool = false
var _remous: float = 0.0

@onready var _commande: Interactif = $Commande
@onready var _jet: CPUParticles3D = $Jet
@onready var _flaque: Node3D = $Flaque
@onready var _nappe: MeshInstance3D = $Flaque/Eau
@onready var _son: AudioStreamPlayer3D = $Son


func relier(fuites: Fuites, piece: String, rang: int, numero_niveau: int, mains: Mains) -> void:
	_fuites = fuites
	_piece = piece
	numero = rang
	_numero_niveau = numero_niveau
	_mains = mains
	_commande.maintenu.connect(_souder)
	_afficher(0.0)


func _fuit() -> bool:
	return _fuites.piece == _piece and _fuites.point == numero


func _peut_souder() -> bool:
	return _mains.libres() or _mains.objet == Mains.POSTE_A_SOUDER


func _souder(delta: float) -> void:
	if _fuit() and _peut_souder():
		_soude = _fuites.souder(delta, _mains.objet == Mains.POSTE_A_SOUDER)


func _physics_process(delta: float) -> void:
	if _fuites != null:
		_afficher(delta)


func _afficher(delta: float) -> void:
	var ici: bool = _fuit()
	var coule: bool = ici and _fuites.coule()
	_jet.emitting = coule
	for eau: Node in _jet.get_children():
		(eau as CPUParticles3D).emitting = coule
	var remous: float = move_toward(_remous, 1.0 if coule else 0.0, delta * 2.0)
	if remous != _remous or delta == 0.0:
		_remous = remous
		_nappe.set_instance_shader_parameter("remous", _remous)
	_flaque_part = move_toward(_flaque_part, 1.0 if coule else 0.0, delta / DUREE_FLAQUE)
	_flaque.visible = _flaque_part > 0.0
	# Elle s'étale vite, puis de moins en moins.
	var etendue: float = maxf(0.01, sqrt(_flaque_part))
	_flaque.scale = Vector3(etendue, 1.0, etendue)
	_jouer(Sons.jet() if coule else (Sons.soudure() if _soude else null))
	_soude = false
	if not ici:
		_commande.informer("")
	elif coule:
		_commande.informer("Fuite ! Fermez d'abord la vanne d'eau du niveau %d" % _numero_niveau)
	elif not _peut_souder():
		_commande.informer(_mains.mains_prises())
	else:
		_commande.proposer("Souder la fuite (maintenir)", _fuites.soudure)


func _jouer(son: AudioStreamWAV) -> void:
	if son == null:
		if _son.playing:
			_son.stop()
	elif _son.stream != son or not _son.playing:
		_son.stream = son
		_son.play()
