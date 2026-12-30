class_name Chemins
extends RefCounted
## Où l'on peut marcher à un niveau, et par où passer pour aller d'un point à un autre en contournant les
## meubles. Une grille vue de dessus, sans affichage. Les points sont en mètres, dans la station (x, z).

const PAS: float = 0.15

var _grille: AStarGrid2D = AStarGrid2D.new()


## Tout est interdit au départ : libérer ou bloquer ensuite.
func _init(zone: Rect2) -> void:
	_grille.region = Rect2i(Vector2i((zone.position / PAS).floor()), Vector2i((zone.size / PAS).ceil()))
	_grille.cell_size = Vector2(PAS, PAS)
	_grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grille.update()
	_grille.fill_solid_region(_grille.region, true)


func cases() -> Rect2i:
	return _grille.region


static func centre(case: Vector2i) -> Vector2:
	return Vector2(case) * PAS


static func case_de(point: Vector2) -> Vector2i:
	return Vector2i((point / PAS).round())


func liberer(case: Vector2i, libre: bool = true) -> void:
	_grille.set_point_solid(case, not libre)


## Une fois tous les obstacles posés : on longe les murs seulement s'il le faut.
func terminer() -> void:
	var region: Rect2i = _grille.region
	for x: int in range(region.position.x + 1, region.end.x - 1):
		for y: int in range(region.position.y + 1, region.end.y - 1):
			var case: Vector2i = Vector2i(x, y)
			if _grille.is_point_solid(case):
				continue
			for voisin: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				if _grille.is_point_solid(case + voisin):
					_grille.set_point_weight_scale(case, 2.5)


## Ferme les poches où l'on ne peut pas aller à pied depuis « depart » : derrière un comptoir, sous une table.
func garder_relie(depart: Vector2) -> void:
	var region: Rect2i = _grille.region
	var vues: Dictionary[Vector2i, bool] = {case_de(proche(depart)): true}
	var pile: Array[Vector2i] = vues.keys()
	while not pile.is_empty():
		var case: Vector2i = pile.pop_back()
		for pas: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var suite: Vector2i = case + pas
			if region.has_point(suite) and not vues.has(suite) and not _grille.is_point_solid(suite):
				vues[suite] = true
				pile.append(suite)
	for x: int in range(region.position.x, region.end.x):
		for y: int in range(region.position.y, region.end.y):
			if not vues.has(Vector2i(x, y)):
				_grille.set_point_solid(Vector2i(x, y), true)


func libre(point: Vector2) -> bool:
	var case: Vector2i = case_de(point)
	return _grille.is_in_boundsv(case) and not _grille.is_point_solid(case)


## Le point libre le plus proche, à moins de « rayon » mètres, ou le point lui-même s'il n'y en a pas.
func proche(point: Vector2, rayon: float = 1.5) -> Vector2:
	if libre(point):
		return point
	var meilleur: Vector2 = point
	var ecart: float = rayon
	var tour: int = ceili(rayon / PAS)
	var ici: Vector2i = case_de(point)
	for x: int in range(-tour, tour + 1):
		for y: int in range(-tour, tour + 1):
			var essai: Vector2 = centre(ici + Vector2i(x, y))
			if essai.distance_to(point) < ecart and libre(essai):
				ecart = essai.distance_to(point)
				meilleur = essai
	return meilleur


## Les points à suivre, sans le départ. Vide s'il n'y a pas de passage. « gens » : à contourner.
func chemin(depart: Vector2, arrivee: Vector2, gens: Array[Vector2] = []) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var de: Vector2i = case_de(proche(depart))
	var vers: Vector2i = case_de(proche(arrivee))
	if not _grille.is_in_boundsv(de) or not _grille.is_in_boundsv(vers) or _grille.is_point_solid(de) or _grille.is_point_solid(vers):
		return points
	var bouchees: Array[Vector2i] = []
	for autre: Vector2 in gens:
		for x: int in range(-3, 4):
			for y: int in range(-3, 4):
				var case: Vector2i = case_de(autre) + Vector2i(x, y)
				if Vector2(x, y).length() <= 3.0 and case != de and case != vers and _grille.is_in_boundsv(case) \
						and not _grille.is_point_solid(case):
					_grille.set_point_solid(case, true)
					bouchees.append(case)
	var cases_suivies: Array[Vector2i] = _grille.get_id_path(de, vers)
	for case: Vector2i in bouchees:
		_grille.set_point_solid(case, false)
	if cases_suivies.is_empty():
		return points
	# On coupe tout droit quand rien ne gêne, sinon la marche suivrait les carreaux de la grille.
	var ici: Vector2 = depart
	var k: int = 0
	while k < cases_suivies.size():
		var loin: int = k
		for j: int in range(k, cases_suivies.size()):
			if not droit(ici, centre(cases_suivies[j])):
				break
			loin = j
		ici = centre(cases_suivies[loin])
		points.append(ici)
		k = loin + 1
	if libre(arrivee):
		points[points.size() - 1] = arrivee
	return points


## Vrai si l'on peut marcher en ligne droite, sans frôler un meuble.
func droit(a: Vector2, b: Vector2) -> bool:
	var pas: int = ceili(a.distance_to(b) / (PAS * 0.5))
	for k: int in range(1, pas + 1):
		var case: Vector2i = case_de(a.lerp(b, float(k) / pas))
		if not _grille.is_in_boundsv(case) or _grille.is_point_solid(case):
			return false
		if k > 4 and k < pas - 4 and _grille.get_point_weight_scale(case) > 1.0:
			return false
	return true
