class_name EcranSalle
extends Node3D
## Écran qui diffuse Canal K-M, la chaîne du conglomérat, au réfectoire et dans la chambre. Le programme
## est dans Chaine, le même pour tous les écrans ; l'image est dans ImageSalle. Sans courant, l'écran
## s'éteint et la chaîne continue sans lui.
##
## Enfants attendus : Image (MeshInstance3D), Vue (SubViewport) avec Ecran (ImageSalle), et Lueur.

const PERIODE: float = 1.0 / 30.0
## Au-delà, en mètres, personne ne voit l'écran : il ne se redessine pas.
const PORTEE: float = 16.0

var chaine: Chaine

var _simulation: Simulation
var _piece: String
var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _ecran: ImageSalle = $Vue/Ecran
@onready var _lueur: Node3D = $Lueur
@onready var _verre: ShaderMaterial = ($Image as MeshInstance3D).material_override


func _ready() -> void:
	_verre.set_shader_parameter("image", _vue.get_texture())


func relier(programme: Chaine, simulation: Simulation, piece: String) -> void:
	chaine = programme
	_ecran.chaine = programme
	_simulation = simulation
	_piece = piece


func allume() -> bool:
	return _simulation.est_alimente(_piece)


func _process(delta: float) -> void:
	if chaine == null:
		return
	_lueur.visible = allume()
	_verre.set_shader_parameter("allume", 1.0 if allume() else 0.0)
	if not allume():
		return
	_ecran.avancer(delta)
	_attente -= delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _attente <= 0.0 and camera != null and camera.global_position.distance_to(global_position) < PORTEE:
		_attente = PERIODE
		_ecran.queue_redraw()
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
