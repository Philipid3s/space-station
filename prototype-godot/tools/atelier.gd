class_name Atelier
extends RefCounted
## Formes simples pour construire les modules : boîtes, dalles, murs percés, lampes, boutons.
## Toutes les pièces reçoivent leur collision. Unité : le mètre.

const JOUEUR: int = 4
## Couleur du texte des écrans : elle choisit aussi leur police.
const VERT_ECRAN: Color = Color(0.45, 1.0, 0.45)

var gabarit: Dictionary
var _matieres: Dictionary[String, Material] = {}


func _init(dimensions: Dictionary) -> void:
	gabarit = dimensions
	_metal("mur", Color(0.36, 0.37, 0.33), 0.25, 0.75, 0.35)
	_metal("sol", Color(0.20, 0.20, 0.19), 0.5, 0.6, 0.6)
	_metal("plafond", Color(0.17, 0.18, 0.17), 0.3, 0.8, 0.35)
	_metal("machine", Color(0.44, 0.42, 0.34), 0.35, 0.6, 0.5)
	_metal("tuyau", Color(0.33, 0.22, 0.15), 0.7, 0.5, 1.5)
	_metal("inox", Color(0.55, 0.56, 0.55), 0.85, 0.35, 0.8)
	_metal("sombre", Color(0.09, 0.09, 0.09), 0.4, 0.6, 0.8)
	_metal("jaune", Color(0.75, 0.52, 0.06), 0.1, 0.7, 0.8)
	_metal("bleu", Color(0.10, 0.26, 0.42), 0.2, 0.6, 1.0)
	_metal("bleu_vif", Color(0.10, 0.42, 0.85), 0.1, 0.7, 0.8)
	_metal("faience", Color(0.62, 0.62, 0.56), 0.0, 0.35, 0.8)
	_metal("matelas", Color(0.45, 0.43, 0.36), 0.0, 0.9, 1.2)
	_metal("pate", Color(0.36, 0.42, 0.16), 0.0, 0.7, 4.0)
	_metal("jus", Color(0.20, 0.62, 0.30), 0.0, 0.3, 4.0)
	_metal("couverture", Color(0.34, 0.13, 0.09), 0.0, 0.95, 1.6)
	_metal("miroir", Color(0.50, 0.55, 0.53), 0.9, 0.22, 1.2)
	_metal("rouge", Color(0.60, 0.10, 0.06), 0.1, 0.7, 0.8)
	_vitre("vitre", Color(0.55, 0.75, 0.70, 0.16))
	_vitre("eau", Color(0.45, 0.65, 0.75, 0.5))
	_lumineux("neon_blanc", Color(0.85, 0.95, 1.0), 3.0)
	_lumineux("neon_chaud", Color(1.0, 0.72, 0.38), 3.0)
	_lumineux("algues", Color(0.10, 0.42, 0.12), 0.45)
	_lumineux("cherenkov", Color(0.25, 0.6, 1.0), 1.6)
	_lumineux("voyant_vert", Color(0.2, 1.0, 0.3), 2.0)
	_lumineux("voyant_orange", Color(1.0, 0.5, 0.05), 2.0)
	_lumineux("voyant_rouge", Color(1.0, 0.15, 0.08), 2.0)
	_lumineux("ecran", Color(0.25, 0.9, 0.35), 0.8)


func matiere(nom: String) -> Material:
	return _matieres[nom]


func _metal(nom: String, couleur: Color, metal: float, rugosite: float, echelle: float) -> void:
	var bruit: FastNoiseLite = FastNoiseLite.new()
	bruit.frequency = 0.012
	bruit.fractal_octaves = 6
	bruit.fractal_gain = 0.62
	var rampe: Gradient = Gradient.new()
	rampe.colors = PackedColorArray([couleur * 0.68, couleur])
	rampe.offsets = PackedFloat32Array([0.15, 0.8])
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.noise = bruit
	texture.color_ramp = rampe
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = texture
	m.metallic = metal
	m.roughness = rugosite
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * echelle
	_matieres[nom] = m


