class_name EcranMoniteur
extends Node3D
## Écran de surveillance : on le lit, on n'y agit pas.
##
## Enfants attendus : Image (MeshInstance3D) et Vue (SubViewport) avec Ecran (ImageMoniteur).

const PERIODE: float = 0.5
## Un écran des cultures suit une rangée : les cuves 1 à 3 pour l'écran 1, 4 à 6 pour l'écran 2.
const CUVES_PAR_ECRAN: int = 3

## Un des sujets de Moniteur.
@export var sujet: String = Moniteur.ELECTRICITE
## Rangée de cuves suivie, pour Moniteur.CULTURES.
@export var numero: int = 1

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


## Garde, parmi les cuves de la pièce, celles de sa rangée.
func suivre(bacs: Array[Node]) -> void:
	var cuves: Dictionary[int, BacAlgues] = {}
	for bac: Node in bacs:
		var rang: int = (bac as BacVue).numero
		if floori(float(rang) / CUVES_PAR_ECRAN) == numero - 1:
			cuves[rang + 1] = (bac as BacVue).logique
	contenu.suivre(cuves)


func allume() -> bool:
	return sur_pile or _simulation.est_alimente(_piece)


func _process(delta: float) -> void:
	_attente -= delta
	if contenu != null and _attente <= 0.0:
		_attente = PERIODE
		_verre.set_shader_parameter("allume", 1.0 if allume() else 0.0)
		if Veille.reveille(self):
			_ecran.queue_redraw()
			_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
