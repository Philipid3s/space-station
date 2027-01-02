extends CasTest
## Cherche les surfaces superposées : deux faces de matières différentes, au même endroit et tournées
## du même côté, clignotent à l'écran quand le joueur bouge.

const ECART: float = 0.001
const SURFACE_MIN: float = 0.0005


func test_aucune_surface_superposee_ne_clignote() -> void:
	var faces: Array[Dictionary] = []
	var plan: PlanStation = PlanStation.depuis_fichiers()
	var modeles: Dictionary = {PlanStation.COLONNE: PlanStation.COLONNE}
	for piece: Dictionary in Reglages.charger("res://data/station.json")["pieces"]:
		modeles[piece["id"]] = piece["module"]
	# Avec les modules à vendre, sur les raccords libres.
	for type: String in Reglages.charger("res://data/simulation.json")["extensions"]["articles"]:
		var id: String = "neuf_" + type
		modeles[id] = type
		verifier(PlanStation.raccords(plan.pieces[PlanStation.COLONNE]).keys().any(func(raccord: String) -> bool:
			return plan.est_libre(PlanStation.COLONNE, raccord) and plan.brancher(
				{"id": id, "module": type, "sur": PlanStation.COLONNE, "raccord": raccord}) == ""), "%s trouve sa place" % type)
	for id: String in plan.pieces:
		_relever("res://scenes/modules/%s.tscn" % modeles[id], id, plan.poses[id], faces)
		var raccords: Dictionary[String, Transform3D] = PlanStation.raccords(plan.pieces[id])
		for nom: String in raccords:
			if plan.est_libre(id, nom):
				_relever("res://scenes/modules/bouchon.tscn", "%s/%s" % [id, nom], plan.poses[id] * raccords[nom], faces)
	verifier(faces.size() > 1000, "les faces sont bien relevées")
	verifier(faces.any(func(f: Dictionary) -> bool: return f["coins"].size() == 3), "les sols et plafonds aussi")

	# Les faces d'un même plan sont comparées entre elles seulement.
	var par_plan: Dictionary[Vector4i, Array] = {}
	for face: Dictionary in faces:
		var n: Vector3 = face["normale"]
		var cle: Vector4i = Vector4i(roundi(n.x * 100), roundi(n.y * 100), roundi(n.z * 100), roundi(face["distance"] * 100))
		par_plan.get_or_add(cle, []).append(face)
	var trouvees: Dictionary[String, bool] = {}
	for groupe: Array in par_plan.values():
		for i: int in groupe.size():
			for j: int in range(i + 1, groupe.size()):
				if _se_superposent(groupe[i], groupe[j]):
					trouvees["%s et %s" % [groupe[i]["nom"], groupe[j]["nom"]]] = true
	for paire: String in trouvees:
		verifier(false, paire)


func _relever(chemin: String, prefixe: String, pose: Transform3D, faces: Array[Dictionary]) -> void:
	var racine: Node3D = (load(chemin) as PackedScene).instantiate()
	var modele_colonne: bool = chemin.ends_with("colonne.tscn")
	var niveaux: Array = Reglages.charger("res://data/modules.json")["colonne"]["niveaux"].values()
	for image: MeshInstance3D in racine.find_children("*", "MeshInstance3D", true, false):
		if not (image.mesh is BoxMesh or image.mesh is Biseau or image.mesh is ArrayMesh):
			continue
		# Les objets faits dans Blender ont plusieurs matières et se vérifient sur les photos.
		if image.mesh.resource_path.begins_with("res://assets/objets/"):
			continue
		var place: Transform3D = Transform3D.IDENTITY
		var noeud: Node = image
		while noeud != racine:
			place = (noeud as Node3D).transform * place
			noeud = noeud.get_parent()
		var sol: float = pose.origin.y
		if modele_colonne:
			sol += niveaux.filter(func(y: float) -> bool: return y < place.origin.y + 0.01).reduce(maxf, 0.0)
		place = pose * place
		var nom: String = "%s:%s" % [prefixe, racine.get_path_to(image)]
		var matiere: String = _signature(image.material_override)
		if image.mesh is ArrayMesh:
			# Sols et plafonds : chaque triangle est une face.
			var points: PackedVector3Array = image.mesh.get_faces()
			for i: int in range(0, points.size(), 3):
				var coins: Array = [place * points[i], place * points[i + 1], place * points[i + 2]]
				var n: Vector3 = (coins[2] - coins[0]).cross(coins[1] - coins[0]).normalized()
				if n != Vector3.ZERO:
					faces.append({"nom": nom, "matiere": matiere, "normale": n, "distance": n.dot(coins[0]), "coins": coins})
			continue
		var demi: Vector3 = ((image.mesh as Biseau).taille if image.mesh is Biseau else (image.mesh as BoxMesh).size) / 2.0
		for axe: int in 3:
			for sens: float in [-1.0, 1.0]:
				var normale: Vector3 = place.basis[axe] * sens
				var centre: Vector3 = place.origin + normale * demi[axe]
				# Une face posée sur le sol est invisible.
				if normale.y < -0.999 and absf(centre.y - sol) < ECART:
					continue
				var u: Vector3 = place.basis[(axe + 1) % 3] * demi[(axe + 1) % 3]
				var v: Vector3 = place.basis[(axe + 2) % 3] * demi[(axe + 2) % 3]
				faces.append({"nom": nom, "matiere": matiere,
					"normale": normale, "distance": centre.dot(normale),
					"coins": [centre - u - v, centre + u - v, centre + u + v, centre - u + v]})
	racine.free()


