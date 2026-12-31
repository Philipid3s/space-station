class_name Neon
extends Node3D
## Un néon de plafond et l'usure de ses deux tubes. Eclairage l'allume, l'éteint et règle sa force.
##
## Enfants attendus : Tube et Tube2 (MeshInstance3D), Lampe (OmniLight3D), et Son (AudioStreamPlayer3D) si un tube
## a des ratés.

## Usure de chaque tube, voir UsureTube.
@export var etats: PackedStringArray = []

var _tubes: Array[MeshInstance3D] = []
var _usures: Array[UsureTube] = []
var _plancher: float = 0.0
var _force_lampe: float = 0.0
var _force_tube: float = 0.0

@onready var _lampe: OmniLight3D = $Lampe
@onready var _son: AudioStreamPlayer3D = get_node_or_null("Son")


func _ready() -> void:
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["neons"]
	_plancher = regles["plancher"]
	_force_lampe = _lampe.light_energy
	for i: int in etats.size():
		var tube: MeshInstance3D = get_node("Tube" if i == 0 else "Tube%d" % (i + 1))
		_tubes.append(tube)
		_usures.append(UsureTube.new(etats[i], regles, hash(global_position) + i))
		if _varie(i):
			# Sa lumière change seule : il lui faut sa propre matière.
			tube.material_override = tube.material_override.duplicate()
			_force_tube = (tube.material_override as StandardMaterial3D).emission_energy_multiplier
	if _son != null:
		_son.stream = Sons.relais()


## Fait vieillir les tubes, tant que le néon a du courant. « force » : le réglage du panneau de test.
func vivre(delta: float, force: float) -> void:
	var somme: float = 0.0
	for i: int in _usures.size():
		var usure: UsureTube = _usures[i]
		usure.avancer(delta)
		somme += usure.clarte
		if _varie(i):
			(_tubes[i].material_override as StandardMaterial3D).emission_energy_multiplier = _force_tube * force * maxf(0.03, usure.clarte)
		if usure.claque and _son != null:
			_son.pitch_scale = randf_range(0.9, 1.15)
			_son.play()
	_lampe.light_energy = _force_lampe * force * lerpf(_plancher, 1.0, somme / _usures.size())


func est_use() -> bool:
	return etats.count(UsureTube.SAIN) < etats.size()


func _varie(i: int) -> bool:
	return etats[i] in [UsureTube.CLIGNOTE, UsureTube.FAIBLE]
