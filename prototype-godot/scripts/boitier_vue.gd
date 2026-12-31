class_name BoitierVue
extends Node3D
## Boîtier électrique d'un module, près de son entrée. Quand il grille, il se répare avec la trousse
## d'électricien, disjoncteur coupé. Les règles sont dans Pannes.
##
## Enfants attendus : Commande (Interactif à maintenir) avec Voyant, Etincelles (CPUParticles3D), Eclair
## (OmniLight3D) et Son (AudioStreamPlayer3D).

var _pannes: Pannes
var _simulation: Simulation
var _mains: Mains
var _piece: String
var _numero_niveau: int = 0
var _repare: bool = false

@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant
@onready var _etincelles: CPUParticles3D = $Etincelles
@onready var _eclair: OmniLight3D = $Eclair
@onready var _son: AudioStreamPlayer3D = $Son


func relier(pannes: Pannes, simulation: Simulation, piece: String, numero_niveau: int, mains: Mains) -> void:
	_pannes = pannes
	_simulation = simulation
	_piece = piece
	_numero_niveau = numero_niveau
	_mains = mains
	pannes.ajouter_piece(piece)
	_commande.maintenu.connect(func(delta: float) -> void:
		if _en_panne():
			_repare = _pannes.reparer(delta, _mains.objet == Mains.TROUSSE))


func _en_panne() -> bool:
	return _pannes.piece == _piece


func _physics_process(_delta: float) -> void:
	if _pannes == null:
		return
	var danger: bool = _en_panne() and _pannes.sous_tension()
	_etincelles.emitting = danger
	_eclair.visible = danger and randf() < 0.18
	_jouer(Sons.soudure() if danger or _repare else null)
	_repare = false
	if not _en_panne():
		_voyant.montrer(_voyant.vert if _simulation.est_alimente(_piece) else _voyant.rouge)
		_commande.informer("Boîtier électrique : en ordre")
		return
	_voyant.montrer(_voyant.rouge if danger else _voyant.orange)
	if danger:
		_commande.informer("Il a grillé ! Coupez d'abord le disjoncteur du niveau %d" % _numero_niveau)
	elif _mains.objet != Mains.TROUSSE:
		_commande.informer("Il faut la trousse d'électricien, à la salle d'armes" if _mains.trouver(Mains.TROUSSE) == null
			else "Prenez la trousse d'électricien en main")
	else:
		_commande.proposer("Réparer le boîtier (maintenir) : %d %%" % floori(_pannes.reparation * 100.0))


func _jouer(son: AudioStreamWAV) -> void:
	if son == null:
		if _son.playing:
			_son.stop()
	elif not _son.playing:
		_son.stream = son
		_son.play()
