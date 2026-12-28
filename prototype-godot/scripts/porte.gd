class_name Porte
extends Node3D
## Porte coulissante vers le haut, ouverte et fermée par ses boutons. Elle ne se ferme pas sur le joueur.
##
## Enfants attendus : Panneau (AnimatableBody3D), Seuil (Area3D) et des Interactif.

@export var course: float = 2.3
@export var ouverte: bool = false
## Ce que le joueur ouvre, affiché par l'indicateur : « Ouvrir le sas ».
@export var designation: String = "le sas"

var _ouverture: float = 0.0
var _depart: Vector3
var _duree: float = 1.0

@onready var _panneau: AnimatableBody3D = $Panneau
@onready var _seuil: Area3D = $Seuil


func _ready() -> void:
	_duree = Reglages.charger("res://data/prototype.json")["porte"]["duree"]
	_depart = _panneau.position
	_ouverture = 1.0 if ouverte else 0.0
	for enfant: Node in get_children():
		if enfant is Interactif:
			(enfant as Interactif).utilise.connect(func(_joueur: Joueur) -> void: basculer())
	_afficher()


func basculer() -> void:
	ouverte = not ouverte
	_afficher()


func est_ouverte() -> bool:
	return _ouverture == 1.0


func est_fermee() -> bool:
	return _ouverture == 0.0


## Vrai si quelqu'un se trouve dans l'ouverture.
func est_occupee() -> bool:
	return _seuil.has_overlapping_bodies()


func _physics_process(delta: float) -> void:
	if not ouverte and _ouverture > 0.0 and est_occupee():
		ouverte = true
		_afficher()
	_ouverture = move_toward(_ouverture, 1.0 if ouverte else 0.0, delta / _duree)
	_panneau.position = _depart + Vector3.UP * course * _ouverture


func _afficher() -> void:
	for enfant: Node in get_children():
		if enfant is Interactif:
			(enfant as Interactif).libelle = ("Fermer " if ouverte else "Ouvrir ") + designation
