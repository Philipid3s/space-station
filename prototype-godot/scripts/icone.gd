class_name Icone
extends RefCounted
## Dessin d'un objet en fil de fer, tiré de son modèle 3D : chaque pièce est un contour, les plus proches
## cachent les autres.

## Contours, du plus loin au plus proche. Le dessin tient dans un cadre de « taille », coin à l'origine.
var contours: Array[PackedVector2Array] = []
var taille: Vector2 = Vector2.ONE


## « lacet » : d'où on le regarde, en degrés autour de la verticale. Légèrement de haut.
func _init(modele: Node3D, lacet: float) -> void:
	var vue: Basis = Basis(Vector3.RIGHT, deg_to_rad(18.0)) * Basis(Vector3.UP, deg_to_rad(lacet))
	var pieces: Array[Array] = []
	var cadre: Rect2
	for image: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		if image.mesh == null:
			continue
		var place: Transform3D = Transform3D.IDENTITY
		var noeud: Node = image
		while noeud != modele:
			place = (noeud as Node3D).transform * place
			noeud = noeud.get_parent()
		var points: PackedVector2Array = []
		var loin: float = 0.0
		var sommets: PackedVector3Array = image.mesh.get_faces()
		for sommet: Vector3 in sommets:
			var vu: Vector3 = vue * (place * sommet)
			points.append(Vector2(vu.x, -vu.y))
			loin += vu.z / sommets.size()
		var contour: PackedVector2Array = Geometry2D.convex_hull(points)
		if contour.size() < 4:
			continue
		if pieces.is_empty():
			cadre = Rect2(contour[0], Vector2.ZERO)
		for point: Vector2 in contour:
			cadre = cadre.expand(point)
		pieces.append([loin, contour])
	pieces.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	taille = cadre.size
	for piece: Array in pieces:
		contours.append(Transform2D(0.0, -cadre.position) * (piece[1] as PackedVector2Array))


## Dessine l'objet au milieu de ces cases, tourné d'un quart de tour s'il est couché.
func dessiner(toile: CanvasItem, cases: Rect2, couche: bool, encre: Color, fond: Color) -> void:
	var place: Vector2 = Vector2(cases.size.y, cases.size.x) if couche else cases.size
	var echelle: float = minf(place.x / taille.x, place.y / taille.y)
	var pose: Transform2D = Transform2D(PI / 2.0 if couche else 0.0, cases.get_center()) \
		* Transform2D(0.0, Vector2.ONE * echelle, 0.0, -taille * echelle / 2.0)
	for contour: PackedVector2Array in contours:
		var trace: PackedVector2Array = pose * contour
		toile.draw_colored_polygon(trace.slice(0, trace.size() - 1), fond)
		toile.draw_polyline(trace, encre, 2.0)
