class_name PortailVue
extends Node3D
## Affiche le portail de sécurité. Il s'ouvre depuis l'écran du pupitre, voir PupitreVisiteurs.
##
## Enfants attendus : Porte (Porte sans bouton), Attendre et Passer (les deux images du feu, vues par les visiteurs).

var logique: Portail

@onready var _porte: Porte = $Porte
@onready var _attendre: Node3D = $Attendre
@onready var _passer: Node3D = $Passer


func _ready() -> void:
	logique = Portail.new(Reglages.charger("res://data/prototype.json")["portail"]["duree_ouverture"])
	_afficher()


func alimenter(courant: bool) -> void:
	logique.alimente = courant


func _physics_process(delta: float) -> void:
	logique.avancer(delta, _porte.est_occupee())
	_porte.ouverte = logique.ouvert
	_afficher()


func _afficher() -> void:
	# Sans courant, l'éclairage de la pièce a déjà éteint ce feu.
	if not logique.alimente:
		return
	_attendre.visible = not logique.ouvert
	_passer.visible = logique.ouvert
