extends CasTest
## Cherche les meubles et les machines encastrés les uns dans les autres : deux corps solides de deux
## ensembles différents ne doivent pas se traverser.

## Jeu toléré, en mètres : des meubles posés côte à côte se touchent.
const JEU: float = 0.02
## Pièces d'un même meuble ou d'une même paroi, emboîtées exprès.
const ASSEMBLAGES: Array[Array] = [["Comptoir", "Plateau"], ["Cloison", "Vitre"], ["Cloison", "Facade"]]


func test_aucune_machine_n_est_encastree_dans_une_autre() -> void:
	var relevees: int = 0
	for module: String in Reglages.charger("res://data/modules.json")["modules"]:
		var racine: Node3D = (load("res://scenes/modules/%s.tscn" % module) as PackedScene).instantiate()
		var emprises: Array[Dictionary] = _relever(racine)
		relevees += emprises.size()
		for i: int in emprises.size():
			for j: int in range(i + 1, emprises.size()):
				var a: Dictionary = emprises[i]
				var b: Dictionary = emprises[j]
				if a["ensemble"] == b["ensemble"] or a["haut"] <= b["bas"] or b["haut"] <= a["bas"]:
					continue
				if ASSEMBLAGES.any(func(paire: Array) -> bool: return String(a["nom"]).begins_with(paire[0]) and String(b["nom"]).begins_with(paire[1])):
					continue
				var commun: float = 0.0
				for morceau: PackedVector2Array in Geometry2D.intersect_polygons(a["contour"], b["contour"]):
					commun += _surface(morceau)
				verifier(commun < 0.0001, "%s : %s et %s, %.0f cm² en commun" % [module, a["nom"], b["nom"], commun * 10000.0])
		racine.free()
	verifier(relevees > 30, "les meubles sont relevés, ici %d" % relevees)


## Le cadre d'un écran trop près d'un angle entrerait dans le mur voisin.
func test_aucun_ecran_ne_rentre_dans_un_mur() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/modules.json")
	var formes: Dictionary = reglages["modules"].duplicate()
	formes[PlanStation.COLONNE] = reglages["colonne"].duplicate()
	formes[PlanStation.COLONNE]["forme"] = PlanStation.COLONNE
	var releves: int = 0
	for module: String in formes:
		var dedans: PackedVector2Array = Geometry2D.offset_polygon(PlanStation.contour(formes[module]),
			-float(reglages["gabarit"]["mur"]), Geometry2D.JOIN_MITER)[0]
		var racine: Node3D = (load("res://scenes/modules/%s.tscn" % module) as PackedScene).instantiate()
		for cadre: MeshInstance3D in racine.find_children("Cadre*", "MeshInstance3D", true, false):
			releves += 1
			var place: Transform3D = Transform3D.IDENTITY
			var noeud: Node = cadre
			while noeud != racine:
				place = (noeud as Node3D).transform * place
				noeud = noeud.get_parent()
			var boite: AABB = cadre.mesh.get_aabb()
			for x: float in [boite.position.x, boite.end.x]:
				verifier(Geometry2D.is_point_in_polygon(_vers_plan(place, Vector2(x, boite.end.z)), dedans),
					"%s : %s entre dans un mur" % [module, racine.get_path_to(cadre)])
		racine.free()
	verifier(releves > 30, "les cadres sont relevés, ici %d" % releves)


## Corps solides posés au sol, vus de dessus. Les murs n'en font pas partie : les meubles s'y appuient.
func _relever(racine: Node3D) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for collision: CollisionShape3D in racine.find_children("*", "CollisionShape3D", true, false):
		var corps: Node = collision.get_parent()
		if not corps is StaticBody3D or corps is Interactif:
			continue
		var chemin: NodePath = racine.get_path_to(corps)
		if ["Mur", "Sol", "Plafond", "Linteau"].any(func(debut: String) -> bool: return String(chemin.get_name(0)).begins_with(debut)):
			continue
		var place: Transform3D = Transform3D.IDENTITY
		var noeud: Node = collision
		while noeud != racine:
			place = (noeud as Node3D).transform * place
			noeud = noeud.get_parent()
		var demi: Vector3
		var plan: PackedVector2Array = []
		if collision.shape is BoxShape3D:
			demi = (collision.shape as BoxShape3D).size / 2.0
			for coin: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				plan.append(_vers_plan(place, coin * (Vector2(demi.x, demi.z) - Vector2.ONE * JEU / 2.0)))
		elif collision.shape is CylinderShape3D:
			var cylindre: CylinderShape3D = collision.shape
			demi = Vector3(0, cylindre.height / 2.0, 0)
			for k: int in 24:
				plan.append(_vers_plan(place, Vector2.from_angle(TAU * k / 24.0) * (cylindre.radius - JEU / 2.0)))
		else:
			continue
		liste.append({"nom": String(chemin), "ensemble": chemin.get_name(0), "contour": plan,
			"bas": place.origin.y - demi.y, "haut": place.origin.y + demi.y})
	return liste


func _vers_plan(place: Transform3D, point: Vector2) -> Vector2:
	var monde: Vector3 = place * Vector3(point.x, 0, point.y)
	return Vector2(monde.x, monde.z)


func _surface(contour: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in contour.size():
		total += contour[i].cross(contour[(i + 1) % contour.size()])
	return absf(total) / 2.0


## Un meuble posé sur un caillebotis tiendrait au-dessus du vide.
func test_aucun_meuble_sur_une_fosse() -> void:
	var modules: Dictionary = Reglages.charger("res://data/modules.json")["modules"]
	var fosses: int = 0
	for module: String in modules:
		var liste: Array = modules[module].get("fosses", [])
		if liste.is_empty():
			continue
		var racine: Node3D = (load("res://scenes/modules/%s.tscn" % module) as PackedScene).instantiate()
		var emprises: Array[Dictionary] = _relever(racine)
		var dedans: PackedVector2Array = Geometry2D.offset_polygon(PlanStation.interieur(modules[module]), -0.15, Geometry2D.JOIN_MITER)[0]
		for f: Array in liste:
			fosses += 1
			verifier(is_equal_approx(f[3], roundf(f[3])), "%s : une longueur en mètres entiers" % module)
			var trou: PackedVector2Array = [Vector2(f[0], f[1]), Vector2(f[0] + f[2], f[1]), Vector2(f[0] + f[2], f[1] + f[3]), Vector2(f[0], f[1] + f[3])]
			for coin: Vector2 in trou:
				verifier(Geometry2D.is_point_in_polygon(coin, dedans), "%s : la fosse reste dans la pièce" % module)
			for emprise: Dictionary in emprises:
				verifier(emprise["bas"] > 0.5 or Geometry2D.intersect_polygons(trou, emprise["contour"]).is_empty(),
					"%s : %s posé sur la fosse" % [module, emprise["nom"]])
		racine.free()
	verifier(fosses > 8, "les fosses sont relevées, ici %d" % fosses)