## Deux matières identiques peuvent se superposer sans clignoter : elles donnent la même couleur.
func _signature(voulue: Material) -> String:
	if voulue is ShaderMaterial:
		return str((voulue as ShaderMaterial).get_shader_parameter("peinture"))
	var matiere: StandardMaterial3D = voulue
	var texture: NoiseTexture2D = matiere.albedo_texture as NoiseTexture2D
	var couleurs: PackedColorArray = texture.color_ramp.colors if texture != null else PackedColorArray([matiere.albedo_color])
	return "%s %s %s" % [couleurs, matiere.roughness, matiere.metallic]


func _se_superposent(a: Dictionary, b: Dictionary) -> bool:
	if a["matiere"] == b["matiere"] or absf(a["distance"] - b["distance"]) > ECART:
		return false
	var normale: Vector3 = a["normale"]
	var x: Vector3 = ((a["coins"][1] as Vector3) - (a["coins"][0] as Vector3)).normalized()
	var y: Vector3 = normale.cross(x)
	var formes: Array[PackedVector2Array] = []
	for face: Dictionary in [a, b]:
		var forme: PackedVector2Array = []
		for coin: Vector3 in face["coins"]:
			forme.append(Vector2(coin.dot(x), coin.dot(y)))
		formes.append(forme)
	var aire: float = 0.0
	for commun: PackedVector2Array in Geometry2D.intersect_polygons(formes[0], formes[1]):
		aire += PlanStation._aire(commun)
	return aire > SURFACE_MIN


## Une scène construite pendant que le shader est en erreur perd ses textures, et la pièce devient unie.
func test_le_metal_use_garde_ses_dessins() -> void:
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["metal_use"]
	for module: String in regles["modules"]:
		var racine: Node = (load("res://scenes/modules/%s.tscn" % module) as PackedScene).instantiate()
		var vues: Dictionary[String, bool] = {}
		for image: MeshInstance3D in racine.find_children("*", "MeshInstance3D", true, false):
			var m: ShaderMaterial = image.material_override as ShaderMaterial
			if m == null or m.shader == null or m.shader.resource_path.get_file() != "tole_usee.gdshader":
				continue
			verifier(m.get_shader_parameter("rayures") != null and m.get_shader_parameter("bruit") != null, "%s : %s a ses rayures" % [module, image.name])
			var tole: Texture2D = m.get_shader_parameter("tole")
			if tole != null:
				vues[tole.resource_path.get_file()] = true
				verifier(m.get_shader_parameter("usure") != null and m.get_shader_parameter("relief") != null, "%s : %s a son usure" % [module, image.name])
		for tole: String in ["tole_mur.png", "tole_sol.png", "tole_plafond.png"]:
			verifier(vues.has(tole), "%s : %s est usée" % [module, tole])
		racine.free()