func _vitre(nom: String, couleur: Color) -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = couleur
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.2
	m.roughness = 0.12
	_matieres[nom] = m


func _lumineux(nom: String, couleur: Color, force: float) -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = couleur * 0.5
	m.emission_enabled = true
	m.emission = couleur
	m.emission_energy_multiplier = force
	_matieres[nom] = m


func boite(parent: Node3D, nom: String, taille: Vector3, position: Vector3, mat: String,
		solide: bool = true) -> Node3D:
	var forme: BoxMesh = BoxMesh.new()
	forme.size = taille
	var collision: BoxShape3D = BoxShape3D.new()
	collision.size = taille
	return _piece(parent, nom, forme, collision if solide else null, position, mat)


func cylindre(parent: Node3D, nom: String, rayon: float, hauteur: float, position: Vector3, mat: String,
		solide: bool = true) -> Node3D:
	var forme: CylinderMesh = CylinderMesh.new()
	forme.top_radius = rayon
	forme.bottom_radius = rayon
	forme.height = hauteur
	forme.radial_segments = 24
	var collision: CylinderShape3D = CylinderShape3D.new()
	collision.radius = rayon
	collision.height = hauteur
	return _piece(parent, nom, forme, collision if solide else null, position, mat)


func _piece(parent: Node3D, nom: String, forme: Mesh, collision: Shape3D, position: Vector3, mat: String) -> Node3D:
	var image: MeshInstance3D = MeshInstance3D.new()
	image.mesh = forme
	image.material_override = matiere(mat)
	if collision == null:
		image.name = nom
		image.position = position
		parent.add_child(image, true)
		return image
	var corps: StaticBody3D = StaticBody3D.new()
	corps.name = nom
	corps.position = position
	corps.collision_mask = 0
	parent.add_child(corps, true)
	image.name = "Forme"
	corps.add_child(image)
	_ajouter_collision(corps, collision)
	return corps


func _ajouter_collision(corps: Node3D, forme: Shape3D, position: Vector3 = Vector3.ZERO) -> void:
	var noeud: CollisionShape3D = CollisionShape3D.new()
	noeud.shape = forme
	noeud.position = position
	noeud.name = "Collision"
	corps.add_child(noeud, true)


## Dalle horizontale suivant un contour, percée de trous rectangulaires. « y » est sa face haute.
func dalle(parent: Node3D, nom: String, contour: PackedVector2Array, trous: Array[Rect2], y: float,
		epaisseur: float, mat: String) -> void:
	# On coupe en deux au milieu de chaque trou : aucun morceau n'a alors de trou intérieur.
	var morceaux: Array[PackedVector2Array] = [contour]
	for trou: Rect2 in trous:
		var milieu: float = trou.get_center().x
		var suite: Array[PackedVector2Array] = []
		for morceau: PackedVector2Array in morceaux:
			for cote: Rect2 in [Rect2(milieu - 100, -100, 100, 200), Rect2(milieu, -100, 100, 200)]:
				for moitie: PackedVector2Array in Geometry2D.intersect_polygons(morceau, _rectangle(cote)):
					suite.append_array(Geometry2D.clip_polygons(moitie, _rectangle(trou)))
		morceaux = suite
	var corps: StaticBody3D = StaticBody3D.new()
	corps.name = nom
	corps.collision_mask = 0
	parent.add_child(corps, true)
	var outil: SurfaceTool = SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	for morceau: PackedVector2Array in morceaux:
		_prisme(outil, morceau, y - epaisseur, y)
		for convexe: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(morceau):
			var points: PackedVector3Array = []
			for p: Vector2 in convexe:
				points.append(Vector3(p.x, y, p.y))
				points.append(Vector3(p.x, y - epaisseur, p.y))
			var forme: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
			forme.points = points
			_ajouter_collision(corps, forme)
	var image: MeshInstance3D = MeshInstance3D.new()
	image.name = "Forme"
	image.mesh = outil.commit()
	image.material_override = matiere(mat)
	corps.add_child(image)


