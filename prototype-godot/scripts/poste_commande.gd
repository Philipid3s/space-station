class_name PosteCommande
extends Node3D
## Touche du bureau qui commande un article. Les règles sont dans Commandes.
##
## Enfants attendus : Commande (Interactif) avec Voyant, et Son (AudioStreamPlayer3D).

@export var article: String = "eau"

var _commandes: Commandes
var _simulation: Simulation
var _piece: String

@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant
@onready var _son: AudioStreamPlayer3D = $Son


func relier(commandes: Commandes, simulation: Simulation, piece: String) -> void:
	_commandes = commandes
	_simulation = simulation
	_piece = piece
	_son.stream = Sons.pret()
	_commande.utilise.connect(func(_joueur: Joueur) -> void: _passer())
	_commandes.livree.connect(func(nom: String) -> void:
		if nom == article:
			_son.play())
	_afficher()


func _passer() -> void:
	if _simulation.est_alimente(_piece) and _commandes.passer(article):
		_son.play()
	_afficher()


func _process(_delta: float) -> void:
	if _commandes != null:
		_afficher()


func _afficher() -> void:
	var fiche: Dictionary = _commandes.fiche(article)
	var manque: String = _commandes.manque(article)
	if not _simulation.est_alimente(_piece):
		_voyant.montrer(_voyant.rouge)
		_commande.informer("Commandes : pas de courant")
	elif manque == "maximum":
		_voyant.montrer(_voyant.orange)
		_commande.informer("%s : vous avez déjà le meilleur" % fiche["nom"])
	elif manque == "livraison":
		_voyant.montrer(_voyant.orange)
		_commande.informer("Livraison de %s à quai : la cuve est pleine" % _commandes.fournisseur() if _commandes.attente <= 0.0
			else "%s livre dans %d h" % [_commandes.fournisseur(), ceili(_commandes.attente)])
	elif manque == "argent":
		_voyant.montrer(_voyant.rouge)
		_commande.informer("%s : pas assez de crédits, il en faut %d" % [fiche["nom"], int(_commandes.prix(article))])
	else:
		_voyant.montrer(_voyant.vert)
		_commande.proposer("Commander %s à %s pour %d crédits" % [
			_designation(fiche), _commandes.fournisseur(), int(_commandes.prix(article))])


func _designation(fiche: Dictionary) -> String:
	if fiche.has("ameliore"):
		return "un recycleur à %d %%" % roundi(_simulation.niveau_machine(fiche["ameliore"], 1)["rendement"] * 100.0)
	return "%d L d'eau" % int(fiche["quantite"])
