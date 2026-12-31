class_name VentilateurVue
extends Node3D
## Ventilateur encastré au plafond : de petites lampes, au-dessus des pales, dessinent leur ombre au sol. Eclairage
## allume ses lampes, Ambiance le fait tourner. Modèles dans tools/objets/ventilateurs.py.
##
## Enfants attendus : un ou deux Helice (MeshInstance3D), et une lampe au-dessus de chacune.

var _tours: float = 0.0
var _helices: Array[Node] = []


func _ready() -> void:
	_tours = Reglages.charger("res://data/ambiance.json")["ventilateurs"]["tours"]
	_helices = find_children("Helice*", "MeshInstance3D", false, false)


## « souffle » : force de la ventilation, de 0 à 1. Sans courant, les pales ralentissent puis s'arrêtent.
func vivre(delta: float, souffle: float) -> void:
	for i: int in _helices.size():
		# Deux hélices voisines tournent en sens contraire.
		(_helices[i] as Node3D).rotate_y(TAU * _tours * souffle * delta * (1.0 if i == 0 else -1.0))
