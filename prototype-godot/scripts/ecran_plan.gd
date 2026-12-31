class_name EcranPlan
extends Node3D
## Plan mural du bureau : la station en fil de fer et ce qui ne va pas dans chaque pièce. On le lit, on n'y
## agit pas. C'est une amélioration à acheter. Pour ne presque rien coûter, il ne se redessine que si l'état
## d'une pièce change. Il reste allumé sans courant, comme l'écran de l'air à côté.
##
## Enfants attendus : Image (MeshInstance3D) et Vue (SubViewport) avec Ecran (ImagePlan).

## Secondes entre deux relevés de l'état des pièces.
const PERIODE: float = 0.5

var logique: Terminal

## Nombre de fois où l'image a été refaite.
var images: int = 0

var _attente: float = 0.0
## Ce que montre l'image actuelle.
var _montre: Dictionary = {}

@onready var _vue: SubViewport = $Vue
@onready var _ecran: ImagePlan = $Vue/Ecran


func _ready() -> void:
	(($Image as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("image", _vue.get_texture())


## Montre la même station que ce terminal.
func relier(terminal: Terminal) -> void:
	logique = terminal
	_ecran.logique = terminal


func _process(delta: float) -> void:
	_attente -= delta
	if logique == null or _attente > 0.0 or not is_visible_in_tree() or not Veille.reveille(self):
		return
	_attente = PERIODE
	var etat: Dictionary = _relever()
	if etat != _montre:
		_montre = etat
		images += 1
		_ecran.queue_redraw()
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE


## Pièce -> ce qui ne va pas. Un module ajouté à la station change aussi le relevé.
func _relever() -> Dictionary:
	var etat: Dictionary = {}
	for id: String in logique.carte.volumes:
		etat[id] = [logique.defauts(id), logique.en_danger(id)]
	return etat
