class_name LampeSecours
extends Node3D
## Lampe rouge alimentée par le groupe électrogène. Elle pulse lentement quand le courant manque, et clignote
## franchement quand un intrus est à bord, toutes en même temps.
##
## Enfants attendus : Ampoule (MeshInstance3D, matière lumineuse) et Lampe (OmniLight3D).

@export var force: float = 1.6

var allumee: bool = false
## Un intrus est à bord.
var alerte: bool = false

var _periode: float = 1.0
var _creux: float = 0.0
var _periode_alerte: float = 1.0
var _matiere: StandardMaterial3D
var _eclat: float = 0.0

@onready var _lampe: OmniLight3D = $Lampe
@onready var _ampoule: MeshInstance3D = $Ampoule


func _ready() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")["eclairage"]
	_periode = reglages["periode_secours"]
	_creux = reglages["creux_secours"]
	_periode_alerte = reglages["periode_alerte"]
	# Chaque lampe a sa matière, pour varier sans toucher aux voyants rouges.
	_matiere = _ampoule.material_override.duplicate()
	_eclat = _matiere.emission_energy_multiplier
	_ampoule.material_override = _matiere
	_montrer(0.0)


func _process(_delta: float) -> void:
	if alerte:
		var allume: bool = fmod(Time.get_ticks_msec() / 1000.0, _periode_alerte) < _periode_alerte * 0.45
		_montrer(1.0 if allume else 0.0)
		return
	if not allumee:
		if _lampe.visible:
			_montrer(0.0)
		return
	var onde: float = 0.5 - 0.5 * cos(TAU * fmod(Time.get_ticks_msec() / 1000.0, _periode) / _periode)
	_montrer(lerpf(_creux, 1.0, onde * onde))


func _montrer(part: float) -> void:
	_lampe.visible = part > 0.0
	_lampe.light_energy = force * part
	_matiere.emission_energy_multiplier = _eclat * part
