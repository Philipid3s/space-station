extends SceneTree
## Cherche les faces confondues d'un module, celles qui scintillent quand on bouge : deux matières dans le même plan,
## à un endroit que le joueur peut voir.
## godot --headless --path . --script res://tools/scintillement.gd -- bras [colonne…]

## Mètres entre deux faces en dessous desquels elles scintillent.
const ECART: float = 0.0012
## Surface commune à partir de laquelle on la voit, en mètres carrés.
const SURFACE: float = 0.0002


func _initialize() -> void:
	for nom: String in OS.get_cmdline_user_args():
		var scene: Node3D = (load("res://scenes/modules/%s.tscn" % nom) as PackedScene).instantiate()
		var trouves: Dictionary[String, Array] = chercher(scene)
		var decor: Node3D = Node3D.new()
		root.add_child(decor)
		var boite: AABB = _solidifier(scene, scene, Transform3D.IDENTITY, decor)
		await physics_frame
		await physics_frame
		var yeux: PackedVector3Array = _yeux(decor.get_world_3d().direct_space_state, boite)
		var vus: Array[String] = []
		for cas: String in trouves:
			if _visible(decor.get_world_3d().direct_space_state, yeux, trouves[cas]):
				vus.append(cas)
		vus.sort_custom(func(a: String, b: String) -> bool: return trouves[a][0] > trouves[b][0])
		print("== %s : %d visibles sur %d, vus de %d endroits" % [nom, vus.size(), trouves.size(), yeux.size()])
		for cas: String in vus:
			print("%7.1f cm2  %s  vers %s" % [trouves[cas][0] * 10000.0, cas, (trouves[cas][1][0] as Vector3).snappedf(0.01)])
		scene.free()
		decor.free()
	quit()


