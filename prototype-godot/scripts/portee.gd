class_name Portee
extends RefCounted
## Ce que le joueur peut viser dans une pièce, de partout où il tient debout. Sert aux jets : ce qu'aucun
## n'atteindrait, derrière un meuble ou une vitre, est laissé de côté.

## Largeur, taille et hauteur des yeux du joueur, en mètres.
const RAYON_JOUEUR: float = 0.32
const TAILLE_JOUEUR: float = 1.7
const YEUX: float = 1.62
const PAS: float = 0.5


## Où sont ses yeux, partout où il tient debout. « etages » : hauteurs des sols de la pièce.
static func yeux(espace: PhysicsDirectSpaceState3D, pose: Transform3D, dedans: PackedVector2Array, etages: Array = [0.0]) -> PackedVector3Array:
	var debout: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var corps: CapsuleShape3D = CapsuleShape3D.new()
	corps.radius = RAYON_JOUEUR
	corps.height = TAILLE_JOUEUR
	debout.shape = corps
	debout.collision_mask = 1
	var zone: Rect2 = Rect2(dedans[0], Vector2.ZERO)
	for coin: Vector2 in dedans:
		zone = zone.expand(coin)
	var liste: PackedVector3Array = []
	for etage: float in etages:
		for x: int in ceili(zone.size.x / PAS) + 1:
			for z: int in ceili(zone.size.y / PAS) + 1:
				var ici: Vector2 = zone.position + Vector2(x, z) * PAS
				if not Geometry2D.is_point_in_polygon(ici, dedans):
					continue
				var pied: Vector3 = pose * Vector3(ici.x, etage, ici.y)
				debout.transform.origin = pied + Vector3.UP * (TAILLE_JOUEUR / 2.0 + 0.1)
				if espace.intersect_shape(debout, 1).is_empty():
					liste.append(pied + Vector3.UP * YEUX)
	return liste


## Vrai si un jet de cette portée touche ce point. « tolerance » : un choc aussi près compte comme touché.
## « plein » : il faut une surface à cet endroit, un trou ne compte pas.
static func atteint(espace: PhysicsDirectSpaceState3D, point: Vector3, depuis: PackedVector3Array, portee: float,
		tolerance: float = 0.3, plein: bool = false) -> bool:
	for oeil: Vector3 in depuis:
		if oeil.distance_to(point) < portee:
			var choc: Dictionary = espace.intersect_ray(PhysicsRayQueryParameters3D.create(oeil, point, 1))
			if (not plein) if choc.is_empty() else (choc["position"] as Vector3).distance_to(point) < tolerance:
				return true
	return false
