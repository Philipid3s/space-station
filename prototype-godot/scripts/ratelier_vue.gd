class_name RatelierVue
extends Node3D
## Un emplacement du râtelier : le joueur y décroche un objet, ou l'y repose. L'objet y est tant que le joueur
## ne le porte pas.
##
## Enfants attendus : Objet (Node3D) et Prise (Interactif).

## Nom de l'objet dans Mains, et comment l'appeler.
@export var objet: String = ""
@export var designation: String = ""

## Détail affiché avec l'objet : la charge du lance-flammes.
var detail: String = ""

var _mains: Mains = null

@onready var _forme: Node3D = $Objet
@onready var _prise: Interactif = $Prise


func relier(mains: Mains) -> void:
	_mains = mains
	_prise.utilise.connect(func(_joueur: Joueur) -> void:
		if not _mains.deposer(objet):
			_mains.prendre(objet))


func _physics_process(_delta: float) -> void:
	if _mains == null:
		return
	_forme.visible = _mains.objet != objet
	if _mains.objet == objet:
		_prise.proposer("Reposer " + designation)
	elif _mains.libres():
		_prise.proposer("Prendre %s%s" % [designation, detail])
	else:
		_prise.informer("Il faut avoir les mains libres")
