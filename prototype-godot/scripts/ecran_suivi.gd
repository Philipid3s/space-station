class_name EcranSuivi
extends Node3D
## Écran du bureau : affiche un sujet de la station, en lecture seule.
##
## Enfants attendus : Titres et Valeurs (Label3D). La gestion au clavier arrive à l'étape 4.

const PERIODE: float = 0.5
## Sous cette part de la réserve, l'oxygène ou l'eau déclenche une alerte.
const RESERVE_BASSE: float = 0.2

## ressources, reacteur, modules, alertes, arrimage ou camera.
@export var sujet: String = "ressources"
@export var numero: int = 1

var _simulation: Simulation
var _fuites: Fuites
var _noms: Dictionary[String, String] = {}
var _attente: float = 0.0

@onready var _titres: Label3D = $Titres
@onready var _valeurs: Label3D = $Valeurs


## « noms » : identifiant de pièce -> nom affiché.
func relier(simulation: Simulation, noms: Dictionary[String, String], fuites: Fuites) -> void:
	_simulation = simulation
	_fuites = fuites
	_noms = noms
	_afficher()


func _process(delta: float) -> void:
	_attente -= delta
	if _simulation != null and _attente <= 0.0:
		_attente = PERIODE
		_afficher()


func _afficher() -> void:
	var titres: PackedStringArray = [sujet.to_upper()]
	var valeurs: PackedStringArray = [""]
	match sujet:
		"ressources":
			for nom: String in _simulation.reserves:
				titres.append(_simulation.description(nom)["nom"])
				valeurs.append("%.1f %s" % [_simulation.reserves[nom], _simulation.description(nom)["unite"]])
		"reacteur":
			titres = ["RÉACTEUR", "État", "Produit", "Demande", "Secours"]
			valeurs.append_array(["marche" if _simulation.reacteur_actif else "ARRÊT",
				"%.1f kW" % _simulation.production, "%.1f kW" % _simulation.demande(),
				"MARCHE" if _simulation.secours_actif else "veille"])
		"modules":
			for id: String in _simulation.pieces():
				titres.append(_noms[id])
				valeurs.append("ok" if _simulation.est_alimente(id) else "ÉTEINT")
		"alertes":
			titres.append_array(_alertes())
		"arrimage":
			titres.append("Aucun appel")
		"camera":
			titres = ["CAMÉRA %d" % numero, "Signal absent"]
	_titres.text = "\n".join(titres)
	_valeurs.text = "\n".join(valeurs)


func _alertes() -> PackedStringArray:
	var liste: PackedStringArray = []
	if _fuites.piece != "":
		liste.append_array(["Fuite d'eau :", _noms[_fuites.piece]])
	if not _simulation.reacteur_actif:
		liste.append("Réacteur arrêté")
	if not _simulation.air_respirable():
		liste.append("Air irrespirable")
	elif _simulation.reserves["oxygene"] < RESERVE_BASSE * _simulation.capacite("oxygene"):
		liste.append("Oxygène bas")
	if _simulation.reserves["eau_propre"] < RESERVE_BASSE * _simulation.capacite("eau_propre"):
		liste.append("Eau basse")
	if liste.is_empty():
		liste.append("Aucune")
	return liste
