class_name Ciel
extends Node3D
## Montre ce qui entoure la station : la géante gazeuse, ses anneaux, de vrais blocs de glace en dérive, et le
## soleil dont la lumière entre par les vitres. Les règles sont dans Orbite, les réglages dans data/espace.json.
##
## Rien n'est dessiné tant que le joueur ne peut pas voir dehors : voir Veille.

const FICHIER: String = "res://data/espace.json"
const BLOCS: String = "res://shaders/blocs.gdshader"

var orbite: Orbite

var _station: Station
var _regles: Dictionary
var _planete: MeshInstance3D
var _peinture: ShaderMaterial
var _glace: ShaderMaterial = ShaderMaterial.new()
var _soleil: DirectionalLight3D = DirectionalLight3D.new()
## Milieu de chaque ouverture vers l'espace, dans la station.
var _ouvertures: PackedVector3Array = []


func _init(station: Station) -> void:
	name = "Ciel"
	_station = station
	_regles = Reglages.charger(FICHIER)
	orbite = Orbite.new(_regles)


func _ready() -> void:
	_planete = _station.get_node("Espace")
	_peinture = _planete.material_override
	_peinture.set_shader_parameter("planete", orbite.planete)
	_peinture.set_shader_parameter("axe", orbite.axe)
	_peinture.set_shader_parameter("distance_planete", float(_regles["planete"]["distance"]))
	_semer()
	var fiche: Dictionary = _regles["soleil"]
	_soleil.name = "Soleil"
	_soleil.light_color = Color(fiche["couleur"][0], fiche["couleur"][1], fiche["couleur"][2])
	_soleil.light_volumetric_fog_energy = fiche["brume"]
	_soleil.shadow_enabled = true
	# Peu de décalage : sinon la lumière passe par les angles des murs.
	_soleil.shadow_bias = 0.03
	_soleil.shadow_normal_bias = 0.4
	_soleil.shadow_blur = 2.5
	_soleil.directional_shadow_split_1 = 0.45
	_soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_soleil.directional_shadow_max_distance = fiche["ombres"]
	add_child(_soleil)
	for id: String in _station.plan.pieces:
		equiper(id)
	_montrer(false)


## Relève les ouvertures d'un module : une baie vitrée (« fenetre ») ou un côté ouvert (« sortie »).
func equiper(id: String) -> void:
	var definition: Dictionary = _station.plan.pieces[id]
	var cotes: Array = [definition["sortie"]] if definition.has("sortie") else []
	if definition.has("fenetre"):
		cotes.append(definition["fenetre"]["cote"])
	var coins: PackedVector2Array = PlanStation.contour(definition)
	for cote: float in cotes:
		var milieu: Vector2 = (coins[int(cote)] + coins[(int(cote) + 1) % coins.size()]) / 2.0
		_ouvertures.append(_station.plan.poses[id] * Vector3(milieu.x, 1.6, milieu.y))


func avancer(delta: float) -> void:
	orbite.avancer(_station.simulation.heures(delta))


## Vrai si le joueur peut voir dehors.
func visible_du_joueur() -> bool:
	return _planete.visible


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var yeux: Transform3D = camera.global_transform
	var dehors: bool = false
	for ouverture: Vector3 in _ouvertures:
		dehors = dehors or Veille.visible_de(yeux, ouverture, "portee_dehors")
	_montrer(dehors or _station.plan.piece_au_point(yeux.origin) == "")
	if not _planete.visible:
		return
	var vers: Vector3 = orbite.soleil()
	var force: float = orbite.lumiere()
	_peinture.set_shader_parameter("soleil", vers)
	_peinture.set_shader_parameter("rotation", orbite.rotation())
	_glace.set_shader_parameter("soleil", vers)
	_glace.set_shader_parameter("lumiere", force)
	_soleil.visible = force > 0.0
	_soleil.light_energy = float(_regles["soleil"]["force"]) * force
	_soleil.look_at_from_position(Vector3.ZERO, -vers, Vector3.UP if absf(vers.y) < 0.95 else Vector3.RIGHT)


