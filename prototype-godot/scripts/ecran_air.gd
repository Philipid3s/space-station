class_name EcranAir
extends Node3D
## Écran mural qui trace l'air de la station, au local technique et au bureau. Il reste allumé sans courant, comme l'écran de l'eau.
##
## Enfants attendus : Image (MeshInstance3D) et Vue (SubViewport) avec Ecran (EcranCourbes).

const PERIODE: float = 0.5

var suivi: SuiviAir

var _simulation: Simulation
var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _ecran: EcranCourbes = $Vue/Ecran


func _ready() -> void:
	(($Image as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("image", _vue.get_texture())


func relier(simulation: Simulation, _piece: String, _mains: Mains) -> void:
	_simulation = simulation
	suivi = SuiviAir.new(Reglages.charger("res://data/simulation.json")["suivi_air"], simulation)
	_ecran.simulation = simulation
	_ecran.suivi = suivi


func _physics_process(delta: float) -> void:
	if suivi == null:
		return
	suivi.avancer(_simulation.heures(delta))
	_attente -= delta
	if _attente <= 0.0:
		_attente = PERIODE
		_ecran.queue_redraw()
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
