class_name IntrusVue
extends Node3D
## Montre le blob : une masse de gelée par amas, collée au sol ou au mur. Les règles sont dans Intrus.

const MATIERE: String = "res://shaders/blob.gdshader"

var _intrus: Intrus
## Pièce -> normale de la surface sous chaque point.
var _normales: Dictionary[String, PackedVector3Array] = {}
var _masses: Dictionary[int, Node3D] = {}
var _forme: SphereMesh = SphereMesh.new()
var _lueur: OmniLight3D = OmniLight3D.new()
var _son: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
## Amas touchés par le feu -> chaleur, de 0 à 1.
var _chauds: Dictionary[int, float] = {}
## Faux : rien ne pousse sur les murs.
var _murs: bool = true


func _init(intrus: Intrus) -> void:
	_intrus = intrus
	name = "Intrus"
	_forme.radius = 1.0
	_forme.height = 2.0
	_forme.radial_segments = 28
	_forme.rings = 14
	var matiere: ShaderMaterial = ShaderMaterial.new()
	matiere.shader = load(MATIERE)
	_forme.material = matiere
	_lueur.light_color = Color(0.4, 1.0, 0.25)
	_lueur.light_energy = 0.35
	_lueur.omni_range = 4.5
	_lueur.visible = false
	add_child(_lueur)
	_son.stream = Sons.gargouillis()
	_son.max_distance = 16.0
	add_child(_son)


## Relève où un amas peut pousser dans une pièce : au sol, sur les meubles bas et sur les murs. À appeler
## pendant une étape de physique. « portee » : celle du jet qui en vient à bout ; ce qu'aucun jet n'atteindrait,
## derrière un meuble ou une vitre, est laissé de côté.
func relever(id: String, plan: PlanStation, pas: float, portee: float) -> void:
	var espace: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var points: PackedVector3Array = []
	var normales: PackedVector3Array = []
	# Un peu de désordre, toujours le même : rangés au cordeau, les amas feraient du carrelage.
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 17
	var viser: Callable = func(de: Vector3, vers: Vector3) -> void:
		var axe: Vector3 = (vers - de).normalized()
		var ecart: Vector3 = Vector3(hasard.randf_range(-0.16, 0.16), hasard.randf_range(-0.16, 0.16), hasard.randf_range(-0.16, 0.16))
		ecart -= axe * ecart.dot(axe)
		de += ecart
		vers += ecart
		var choc: Dictionary = espace.intersect_ray(PhysicsRayQueryParameters3D.create(de, vers, 1))
		if not choc.is_empty() and choc["collider"] is StaticBody3D and (choc["normal"] as Vector3).length() > 0.5:
			points.append(choc["position"])
			normales.append(choc["normal"])
	var pose: Transform3D = plan.poses[id]
	var contour: PackedVector2Array = PlanStation.interieur(plan.pieces[id])
	var dedans: PackedVector2Array = Geometry2D.offset_polygon(contour, -0.45, Geometry2D.JOIN_MITER)[0]
	var zone: Rect2 = Rect2(contour[0], Vector2.ZERO)
	for coin: Vector2 in contour:
		zone = zone.expand(coin)
	for x: int in ceili(zone.size.x / pas) + 1:
		for z: int in ceili(zone.size.y / pas) + 1:
			var ici: Vector2 = zone.position + Vector2(x, z) * pas
			if Geometry2D.is_point_in_polygon(ici, dedans):
				viser.call(pose * Vector3(ici.x, 1.3, ici.y), pose * Vector3(ici.x, -0.1, ici.y))
	for k: int in dedans.size() if _murs else 0:
		var a: Vector2 = dedans[k]
		var b: Vector2 = dedans[(k + 1) % dedans.size()]
		var dehors: Vector2 = (b - a).normalized().rotated(-PI / 2.0)
		for i: int in floori(a.distance_to(b) / pas):
			var pied: Vector2 = a + (b - a).normalized() * pas * (i + 0.5)
			for haut: float in [0.7, 1.4, 2.1]:
				viser.call(pose * Vector3(pied.x, haut, pied.y), pose * Vector3(pied.x + dehors.x * 0.5, haut, pied.y + dehors.y * 0.5))
	var yeux: PackedVector3Array = Portee.yeux(espace, pose, dedans)
	var points_utiles: PackedVector3Array = []
	var normales_utiles: PackedVector3Array = []
	for i: int in points.size():
		if Portee.atteint(espace, points[i], yeux, portee - 0.3):
			points_utiles.append(points[i])
			normales_utiles.append(normales[i])
	_normales[id] = normales_utiles
	_intrus.exposer(id, points_utiles)


## Le feu touche ces amas.
func chauffer(rangs: Array[int]) -> void:
	for rang: int in rangs:
		_chauds[rang] = 1.0


func _process(delta: float) -> void:
	for rang: int in _masses.keys():
		if not _intrus.amas.has(rang):
			_masses[rang].queue_free()
			_masses.erase(rang)
			_chauds.erase(rang)
	var la: bool = _intrus.piece != ""
	_lueur.visible = la
	if la != _son.playing:
		_son.playing = la
	if not la:
		return
	var centre: Vector3 = Vector3.ZERO
	for rang: int in _intrus.amas:
		centre += _intrus.position(rang) / _intrus.amas.size()
		if not _masses.has(rang):
			_masses[rang] = _pousser(rang)
		_habiller(rang, delta)
	_lueur.global_position = centre + Vector3.UP * 0.8
	_son.global_position = centre


## Grosseur et couleur d'un amas, à chaque image.
func _habiller(rang: int, delta: float) -> void:
	_chauds[rang] = move_toward(_chauds.get(rang, 0.0), 0.0, delta * 2.0)
	(_masses[rang] as MeshInstance3D).set_instance_shader_parameter("chaleur", _chauds[rang])
	var rayon: float = _intrus.rayon(rang)
	_masses[rang].scale = _masses[rang].scale.lerp(Vector3(rayon, rayon * (0.45 + 0.25 * fposmod(rang * 0.37, 1.0)), rayon), 1.0 - exp(-delta * 4.0))


func _pousser(rang: int) -> Node3D:
	var masse: MeshInstance3D = MeshInstance3D.new()
	masse.mesh = _forme
	var normale: Vector3 = _normales[_intrus.piece][rang]
	var cote: Vector3 = normale.cross(Vector3.RIGHT if absf(normale.x) < 0.8 else Vector3.UP).normalized()
	add_child(masse)
	masse.global_transform = Transform3D(Basis(cote, normale, cote.cross(normale)), _intrus.position(rang))
	masse.scale = Vector3.ONE * 0.02
	masse.set_instance_shader_parameter("decalage", rang * 1.7)
	return masse
