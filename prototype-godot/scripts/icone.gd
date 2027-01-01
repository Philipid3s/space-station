class_name Icone
extends RefCounted
## Dessin d'un objet en fil de fer, pour le sac et la barre : quelques traits qui le font reconnaître. Les dessins sont
## dans data/icones.json.

## Au-delà de ce rapport, un objet long est penché dans une case carrée, pour rester lisible.
const LONG: float = 1.9
const PENCHE: float = -0.62

## Formes, du fond vers l'avant : [fermée, points].
var formes: Array[Array] = []
var taille: Vector2


func _init(nom: String) -> void:
	var dessin: Dictionary = Reglages.charger("res://data/icones.json")[nom]
	taille = Vector2(dessin["taille"][0], dessin["taille"][1])
	for trait_lu: Array in dessin["traits"]:
		var points: PackedVector2Array = []
		if trait_lu[0] == "rond":
			for k: int in 14:
				points.append(Vector2(trait_lu[1], trait_lu[2]) + Vector2.RIGHT.rotated(TAU * k / 14.0) * float(trait_lu[3]))
		else:
			for k: int in range(1, trait_lu.size(), 2):
				points.append(Vector2(trait_lu[k], trait_lu[k + 1]))
		if trait_lu[0] != "trait":
			points.append(points[0])
		formes.append([trait_lu[0] != "trait", points])


## Dessine l'objet au milieu de ces cases, tourné d'un quart de tour s'il est couché.
func dessiner(toile: CanvasItem, cases: Rect2, couche: bool, encre: Color, fond: Color) -> void:
	var angle: float = PI / 2.0 if couche else 0.0
	if not couche and taille.x / taille.y > LONG and cases.size.x / cases.size.y < 1.4:
		angle = PENCHE
	var large: Vector2 = Vector2(absf(cos(angle)) * taille.x + absf(sin(angle)) * taille.y, absf(sin(angle)) * taille.x + absf(cos(angle)) * taille.y)
	var echelle: float = minf(cases.size.x / large.x, cases.size.y / large.y)
	var pose: Transform2D = Transform2D(angle, cases.get_center()) * Transform2D(0.0, Vector2.ONE * echelle, 0.0, -taille * echelle / 2.0)
	for forme: Array in formes:
		var trace: PackedVector2Array = pose * (forme[1] as PackedVector2Array)
		if forme[0]:
			toile.draw_colored_polygon(trace.slice(0, trace.size() - 1), fond)
		toile.draw_polyline(trace, encre, 2.0)
