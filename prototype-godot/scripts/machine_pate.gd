class_name MachinePate
extends RefCounted
## Règles de la machine à pâte, sans affichage. Expliquées dans tests/simulation.md, chiffrées dans
## data/simulation.json. Sa trémie est la réserve d'algues de la station.

enum Etat { PRETE, EN_COURS, PORTION_PRETE, SANS_ALGUES, SANS_EAU, SANS_COURANT }

## Avancement de la portion en cours, de 0 à 1.
var avancement: float = 0.0

var _regles: Dictionary
var _simulation: Simulation
var _piece: String
var _en_cours: bool = false
var _portion: bool = false


func _init(regles: Dictionary, simulation: Simulation, piece: String) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece


func etat() -> Etat:
	if _portion:
		return Etat.PORTION_PRETE
	if not _simulation.est_alimente(_piece):
		return Etat.SANS_COURANT
	if _en_cours:
		return Etat.EN_COURS
	if _simulation.reserves["algues"] < float(_regles["algues"]):
		return Etat.SANS_ALGUES
	if not _simulation.eau_arrive(_piece) or _simulation.reserves["eau_propre"] < float(_regles["eau"]):
		return Etat.SANS_EAU
	return Etat.PRETE


## Verse des algues dans la trémie, et renvoie la quantité qui a tenu. Le surplus est perdu.
func verser(quantite: float) -> float:
	return _simulation.ajouter("algues", quantite)


## Prend de quoi faire une portion et démarre. Renvoie faux si la machine n'est pas prête.
func lancer() -> bool:
	if etat() != Etat.PRETE:
		return false
	_simulation.prelever("algues", _regles["algues"])
	_simulation.prelever("eau_propre", _regles["eau"])
	_en_cours = true
	avancement = 0.0
	return true


## Sans courant, la portion en cours attend.
func avancer(delta: float) -> void:
	if etat() != Etat.EN_COURS:
		return
	avancement = minf(1.0, avancement + delta / float(_regles["duree"]))
	if avancement >= 1.0:
		_en_cours = false
		_portion = true


## Vide le plateau. Renvoie faux s'il n'y a pas de portion.
func retirer_portion() -> bool:
	if not _portion:
		return false
	_portion = false
	return true
