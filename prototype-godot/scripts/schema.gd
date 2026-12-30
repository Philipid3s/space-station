class_name Schema
extends RefCounted
## Appareil en fil de fer, sans affichage : les arêtes de ses boîtes et de ses cylindres, en mètres.
## Les formes sont dans data/simulation.json, avec l'article qu'elles montrent.

const COTES: int = 8

## Chaque arête : « de », « a » et « neuf », vrai pour ce que l'amélioration remplace ou ajoute.
var aretes: Array[Dictionary] = []

var _rayon: float = 0.0
var _bas: float = INF
var _haut: float = -INF


func _init(formes: Array) -> void:
	for forme: Dictionary in formes:
		var c: Array = forme["centre"]
		var centre: Vector3 = Vector3(c[0], c[1], c[2])
		var contour: PackedVector2Array = []
		var hauteur: float
		if forme.has("rayon"):
			hauteur = forme["hauteur"]
			for k: int in COTES:
				contour.append(Vector2.from_angle(TAU * k / COTES) * float(forme["rayon"]))
		else:
			var t: Array = forme["taille"]
			hauteur = t[1]
			for coin: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				contour.append(coin * Vector2(t[0], t[2]) / 2.0)
		_prisme(centre, contour, hauteur, forme.get("neuf", false))


## Place occupée à l'écran par l'appareil, la même quel que soit l'angle : il tourne sans changer de taille.
func cadre() -> Rect2:
	var plongee: float = deg_to_rad(CarteStation.PLONGEE)
	var haut: float = -_haut * cos(plongee) - _rayon * sin(plongee)
	var bas: float = -_bas * cos(plongee) + _rayon * sin(plongee)
	return Rect2(-_rayon, haut, _rayon * 2.0, bas - haut)


func _prisme(centre: Vector3, contour: PackedVector2Array, hauteur: float, neuf: bool) -> void:
	var dessous: PackedVector3Array = []
	for p: Vector2 in contour:
		var point: Vector3 = centre + Vector3(p.x, -hauteur / 2.0, p.y)
		dessous.append(point)
		_rayon = maxf(_rayon, Vector2(point.x, point.z).length())
	_bas = minf(_bas, centre.y - hauteur / 2.0)
	_haut = maxf(_haut, centre.y + hauteur / 2.0)
	var montee: Vector3 = Vector3.UP * hauteur
	for k: int in dessous.size():
		var suivant: Vector3 = dessous[(k + 1) % dessous.size()]
		aretes.append({"de": dessous[k], "a": suivant, "neuf": neuf})
		aretes.append({"de": dessous[k] + montee, "a": suivant + montee, "neuf": neuf})
		aretes.append({"de": dessous[k], "a": dessous[k] + montee, "neuf": neuf})
