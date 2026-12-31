class_name RatelierVue
extends Node3D
## Un emplacement au mur : le joueur y décroche un objet, ou l'y repose, même s'il l'a rangé dans son sac.
##
## Enfants attendus : Objet (Node3D) et Prise (Interactif).

## Nom de l'objet dans Mains, et comment l'appeler.
@export var objet: String = ""
@export var designation: String = ""
## Vrai s'il y en a plusieurs dans la station : chacun revient à sa place.
@export var plusieurs: bool = false

## Détail affiché avec l'objet : la charge du lance-flammes ou de l'extincteur.
var detail: String = ""

var _mains: Mains = null

@onready var _forme: Node3D = $Objet
@onready var _prise: Interactif = $Prise


func relier(mains: Mains) -> void:
	_mains = mains
	_prise.utilise.connect(func(_joueur: Joueur) -> void:
		if parti():
			_mains.rendre(_paquet())
		else:
			_mains.prendre(objet, self))


func _paquet() -> Mains.Paquet:
	return _mains.trouver(objet, self if plusieurs else null)


## Vrai si le joueur l'a sur lui.
func parti() -> bool:
	return _mains != null and _paquet() != null


func _physics_process(_delta: float) -> void:
	if _mains == null:
		return
	_forme.visible = not parti()
	var refus: String = _mains.refus(objet)
	if parti():
		_prise.proposer("Reposer " + designation)
	elif refus == "":
		_prise.proposer("Prendre %s%s" % [designation, detail])
	else:
		_prise.informer(refus)
