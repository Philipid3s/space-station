class_name EcranMoniteur
extends Node3D
## Écran de surveillance, au local technique et au contrôle : on le lit, on n'y agit pas.
##
## Enfants attendus : Image (MeshInstance3D) et Vue (SubViewport) avec Ecran (ImageMoniteur).

const PERIODE: float = 0.5

## Moniteur.ELECTRICITE, Moniteur.EAU ou Moniteur.ARRIMAGE.
@export var sujet: String = Moniteur.ELECTRICITE

## Vrai si l'écran reste allumé quand sa pièce n'a plus de courant.
@export var sur_pile: bool = false

var contenu: Moniteur

var _simulation: Simulation
var _piece: String
var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _ecran: ImageMoniteur = $Vue/Ecran
@onready var _verre: ShaderMaterial = ($Image as MeshInstance3D).material_override


func _ready() -> void:
	_verre.set_shader_parameter("image", _vue.get_texture())


func relier(simulation: Simulation, fuites: Fuites, noms: Dictionary[String, String], arrimage: Arrimage, piece: String) -> void:
	_simulation = simulation
	_piece = piece
	contenu = Moniteur.new(sujet, simulation, fuites, noms, arrimage)
	_ecran.contenu = contenu


func allume() -> bool:
	return sur_pile or _simulation.est_alimente(_piece)


func _process(delta: float) -> void:
	_attente -= delta
	if contenu != null and _attente <= 0.0:
		_attente = PERIODE
		_verre.set_shader_parameter("allume", 1.0 if allume() else 0.0)
		_ecran.queue_redraw()
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
