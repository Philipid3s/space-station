class_name PlanFilaire
extends RefCounted
## Dessin de la station en fil de fer, partagé par le terminal (EcranOs) et l'écran mural
## du bureau (ImagePlan). « toile » est l'image qui dessine, pendant son _draw.


## Place d'une pièce à l'écran, avant la mise à l'échelle.
static func bornes(tranches: Array) -> Rect2:
	var cadre: Rect2 = Rect2(CarteStation.projeter(tranches[0][0][0]), Vector2.ZERO)
	for tranche: Array in tranches:
		for contour: PackedVector3Array in tranche:
			for point: Vector3 in contour:
				cadre = cadre.expand(CarteStation.projeter(point))
	return cadre


## Place de toute la station, avec un peu de marge pour l'oscillation.
static func bornes_de_tout(carte: CarteStation) -> Rect2:
	var tout: Rect2 = Rect2(carte.centre(PlanStation.COLONNE), Vector2.ZERO)
	for id: String in carte.volumes:
		tout = tout.merge(bornes(carte.volumes[id]))
	return tout.grow(1.2)


## Fonction qui fait tenir ces bornes au milieu de ce cadre.
static func cadrer(cadre: Rect2, dessin: Rect2) -> Callable:
	var echelle: float = minf(dessin.size.x / cadre.size.x, dessin.size.y / cadre.size.y)
	return func(point: Vector2) -> Vector2: return dessin.get_center() + (point - cadre.get_center()) * echelle


## Arêtes d'une pièce, étage par étage. Les étages de la colonne sont reliés entre eux.
static func volume(toile: CanvasItem, tranches: Array, ecart: float, poser: Callable, couleur: Color, pleine: bool) -> void:
	var epaisseur: float = 3.0 if pleine else 2.0
	var dessous: PackedVector2Array = []
	for tranche: Array in tranches:
		var sol: PackedVector2Array = _placer(tranche[0], ecart, poser)
		var plafond: PackedVector2Array = _placer(tranche[1], ecart, poser)
		if pleine:
			toile.draw_colored_polygon(plafond, couleur)
		for k: int in sol.size():
			var suivant: int = (k + 1) % sol.size()
			toile.draw_line(sol[k], sol[suivant], couleur, epaisseur)
			toile.draw_line(plafond[k], plafond[suivant], couleur, epaisseur)
			toile.draw_line(sol[k], plafond[k], couleur, epaisseur)
			if not dessous.is_empty():
				toile.draw_line(dessous[k], sol[k], couleur * Color(1, 1, 1, 0.5), 1.0)
		dessous = plafond


static func _placer(points: PackedVector3Array, ecart: float, poser: Callable) -> PackedVector2Array:
	var places: PackedVector2Array = []
	for point: Vector3 in points:
		places.append(poser.call(CarteStation.projeter(point, ecart)))
	return places
