class_name ReservoirOxygene
extends Node3D
## Écran du réservoir d'oxygène comprimé : son niveau, les heures d'air et la pression. Il reste allumé
## sans courant.
##
## Enfants attendus : Image (MeshInstance3D) et Vue (SubViewport) avec Ecran (ImageReservoir).

const PERIODE: float = 0.25

var _simulation: Simulation
var _pression: float
var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _ecran: ImageReservoir = $Vue/Ecran


func _ready() -> void:
	(($Image as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("image", _vue.get_texture())


func relier(simulation: Simulation, _piece: String, _mains: Mains) -> void:
	_simulation = simulation
	_pression = Reglages.charger("res://data/simulation.json")["reservoir_oxygene"]["pression"]


func _process(delta: float) -> void:
	_attente -= delta
	if _simulation == null or _attente > 0.0:
		return
	_attente = PERIODE
	_ecran.part = _simulation.reserves["oxygene"] / _simulation.capacite("oxygene")
	_ecran.heures = floori(_simulation.heures_d_air())
	_ecran.heures_au_plus = floori(_simulation.heures_d_air_au_plus())
	_ecran.bars = roundi(_ecran.part * _pression)
	_ecran.bas = _ecran.part < Annonces.RESERVE_BASSE
	_ecran.queue_redraw()
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
