class_name Fondoir
extends RefCounted
## Règles de la machine qui fait fondre la glace et la filtre, sans affichage. Expliquées dans
## tests/simulation.md, chiffrées dans data/simulation.json.

enum Etat { SANS_GLACE, EN_MARCHE, CUVE_PLEINE, SANS_COURANT, ARRETE }

## Faux si le joueur l'a arrêté.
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
	if _simulation.reserves["glace"] <= Simulation.ARRONDI:
		return Etat.SANS_GLACE
	return Etat.EN_MARCHE if _place() > Simulation.ARRONDI else Etat.CUVE_PLEINE


## Le joueur l'arrête ou la remet en service, au poste de commande.
func basculer() -> void:
	actif = not actif


## Fait passer le temps, en secondes réelles. Un kilogramme de glace donne un litre d'eau, moins ce que
## les filtres gardent.
func avancer(delta: float) -> void:
	if etat() == Etat.EN_MARCHE:
		var rendement: float = _regles["rendement"]
		var voulu: float = minf(_simulation.heures(delta) * float(_regles["kilos_par_heure"]), _place() / rendement)
		_simulation.ajouter("eau_propre", _simulation.prelever("glace", voulu) * rendement)
	_simulation.regler_machine(_piece, "fondoir", float(_regles["puissance"]) if etat() == Etat.EN_MARCHE else 0.0)


## Litres qui tiennent encore dans la cuve d'eau propre.
func _place() -> float:
	return _simulation.capacite("eau_propre") - _simulation.reserves["eau_propre"]
