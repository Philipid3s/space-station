class_name SurfaceLavable
extends Node3D
## Mur ou sol qui se salit et se lave au jet. Origine : son coin en bas à gauche, X dans la largeur, Y dans la
## hauteur, Z vers la pièce. Posé par les scripts de construction, sali par Lavage.

## Nom affiché : « Mur », « Sol ».
@export var designation: String = "Mur"
@export var largeur: float = 1.0
@export var hauteur: float = 1.0
## Les formes qui portent la saleté.
@export var formes: Array[NodePath] = []
## Ou bien des rectangles posés juste devant, quand une même forme traverse plusieurs étages.
@export var plaques: Array[Rect2] = []
