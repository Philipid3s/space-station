class_name PupitreReacteur
extends Node3D
## Commande murale qui coupe et relance le réacteur, sous l'écran de l'électricité (EcranSuivi).
##
## Enfant attendu : Commande (Interactif).

var _simulation: Simulation

@onready var _commande: Interactif = $Commande


func relier(simulation: Simulation) -> void:
	_simulation = simulation
	_commande.utilise.connect(func(_joueur: Joueur) -> void: _basculer())
	_afficher()


func _basculer() -> void:
	if _simulation.reacteur_actif:
		_simulation.couper_reacteur()
	else:
		_simulation.relancer_reacteur()
	_afficher()


func _process(_delta: float) -> void:
	if _simulation != null:
		_afficher()


func _afficher() -> void:
	_commande.libelle = "Couper le réacteur" if _simulation.reacteur_actif else "Relancer le réacteur"
