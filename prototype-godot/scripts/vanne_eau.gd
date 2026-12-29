class_name VanneEau
extends Node3D
## Vanne générale d'eau d'un étage. L'eau est coupée dès qu'on tourne le volant, qui finit sa course.
##
## Enfants attendus : Commande (Interactif) avec Volant (Node3D), Etat et Alerte (Label3D).

const VERT: Color = Color(0.45, 1.0, 0.45)
const ROUGE: Color = Color(1.0, 0.3, 0.2)

## Niveau de la colonne, comme dans data/modules.json.
@export var niveau: String = ""
## Numéro affiché.
@export var numero: int = 0

var _simulation: Simulation
var _fuites: Fuites
var _plan: PlanStation
var _duree: float = 1.0
var _tours: float = 1.0
## 1 : volant en position ouverte, 0 : fermée.
var _position: float = 1.0

@onready var _commande: Interactif = $Commande
@onready var _volant: Node3D = $Commande/Volant
@onready var _etat: Label3D = $Etat
@onready var _alerte: Label3D = $Alerte


func _ready() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")["vanne"]
	_duree = reglages["duree"]
	_tours = reglages["tours"]


func relier(simulation: Simulation, fuites: Fuites, plan: PlanStation) -> void:
	_simulation = simulation
	_fuites = fuites
	_plan = plan
	_commande.utilise.connect(func(_joueur: Joueur) -> void: _basculer())
	_afficher()


func _basculer() -> void:
	if _simulation.vanne_ouverte(niveau):
		_simulation.fermer_vanne(niveau)
	else:
		_simulation.ouvrir_vanne(niveau)
	_afficher()


func _process(delta: float) -> void:
	if _simulation == null:
		return
	_position = move_toward(_position, 1.0 if _simulation.vanne_ouverte(niveau) else 0.0, delta / _duree)
	# On ferme en tournant dans le sens des aiguilles d'une montre.
	_volant.rotation.z = TAU * _tours * _position
	# Chaque vanne annonce l'étage qui fuit : reste à trouver la pièce.
	_alerte.text = "" if _fuites.piece == "" else "FUITE NIVEAU %d" % _plan.numero_niveau(_fuites.piece)


func _afficher() -> void:
	var ouverte: bool = _simulation.vanne_ouverte(niveau)
	_commande.libelle = "%s l'eau du niveau %d" % ["Fermer" if ouverte else "Ouvrir", numero]
	_etat.text = "OUVERTE" if ouverte else "FERMÉE"
	_etat.modulate = VERT if ouverte else ROUGE
