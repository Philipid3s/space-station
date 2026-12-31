class_name TableauElectrique
extends Node3D
## Tableau électrique d'un étage : montre l'état de ses pièces et porte leur disjoncteur général.
##
## Enfants attendus : Titres et Valeurs (Label3D), Commande (Interactif) avec Levier,
## Voyant_marche et Voyant_arret.

const LIGNES_AU_PLUS: int = 7

## Niveau de la colonne, comme dans data/modules.json.
@export var niveau: String = ""
## Numéro affiché.
@export var numero: int = 0

var _simulation: Simulation
var _noms: Dictionary[String, String] = {}

@onready var _titres: Label3D = $Titres
@onready var _valeurs: Label3D = $Valeurs
@onready var _commande: Interactif = $Commande
@onready var _levier: Levier = $Commande/Levier


## « noms » : identifiant de pièce -> nom affiché.
func relier(simulation: Simulation, noms: Dictionary[String, String]) -> void:
	_simulation = simulation
	_noms = noms
	_commande.utilise.connect(func(_joueur: Joueur) -> void: _basculer())
	_afficher()


func _basculer() -> void:
	if _simulation.etage_coupe(niveau):
		_simulation.retablir_etage(niveau)
	else:
		_simulation.couper_etage(niveau)
	_afficher()


func _process(_delta: float) -> void:
	if _simulation != null:
		_afficher()


func _afficher() -> void:
	var coupe: bool = _simulation.etage_coupe(niveau)
	_commande.libelle = "%s le courant du niveau %d" % ["Rétablir" if coupe else "Couper", numero]
	(_commande.get_node("Voyant_marche") as Node3D).visible = not coupe
	(_commande.get_node("Voyant_arret") as Node3D).visible = coupe
	_levier.marche = not coupe
	var titres: PackedStringArray = ["NIVEAU %d" % numero]
	var valeurs: PackedStringArray = ["COUPÉ" if coupe else ""]
	for id: String in _simulation.pieces_de_l_etage(niveau):
		titres.append(_noms[id])
		valeurs.append("PANNE" if _simulation.panne == id else "ok" if _simulation.est_alimente(id) else "ÉTEINT")
	_titres.text = "\n".join(titres)
	_valeurs.text = "\n".join(valeurs)
	# Beaucoup de pièces : le texte rapetisse pour rester dans la vitre.
	var part: float = minf(1.0, float(LIGNES_AU_PLUS) / titres.size())
	_titres.scale = Vector3(part, part, 1.0)
	_valeurs.scale = _titres.scale
