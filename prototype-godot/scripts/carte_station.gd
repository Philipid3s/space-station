class_name CarteStation
extends RefCounted
## Plan de la station en perspective filaire, sans affichage : où dessiner chaque pièce, et laquelle est
## voisine quand on se déplace dans le plan.

## Orientation et hauteur du regard, en degrés.
const LACET: float = 48.0
const PLONGEE: float = 26.0
## Un voisin se cherche dans un cône de cette ouverture, en degrés de chaque côté.
const CONE: float = 62.0

## Identifiant de pièce -> sommets du sol et du plafond de chacun de ses étages, en mètres.
var volumes: Dictionary[String, Array] = {}

var _centres: Dictionary[String, Vector3] = {}


func _init(plan: PlanStation) -> void:
	var hauteur: float = plan.gabarit["hauteur"]
	for id: String in plan.pieces:
		var etages: Array = [0.0]
		if id == PlanStation.COLONNE:
			etages = (plan.pieces[id]["niveaux"] as Dictionary).values()
		var tranches: Array = []
		var somme: Vector3 = Vector3.ZERO
		var points: PackedVector2Array = PlanStation.contour(plan.pieces[id])
		for etage: float in etages:
			var sol: PackedVector3Array = []
			var plafond: PackedVector3Array = []
			for p: Vector2 in points:
				sol.append(plan.poses[id] * Vector3(p.x, etage, p.y))
				plafond.append(plan.poses[id] * Vector3(p.x, etage + hauteur, p.y))
				somme += sol[-1] + plafond[-1]
			tranches.append([sol, plafond])
		volumes[id] = tranches
		_centres[id] = somme / (points.size() * 2.0 * etages.size())


## Place d'un point de la station sur le plan : x vers la droite, y vers le bas. « ecart » fait un peu
## tourner la maquette, en degrés.
static func projeter(point: Vector3, ecart: float = 0.0) -> Vector2:
	var tourne: Vector3 = point.rotated(Vector3.UP, deg_to_rad(LACET + ecart))
	var plongee: float = deg_to_rad(PLONGEE)
	return Vector2(tourne.x, tourne.z * sin(plongee) - tourne.y * cos(plongee))


func centre(id: String, ecart: float = 0.0) -> Vector2:
	return projeter(_centres[id], ecart)


## Pièce suivante dans cette direction du plan, ou la même s'il n'y en a pas.
func voisin(id: String, direction: Vector2) -> String:
	var meilleur: String = id
	var score: float = INF
	for autre: String in volumes:
		var trajet: Vector2 = centre(autre) - centre(id)
		if autre == id or absf(trajet.angle_to(direction)) > deg_to_rad(CONE):
			continue
		# À distance égale, la pièce la plus en face gagne.
		var cout: float = trajet.length() * (1.0 + absf(trajet.angle_to(direction)))
		if cout < score:
			score = cout
			meilleur = autre
	return meilleur
