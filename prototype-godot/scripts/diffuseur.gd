class_name Diffuseur
extends RefCounted
## Règles de la machine qui puise dans le réservoir d'oxygène pour garder l'air de la station à son taux
## normal, sans affichage. Expliquées dans tests/simulation.md, chiffrées dans data/simulation.json.

enum Etat { ARRETE, EN_MARCHE, RESERVOIR_VIDE, SANS_COURANT }

## En marche dès le départ. Après une coupure de courant, elle repart seule.
var actif: bool = true

var _regles: Dictionary
var _simulation: Simulation
var _piece: String


func _init(regles: Dictionary, simulation: Simulation, piece: String) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece


func etat() -> Etat:
	if not _simulation.est_alimente(_piece):
		return Etat.SANS_COURANT
	if not actif:
		return Etat.ARRETE
	return Etat.EN_MARCHE if _simulation.reserves["oxygene"] > Simulation.ARRONDI else Etat.RESERVOIR_VIDE


func basculer() -> void:
	actif = not actif
	_regler()


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	if etat() == Etat.EN_MARCHE:
		_simulation.diffuser(_simulation.heures(delta) * float(_regles["oxygene_par_heure"]))
	_regler()


func _regler() -> void:
	_simulation.regler_machine(_piece, "diffuseur", float(_regles["puissance"]) if etat() == Etat.EN_MARCHE else 0.0)