func _montrer(oui: bool) -> void:
	_planete.visible = oui
	visible = oui


# --- Blocs de glace ---

## Toujours les mêmes blocs, dans le plan des anneaux, sous la station.
func _semer() -> void:
	var regles: Dictionary = _regles["blocs"]
	var grain: NoiseTexture2D = NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	grain.generate_mipmaps = true
	var bruit: FastNoiseLite = FastNoiseLite.new()
	bruit.frequency = 0.02
	grain.noise = bruit
	var est: Vector3 = orbite.axe.cross(Vector3.FORWARD).normalized()
	var nord: Vector3 = est.cross(orbite.axe)
	_glace.shader = load(BLOCS)
	_glace.set_shader_parameter("grain", grain)
	_glace.set_shader_parameter("planete", orbite.planete)
	# Les blocs suivent leur orbite, à angle droit de la planète.
	_glace.set_shader_parameter("route", orbite.axe.cross(orbite.planete).normalized())
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 4
	for sorte: Dictionary in regles["sortes"]:
		var loin: float = sorte["distances"][1]
		for forme: int in int(regles["formes"]):
			var essaim: MultiMesh = MultiMesh.new()
			essaim.transform_format = MultiMesh.TRANSFORM_3D
			essaim.use_custom_data = true
			essaim.mesh = _bloc(forme + 1, int(sorte["detail"]))
			essaim.instance_count = floori(float(sorte["nombre"]) / float(regles["formes"]))
			for i: int in essaim.instance_count:
				# Autant de blocs par mètre carré partout.
				var part: float = pow(float(sorte["distances"][0]) / loin, 2.0)
				var rayon: float = sqrt(hasard.randf_range(part, 1.0)) * loin
				var angle: float = hasard.randf() * TAU
				var place: Vector3 = (est * cos(angle) + nord * sin(angle)) * rayon
				place -= orbite.axe * maxf(20.0, hasard.randfn(regles["sous"][0], regles["sous"][1]))
				var taille: float = lerpf(sorte["tailles"][0], sorte["tailles"][1], pow(hasard.randf(), 4.0))
				var tourne: Basis = Basis(Vector3(hasard.randfn(), hasard.randfn(), hasard.randfn()).normalized(), hasard.randf() * TAU)
				essaim.set_instance_transform(i, Transform3D(tourne.scaled(Vector3.ONE * taille), place))
				# Teinte, vitesse sur l'orbite, vitesse de rotation sur lui-même, et portée de sa sorte.
				essaim.set_instance_custom_data(i, Color(hasard.randf(), hasard.randf_range(-1.0, 1.0) * float(regles["derive"]),
					hasard.randf_range(-0.08, 0.08) / maxf(1.0, taille * 0.4), loin))
			var blocs: MultiMeshInstance3D = MultiMeshInstance3D.new()
			blocs.multimesh = essaim
			blocs.material_override = _glace
			blocs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			blocs.custom_aabb = AABB(-Vector3.ONE * loin * 1.1, Vector3.ONE * loin * 2.2)
			add_child(blocs)


## Un bloc cabossé d'environ un mètre de rayon.
func _bloc(graine: int, detail: int) -> ArrayMesh:
	var boule: SphereMesh = SphereMesh.new()
	boule.radial_segments = detail
	boule.rings = floori(detail / 2.0)
	var tableau: Array = boule.get_mesh_arrays()
	var bosses: FastNoiseLite = FastNoiseLite.new()
	bosses.seed = graine
	bosses.frequency = 0.75
	bosses.fractal_octaves = 4
	var points: PackedVector3Array = tableau[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		var sens: Vector3 = points[i].normalized()
		points[i] = sens * (0.85 + 0.6 * bosses.get_noise_3dv(sens)) * Vector3(1.0, 0.68, 0.84)
	tableau[Mesh.ARRAY_VERTEX] = points
	var maille: ArrayMesh = ArrayMesh.new()
	maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableau)
	var facettes: SurfaceTool = SurfaceTool.new()
	facettes.create_from(maille, 0)
	facettes.generate_normals()
	return facettes.commit()
