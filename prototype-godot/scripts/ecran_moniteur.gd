class_name EcranMoniteur
extends Node3D
## Écran de surveillance du local technique : on le lit, on n'y agit pas. Il reste allumé sans courant.
##
## Enfants attendus : Image (MeshInstance3D) et Vue (SubViewport) avec Ecran (ImageMoniteur).

const PERIODE: float = 0.5

## Moniteur.ELECTRICITE ou Moniteur.EAU.
@export var sujet: String = Moniteur.ELECTRICITE

var contenu: Moniteur

var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _ecran: ImageMoniteur = $Vue/Ecran


func _ready() -> void:
	(($Image as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("image", _vue.get_texture())


func relier(simulation: Simulation, fuites: Fuites, noms: Dictionary[String, String]) -> void:
	contenu = Moniteur.new(sujet, simulation, fuites, noms)
	_ecran.contenu = contenu


func _process(delta: float) -> void:
	_attente -= delta
	if _attente <= 0.0:
		_attente = PERIODE
		_ecran.queue_redraw()
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
