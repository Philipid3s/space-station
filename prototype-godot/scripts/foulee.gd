class_name Foulee
extends RefCounted
## Le rythme des pas du joueur, sans affichage ni son : un pas tous les tant de mètres parcourus au sol.
## Chiffré dans « joueur », « pas » de data/prototype.json.

var _regles: Dictionary
var _reste: float


func _init(regles: Dictionary) -> void:
	_regles = regles
	arreter()


## À l'arrêt ou en l'air : le pas suivant viendra vite, comme le premier pas qu'on fait.
func arreter() -> void:
	_reste = float(_regles["longueur_marche"]) * 0.35


## Avance de cette distance. Vrai si un pied touche le sol.
func avancer(distance: float, course: bool) -> bool:
	_reste -= distance
	if _reste > 0.0:
		return false
	_reste = maxf(0.05, _reste + float(_regles["longueur_course" if course else "longueur_marche"]))
	return true
