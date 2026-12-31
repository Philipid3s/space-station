class_name LanceFlammes
extends RefCounted
## Règles du lance-flammes, sans affichage. Il brûle l'hydrogène de la station et l'oxygène de l'air. Expliqué
## dans tests/simulation.md, chiffré dans data/simulation.json.

## Hydrogène dans le réservoir de l'arme, en kilogrammes.
var charge: float

var _regles: Dictionary
var _simulation: Simulation


func _init(regles: Dictionary, simulation: Simulation) -> void:
	_regles = regles
	_simulation = simulation
	charge = _regles["capacite"]


## Réservoir de l'arme, de 0 à 1.
func part() -> float:
	return charge / float(_regles["capacite"])


## Ce qu'il reste dans un réservoir, en mots : le joueur n'a pas à lire un pourcentage sur un outil.
static func niveau(part: float) -> String:
	if part >= 0.95:
		return "plein"
	if part >= 0.35:
		return "entamé"
	return "presque vide" if part > 0.0 else "vide"


## Tire pendant ce temps, en secondes réelles. Renvoie faux si le réservoir est vide.
func tirer(delta: float) -> bool:
	if charge <= 0.0:
		return false
	var brule: float = minf(charge, float(_regles["capacite"]) * delta / float(_regles["secondes_de_feu"]))
	charge -= brule
	_simulation.bruler_l_air(brule * float(_regles["oxygene_par_kilo"]))
	return true


## Le plein d'un coup, sans hydrogène. Pour les essais.
func remplir() -> void:
	charge = _regles["capacite"]


## Sur son râtelier, il se remplit à la cuve d'hydrogène de la station.
func recharger(delta: float) -> void:
	var voulu: float = float(_regles["capacite"]) * delta / float(_regles["secondes_de_plein"])
	charge += _simulation.prelever("hydrogene", minf(voulu, float(_regles["capacite"]) - charge))


## Vrai si la flamme atteint ce point. « largeur » : rayon de ce qui est visé.
func atteint(bouche: Vector3, direction: Vector3, point: Vector3, largeur: float) -> bool:
	var vers: Vector3 = point - bouche
	var loin: float = vers.length()
	if loin > float(_regles["portee"]) + largeur:
		return false
	return loin <= largeur or direction.angle_to(vers) <= deg_to_rad(float(_regles["angle"])) + asin(minf(1.0, largeur / loin))
