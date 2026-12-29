class_name PassePlat
extends Node3D
## Étage de l'armoire froide où l'on range les pâtes ou les jus. Ils forment une réserve de la station.
##
## Enfants attendus : Commande (Interactif) et Portions (un enfant par portion visible).

## « pate » ou « jus » : l'objet accepté, et la réserve qu'il remplit.
@export var plat: String = Mains.PATE
## Comment l'appeler : « la portion de pâte ».
@export var designation: String = ""

var _simulation: Simulation
var _mains: Mains

@onready var _commande: Interactif = $Commande
@onready var _portions: Node3D = $Portions


func relier(simulation: Simulation, _piece: String, mains: Mains) -> void:
	_simulation = simulation
	_mains = mains
	_commande.utilise.connect(func(_joueur: Joueur) -> void: _utiliser())
	_afficher()


## Pose le plat porté, ou en reprend un avec les mains libres.
func _utiliser() -> void:
	if _mains.deposer(plat):
		_simulation.ajouter(plat, 1.0)
	elif _mains.libres() and _simulation.prelever(plat, 1.0) > 0.0:
		_mains.prendre(plat)


func _process(_delta: float) -> void:
	if _simulation != null:
		_afficher()


func _afficher() -> void:
	var stock: int = roundi(_simulation.reserves[plat])
	for i: int in _portions.get_child_count():
		(_portions.get_child(i) as Node3D).visible = i < stock
	if _mains.objet == plat:
		var plein: bool = stock >= roundi(_simulation.capacite(plat))
		_commande.proposer(("Jeter %s (armoire pleine)" if plein else "Ranger %s dans l'armoire") % designation)
	elif _mains.libres() and stock > 0:
		_commande.proposer("Prendre %s (%d dans l'armoire)" % [designation, stock])
	else:
		_commande.informer("%s dans l'armoire : %d" % [_simulation.description(plat)["nom"], stock])
