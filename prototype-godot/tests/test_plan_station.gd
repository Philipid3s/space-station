extends CasTest


func _modules() -> Dictionary:
	return Reglages.charger("res://data/modules.json")


func _plan(pieces: Array) -> PlanStation:
	return PlanStation.new(_modules(), {"pieces": pieces})


func _piece(id: String, module: String, sur: String, raccord: String, orientation: String = "entree") -> Dictionary:
	return {"id": id, "module": module, "sur": sur, "raccord": raccord, "orientation": orientation}


func test_la_station_livree_est_valide() -> void:
	var plan: PlanStation = PlanStation.depuis_fichiers()
	verifier_egal(plan.erreurs, PackedStringArray(), "aucune erreur dans station.json")
	verifier_egal(plan.pieces.size(), 12, "colonne et onze pièces")


func test_deux_raccords_branches_se_font_face() -> void:
	var plan: PlanStation = PlanStation.depuis_fichiers()
	var bras: Transform3D = plan.poses["bras_a"] * PlanStation.raccords(plan.pieces["bras_a"])["fond"]
	var baie: Transform3D = plan.poses["baie_a1"] * PlanStation.raccords(plan.pieces["baie_a1"])["entree"]
	verifier(bras.origin.distance_to(baie.origin) < 0.001, "les raccords se touchent")
	verifier(bras.basis.z.dot(baie.basis.z) < -0.999, "les raccords sont face à face")


func test_six_modules_tiennent_autour_d_un_niveau() -> void:
	var pieces: Array = []
	for k: int in 6:
		pieces.append(_piece("m%d" % k, "culture", "colonne", "haut_%d" % k))
	verifier_egal(_plan(pieces).erreurs, PackedStringArray(), "six éventails côte à côte")


func test_l_eventail_droit_finit_par_des_murs_paralleles() -> void:
	var points: PackedVector2Array = PlanStation.contour(_modules()["modules"]["technique"])
	verifier_egal(points.size(), 6, "six côtés")
	verifier(is_equal_approx(points[1].x, points[2].x) and is_equal_approx(points[3].x, points[4].x), "murs parallèles au fond")
	verifier(points[1].x < points[0].x and points[4].x > points[5].x, "évasé près de l'entrée")
	var pieces: Array = []
	for k: int in 6:
		pieces.append(_piece("m%d" % k, "technique" if k % 2 == 0 else "culture", "colonne", "haut_%d" % k))
	verifier_egal(_plan(pieces).erreurs, PackedStringArray(), "il tient entre deux éventails")


func test_un_chevauchement_est_refuse() -> void:
	# Un éventail branché par son côté large déborde sur son voisin.
	var plan: PlanStation = _plan([
		_piece("a", "culture", "colonne", "haut_0"),
		_piece("b", "cuisine", "colonne", "haut_1", "fond")])
	verifier_egal(plan.erreurs, PackedStringArray(["b : chevauche a"]), "module retourné")
	verifier(not plan.pieces.has("b"), "la pièce refusée n'est pas posée")
	verifier(plan.est_libre("colonne", "haut_1"), "son raccord reste libre")


func test_un_module_retourne_passe_si_la_place_est_libre() -> void:
	verifier_egal(_plan([_piece("b", "bras", "colonne", "haut_1", "gauche")]).erreurs.size(), 0,
		"bras branché par le côté")


func test_deux_niveaux_ne_se_genent_pas() -> void:
	verifier_egal(_plan([
		_piece("a", "culture", "colonne", "haut_0"),
		_piece("b", "culture", "colonne", "bas_0")]).erreurs, PackedStringArray(), "même côté, deux niveaux")


func test_un_module_se_branche_derriere_un_autre() -> void:
	var plan: PlanStation = _plan([
		_piece("a", "culture", "colonne", "haut_0"),
		_piece("b", "cuisine", "a", "fond")])
	verifier_egal(plan.erreurs, PackedStringArray(), "module derrière un module")


func test_les_erreurs_de_saisie_sont_expliquees() -> void:
	var plan: PlanStation = _plan([
		_piece("a", "culture", "colonne", "haut_0"),
		_piece("a", "culture", "colonne", "haut_1"),
		_piece("b", "piscine", "colonne", "haut_1"),
		_piece("c", "culture", "colonne", "haut_9"),
		_piece("d", "culture", "colonne", "haut_0"),
		_piece("e", "culture", "nulle_part", "fond"),
		_piece("f", "culture", "colonne", "haut_1", "plafond")])
	verifier_egal(plan.erreurs.size(), 6, "six pièces refusées")
	verifier_egal(plan.pieces.size(), 2, "seule la première est posée")


