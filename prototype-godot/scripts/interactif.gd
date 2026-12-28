class_name Interactif
extends StaticBody3D
## Objet que le joueur utilise avec la touche d'interaction quand il le vise.

signal utilise(joueur: Joueur)

const COUCHE: int = 2

## Ce que fait l'objet, affiché près du viseur.
@export var libelle: String = ""
@export var actif: bool = true


func _init() -> void:
	collision_layer = COUCHE
	collision_mask = 0


func utiliser(joueur: Joueur) -> void:
	if actif:
		utilise.emit(joueur)
