class_name ArmoireFroide
extends Node3D
## Armoire réfrigérée : le joueur ouvre ses portes vitrées avec la touche d'interaction. Elles se
## referment seules quand il s'éloigne.
##
## Enfants attendus : Commande (Interactif, devant les portes), Son (AudioStreamPlayer3D), Devant (Area3D), Porte_gauche et Porte_droite, qui tournent autour de leur bord.

var _duree: float
var _angle: float
## 0 fermée, 1 ouverte.
var _ouverture: float = 0.0
var _demandee: bool = false

@onready var _commande: Interactif = $Commande
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _devant: Area3D = $Devant
@onready var _gauche: Node3D = $Porte_gauche
@onready var _droite: Node3D = $Porte_droite


func _ready() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")["armoire"]
	_duree = reglages["duree"]
	_angle = deg_to_rad(reglages["angle"])
	_commande.utilise.connect(func(_joueur: Joueur) -> void: _basculer(true))


## Un client se sert.
func ouvrir() -> void:
	_basculer(true)


## Portes ouvertes, la commande s'efface : le joueur vise les étages derrière elle.
func _basculer(ouvrir: bool) -> void:
	_demandee = ouvrir
	_commande.collision_layer = 0 if ouvrir else Interactif.COUCHE


func _physics_process(delta: float) -> void:
	if _demandee and not _devant.has_overlapping_bodies():
		_basculer(false)
	_ouverture = move_toward(_ouverture, 1.0 if _demandee else 0.0, delta / _duree)
	_gauche.rotation.y = -_ouverture * _angle
	_droite.rotation.y = _ouverture * _angle


## Un client s'est servi et a payé.
func encaisser() -> void:
	_son.stream = Sons.caisse()
	_son.play()


func est_ouverte() -> bool:
	return _ouverture == 1.0