func test_un_point_est_retrouve_dans_sa_piece() -> void:
	var plan: PlanStation = PlanStation.depuis_fichiers()
	verifier_egal(plan.piece_au_point(plan.poses["cuisine"] * Vector3(0, 1, -4)), "cuisine", "milieu de la cuisine")
	verifier_egal(plan.piece_au_point(Vector3(0, 1, 0)), "colonne", "bas de la colonne")
	verifier_egal(plan.piece_au_point(Vector3(0, 19, 0)), "colonne", "dernier niveau de la colonne")
	verifier_egal(plan.piece_au_point(Vector3(50, 1, 0)), "", "dehors")


func test_les_scenes_correspondent_aux_dimensions() -> void:
	# Échoue si modules.json a changé sans que les scènes soient reconstruites.
	var modules: Dictionary = _modules()["modules"]
	for nom: String in modules:
		var racine: Node3D = (load("res://scenes/modules/%s.tscn" % nom) as PackedScene).instantiate()
		var raccords: Dictionary[String, Transform3D] = PlanStation.raccords(modules[nom])
		for raccord: String in raccords:
			var repere: Node3D = racine.get_node_or_null("Raccord_" + raccord)
			verifier(repere != null and repere.transform.is_equal_approx(raccords[raccord]),
				"%s : raccord %s à sa place" % [nom, raccord])
		racine.free()


func test_les_meubles_tiennent_dans_leur_module_et_laissent_les_passages() -> void:
	var modules: Dictionary = _modules()["modules"]
	var demi_passage: float = _modules()["gabarit"]["passage_largeur"] / 2.0
	for nom: String in modules:
		var racine: Node3D = (load("res://scenes/modules/%s.tscn" % nom) as PackedScene).instantiate()
		var contour: PackedVector2Array = PlanStation.contour(modules[nom])
		var raccords: Dictionary[String, Transform3D] = PlanStation.raccords(modules[nom])
		for corps: StaticBody3D in racine.find_children("*", "StaticBody3D", true, false):
			if corps.name in ["Sol", "Plafond"] or not corps.has_node("Forme"):
				continue
			# Les murs eux-mêmes sont exclus ; les meubles peuvent être rangés dans un repère.
			if String(corps.get_parent().name).begins_with("Mur_"):
				continue
			var place: Transform3D = corps.transform
			var parent: Node = corps.get_parent()
			while parent != racine:
				place = (parent as Node3D).transform * place
				parent = parent.get_parent()
			var forme: MeshInstance3D = corps.get_node("Forme")
			var boite: AABB = forme.transform * forme.mesh.get_aabb()
			var dehors: bool = false
			var devant: String = ""
			for i: int in 8:
				var coin: Vector3 = place * boite.get_endpoint(i)
				dehors = dehors or not Geometry2D.is_point_in_polygon(Vector2(coin.x, coin.z), contour)
			for raccord: String in raccords:
				# Volume à garder libre : la largeur du passage, sur 1 m de profondeur.
				var couloir: AABB = AABB(Vector3(-demi_passage, 0.1, 0.2), Vector3(demi_passage * 2, 1.9, 1.0))
				if (raccords[raccord].affine_inverse() * place * boite).intersects(couloir):
					devant = raccord
			verifier(not dehors, "%s : %s dépasse du module" % [nom, corps.name])
			verifier(devant == "", "%s : %s bouche le raccord %s" % [nom, corps.name, devant])
		racine.free()


func test_les_baies_vitrees_tiennent_dans_leur_mur() -> void:
	var tout: Dictionary = Reglages.charger("res://data/modules.json")
	for nom: String in ["bureau", "chambre"]:
		verifier(tout["modules"][nom].has("fenetre"), "%s : a la sienne" % nom)
	for nom: String in tout["modules"]:
		var fenetre: Dictionary = tout["modules"][nom].get("fenetre", {})
		if fenetre.is_empty():
			continue
		var points: PackedVector2Array = PlanStation.contour(tout["modules"][nom])
		var cote: int = fenetre["cote"]
		verifier(cote not in PlanStation.cotes_raccords(tout["modules"][nom]).values(), "%s : pas sur un raccord" % nom)
		verifier(points[cote].distance_to(points[(cote + 1) % points.size()]) > float(fenetre["largeur"]) + 0.3, "%s : assez de mur autour" % nom)
		verifier(0.0 < fenetre["bas"] and fenetre["bas"] < fenetre["haut"] and fenetre["haut"] < tout["gabarit"]["hauteur"], "%s : entre le sol et le plafond" % nom)
