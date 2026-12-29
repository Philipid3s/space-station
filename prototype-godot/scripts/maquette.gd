class_name Maquette
extends RefCounted
## Relève les meubles et les machines d'une pièce montée, pour les dessiner en fil de fer.

const COTES: int = 8


## Arêtes de chaque corps solide posé dans la pièce, deux points par arête, en mètres dans la station. Les
## murs, le sol et le plafond n'en font pas partie.
static func aretes(piece: Node3D) -> PackedVector3Array:
	var points: PackedVector3Array = []
	for collision: CollisionShape3D in piece.find_children("*", "CollisionShape3D", true, false):
		var corps: Node = collision.get_parent()
		var ensemble: String = piece.get_path_to(corps).get_name(0)
		if not corps is StaticBody3D or corps is Interactif or ["Mur_", "Sol", "Plafond"].any(ensemble.begins_with):
			continue
		var contour: PackedVector2Array = []
		var demi: float = 0.0
		if collision.shape is BoxShape3D:
			var taille: Vector3 = (collision.shape as BoxShape3D).size / 2.0
			demi = taille.y
			contour = [Vector2(-taille.x, -taille.z), Vector2(taille.x, -taille.z), Vector2(taille.x, taille.z), Vector2(-taille.x, taille.z)]
		elif collision.shape is CylinderShape3D:
			demi = (collision.shape as CylinderShape3D).height / 2.0
			for k: int in COTES:
				contour.append(Vector2.from_angle(TAU * k / COTES) * (collision.shape as CylinderShape3D).radius)
		for k: int in contour.size():
			var a: Vector2 = contour[k]
			var b: Vector2 = contour[(k + 1) % contour.size()]
			for arete: Array in [[Vector3(a.x, -demi, a.y), Vector3(b.x, -demi, b.y)], [Vector3(a.x, demi, a.y), Vector3(b.x, demi, b.y)],
					[Vector3(a.x, -demi, a.y), Vector3(a.x, demi, a.y)]]:
				points.append(collision.global_transform * (arete[0] as Vector3))
				points.append(collision.global_transform * (arete[1] as Vector3))
	return points
