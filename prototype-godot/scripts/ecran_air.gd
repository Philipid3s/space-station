class_name EcranAir
extends Node3D
## Écran mural qui trace l'air de la station, au local technique et au bureau. Celui du bureau est une
## amélioration à acheter. Il reste allumé sans courant, comme l'écran de l'eau.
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
	# Pas encore acheté, il garde ses mesures : les 24 dernières heures sont là dès qu'il est posé.
	if _attente <= 0.0 and is_visible_in_tree() and Veille.reveille(self):
		_attente = PERIODE
		_ecran.queue_redraw()
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
