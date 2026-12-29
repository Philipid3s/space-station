class_name Electrolyseur
extends RefCounted
## Règles de la machine qui sépare l'eau en oxygène et en hydrogène, sans affichage. Expliquées dans
## tests/simulation.md, chiffrées dans data/simulation.json.

enum Etat { ARRETE, EN_MARCHE, SANS_EAU, SANS_COURANT }

## Vrai quand le joueur l'a mise en marche. Elle s'arrête seule quand la réserve d'oxygène est pleine,
## ou quand la pièce perd le courant.
var actif: bool = false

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
	return Etat.EN_MARCHE if _simulation.reserves["eau_propre"] > Simulation.ARRONDI else Etat.SANS_EAU


## Kilowatts demandés en marche.
func puissance() -> float:
	return _regles["puissance"]


## Vrai si la démarrer maintenant éteindrait des modules.
func manque_de_courant() -> bool:
	return _simulation.demande() + puissance() > _simulation.production + Simulation.ARRONDI


## Démarre ou arrête la machine. Renvoie faux si elle ne peut pas démarrer.
func basculer() -> bool:
	if not actif and (etat() == Etat.SANS_COURANT or _place() <= Simulation.ARRONDI):
		return false
	actif = not actif
	_regler()
	return true


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	if etat() == Etat.EN_MARCHE:
		var par_kilo: float = _regles["eau_par_kilo"]
		var voulu: float = minf(_simulation.heures(delta) * float(_regles["oxygene_par_heure"]), _place())
		var produit: float = _simulation.prelever("eau_propre", voulu * par_kilo) / par_kilo
		_simulation.ajouter("oxygene", produit)
		# Ce qui ne tient pas dans la réserve d'hydrogène part dans l'espace.
		_simulation.ajouter("hydrogene", produit * float(_regles["hydrogene_par_kilo"]))
	if etat() == Etat.SANS_COURANT or _place() <= Simulation.ARRONDI:
		actif = false
	_regler()


func _regler() -> void:
	_simulation.regler_machine(_piece, "electrolyseur", puissance() if etat() == Etat.EN_MARCHE else 0.0)


## Kilogrammes d'oxygène qui tiennent encore dans la réserve.
func _place() -> float:
	return _simulation.capacite("oxygene") - _simulation.reserves["oxygene"]
