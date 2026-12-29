class_name TableauElectrique
extends Node3D
## Tableau électrique d'un étage : montre l'état de ses pièces et porte leur disjoncteur général.
##
## Enfants attendus : Titres et Valeurs (Label3D), Commande (Interactif) avec Levier (Node3D),
## Voyant_marche et Voyant_arret.

## Niveau de la colonne, comme dans data/modules.json.
@export var niveau: String = ""
## Numéro affiché.
@export var numero: int = 0

var _simulation: Simulation
var _noms: Dictionary[String, String] = {}
var _duree: float = 1.0
var _inclinaison: float = 0.0
## 1 : levier en position marche, 0 : arrêt.
var _position: float = 1.0

@onready var _titres: Label3D = $Titres
@onready var _valeurs: Label3D = $Valeurs
@onready var _commande: Interactif = $Commande
@onready var _levier: Node3D = $Commande/Levier


func _ready() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")["tableau"]
	_duree = reglages["duree"]
	_inclinaison = deg_to_rad(reglages["inclinaison"])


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


func _process(delta: float) -> void:
	if _simulation == null:
		return
	_position = move_toward(_position, 0.0 if _simulation.etage_coupe(niveau) else 1.0, delta / _duree)
	_afficher()


func _afficher() -> void:
	var coupe: bool = _simulation.etage_coupe(niveau)
	_commande.libelle = "%s le courant du niveau %d" % ["Rétablir" if coupe else "Couper", numero]
	(_commande.get_node("Voyant_marche") as Node3D).visible = not coupe
	(_commande.get_node("Voyant_arret") as Node3D).visible = coupe
	_levier.rotation.x = lerpf(_inclinaison, -_inclinaison, _position)
	var titres: PackedStringArray = ["NIVEAU %d" % numero]
	var valeurs: PackedStringArray = ["COUPÉ" if coupe else ""]
	for id: String in _simulation.pieces_de_l_etage(niveau):
		titres.append(_noms[id])
		valeurs.append("ok" if _simulation.est_alimente(id) else "ÉTEINT")
	_titres.text = "\n".join(titres)
	_valeurs.text = "\n".join(valeurs)
