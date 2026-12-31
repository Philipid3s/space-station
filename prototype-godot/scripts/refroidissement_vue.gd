class_name RefroidissementVue
extends Node3D
## La purge du circuit de refroidissement du réacteur. Marche sans courant : c'est elle qui permet de relancer.
##
## Enfants attendus : Etat (Label3D), Son (AudioStreamPlayer3D) et Commande (Interactif) avec Voyant et Volant.

## Tours du volant pendant une purge.
const TOURS: float = 2.0

var _usure: Usure
var _mains: Mains

@onready var _ecran: Label3D = $Etat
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


func _physics_process(_delta: float) -> void:
	if _usure == null:
		return
	_volant.rotation.z = -TAU * TOURS * _usure.nettoyage
	_ecran.text = "CIRCUIT\n%s" % ("SURCHAUFFE" if _usure.bouchee() else "ENCRASSÉ %d %%" % floori(_usure.part * 100.0))
	if not _usure.a_nettoyer():
		_voyant.montrer(_voyant.vert)
		_commande.informer("Refroidissement du réacteur : encrassé à %d %%" % floori(_usure.part * 100.0))
		return
	_voyant.montrer(_voyant.rouge if _usure.bouchee() else _voyant.orange)
	if _mains.libres():
		_commande.proposer(_usure.geste())
	else:
		_commande.informer(_mains.mains_prises())
