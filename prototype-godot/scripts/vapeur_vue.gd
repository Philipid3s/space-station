class_name VapeurVue
extends Node3D
## La vapeur que rend une machine : par bouffées, ou sans arrêt tant qu'elle marche. À ne pas confondre avec une
## fuite, qui crache des gouttes et fait une flaque : voir PointFuite.
##
## Enfants attendus : Jet (CPUParticles3D) et Son (AudioStreamPlayer3D).

## Vrai : un filet continu pendant que la machine tourne. Faux : une bouffée de temps en temps.
@export var continue_: bool = false

## La machine a du courant et tourne.
var marche: bool = false

var _rythme: Rythme
var _bouffee: float = 0.0
var _duree: float = 0.0

@onready var _jet: CPUParticles3D = $Jet
@onready var _son: AudioStreamPlayer3D = $Son


func _ready() -> void:
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["vapeur"]
	_rythme = Rythme.new(regles["attente"], hash(global_position))
	_duree = regles["duree"]
	_jet.emitting = false


func vivre(delta: float) -> void:
	_bouffee = maxf(0.0, _bouffee - delta)
	if marche and not continue_ and _rythme.avancer(delta):
		_bouffee = _duree
		_son.stream = Sons.vapeur()
		_son.play()
	_jet.emitting = marche and (continue_ or _bouffee > 0.0)
