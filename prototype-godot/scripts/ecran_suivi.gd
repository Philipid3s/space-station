class_name EcranSuivi
extends Node3D
## Écran du bureau : affiche un sujet de la station, en lecture seule. Il reste allumé sans courant.
## On agit sur la station au terminal du bureau (Terminal).
##
## Enfants attendus : Image (MeshInstance3D) et Vue (SubViewport) avec Ecran (ImageSuivi).

const PERIODE: float = 0.5

## Un des sujets de Suivi.
@export var sujet: String = "ressources"

var contenu: Suivi

var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _ecran: ImageSuivi = $Vue/Ecran


func _ready() -> void:
	(($Image as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("image", _vue.get_texture())


## « noms » : identifiant de pièce -> nom affiché.
func relier(simulation: Simulation, noms: Dictionary[String, String], arrimage: Arrimage) -> void:
	contenu = Suivi.new(sujet, simulation, noms, arrimage)
	_ecran.contenu = contenu


func _process(delta: float) -> void:
	_attente -= delta
	if contenu != null and _attente <= 0.0:
		_attente = PERIODE
		_ecran.queue_redraw()
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
