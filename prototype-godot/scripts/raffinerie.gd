class_name Raffinerie
extends RefCounted
## Règles de la machine qui fait du carburant avec du méthane ou de l'eau, sans affichage. Expliquées dans
## tests/simulation.md, chiffrées dans data/simulation.json (« raffinerie »).

enum Etat { EN_MARCHE, RALENTIE, CUVE_PLEINE, SANS_MATIERE, SANS_COURANT, ARRETE }

## Faux si le joueur l'a arrêtée.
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
	if _simulation.capacite("carburant") - _simulation.reserves["carburant"] <= Simulation.ARRONDI:
		return Etat.CUVE_PLEINE
	if disponible() <= Simulation.ARRONDI:
		return Etat.SANS_MATIERE
	return Etat.EN_MARCHE if debit() >= _debit_maximum() - 0.01 else Etat.RALENTIE


func basculer() -> void:
	actif = not actif


## Ce qu'elle transforme : le méthane d'abord, sinon l'eau.
func matiere() -> String:
	return "methane" if _simulation.reserves["methane"] > Simulation.ARRONDI else "eau_propre"


## Kilogrammes de matière qu'elle peut prendre. Elle laisse toujours de l'eau pour boire et respirer.
func disponible() -> float:
	if matiere() == "methane":
		return _simulation.reserves["methane"]
	return maxf(0.0, _simulation.reserves["eau_propre"] - float(_regles["eau_protegee"]))


## Kilogrammes de carburant par heure, avec le courant qu'elle reçoit en ce moment.
func debit() -> float:
	return _simulation.courant_souple(_piece) / _kwh_par_kilo()


## Fait passer le temps, en secondes réelles. Elle ne prend que le courant dont personne d'autre n'a besoin.
func avancer(delta: float) -> void:
	var place: float = _simulation.capacite("carburant") - _simulation.reserves["carburant"]
	var utile: bool = actif and place > Simulation.ARRONDI and disponible() > Simulation.ARRONDI
	_simulation.regler_souple(_piece, _debit_maximum() * _kwh_par_kilo() if utile else 0.0)
	var voulu: float = minf(minf(debit() * _simulation.heures(delta), place), disponible())
	_simulation.ajouter("carburant", _simulation.prelever(matiere(), voulu))


func _debit_maximum() -> float:
	return _simulation.niveau_machine("raffinerie")["debit"]


func _kwh_par_kilo() -> float:
	return _regles["kwh_par_kilo"][matiere()]
