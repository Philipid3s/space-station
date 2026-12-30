class_name Voyant
extends MeshInstance3D
## Voyant de machine : vert quand le joueur peut agir, orange pendant le travail, rouge à l'arrêt.

@export var vert: Material
@export var orange: Material
@export var rouge: Material


func montrer(couleur: Material) -> void:
	material_override = couleur