func _rectangle(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _prisme(outil: SurfaceTool, points: PackedVector2Array, bas: float, haut: float) -> void:
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	for i: int in range(0, triangles.size(), 3):
		var a: Vector2 = points[triangles[i]]
		var b: Vector2 = points[triangles[i + 1]]
		var c: Vector2 = points[triangles[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var echange: Vector2 = b
			b = c
			c = echange
		_triangle(outil, Vector3.UP, [Vector3(a.x, haut, a.y), Vector3(b.x, haut, b.y), Vector3(c.x, haut, c.y)])
		_triangle(outil, Vector3.DOWN, [Vector3(a.x, bas, a.y), Vector3(c.x, bas, c.y), Vector3(b.x, bas, b.y)])
	var sens: float = 1.0 if not Geometry2D.is_polygon_clockwise(points) else -1.0
	for i: int in points.size():
		var p: Vector2 = points[i]
		var q: Vector2 = points[(i + 1) % points.size()]
		var n: Vector2 = (q - p).normalized().rotated(-PI / 2.0) * sens
		var normale: Vector3 = Vector3(n.x, 0, n.y)
		var coins: Array[Vector3] = [Vector3(p.x, bas, p.y), Vector3(q.x, bas, q.y), Vector3(q.x, haut, q.y), Vector3(p.x, haut, p.y)]
		_triangle(outil, normale, [coins[0], coins[1], coins[2]])
		_triangle(outil, normale, [coins[0], coins[2], coins[3]])


## Ajoute un triangle visible du côté de sa normale, quel que soit l'ordre des points reçus.
func _triangle(outil: SurfaceTool, normale: Vector3, points: Array[Vector3]) -> void:
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(normale) > 0.0:
		points = [points[0], points[2], points[1]]
	for p: Vector3 in points:
		outil.set_normal(normale)
		outil.add_vertex(p)


## Mur le long du côté a-b d'un contour, posé du côté intérieur, avec ou sans passage au milieu.
func mur(parent: Node3D, nom: String, a: Vector2, b: Vector2, y: float, perce: bool) -> void:
	var longueur: float = a.distance_to(b)
	var e: float = gabarit["mur"]
	var h: float = gabarit["hauteur"]
	var sortie: Vector2 = (b - a).normalized().rotated(-PI / 2.0)
	var milieu: Vector2 = (a + b) / 2.0
	# Repère du mur : x le long du mur, -z vers l'extérieur.
	var repere: Node3D = Node3D.new()
	repere.name = nom
	repere.transform = Transform3D(Basis.looking_at(Vector3(sortie.x, 0, sortie.y)), Vector3(milieu.x, y, milieu.y))
	parent.add_child(repere, true)
	if not perce:
		boite(repere, "Plein", Vector3(longueur, h, e), Vector3(0, h / 2, e / 2), "mur")
		return
	var pl: float = gabarit["passage_largeur"]
	var ph: float = gabarit["passage_hauteur"]
	var reste: float = (longueur - pl) / 2.0
	# Le cadre dépasse du mur de tous les côtés visibles : deux faces au même endroit clignoteraient.
	var zc: float = (e + 0.07) / 2.0
	var ec: float = e + 0.05
	for s: int in [-1, 1]:
		boite(repere, "Cote", Vector3(reste, h, e), Vector3(s * (pl + reste) / 2.0, h / 2, e / 2), "mur")
		boite(repere, "Montant", Vector3(0.14, ph, ec), Vector3(s * (pl / 2 + 0.05), ph / 2, zc), "jaune", false)
	boite(repere, "Linteau", Vector3(pl, h - ph, e), Vector3(0, (h + ph) / 2, e / 2), "mur")
	boite(repere, "Traverse", Vector3(pl + 0.24, 0.14, ec), Vector3(0, ph + 0.05, zc), "jaune", false)


## Coque d'un module : sol, plafond, murs percés aux raccords et repères des raccords. « sortie » : côté
## percé vers l'espace.
func coque(racine: Node3D, definition: Dictionary) -> void:
	var points: PackedVector2Array = PlanStation.contour(definition)
	var cotes: Dictionary[String, int] = PlanStation.cotes_raccords(definition)
	var h: float = gabarit["hauteur"]
	dalle(racine, "Sol", points, [], 0.0, gabarit["dalle"], "sol")
	dalle(racine, "Plafond", points, [], h + float(gabarit["dalle"]), gabarit["dalle"], "plafond")
	for i: int in points.size():
		mur(racine, "Mur_%d" % i, points[i], points[(i + 1) % points.size()], 0.0,
			i in cotes.values() or i == int(definition.get("sortie", -1)))
	reperes(racine, definition)


func reperes(racine: Node3D, definition: Dictionary) -> void:
	var raccords: Dictionary[String, Transform3D] = PlanStation.raccords(definition)
	for nom: String in raccords:
		var repere: Marker3D = Marker3D.new()
		repere.name = "Raccord_" + nom
		repere.transform = raccords[nom]
		racine.add_child(repere)


## Tube au plafond avec sa lumière.
func neon(parent: Node3D, position: Vector3, couleur: Color, force: float, portee: float, tube: String,
		ombre: bool = false, tourne: bool = false) -> void:
	var taille: Vector3 = Vector3(0.12, 0.06, 1.3) if tourne else Vector3(1.3, 0.06, 0.12)
	for image: Node3D in [
			boite(parent, "Boitier", taille + Vector3(0.12, 0.02, 0.12), position + Vector3.UP * 0.05, "sombre", false),
			boite(parent, "Tube", taille, position, tube, false)]:
		(image as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lampe: OmniLight3D = OmniLight3D.new()
	lampe.name = "Lampe"
	lampe.position = position + Vector3.DOWN * 0.25
	lampe.light_color = couleur
	lampe.light_energy = force
	lampe.omni_range = portee
	lampe.shadow_enabled = ombre
	parent.add_child(lampe, true)


## Lampe de secours rouge, sous un plafond à la hauteur donnée.
func secours(parent: Node3D, position: Vector3, portee: float = 7.0) -> void:
	var lampe: LampeSecours = LampeSecours.new()
	lampe.name = "Secours"
	lampe.position = position
	parent.add_child(lampe, true)
	boite(lampe, "Socle", Vector3(0.26, 0.06, 0.26), Vector3(0, -0.03, 0), "sombre", false)
	var ampoule: MeshInstance3D = cylindre(lampe, "Ampoule", 0.08, 0.12, Vector3(0, -0.12, 0), "voyant_rouge", false)
	ampoule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lumiere: OmniLight3D = OmniLight3D.new()
	lumiere.name = "Lampe"
	lumiere.position = Vector3(0, -0.35, 0)
	lumiere.light_color = Color(1.0, 0.10, 0.05)
	lumiere.omni_range = portee
	lumiere.visible = false
	lampe.add_child(lumiere)


func texte(parent: Node3D, nom: String, contenu: String, pose: Transform3D, taille: float, couleur: Color) -> Label3D:
	var label: Label3D = Label3D.new()
	label.name = nom
	label.text = contenu
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = taille / 64.0
	if couleur == VERT_ECRAN:
		# Les écrans ont une police en carrés, haute de 11 points.
		label.font = load("res://assets/polices/ecran.fnt")
		label.font_size = 66
		label.line_spacing = 20.0
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.modulate = couleur
	label.shaded = true
	# De dos, il se lirait à l'envers à travers les cuves.
	label.double_sided = false
	label.transform = pose
	parent.add_child(label, true)
	return label


## Anneau vertical, face à +Z, sans collision.
func anneau(parent: Node3D, nom: String, interieur: float, exterieur: float, mat: String) -> Node3D:
	var forme: TorusMesh = TorusMesh.new()
	forme.inner_radius = interieur
	forme.outer_radius = exterieur
	forme.rings = 32
	forme.ring_segments = 12
	var image: Node3D = _piece(parent, nom, forme, null, Vector3.ZERO, mat)
	image.rotation.x = PI / 2.0
	return image


## Zone utilisable sans forme visible, à habiller avec d'autres pièces.
func commande(parent: Node3D, nom: String, pose: Transform3D, forme: Shape3D) -> Interactif:
	var corps: Interactif = Interactif.new()
	corps.name = nom
	corps.transform = pose
	parent.add_child(corps)
	_ajouter_collision(corps, forme)
	return corps


## Voyant à trois couleurs. À poser dans un Interactif, pour qu'il reste visible sans courant.
func voyant(parent: Node3D, position: Vector3) -> void:
	var v: Voyant = Voyant.new()
	v.name = "Voyant"
	var forme: BoxMesh = BoxMesh.new()
	forme.size = Vector3(0.08, 0.08, 0.08)
	v.mesh = forme
	v.position = position
	v.vert = matiere("voyant_vert")
	v.orange = matiere("voyant_orange")
	v.rouge = matiere("voyant_rouge")
	v.material_override = v.orange
	parent.add_child(v)


func son(parent: Node3D, nom: String, position: Vector3, volume: float) -> void:
	var lecteur: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	lecteur.name = nom
	lecteur.position = position
	lecteur.volume_db = volume
	lecteur.max_distance = 14.0
	parent.add_child(lecteur)


## Conduite qui suit ces points, avec un coude à chacun. Sans collision. L'eau passe dans « tuyau »,
## l'oxygène dans « inox ».
func conduite(parent: Node3D, points: Array[Vector3], mat: String = "tuyau") -> void:
	for i: int in points.size():
		var coude: SphereMesh = SphereMesh.new()
		coude.radius = 0.06
		coude.height = 0.12
		coude.radial_segments = 12
		coude.rings = 6
		_piece(parent, "Coude", coude, null, points[i], mat)
		if i == 0:
			continue
		var bas: Vector3 = points[i - 1] if points[i - 1].y <= points[i].y else points[i]
		var haut: Vector3 = points[i] if points[i - 1].y <= points[i].y else points[i - 1]
		var troncon: Node3D = cylindre(parent, "Conduite", 0.05, bas.distance_to(haut), (bas + haut) / 2.0, mat, false)
		troncon.quaternion = Quaternion(Vector3.UP, bas.direction_to(haut))


## Radiateur à eau, plaqué contre le mur du repère « appui », centré à cette distance.
func radiateur(appui: Node3D, x: float) -> void:
	for k: int in 6:
		boite(appui, "Ailette", Vector3(0.09, 0.6, 0.12), Vector3(x - 0.3 + k * 0.12, 0.48, 0.1), "machine", false)
	for y: float in [0.24, 0.72]:
		boite(appui, "Barre", Vector3(0.74, 0.05, 0.06), Vector3(x, y, 0.1), "tuyau", false)


## Tuyau vertical plaqué contre un mur, avec un raccord qui peut fuir. « appui » : repère au sol
## contre le mur, +Z vers la pièce. « flaque » : son centre, dans ce repère.
func point_fuite(appui: Node3D, centre_flaque: Vector3 = Vector3(0, 0.006, 0.8), rayon_flaque: float = 0.75) -> void:
	var p: PointFuite = PointFuite.new()
	p.name = "Point_fuite"
	appui.add_child(p)
	cylindre(p, "Tuyau", 0.05, gabarit["hauteur"], Vector3(0, float(gabarit["hauteur"]) / 2.0, 0.08), "tuyau", false)
	cylindre(p, "Raccord", 0.085, 0.18, Vector3(0, 1.2, 0.08), "bleu", false)
	var forme: BoxShape3D = BoxShape3D.new()
	forme.size = Vector3(0.45, 0.6, 0.3)
	commande(p, "Commande", Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0.16)), forme)
	var goutte: SphereMesh = SphereMesh.new()
	goutte.radius = 0.018
	goutte.height = 0.036
	goutte.radial_segments = 6
	goutte.rings = 3
	goutte.material = matiere("eau")
	var jet: CPUParticles3D = CPUParticles3D.new()
	jet.name = "Jet"
	jet.position = Vector3(0, 1.2, 0.16)
	jet.mesh = goutte
	jet.emitting = false
	jet.amount = 120
	jet.lifetime = 0.6
	jet.direction = Vector3(0, 0.25, 1)
	jet.spread = 14.0
	jet.initial_velocity_min = 1.4
	jet.initial_velocity_max = 2.4
	p.add_child(jet)
	var flaque: Node3D = Node3D.new()
	flaque.name = "Flaque"
	flaque.position = centre_flaque
	flaque.visible = false
	p.add_child(flaque)
	cylindre(flaque, "Eau", rayon_flaque, 0.008, Vector3.ZERO, "eau", false)
	son(p, "Son", Vector3(0, 1.2, 0.2), 0.0)


## Verre de jus protéiné, posé à l'origine du nœud rendu.
func verre(parent: Node3D, nom: String, position: Vector3) -> Node3D:
	var p: Node3D = Node3D.new()
	p.name = nom
	p.position = position
	parent.add_child(p, true)
	cylindre(p, "Verre", 0.05, 0.16, Vector3(0, 0.08, 0), "vitre", false)
	cylindre(p, "Jus", 0.043, 0.12, Vector3(0, 0.065, 0), "jus", false)
	return p


## Assiette de pâte, posée à l'origine du nœud rendu.
func portion(parent: Node3D, nom: String, position: Vector3) -> Node3D:
	var p: Node3D = Node3D.new()
	p.name = nom
	p.position = position
	parent.add_child(p, true)
	cylindre(p, "Assiette", 0.12, 0.02, Vector3(0, 0.01, 0), "inox", false)
	cylindre(p, "Pate", 0.08, 0.05, Vector3(0, 0.045, 0), "pate", false)
	return p


## Bouton mural. Sa face utile regarde +Z dans le repère donné.
func bouton(parent: Node3D, nom: String, pose: Transform3D, mat: String, libelle: String = "") -> Interactif:
	var corps: Interactif = Interactif.new()
	corps.name = nom
	corps.transform = pose
	corps.libelle = libelle
	parent.add_child(corps)
	boite(corps, "Boitier", Vector3(0.2, 0.28, 0.08), Vector3.ZERO, "machine", false)
	boite(corps, "Touche", Vector3(0.09, 0.09, 0.04), Vector3(0, 0, 0.05), mat, false)
	var forme: BoxShape3D = BoxShape3D.new()
	forme.size = Vector3(0.28, 0.36, 0.16)
	_ajouter_collision(corps, forme)
	return corps


func mobile(parent: Node3D, nom: String, position: Vector3) -> AnimatableBody3D:
	var corps: AnimatableBody3D = AnimatableBody3D.new()
	corps.name = nom
	corps.position = position
	corps.collision_mask = 0
	parent.add_child(corps)
	return corps


## Ajoute une boîte solide à un corps mobile.
func plaque(corps: AnimatableBody3D, nom: String, taille: Vector3, position: Vector3, mat: String) -> void:
	boite(corps, nom, taille, position, mat, false)
	var forme: BoxShape3D = BoxShape3D.new()
	forme.size = taille
	_ajouter_collision(corps, forme, position)


## Zone qui détecte le joueur.
func zone(parent: Node3D, nom: String, taille: Vector3, position: Vector3) -> Area3D:
	var aire: Area3D = Area3D.new()
	aire.name = nom
	aire.position = position
	aire.collision_layer = 0
	aire.collision_mask = JOUEUR
	parent.add_child(aire)
	var forme: BoxShape3D = BoxShape3D.new()
	forme.size = taille
	_ajouter_collision(aire, forme)
	return aire
