class_name ReservoirOxygene
extends Node3D
## Jauge du réservoir d'oxygène comprimé : une barre, les heures d'air et la pression.
##
## Enfants attendus : Etat (Label3D) ; Jauge et Jauge_rouge (Node3D), l'origine en bas.

var _simulation: Simulation
var _pression: float

@onready var _etat: Label3D = $Etat


func relier(simulation: Simulation, _piece: String, _mains: Mains) -> void:
	_simulation = simulation
	_pression = Reglages.charger("res://data/simulation.json")["reservoir_oxygene"]["pression"]


func _process(_delta: float) -> void:
	if _simulation == null:
		return
	var part: float = _simulation.reserves["oxygene"] / _simulation.capacite("oxygene")
	_etat.text = "%d h\n%d bar" % [floori(_simulation.heures_d_air()), roundi(part * _pression)]
	for nom: String in ["Jauge", "Jauge_rouge"]:
		var barre: Node3D = get_node(nom)
		barre.visible = (part < Annonces.RESERVE_BASSE) == (nom == "Jauge_rouge") and part > 0.0
		barre.scale.y = maxf(part, 0.001)
