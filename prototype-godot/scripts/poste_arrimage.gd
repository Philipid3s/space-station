class_name PosteArrimage
extends Node3D
## Touches du bureau qui répondent aux vaisseaux et règlent la taxe. Les règles sont dans Arrimage.
##
## Enfants attendus, des Interactif : Accepter, Refuser, Moins et Plus ; et Voyant.

var _arrimage: Arrimage
var _simulation: Simulation
var _piece: String

@onready var _accepter: Interactif = $Accepter
@onready var _refuser: Interactif = $Refuser
@onready var _moins: Interactif = $Moins
@onready var _plus: Interactif = $Plus
@onready var _voyant: Voyant = $Voyant


func relier(arrimage: Arrimage, simulation: Simulation, piece: String) -> void:
	_arrimage = arrimage
	_simulation = simulation
	_piece = piece
	_accepter.utilise.connect(func(_joueur: Joueur) -> void: _arrimage.accepter())
	_refuser.utilise.connect(func(_joueur: Joueur) -> void: _arrimage.refuser())
	_moins.utilise.connect(func(_joueur: Joueur) -> void: _arrimage.changer_taxe(-1.0))
	_plus.utilise.connect(func(_joueur: Joueur) -> void: _arrimage.changer_taxe(1.0))
	_afficher()


func _process(_delta: float) -> void:
	if _arrimage != null:
		_afficher()


func _afficher() -> void:
	if not _simulation.est_alimente(_piece):
		_voyant.montrer(_voyant.rouge)
		for touche: Interactif in [_accepter, _refuser, _moins, _plus]:
			touche.informer("Arrimage : pas de courant")
		return
	if _arrimage.etat == Arrimage.Etat.APPEL:
		_voyant.montrer(_voyant.vert)
		_accepter.proposer("Autoriser le %s (taxe de %d crédits)" % [_arrimage.vaisseau, int(_arrimage.taxe_due)])
		_refuser.proposer("Refuser le %s" % _arrimage.vaisseau)
	else:
		var texte: String = "Aucun appel"
		if _arrimage.etat == Arrimage.Etat.A_QUAI:
			texte = "Le %s est déjà à quai" % _arrimage.vaisseau
		_voyant.montrer(_voyant.orange)
		_accepter.informer(texte)
		_refuser.informer(texte)
	for reglage: Array in [[_moins, -1.0, "Baisser"], [_plus, 1.0, "Monter"]]:
		var touche: Interactif = reglage[0]
		if _arrimage.peut_changer_taxe(reglage[1]):
			touche.proposer("%s la taxe des prochains vaisseaux (%d crédits)" % [reglage[2], int(_arrimage.taxe)])
		else:
			touche.informer("Taxe des prochains vaisseaux : %d crédits" % int(_arrimage.taxe))
