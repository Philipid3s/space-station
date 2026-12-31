class_name RefroidissementVue
extends Node3D
## La purge du circuit de refroidissement du réacteur. Marche sans courant : c'est elle qui permet de relancer.
##
## La pression se lit sur un cadran : l'aiguille monte avec l'encrassement et tremble dans le rouge.
##
## Enfants attendus : Aiguille (Node3D), Son (AudioStreamPlayer3D) et Commande (Interactif) avec Voyant et Volant.

## Tours du volant pendant une purge.
const TOURS: float = 2.0
## Angles de l'aiguille, en degrés, circuit propre et circuit bouché.
const COURSE: Vector2 = Vector2(135.0, -135.0)

var _usure: Usure
var _mains: Mains
var _battement: float = 0.0

@onready var _aiguille: Node3D = $Aiguille
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant
@onready var _volant: Node3D = $Commande/Volant


func relier(combustible: Combustible, mains: Mains) -> void:
	_usure = combustible.refroidissement
	_mains = mains
	_commande.maintenu.connect(_purger)


func _purger(delta: float) -> void:
	if not _mains.libres() or not _usure.a_nettoyer():
		return
	if _usure.nettoyer(delta):
		_jouer(Sons.pret())
	elif not _son.playing:
		_jouer(Sons.air())


func _jouer(son: AudioStreamWAV) -> void:
	_son.stream = son
	_son.play()


func _physics_process(delta: float) -> void:
	if _usure == null:
		return
	_volant.rotation.z = -TAU * TOURS * _usure.nettoyage
	# Pendant la purge, la pression retombe avec les tours du volant.
	var pression: float = _usure.part * (1.0 - _usure.nettoyage)
	var angle: float = lerpf(COURSE.x, COURSE.y, pression)
	if pression > 0.8:
		_battement += delta
		angle += 2.5 * sin(_battement * 31.0) * sin(_battement * 7.3)
	_aiguille.rotation.z = move_toward(_aiguille.rotation.z, deg_to_rad(angle), delta * 5.0)
	if not _usure.a_nettoyer():
		_voyant.montrer(_voyant.vert)
		_commande.informer("La pression commence à monter" if _usure.se_sent() else "Refroidissement : pression normale")
		return
	_voyant.montrer(_voyant.rouge if _usure.bouchee() else _voyant.orange)
	if _mains.libres():
		_commande.proposer(_usure.geste(), _usure.nettoyage)
	else:
		_commande.informer(_mains.mains_prises())
