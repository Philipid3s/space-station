class_name PassePlat
extends Node3D
## Endroit du comptoir où l'on pose les portions. Elles forment la réserve de pâte de la station.
##
## Enfants attendus : Commande (Interactif) et Portions (un enfant par portion visible).

var _simulation: Simulation
var _mains: Mains

@onready var _commande: Interactif = $Commande
@onready var _portions: Node3D = $Portions


func relier(simulation: Simulation, _piece: String, mains: Mains) -> void:
	_simulation = simulation
	_mains = mains
	_commande.utilise.connect(func(_joueur: Joueur) -> void: _utiliser())
	_afficher()


## Pose la portion portée, ou en reprend une avec les mains libres.
func _utiliser() -> void:
	if _mains.deposer(Mains.PORTION):
		_simulation.ajouter("pate", 1.0)
	elif _mains.libres() and _simulation.prelever("pate", 1.0) > 0.0:
		_mains.prendre(Mains.PORTION)


func _process(_delta: float) -> void:
	if _simulation != null:
		_afficher()


func _afficher() -> void:
	var stock: int = roundi(_simulation.reserves["pate"])
	for i: int in _portions.get_child_count():
		(_portions.get_child(i) as Node3D).visible = i < stock
	if _mains.objet == Mains.PORTION:
		var plein: bool = stock >= roundi(_simulation.capacite("pate"))
		_commande.proposer("Jeter la portion (comptoir plein)" if plein else "Poser la portion sur le comptoir")
	elif _mains.libres() and stock > 0:
		_commande.proposer("Reprendre une portion (%d sur le comptoir)" % stock)
	else:
		_commande.informer("Portions sur le comptoir : %d" % stock)
