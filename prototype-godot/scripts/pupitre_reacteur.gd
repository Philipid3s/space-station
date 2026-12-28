class_name PupitreReacteur
extends Node3D
## Pupitre qui coupe et relance le réacteur, et affiche les ressources principales.
##
## Enfants attendus : Commande (Interactif) et Valeurs (Label3D).

var _simulation: Simulation

@onready var _commande: Interactif = $Commande
@onready var _valeurs: Label3D = $Valeurs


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
	_valeurs.text = "%s\n%s\n%.1f kW\n%.1f kW\n%d %%\n%d %%" % [
		"MARCHE" if _simulation.reacteur_actif else "ARRÊT",
		"MARCHE" if _simulation.secours_actif else "VEILLE",
		_simulation.production, _simulation.demande(), _pourcent("oxygene"), _pourcent("eau_propre")]


func _pourcent(ressource: String) -> int:
	return ceili(100.0 * _simulation.reserves[ressource] / _simulation.capacite(ressource))