## Chaque forme du module devient un obstacle pour le regard.
static func _solidifier(noeud: Node, scene: Node3D, pose: Transform3D, decor: Node3D) -> AABB:
	var boite: AABB = AABB()
	if noeud is Node3D and noeud != scene:
		pose *= (noeud as Node3D).transform
		if not (noeud as Node3D).visible:
			return boite
	if noeud is MeshInstance3D and (noeud as MeshInstance3D).mesh != null:
		var matiere: Material = (noeud as MeshInstance3D).get_active_material(0)
		if not (matiere is BaseMaterial3D and (matiere as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			var faces: PackedVector3Array = (noeud as MeshInstance3D).mesh.get_faces()
			for k: int in faces.size():
				faces[k] = pose * faces[k]
			var forme: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
			forme.backface_collision = true
			forme.set_faces(faces)
			var corps: StaticBody3D = StaticBody3D.new()
			var collision: CollisionShape3D = CollisionShape3D.new()
			collision.shape = forme
			corps.add_child(collision)
			decor.add_child(corps)
			boite = pose * (noeud as MeshInstance3D).mesh.get_aabb()
	for enfant: Node in noeud.get_children():
		var autre: AABB = _solidifier(enfant, scene, pose, decor)
		if autre.size != Vector3.ZERO:
			boite = autre if boite.size == Vector3.ZERO else boite.merge(autre)
	return boite


## Des endroits à l'intérieur : un plafond, un sol, et de quoi se tenir.
static func _yeux(espace: PhysicsDirectSpaceState3D, boite: AABB) -> PackedVector3Array:
	var yeux: PackedVector3Array = []
	for x: int in ceili(boite.size.x / 0.6):
		for z: int in ceili(boite.size.z / 0.6):
			for y: float in range(0, maxi(1, roundi(boite.end.y / 9.0)) * 9, 9):
				for haut: float in [0.9, 1.62, 2.2]:
					var oeil: Vector3 = Vector3(boite.position.x + 0.3 + x * 0.6, y + haut, boite.position.z + 0.3 + z * 0.6)
					var libre: Callable = func(vers: Vector3) -> float:
						var choc: Dictionary = espace.intersect_ray(PhysicsRayQueryParameters3D.create(oeil, oeil + vers))
						return oeil.distance_to(choc["position"]) if not choc.is_empty() else INF
					if libre.call(Vector3.UP * 4.0) < 4.0 and libre.call(Vector3.DOWN * 4.0) > haut - 0.35 and libre.call(Vector3.DOWN * 4.0) < haut + 0.35 \
							and [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK].all(func(d: Vector3) -> bool: return libre.call(d * 0.2) > 0.2):
						yeux.append(oeil)
	return yeux


static func _visible(espace: PhysicsDirectSpaceState3D, yeux: PackedVector3Array, cas: Array) -> bool:
	var n: Vector3 = cas[2]
	for point: Vector3 in cas[1]:
		for oeil: Vector3 in yeux:
			if n.dot((oeil - point).normalized()) > 0.05 and espace.intersect_ray(PhysicsRayQueryParameters3D.create(oeil, point + n * 0.004)).is_empty():
				return true
	return false


## Les deux pièces en cause -> surface commune, quelques endroits, et la direction de la face.
static func chercher(scene: Node3D) -> Dictionary[String, Array]:
	var plans: Dictionary[Vector4i, Array] = {}
	_ranger(scene, scene, Transform3D.IDENTITY, plans)
	var trouves: Dictionary[String, Array] = {}
	for cle: Vector4i in plans:
		var ici: Array = plans[cle]
		for k: int in ici.size():
			for autre: Array in ici.slice(k + 1) + plans.get(cle + Vector4i(0, 0, 0, 1), []):
				_comparer(ici[k], autre, trouves)
	return trouves


static func _comparer(a: Array, b: Array, trouves: Dictionary[String, Array]) -> void:
	if a[3] == b[3] or absf(a[1] - b[1]) > ECART or not (a[4] as Rect2).intersects(b[4]):
		return
	var commun: float = 0.0
	var milieu: Vector2 = Vector2.ZERO
	for morceau: PackedVector2Array in Geometry2D.intersect_polygons(a[2], b[2]):
		var aire: float = 0.0
		for i: int in morceau.size():
			aire += morceau[i].cross(morceau[(i + 1) % morceau.size()])
			milieu += morceau[i] / morceau.size()
		commun += absf(aire) / 2.0
	if commun < SURFACE / 10.0:
		return
	var n: Vector3 = a[5]
	var total: Array = trouves.get_or_add("%s / %s, face %s" % [a[0], b[0], n.snappedf(0.1)], [0.0, [], n])
	total[0] += commun
	if (total[1] as Array).size() < 24:
		total[1].append(a[6] * milieu.x + a[7] * milieu.y + n * maxf(a[1], b[1]))


static func _ranger(noeud: Node, scene: Node3D, pose: Transform3D, plans: Dictionary[Vector4i, Array]) -> void:
	if noeud is Node3D and noeud != scene:
		pose *= (noeud as Node3D).transform
		if not (noeud as Node3D).visible:
			return
	if noeud is MeshInstance3D and (noeud as MeshInstance3D).mesh != null:
		var piece: MeshInstance3D = noeud
		for s: int in piece.mesh.get_surface_count():
			var matiere: Material = piece.get_active_material(s)
			if matiere is BaseMaterial3D and (matiere as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			_trier(piece, s, "%s#%d" % [scene.get_path_to(piece), s], str(matiere.get_instance_id() if matiere != null else 0), pose, plans)
	for enfant: Node in noeud.get_children():
		_ranger(enfant, scene, pose, plans)


static func _trier(piece: MeshInstance3D, s: int, nom: String, matiere: String, pose: Transform3D, plans: Dictionary[Vector4i, Array]) -> void:
	var tableau: Array = piece.mesh.surface_get_arrays(s)
	var points: PackedVector3Array = tableau[Mesh.ARRAY_VERTEX]
	var rangs: PackedInt32Array = tableau[Mesh.ARRAY_INDEX] if tableau[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	for k: int in range(0, rangs.size(), 3):
		var t: Array[Vector3] = [pose * points[rangs[k]], pose * points[rangs[k + 1]], pose * points[rangs[k + 2]]]
		var croix: Vector3 = (t[2] - t[0]).cross(t[1] - t[0])
		if croix.length() < SURFACE / 4.0:
			continue
		var n: Vector3 = croix.normalized()
		var u: Vector3 = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var v: Vector3 = n.cross(u)
		var plat: PackedVector2Array = []
		for p: Vector3 in t:
			plat.append(Vector2(p.dot(u), p.dot(v)))
		var cadre: Rect2 = Rect2(plat[0], Vector2.ZERO).expand(plat[1]).expand(plat[2])
		var d: float = n.dot(t[0])
		(plans.get_or_add(Vector4i(roundi(n.x * 40.0), roundi(n.y * 40.0), roundi(n.z * 40.0), floori(d / 0.002)), []) as Array).append(
			[nom, d, plat, matiere, cadre, n, u, v])
