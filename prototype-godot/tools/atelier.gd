class_name Atelier
extends RefCounted
## Formes simples pour construire les modules : boîtes, dalles, murs percés, lampes, boutons.
## Toutes les pièces reçoivent leur collision. Unité : le mètre.

const JOUEUR: int = 4
## Couleur du texte des écrans : elle choisit aussi leur police.
const VERT_ECRAN: Color = Color(0.45, 1.0, 0.45)

## Côté du carré que couvre chaque image de tools/toles.gd, en mètres.
const TOLES: Dictionary[String, float] = {"mur": 3.0, "plafond": 3.0, "sol": 1.5, "machine": 1.2}

## Plaques carrées des murs, au cadre en creux, dessinées par tools/toles.gd : une au milieu de chaque mur, puis une tous
## les 3 m. Hauteur de leur milieu, et largeur d'un oiseau qui tient dans leur cadre.
const PLAQUE_HAUTEUR: float = 1.91
const OISEAU: float = 0.64
## Plaques hautes, de part et d'autre de chaque plaque carrée : écart entre leurs milieux, et hauteur du leur.
const HAUTE_ECART: float = 1.0
const HAUTE_HAUTEUR: float = 1.46

var gabarit: Dictionary
var _matieres: Dictionary[String, Material] = {}
## Les pièces au métal usé, et leurs matières déjà faites.
var _usure: Dictionary = Reglages.charger("res://data/ambiance.json")["metal_use"]
var _usees: Dictionary[String, ShaderMaterial] = {}
var _grain_use: NoiseTexture2D


func _init(dimensions: Dictionary) -> void:
	gabarit = dimensions
	_metal("mur", Color(0.38, 0.385, 0.345), 0.35, 0.62, 0.35)
	_metal("sol", Color(0.23, 0.23, 0.215), 0.5, 0.55, 0.6)
	_metal("plafond", Color(0.20, 0.205, 0.195), 0.35, 0.7, 0.35)
	_tole("mur", Vector3(0.5, 0.5, 0.5), Vector3(0.75, 0.14, 0.75))
	_tole("sol", Vector3.ZERO, Vector3.ONE * 0.6)
	_lustrer("sol")
	_tole("plafond", Vector3.ZERO, Vector3.ONE * 0.35)
	_metal("machine", Color(0.44, 0.42, 0.34), 0.35, 0.6, 0.5)
	_tole("machine", Vector3(0.5, 0.5, 0.5), Vector3.ONE * 0.5)
	_metal("tuyau", Color(0.33, 0.22, 0.15), 0.7, 0.5, 1.5)
	_metal("inox", Color(0.55, 0.56, 0.55), 0.85, 0.35, 0.8)
	_metal("sombre", Color(0.09, 0.09, 0.09), 0.4, 0.6, 0.8)
	_metal("jaune", Color(0.75, 0.52, 0.06), 0.1, 0.7, 0.8)
	_metal("bleu", Color(0.10, 0.26, 0.42), 0.2, 0.6, 1.0)
	_metal("bleu_vif", Color(0.10, 0.42, 0.85), 0.1, 0.7, 0.8)
	_metal("faience", Color(0.62, 0.62, 0.56), 0.0, 0.35, 0.8)
	_metal("matelas", Color(0.45, 0.43, 0.36), 0.0, 0.9, 1.2)
	_metal("pate", Color(0.36, 0.42, 0.16), 0.0, 0.7, 4.0)
	_metal("algue", Color(0.07, 0.22, 0.06), 0.0, 0.28, 4.0)
	_metal("jus", Color(0.20, 0.62, 0.30), 0.0, 0.3, 4.0)
	# La pâte est grasse et luisante ; le Flux brille un peu tout seul, ce qui n'est pas bon signe.
	_metal("nutri", Color(0.30, 0.40, 0.10), 0.0, 0.28, 6.0)
	for teinte: Array in [["flux", Color(0.16, 0.60, 0.26)], ["flux_bulle", Color(0.50, 0.85, 0.52)]]:
		_metal(teinte[0], teinte[1], 0.0, 0.14, 4.0)
		_matieres[teinte[0]].emission_enabled = true
		_matieres[teinte[0]].emission = (teinte[1] as Color) * 0.16
	_metal("couverture", Color(0.34, 0.13, 0.09), 0.0, 0.95, 1.6)
	_metal("lin", Color(0.60, 0.57, 0.49), 0.0, 0.92, 3.0)
	_metal("plaid", Color(0.55, 0.23, 0.06), 0.0, 0.95, 3.0)
	_metal("toile", Color(0.20, 0.21, 0.14), 0.0, 0.95, 3.0)
	_metal("miroir", Color(0.50, 0.55, 0.53), 0.9, 0.22, 1.2)
	_metal("rouge", Color(0.60, 0.10, 0.06), 0.1, 0.7, 0.8)
	_metal("vert_soin", Color(0.08, 0.40, 0.20), 0.1, 0.7, 0.8)
	_vitre("vitre", Color(0.55, 0.75, 0.70, 0.16))
	# La baie vitrée : sans reflets, car ceux des lampes ressemblent à des soleils.
	_vitre("hublot", Color(0.6, 0.72, 0.75, 0.05))
	(_matieres["hublot"] as StandardMaterial3D).specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_vitre("humide", Color(0.02, 0.025, 0.025, 0.75))
	var bords: Gradient = Gradient.new()
	bords.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	bords.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var rond: GradientTexture2D = GradientTexture2D.new()
	rond.gradient = bords
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(1.0, 0.5)
	(_matieres["humide"] as StandardMaterial3D).albedo_texture = rond
	_salete("crasse", Color(0.34, 0.27, 0.12))
	_vitre("eau", Color(0.45, 0.65, 0.75, 0.5))
	_logo("logo_plaque", 0.5)
	_logo("logo_pochoir", 0.9)
	_logo("oiseau_pochoir", 0.9, Color(0.11, 0.30, 0.43))
	_logo("photo_eve", 0.75)
	_logo("affiche_kestrel", 0.85)
	# Le coin décollé se voit aussi par derrière, et son ombre tombe sur le mur.
	(_matieres["affiche_kestrel"] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	(_matieres["affiche_kestrel"] as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_logo("eclair_pochoir", 0.9, Color(0.07, 0.065, 0.055))
	_logo("ascenseur_appel_pochoir", 0.8, Color(0.72, 0.70, 0.60))
	_logo("ascenseur_coupure_pochoir", 0.8, Color(0.95, 0.30, 0.18))
	_logo("danger_pochoir", 0.8, Color(0.88, 0.86, 0.78))
	_logo("extincteur_pochoir", 0.5, Color(0.86, 0.85, 0.80))
	_retroeclaire("issue_secours", 1.5)
	_retroeclaire("portail_attendre", 2.4)
	_retroeclaire("portail_passer", 1.8)
	for symbole: String in ["douche", "toilettes"]:
		_logo("%s_pochoir" % symbole, 0.9, Color(0.72, 0.70, 0.60))
	_metal("neon_caisson", Color(0.42, 0.40, 0.33), 0.3, 0.5, 1.4)
	_metal("neon_reflecteur", Color(0.60, 0.60, 0.54), 0.1, 0.4, 1.8)
	_metal("rouille", Color(0.26, 0.12, 0.05), 0.3, 0.85, 3.0)
	_vitre("neon_capot", Color(0.80, 0.86, 0.80, 0.22))
	_tube("tube_blanc", Color(0.85, 0.95, 1.0), 3.0)
	_tube("tube_chaud", Color(1.0, 0.72, 0.38), 3.0)
	_metal("tube_mort", Color(0.30, 0.29, 0.26), 0.0, 0.3, 6.0)
	_metal("coque", Color(0.20, 0.19, 0.155), 0.45, 0.5, 0.7)
	# Peinture gris-bleu écaillée du bac de récolte.
	_metal("bac_peint", Color(0.33, 0.42, 0.42), 0.15, 0.6, 2.4)
	_metal("bronze", Color(0.34, 0.27, 0.17), 0.8, 0.38, 1.4)
	_metal("gomme", Color(0.045, 0.043, 0.04), 0.0, 0.45, 2.0)
	_metal("mousse", Color(0.72, 0.24, 0.04), 0.0, 0.95, 6.0)
	_lentille()
	_acier_use()
	_metal("oxyde", Color(0.33, 0.13, 0.075), 0.4, 0.6, 1.8)
	_metal("caillebotis", Color(0.27, 0.19, 0.135), 0.6, 0.45, 1.2)
	_metal("plastique", Color(0.47, 0.44, 0.35), 0.0, 0.52, 1.6)
	_metal("cuir", Color(0.40, 0.17, 0.07), 0.0, 0.48, 2.4)
	_metal("touche", Color(0.60, 0.57, 0.46), 0.0, 0.5, 6.0)
	_metal("touche_grise", Color(0.36, 0.33, 0.26), 0.0, 0.5, 6.0)
	_metal("touche_orange", Color(0.62, 0.24, 0.07), 0.0, 0.5, 6.0)
	_metal("encre", Color(0.045, 0.043, 0.04), 0.0, 0.7, 6.0)
	_metal("etiquette", Color(0.66, 0.63, 0.52), 0.0, 0.7, 6.0)
	_lumineux("braise", Color(1.0, 0.36, 0.08), 1.6)
	_lumineux("ambre", Color(1.0, 0.5, 0.1), 3.5)
	_lumineux("tube_froid", Color(0.55, 0.8, 1.0), 2.6)
	_lumineux("tube_rose", Color(1.0, 0.13, 0.30), 4.5)
	_lumineux("tube_cyan", Color(0.10, 0.80, 1.0), 3.5)
	_lumineux("tube_vert", Color(0.36, 1.0, 0.07), 3.0)
	_lumineux("neon_blanc", Color(0.85, 0.95, 1.0), 3.0)
	_lumineux("neon_chaud", Color(1.0, 0.72, 0.38), 3.0)
	_metal("pate_seche", Color(0.17, 0.25, 0.05), 0.0, 0.32, 3.0)
	_vitre("pate_trace", Color(0.10, 0.11, 0.03, 0.55))
	(_matieres["pate_trace"] as StandardMaterial3D).roughness = 0.55
	_eau_au_sol()
	_lumineux("algues", Color(0.10, 0.42, 0.12), 0.45)
	_lumineux("cherenkov", Color(0.25, 0.6, 1.0), 1.6)
	_lumineux("voyant_vert", Color(0.2, 1.0, 0.3), 2.0)
	_lumineux("voyant_orange", Color(1.0, 0.5, 0.05), 2.0)
	_lumineux("voyant_rouge", Color(1.0, 0.15, 0.08), 2.0)
	_lumineux("ecran", Color(0.25, 0.9, 0.35), 0.8)


func matiere(nom: String) -> Material:
	if _module in _usure["modules"] and nom in _usure["toles"]:
		return _tole_usee(nom)
	return _matieres[nom]


## La même tôle, écaillée, rouillée et rayée : voir « metal_use » dans data/ambiance.json.
func _tole_usee(nom: String) -> ShaderMaterial:
	if _usees.has(_module + nom):
		return _usees[_module + nom]
	if _grain_use == null:
		var hasard: FastNoiseLite = FastNoiseLite.new()
		hasard.seed = 34
		hasard.frequency = 0.010
		hasard.fractal_octaves = 6
		hasard.fractal_gain = 0.55
		_grain_use = NoiseTexture2D.new()
		_grain_use.width = 1024
		_grain_use.height = 1024
		_grain_use.seamless = true
		_grain_use.generate_mipmaps = true
		_grain_use.noise = hasard
	var origine: StandardMaterial3D = _matieres[nom]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/tole_usee.gdshader")
	# Les coques des meubles n'ont pas de dessin de tôle : seules leurs arêtes et leurs rayures s'usent.
	if TOLES.has(nom):
		m.set_shader_parameter("tole", origine.detail_albedo)
		m.set_shader_parameter("relief", origine.detail_normal)
		m.set_shader_parameter("usure", load("res://assets/textures/tole_%s_usure.png" % nom))
		m.set_shader_parameter("cote", TOLES[nom])
		m.set_shader_parameter("decalage", origine.uv2_offset)
	m.set_shader_parameter("rayures", load("res://assets/textures/rayures.png"))
	m.set_shader_parameter("bruit", _grain_use)
	m.set_shader_parameter("peinture", ((origine.albedo_texture as NoiseTexture2D).color_ramp as Gradient).get_color(1))
	m.set_shader_parameter("debout", 1.0 if nom == "mur" else 0.0)
	for reglage: String in _usure["toles"][nom]:
		m.set_shader_parameter(reglage, _usure["toles"][nom][reglage])
	if nom == "sol" and _usure["passages"].has(_module):
		var p: Array = _usure["passages"][_module]
		m.set_shader_parameter("passage", Vector4(p[0], p[1], p[2], p[3]))
	_usees[_module + nom] = m
	return m


func _metal(nom: String, couleur: Color, metal: float, rugosite: float, echelle: float) -> void:
	var bruit: FastNoiseLite = FastNoiseLite.new()
	bruit.frequency = 0.012
	bruit.fractal_octaves = 6
	bruit.fractal_gain = 0.62
	var rampe: Gradient = Gradient.new()
	rampe.colors = PackedColorArray([couleur * 0.78, couleur])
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
	if metal < 0.6:
		# Des traces de gras, plus lisses, accrochent la lumière. Sur le métal nu, elles feraient un camouflage.
		m.roughness = minf(1.0, rugosite * 1.15)
		m.roughness_texture = _gras()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * echelle
	_matieres[nom] = m


## Joints, vis, nervures et larmes d'une tôle, dessinés par tools/toles.gd. Ils suivent la pièce posée, pas la station :
## sur un mur en biais, ils restent d'aplomb. « coulures » : échelle du grain, étiré vers le bas sur les murs.
func _tole(nom: String, decalage: Vector3, coulures: Vector3) -> void:
	var m: StandardMaterial3D = _matieres[nom]
	((m.albedo_texture as NoiseTexture2D).color_ramp as Gradient).set_color(0, (m.albedo_texture as NoiseTexture2D).color_ramp.get_color(1) * 0.74)
	m.uv1_scale = coulures
	m.normal_enabled = true
	m.normal_scale = 1.0
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = load("res://assets/textures/tole_%s.png" % nom)
	m.detail_normal = load("res://assets/textures/tole_%s_relief.png" % nom)
	m.uv2_triplanar = true
	m.uv2_triplanar_sharpness = 40.0
	m.uv2_scale = Vector3.ONE / TOLES[nom]
	m.uv2_offset = decalage
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Plus ou moins de gras, commun à tous les métaux.
func _gras() -> NoiseTexture2D:
	if _traces == null:
		var bruit: FastNoiseLite = FastNoiseLite.new()
		bruit.seed = 9
		bruit.frequency = 0.02
		bruit.fractal_octaves = 4
		var rampe: Gradient = Gradient.new()
		rampe.offsets = PackedFloat32Array([0.0, 0.28, 0.62, 1.0])
		rampe.colors = PackedColorArray([Color(0.62, 0.62, 0.62), Color(0.74, 0.74, 0.74), Color.WHITE, Color(0.9, 0.9, 0.9)])
		_traces = NoiseTexture2D.new()
		_traces.seamless = true
		_traces.noise = bruit
		_traces.color_ramp = rampe
	return _traces


## Sol gras et humide par endroits : des plaques presque lisses, où se reflètent les néons, et le reste usé et mat.
func _lustrer(nom: String) -> void:
	var bruit: FastNoiseLite = FastNoiseLite.new()
	bruit.seed = 21
	bruit.frequency = 0.011
	bruit.fractal_octaves = 5
	bruit.fractal_gain = 0.55
	var rampe: Gradient = Gradient.new()
	rampe.offsets = PackedFloat32Array([0.0, 0.40, 0.56, 1.0])
	rampe.colors = PackedColorArray([Color(0.20, 0.20, 0.20), Color(0.30, 0.30, 0.30), Color(0.72, 0.72, 0.72), Color(0.95, 0.95, 0.95)])
	var plaques: NoiseTexture2D = NoiseTexture2D.new()
	plaques.seamless = true
	plaques.noise = bruit
	plaques.color_ramp = rampe
	var m: StandardMaterial3D = _matieres[nom]
	m.roughness = 0.75
	m.roughness_texture = plaques


func _vitre(nom: String, couleur: Color) -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = couleur
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.2
	m.roughness = 0.12
	_matieres[nom] = m


## Dépôt mat, en taches et en coulures : transparent par endroits.
func _salete(nom: String, couleur: Color) -> void:
	var bruit: FastNoiseLite = FastNoiseLite.new()
	bruit.seed = 5
	bruit.frequency = 0.022
	bruit.fractal_octaves = 4
	var taches: Gradient = Gradient.new()
	taches.offsets = PackedFloat32Array([0.0, 0.38, 0.62, 1.0])
	taches.colors = PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.3), Color(0.8, 0.8, 0.7, 0.95), Color(0.5, 0.5, 0.4, 1.0)])
	var image: NoiseTexture2D = NoiseTexture2D.new()
	image.width = 512
	image.height = 512
	image.seamless = true
	image.noise = bruit
	image.color_ramp = taches
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = couleur
	m.albedo_texture = image
	m.uv1_scale = Vector3(2.0, 0.6, 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	_matieres[nom] = m


func _logo(nom: String, rugosite: float, teinte: Color = Color(0.8, 0.8, 0.78)) -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/%s.png" % nom)
	m.albedo_color = teinte
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = rugosite
	_matieres[nom] = m


## Plaque de plastique éclairée par derrière, comme celle d'une issue de secours.
func _retroeclaire(nom: String, force: float) -> void:
	var image: Texture2D = load("res://assets/textures/%s.png" % nom)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = image
	m.albedo_color = Color(0.5, 0.5, 0.5)
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = image
	m.emission_energy_multiplier = force
	_matieres[nom] = m


## La flaque d'une fuite, voir shaders/flaque.gdshader.
func _eau_au_sol() -> void:
	var hasard: FastNoiseLite = FastNoiseLite.new()
	hasard.seed = 9
	hasard.frequency = 0.011
	hasard.fractal_octaves = 4
	var bruit: NoiseTexture2D = NoiseTexture2D.new()
	bruit.width = 256
	bruit.height = 256
	bruit.seamless = true
	bruit.noise = hasard
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/flaque.gdshader")
	m.set_shader_parameter("bruit", bruit)
	_matieres["flaque"] = m


## L'acier des grilles de vapeur et de leur conduit, et le grillage : voir shaders/acier_use.gdshader et grillage.gdshader.
func _acier_use() -> void:
	var hasard: FastNoiseLite = FastNoiseLite.new()
	hasard.seed = 61
	hasard.frequency = 0.011
	hasard.fractal_octaves = 6
	hasard.fractal_gain = 0.58
	var bruit: NoiseTexture2D = NoiseTexture2D.new()
	bruit.width = 512
	bruit.height = 512
	bruit.seamless = true
	bruit.generate_mipmaps = true
	bruit.noise = hasard
	for nom: String in ["acier_use", "acier_conduit", "grillage"]:
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % ("grillage" if nom == "grillage" else "acier_use"))
		m.set_shader_parameter("bruit", bruit)
		if nom == "acier_use":
			m.set_shader_parameter("echelle", 1.6)
		elif nom == "acier_conduit":
			m.set_shader_parameter("echelle", 0.8)
			m.set_shader_parameter("age", 0.46)
			m.set_shader_parameter("acier", Color(0.40, 0.39, 0.36))
		_matieres[nom] = m


## Verre sombre et poli de l'œil des drones.
func _lentille() -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(0.015, 0.02, 0.025)
	m.metallic = 0.4
	m.roughness = 0.08
	m.clearcoat_enabled = true
	_matieres["lentille"] = m


## Tube fluorescent : la lumière faiblit et brunit vers les bouts, noircis par l'usure. U suit la longueur.
func _tube(nom: String, couleur: Color, force: float) -> void:
	var usure: Gradient = Gradient.new()
	usure.offsets = PackedFloat32Array([0.0, 0.05, 0.16, 0.84, 0.95, 1.0])
	usure.colors = PackedColorArray([Color(0.02, 0.01, 0.01), Color(0.30, 0.17, 0.10), Color.WHITE, Color.WHITE, Color(0.30, 0.17, 0.10), Color(0.02, 0.01, 0.01)])
	var image: GradientTexture1D = GradientTexture1D.new()
	image.gradient = usure
	image.width = 128
	_lumineux(nom, couleur, force)
	var m: StandardMaterial3D = _matieres[nom]
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = image


func _lumineux(nom: String, couleur: Color, force: float) -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = couleur * 0.5
	m.emission_enabled = true
	m.emission = couleur
	m.emission_energy_multiplier = force
	_matieres[nom] = m


func boite(parent: Node3D, nom: String, taille: Vector3, position: Vector3, mat: String,
		solide: bool = true) -> Node3D:
	var forme: Mesh
	if _se_biseaute(mat):
		forme = Biseau.new()
		(forme as Biseau).taille = taille
		(forme as Biseau).biseau = Biseau.largeur(taille)
	else:
		forme = BoxMesh.new()
		(forme as BoxMesh).size = taille
	var collision: BoxShape3D = BoxShape3D.new()
	collision.size = taille
	return _piece(parent, nom, forme, collision if solide else null, position, mat)


## Les métaux et les plastiques ont leurs arêtes cassées. Les murs et les dalles se touchent : les leurs restent vives.
func _se_biseaute(mat: String) -> bool:
	return (_matieres[mat] as StandardMaterial3D).uv1_triplanar and mat not in ["mur", "sol", "plafond"]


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


## Dalle horizontale suivant un contour, percée de trous rectangulaires, droits ou en biais (« biais » : quatre coins).
## « y » est sa face haute.
func dalle(parent: Node3D, nom: String, contour: PackedVector2Array, trous: Array[Rect2], y: float,
		epaisseur: float, mat: String, biais: Array[PackedVector2Array] = []) -> void:
	# On coupe en deux au milieu de chaque trou : aucun morceau n'a alors de trou intérieur.
	var morceaux: Array[PackedVector2Array] = [contour]
	var perces: Array[PackedVector2Array] = biais.duplicate()
	for trou: Rect2 in trous:
		perces.append(_rectangle(trou))
	for trou: PackedVector2Array in perces:
		var milieu: float = (trou[0].x + trou[2].x) / 2.0
		var suite: Array[PackedVector2Array] = []
		for morceau: PackedVector2Array in morceaux:
			for cote: Rect2 in [Rect2(milieu - 100, -100, 100, 200), Rect2(milieu, -100, 100, 200)]:
				for moitie: PackedVector2Array in Geometry2D.intersect_polygons(morceau, _rectangle(cote)):
					suite.append_array(Geometry2D.clip_polygons(moitie, trou))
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
	if mat == "sol":
		var zone: Rect2 = Rect2(contour[0], Vector2.ZERO)
		for p: Vector2 in contour:
			zone = zone.expand(p)
		# Couché : X vers la droite, Y vers -Z, la face vers le haut.
		lavable(corps, "Sol", Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(zone.position.x, y, zone.end.y)), zone.size, [image])


## Une surface qui se salit et se lave : voir SurfaceLavable.
func lavable(parent: Node3D, designation: String, pose: Transform3D, taille: Vector2, formes: Array, plaques: Array[Rect2] = []) -> void:
	var surface: SurfaceLavable = SurfaceLavable.new()
	surface.name = "Lavable"
	surface.designation = designation
	surface.plaques = plaques
	surface.transform = pose
	surface.largeur = taille.x
	surface.hauteur = taille.y
	parent.add_child(surface, true)
	for forme: Node in formes:
		surface.formes.append(surface.get_path_to(forme))


## Les pans nus d'un mur, sans son cadre ni sa vitre.
func _mur_lavable(repere: Node3D, longueur: float) -> void:
	var formes: Array = []
	for pan: Node in repere.get_children():
		if ["Plein", "Cote", "Linteau", "Allege"].any(String(pan.name).begins_with):
			formes.append(pan.get_node("Forme"))
	lavable(repere, "Mur", Transform3D(Basis.IDENTITY, Vector3(-longueur / 2.0, 0, gabarit["mur"])), Vector2(longueur, gabarit["hauteur"]), formes)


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
func mur(parent: Node3D, nom: String, a: Vector2, b: Vector2, y: float, perce: bool, fenetre: Dictionary = {}) -> void:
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
	if not fenetre.is_empty():
		_fenetre(repere, longueur, fenetre)
		_mur_lavable(repere, longueur)
		return
	if not perce:
		boite(repere, "Plein", Vector3(longueur, h, e), Vector3(0, h / 2, e / 2), "mur")
		_mur_lavable(repere, longueur)
		return
	var pl: float = gabarit["passage_largeur"]
	var ph: float = gabarit["passage_hauteur"]
	var reste: float = (longueur - pl) / 2.0
	for s: int in [-1, 1]:
		boite(repere, "Cote", Vector3(reste, h, e), Vector3(s * (pl + reste) / 2.0, h / 2, e / 2), "mur")
	boite(repere, "Linteau", Vector3(pl, h - ph, e), Vector3(0, (h + ph) / 2, e / 2), "mur")
	objet(repere, "Arche_porte", "Cadre_porte", Transform3D.IDENTITY)
	_mur_lavable(repere, longueur)


## Mur percé d'une baie vitrée à mi-hauteur. « fenetre » : largeur, bas et haut, en mètres.
func _fenetre(repere: Node3D, longueur: float, fenetre: Dictionary) -> void:
	var e: float = gabarit["mur"]
	var h: float = gabarit["hauteur"]
	var l: float = fenetre["largeur"]
	var bas: float = fenetre["bas"]
	var haut: float = fenetre["haut"]
	var y: float = (bas + haut) / 2.0
	var reste: float = (longueur - l) / 2.0
	boite(repere, "Allege", Vector3(longueur, bas, e), Vector3(0, bas / 2.0, e / 2.0), "mur")
	boite(repere, "Linteau", Vector3(longueur, h - haut, e), Vector3(0, (h + haut) / 2.0, e / 2.0), "mur")
	boite(repere, "Vitre", Vector3(l, haut - bas, 0.04), Vector3(0, y, e / 2.0), "hublot")
	var voile: QuadMesh = QuadMesh.new()
	voile.size = Vector2(l, haut - bas)
	var buee: ShaderMaterial = ShaderMaterial.new()
	buee.shader = load("res://shaders/buee.gdshader")
	buee.set_shader_parameter("taille", voile.size)
	var bruit: FastNoiseLite = FastNoiseLite.new()
	bruit.frequency = 0.012
	bruit.fractal_octaves = 3
	var grain: NoiseTexture2D = NoiseTexture2D.new()
	grain.seamless = true
	grain.noise = bruit
	buee.set_shader_parameter("grain", grain)
	var image: MeshInstance3D = MeshInstance3D.new()
	image.name = "Buee"
	image.mesh = voile
	image.material_override = buee
	image.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	image.position = Vector3(0, y, e / 2.0 + 0.025)
	repere.add_child(image)
	for s: int in [-1, 1]:
		boite(repere, "Cote", Vector3(reste, haut - bas, e), Vector3(s * (l + reste) / 2.0, y, e / 2.0), "mur")
	# Coins coupés et vitrage d'un seul tenant, voulus par Julien.
	_etire(repere, "Encadrement", "Cadre_baie", 0.2, Vector2(l, haut - bas) / 2.0 - Vector2(0.3, 0.3), Vector3(0, y, e / 2.0), "jaune")


## Coque d'un module : sol, plafond, murs percés aux raccords et repères des raccords. « sortie » : côté
## percé vers l'espace.
func coque(racine: Node3D, definition: Dictionary) -> void:
	var points: PackedVector2Array = PlanStation.contour(definition)
	var cotes: Dictionary[String, int] = PlanStation.cotes_raccords(definition)
	var h: float = gabarit["hauteur"]
	var trous: Array[Rect2] = []
	for f: Array in definition.get("fosses", []):
		trous.append(Rect2(f[0], f[1], f[2], f[3]))
	dalle(racine, "Sol", points, trous, 0.0, gabarit["dalle"], "sol")
	for trou: Rect2 in trous:
		fosse(racine.get_node("Sol"), Transform3D(Basis.IDENTITY, Vector3(trou.get_center().x, 0, trou.get_center().y)), trou.size)
	dalle(racine, "Plafond", points, _ventiler(racine, h), h + float(gabarit["dalle"]), gabarit["dalle"], "plafond")
	var fenetre: Dictionary = definition.get("fenetre", {})
	for i: int in points.size():
		mur(racine, "Mur_%d" % i, points[i], points[(i + 1) % points.size()], 0.0,
			i in cotes.values() or i == int(definition.get("sortie", -1)), fenetre if i == int(fenetre.get("cote", -1)) else {})
	reperes(racine, definition)
	reflets(racine, points, 0.0, h)
	charpente(racine, points)


## Ce qui tient et alimente la pièce : poutrelles et chemins de câbles au plafond, gaines dans les angles. Voir « charpente »
## dans data/ambiance.json.
func charpente(racine: Node3D, points: PackedVector2Array) -> void:
	var fiche: Dictionary = Reglages.charger("res://data/ambiance.json")["charpente"]["modules"].get(_module, {})
	for z: float in fiche.get("nervures", []):
		var bords: Vector2 = _largeur(points, z)
		var nombre: int = maxi(1, roundi((bords.y - bords.x) / 1.0))
		var pas: float = (bords.y - bords.x) / nombre
		for k: int in nombre:
			var place: Vector3 = Vector3(bords.x + (k + 0.5) * pas, 0, z)
			objet(racine, "Nervure", "Nervure", Transform3D(Basis.from_scale(Vector3(pas, 1, 1)), place))
	for trajet: Array in fiche.get("chemins", []):
		var longueur: float = float(trajet[1]) - float(trajet[2])
		var nombre: int = maxi(1, roundi(longueur))
		for k: int in nombre:
			var place: Vector3 = Vector3(trajet[0], 0, float(trajet[1]) - (k + 0.5) * longueur / nombre)
			objet(racine, "Chemin", "Chemin", Transform3D(Basis.from_scale(Vector3(1, 1, longueur / nombre)), place))
	for i: float in fiche.get("angles", []):
		var n: int = points.size()
		var ici: Vector2 = points[int(i)]
		var dedans: Vector2 = ((points[(int(i) + 1) % n] - ici).normalized() + (points[(int(i) + n - 1) % n] - ici).normalized()).normalized()
		var pied: Vector2 = ici + dedans * 0.36
		objet(racine, "Montant", "Montant", Transform3D(Basis.looking_at(Vector3(-dedans.x, 0, -dedans.y)), Vector3(pied.x, 0, pied.y)))


## Bords gauche et droit de la pièce à cette profondeur, murs compris.
func _largeur(points: PackedVector2Array, z: float) -> Vector2:
	var bords: Vector2 = Vector2(INF, -INF)
	for i: int in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		if minf(a.y, b.y) <= z and maxf(a.y, b.y) >= z and a.y != b.y:
			var x: float = lerpf(a.x, b.x, (z - a.y) / (b.y - a.y))
			bords = Vector2(minf(bords.x, x), maxf(bords.y, x))
	return bords


## Ce que le métal de la pièce reflète : une image de la pièce elle-même, prise une fois. Eclairage l'éteint avec le courant.
func reflets(racine: Node3D, points: PackedVector2Array, sol: float, hauteur: float) -> void:
	var cadre: Rect2 = Rect2(points[0], Vector2.ZERO)
	for p: Vector2 in points:
		cadre = cadre.expand(p)
	var sonde: ReflectionProbe = ReflectionProbe.new()
	sonde.name = "Reflets"
	sonde.position = Vector3(cadre.get_center().x, sol + hauteur / 2.0, cadre.get_center().y)
	sonde.size = Vector3(cadre.size.x + 0.3, hauteur + 0.5, cadre.size.y + 0.3)
	sonde.origin_offset = Vector3(0, 0.1, 0)
	sonde.interior = true
	sonde.box_projection = true
	sonde.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	sonde.blend_distance = 0.3
	sonde.max_distance = 25.0
	racine.add_child(sonde, true)


## Fosse technique sous un sol en caillebotis : on voit les tuyaux dessous, on marche à plat dessus. Un modèle fait
## 1,6 m de large sur 1 m de long, et la fosse se compte en mètres entiers dans la longueur.
func fosse(sol: StaticBody3D, pose: Transform3D, taille: Vector2) -> void:
	var plat: BoxShape3D = BoxShape3D.new()
	plat.size = Vector3(taille.x + 0.02, 0.2, taille.y + 0.02)
	_ajouter_collision(sol, plat)
	(sol.get_child(-1) as CollisionShape3D).transform = pose * Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.1)
	var surface: SurfaceLavable = sol.get_node("Lavable")
	var large: float = taille.x / 1.6
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["fosses"]
	var rvb: Array = regles["teintes"].get(_module, regles["teintes"]["defaut"])
	var teinte: Color = Color(rvb[0], rvb[1], rvb[2])
	var bande: String = "bande_" + teinte.to_html(false)
	if not _matieres.has(bande):
		_lumineux(bande, teinte, 1.6)
	for k: int in roundi(taille.y):
		var ici: Transform3D = pose * Transform3D(Basis.IDENTITY, Vector3(0, 0, k + 0.5 - taille.y / 2.0))
		var grille: MeshInstance3D = objet(sol, "Caillebotis", "Caillebotis", ici * Transform3D(Basis.from_scale(Vector3(large, 1, 1)), Vector3.ZERO))
		surface.formes.append(surface.get_path_to(grille))
		var creux: MeshInstance3D = objet(sol, "Tranchee", "Tranchee", ici * Transform3D(Basis.from_scale(Vector3(large * 0.994, 1, 1)), Vector3.ZERO))
		(creux.get_child(0) as MeshInstance3D).material_override = matiere(bande)
	for sens: float in [-1.0, 1.0]:
		var bout: Node3D = boite(sol, "Bout_fosse", Vector3(taille.x + 0.04, 0.3, 0.02), Vector3.ZERO, "sombre", false)
		bout.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, -0.355, sens * (taille.y / 2.0 + 0.01)))
	var nombre: int = maxi(1, roundi(taille.y / float(regles["ecart"])))
	for k: int in nombre:
		var lampe: OmniLight3D = OmniLight3D.new()
		lampe.name = "Lueur_fosse"
		lampe.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, -0.22, ((k + 0.5) / nombre - 0.5) * taille.y))
		lampe.light_color = teinte
		lampe.light_energy = regles["force"]
		lampe.omni_range = regles["portee"]
		lampe.light_volumetric_fog_energy = regles["brume"]
		sol.add_child(lampe, true)


func reperes(racine: Node3D, definition: Dictionary) -> void:
	var raccords: Dictionary[String, Transform3D] = PlanStation.raccords(definition)
	for nom: String in raccords:
		var repere: Marker3D = Marker3D.new()
		repere.name = "Raccord_" + nom
		repere.transform = raccords[nom]
		racine.add_child(repere)


## Matière d'un modèle -> celle du jeu.
const HABITS: Dictionary[String, String] = {"caisson": "neon_caisson", "reflecteur": "neon_reflecteur", "sombre": "sombre",
	"inox": "inox", "rouille": "rouille", "bac_peint": "bac_peint", "bac_rouille": "rouille", "fil_rouge": "rouge", "jaune": "jaune", "capot": "neon_capot", "lampe": "neon_blanc",
	"coque": "coque", "bronze": "bronze", "gomme": "gomme", "oxyde": "oxyde", "caillebotis": "caillebotis", "etiquette": "etiquette",
	"tuyau": "tuyau", "lueur": "braise", "ambre": "ambre", "tube_froid": "tube_froid",
	"plastique": "plastique", "cuir": "cuir", "touche": "touche", "touche_grise": "touche_grise", "touche_orange": "touche_orange", "encre": "encre", "faience": "faience", "bleu": "bleu", "couverture": "couverture",
	"matelas": "matelas", "lampe_chaude": "neon_chaud", "machine": "machine",
	"tube_rose": "tube_rose", "tube_cyan": "tube_cyan", "tube_vert": "tube_vert", "pate_seche": "pate_seche", "pate_trace": "pate_trace",
	"nutri": "nutri", "algue": "algue", "verre": "vitre", "flux": "flux", "flux_bulle": "flux_bulle",
	"lin": "lin", "plaid": "plaid", "toile": "toile", "acier_use": "acier_use", "acier_conduit": "acier_conduit",
	"jaune_drone": "jaune", "rouge_extincteur": "rouge", "bleu_volant": "bleu_vif", "mousse_orange": "mousse", "vert_soin": "vert_soin", "flamme_veilleuse": "voyant_orange", "verre_drone": "lentille"}
## Matières qui s'éteignent avec la pièce : dans le kit des couloirs, chacune devient une forme à part, seule façon
## pour Eclairage de la couper.
const BRILLANTES: Array[String] = ["lueur", "ambre", "lampe", "tube_froid", "lampe_chaude", "tube_rose", "tube_cyan", "tube_vert"]
## Modèles de tools/objets/neons.py -> écart entre les deux tubes et leur hauteur sous le plafond.
const NEONS: Dictionary[String, Vector2] = {"Reglette": Vector2(0.052, -0.092), "Etanche": Vector2(0.036, -0.092), "Rampe": Vector2(0.052, -0.106)}

## Demi-ouverture et bord de l'encadrement de téléviseur, tel que fait par tools/objets/retro.py.
const OUVERTURE_TELE: Vector2 = Vector2(0.157, 0.115)
const BORD_TELE: float = 0.0855

var _formes: Dictionary[String, Mesh] = {}
## Modèle -> ses parties qui brillent : forme et matière.
var _feux: Dictionary[String, Array] = {}
var _traces: NoiseTexture2D
var _module: String = ""
var _rang: int = 0
## Nombre de tuyaux à raccord déjà posés : chacun prend le modèle suivant.
var _raccords: int = 0


func _forme(modele: String) -> Mesh:
	if not _formes.has(modele):
		# Chaque forme a son fichier : les scènes s'y réfèrent au lieu de la recopier.
		DirAccess.make_dir_recursive_absolute("res://assets/objets/formes")
		for fichier: String in ["neons", "ventilateurs", "couloirs", "mobilier", "machines", "outils", "repas", "grilles"]:
			var source: Node = (load("res://assets/objets/%s.glb" % fichier) as PackedScene).instantiate()
			for image: MeshInstance3D in source.find_children("*", "MeshInstance3D"):
				var chemin: String = "res://assets/objets/formes/%s.res" % String(image.name).to_lower()
				var forme: ArrayMesh = image.mesh
				if fichier in ["couloirs", "mobilier", "machines", "outils", "repas", "grilles"]:
					forme = _separer(image.name, forme)
				ResourceSaver.save(forme, chemin)
				_formes[image.name] = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_REPLACE)
			source.free()
	return _formes[modele]


## Objet fait dans Blender. « mat » : sa matière, sinon celles du modèle, traduites par HABITS.
func objet(parent: Node3D, nom: String, modele: String, pose: Transform3D, mat: String = "") -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = nom
	piece.mesh = _forme(modele)
	piece.transform = pose
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mat != "":
		piece.material_override = matiere(mat)
	else:
		for i: int in piece.mesh.get_surface_count():
			piece.set_surface_override_material(i, matiere(HABITS[piece.mesh.surface_get_material(i).resource_name]))
	parent.add_child(piece, true)
	for feu: Array in _feux.get(modele, []):
		var brille: MeshInstance3D = MeshInstance3D.new()
		brille.name = "Feu"
		brille.mesh = feu[0]
		brille.material_override = matiere(HABITS[feu[1]])
		brille.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_child(brille, true)
	return piece


## Modèle de tools/objets/retro.py : il garde ses propres images. « taille » : son échelle.
func retro(parent: Node3D, nom: String, modele: String, pose: Transform3D, taille: float = 1.0) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = nom
	piece.mesh = _forme_retro(modele)
	piece.transform = pose * Transform3D(Basis.from_scale(Vector3.ONE * taille), Vector3.ZERO)
	parent.add_child(piece, true)
	return piece


func _forme_retro(modele: String) -> ArrayMesh:
	if not _formes.has(modele):
		DirAccess.make_dir_recursive_absolute("res://assets/objets/formes")
		var source: Node = (load("res://assets/objets/retro.glb") as PackedScene).instantiate()
		for image: MeshInstance3D in source.find_children("*", "MeshInstance3D"):
			var forme: ArrayMesh = ArrayMesh.new()
			for i: int in image.mesh.get_surface_count():
				var tableaux: Array = image.mesh.surface_get_arrays(i)
				# Le reste, comme les couleurs de points de certains modèles, ne sert à rien ici.
				for rang: int in Mesh.ARRAY_MAX:
					if rang not in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
						tableaux[rang] = null
				forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
				forme.surface_set_material(i, image.mesh.surface_get_material(i).duplicate())
			var chemin: String = "res://assets/objets/formes/retro_%s.res" % String(image.name).to_lower()
			ResourceSaver.save(forme, chemin)
			_formes[image.name] = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_REPLACE)
		source.free()
	return _formes[modele]


## Encadrement de téléviseur autour d'un écran. L'ouverture s'étire à la taille de l'image, « verre », et le bord garde
## son épaisseur. « boutons » : avec le panneau de boutons à droite. Origine : le milieu de l'image.
func cadre_tele(parent: Node3D, verre: Vector2, bord: float, boutons: bool = false) -> MeshInstance3D:
	var modele: String = "Cadre_tele_boutons" if boutons else "Cadre_tele"
	var chemin: String = "res://assets/objets/formes/%s_%dx%d.res" % [modele.to_lower(), roundi(verre.x * 100.0), roundi(verre.y * 100.0)]
	if not _formes.has(chemin):
		var source: ArrayMesh = _forme_retro(modele)
		var forme: ArrayMesh = ArrayMesh.new()
		for i: int in source.get_surface_count():
			var tableaux: Array = source.surface_get_arrays(i)
			var points: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
			for k: int in points.size():
				points[k] = Vector3(_etirer(points[k].x, OUVERTURE_TELE.x, verre.x / 2.0, bord), _etirer(points[k].y, OUVERTURE_TELE.y, verre.y / 2.0, bord),
					points[k].z * 1.1 + 0.002) if not (boutons and _est_du_panneau(points[k])) else _poser_bouton(points[k], verre, bord)
			tableaux[Mesh.ARRAY_VERTEX] = points
			forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
			forme.surface_set_material(i, source.surface_get_material(i))
		ResourceSaver.save(forme, chemin)
		_formes[chemin] = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_REPLACE)
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = "Cadre_tele"
	piece.mesh = _formes[chemin]
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece, true)
	if boutons:
		var haut: float = _poser_bouton(Vector3(0.2695, -0.152, 0.04), verre, bord).y - 0.02
		var bas: float = -_etirer(0.152, OUVERTURE_TELE.y, verre.y / 2.0, bord)
		var large: float = 0.105 * bord / BORD_TELE
		var x: float = _poser_bouton(Vector3(0.2695, 0, 0.04), verre, bord).x
		boite(piece, "Fond_haut_parleur", Vector3(large, haut - bas, 0.02), Vector3(x, (haut + bas) / 2.0, 0.040), "gomme", false)
		for k: int in floori((haut - bas) / 0.016):
			boite(piece, "Lame", Vector3(large, 0.007, 0.008), Vector3(x, bas + 0.008 + k * 0.016, 0.052), "coque", false)
	return piece


## Encadrement moulé d'un écran encastré, étiré à la taille de l'image, « verre ». « teinte » : la matière du liseré.
func cadre_ecran(parent: Node3D, verre: Vector2, teinte: String) -> void:
	_etire(parent, "Cadre", "Cadre_ecran", 0.1, verre / 2.0, Vector3.ZERO, teinte)


## Modèle étiré au milieu seulement : ce qui est à moins de « ouverture » du centre va jusqu'à « voulue », et les coins,
## les vis et l'épaisseur restent les mêmes partout.
func _etire(parent: Node3D, nom: String, modele: String, ouverture: float, voulue: Vector2, position: Vector3, teinte: String) -> void:
	var chemin: String = "res://assets/objets/formes/%s_%dx%d.res" % [modele.to_lower(), roundi(voulue.x * 200.0), roundi(voulue.y * 200.0)]
	if not _formes.has(chemin):
		var source: ArrayMesh = _forme(modele)
		var forme: ArrayMesh = ArrayMesh.new()
		for i: int in source.get_surface_count():
			var tableaux: Array = source.surface_get_arrays(i)
			var points: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
			for k: int in points.size():
				points[k] = Vector3(_etirer(points[k].x, ouverture, voulue.x, BORD_TELE), _etirer(points[k].y, ouverture, voulue.y, BORD_TELE), points[k].z)
			tableaux[Mesh.ARRAY_VERTEX] = points
			forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
			forme.surface_set_material(i, source.surface_get_material(i))
		ResourceSaver.save(forme, chemin)
		_formes[chemin] = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_REPLACE)
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = nom
	piece.mesh = _formes[chemin]
	piece.position = position
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in piece.mesh.get_surface_count():
		var mat: String = piece.mesh.surface_get_material(i).resource_name
		piece.set_surface_override_material(i, matiere(teinte if mat == "lisere" else HABITS[mat]))
	parent.add_child(piece, true)


## Les molettes du téléviseur et leur plaque de bois, sur le côté droit : bornes relevées sur le modèle.
func _est_du_panneau(p: Vector3) -> bool:
	return p.z > 0.0375 and p.x > 0.207 and p.x < 0.332 and p.y > -0.153 and p.y < 0.175


## Le panneau glisse d'un bloc en haut du côté droit, sans jamais se déformer. Dessous, cadre_tele met la grille du haut-parleur.
func _poser_bouton(p: Vector3, verre: Vector2, bord: float) -> Vector3:
	var taille: float = minf(1.0, bord / BORD_TELE * 1.2)
	return Vector3(_etirer(0.2695, OUVERTURE_TELE.x, verre.x / 2.0, bord) + (p.x - 0.2695) * taille,
		_etirer(OUVERTURE_TELE.y, OUVERTURE_TELE.y, verre.y / 2.0, bord) - (0.135 - p.y) * taille, p.z * 1.1 + 0.002)


## Dans l'ouverture, on étire ; autour, le bord garde ses proportions.
func _etirer(x: float, ouverture: float, voulue: float, bord: float) -> float:
	if absf(x) <= ouverture:
		return x / ouverture * voulue
	return signf(x) * (voulue + (absf(x) - ouverture) * bord / BORD_TELE)


## Remplace la forme simple d'un corps solide par un modèle : on le voit, mais c'est toujours la forme simple qu'on
## heurte. « pose » : celle du modèle, dans le repère du parent. Sans modèle, le corps devient invisible.
func habiller(corps: Node3D, modele: String = "", pose: Transform3D = Transform3D.IDENTITY) -> Node3D:
	corps.get_node("Forme").free()
	if modele != "":
		objet(corps, "Forme", modele, corps.transform.affine_inverse() * pose).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return corps


## Met de côté les parties qui brillent et rend le reste.
func _separer(nom: String, forme: ArrayMesh) -> ArrayMesh:
	var reste: ArrayMesh = ArrayMesh.new()
	_feux[nom] = []
	for i: int in forme.get_surface_count():
		var mat: Material = forme.surface_get_material(i)
		var seule: bool = mat.resource_name in BRILLANTES and forme.get_surface_count() > 1
		var cible: ArrayMesh = ArrayMesh.new() if seule else reste
		cible.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, forme.surface_get_arrays(i))
		cible.surface_set_material(cible.get_surface_count() - 1, mat)
		if seule:
			var chemin: String = "res://assets/objets/formes/%s_%s.res" % [nom.to_lower(), mat.resource_name]
			ResourceSaver.save(cible, chemin)
			_feux[nom].append([ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_REPLACE), mat.resource_name])
	return reste


## Module dont on construit la scène : ses néons ont leur modèle et leur usure dans data/ambiance.json.
func commencer(module: String) -> void:
	_module = module
	_rang = 0


## Caisson et tubes d'un néon, sans sa lumière. Origine au plafond, longueur suivant X. « etats » : l'usure de chaque
## tube, voir UsureTube.
func reglette(parent: Node3D, modele: String, pose: Transform3D, courte: bool = false, etats: Array = ["", ""],
		tube: String = "tube_blanc", abime: bool = false) -> void:
	var place: Vector2 = NEONS[modele]
	var suite: String = "_courte" if courte and modele == "Reglette" else "_court" if courte else ""
	objet(parent, "Caisson", modele + ("_abimee" if abime else suite), pose)
	if modele == "Etanche":
		objet(parent, "Capot", modele + suite + "_capot", pose)
	for i: int in 2:
		var decalage: Vector3 = Vector3(0, place.y, place.x * (1.0 if i == 0 else -1.0))
		objet(parent, "Tube", "Tube_court" if courte else "Tube", pose * Transform3D(Basis.IDENTITY, decalage),
			"tube_mort" if etats[i] == UsureTube.MORT else tube)


## Néon de plafond avec sa lumière. « position » : au plafond. « teinte » : couleur voulue, sinon blanche ou jaunie
## selon data/ambiance.json.
func neon(parent: Node3D, position: Vector3, force: float, portee: float, ombre: bool = false, tourne: bool = false,
		teinte: Color = Color.TRANSPARENT) -> void:
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["neons"]
	var modele: String = regles["modeles"].get(_module, regles["modeles"]["defaut"])
	var rangs: Array = regles["etats"].get(_module, [])
	var mots: PackedStringArray = String(rangs[_rang]).split(" ", false) if _rang < rangs.size() else PackedStringArray()
	_rang += 1
	var n: Neon = Neon.new()
	n.name = "Neon"
	n.position = position
	n.rotation.y = PI / 2.0 if tourne else 0.0
	n.etats = [UsureTube.SAIN, UsureTube.SAIN]
	for etat: String in [UsureTube.MORT, UsureTube.CLIGNOTE, UsureTube.FAIBLE]:
		if etat in mots:
			n.etats[1] = etat
	parent.add_child(n, true)
	var colore: bool = teinte != Color.TRANSPARENT
	var jauni: bool = "jauni" in mots
	reglette(n, modele, Transform3D.IDENTITY, false, n.etats, "tube_chaud" if jauni else "tube_blanc",
		"abime" in mots and modele == "Reglette")
	if n.etats[1] == UsureTube.CLIGNOTE:
		son(n, "Son", Vector3.DOWN * 0.1, regles["volume_relais"])
	var couleur: Array = regles["couleurs"]["jauni" if jauni else "blanc"]
	var lampe: OmniLight3D = OmniLight3D.new()
	lampe.name = "Lampe"
	lampe.position = Vector3.DOWN * 0.35
	lampe.light_color = teinte if colore else Color(couleur[0], couleur[1], couleur[2])
	lampe.light_energy = force
	lampe.omni_range = portee
	lampe.shadow_enabled = ombre
	n.add_child(lampe)


## Projecteurs du module, voir « mise_en_scene » dans data/ambiance.json : chacun sculpte la pièce depuis son seuil.
func projecteurs(parent: Node3D) -> void:
	for fiche: Dictionary in Reglages.charger("res://data/ambiance.json")["mise_en_scene"]["projecteurs"].get(_module, []):
		var de: Vector3 = Vector3(fiche["de"][0], fiche["de"][1], fiche["de"][2])
		var vers: Vector3 = Vector3(fiche["vers"][0], fiche["vers"][1], fiche["vers"][2])
		var lampe: SpotLight3D = SpotLight3D.new()
		lampe.name = "Projecteur"
		lampe.transform = Transform3D(Basis.looking_at(vers - de, Vector3.UP if absf((vers - de).normalized().y) < 0.99 else Vector3.FORWARD), de)
		lampe.light_color = Color(fiche["couleur"][0], fiche["couleur"][1], fiche["couleur"][2])
		lampe.light_energy = fiche["force"]
		lampe.light_volumetric_fog_energy = fiche["brume"]
		lampe.spot_angle = fiche["angle"]
		lampe.spot_range = fiche["portee"]
		lampe.spot_attenuation = 0.8
		lampe.spot_angle_attenuation = 0.8
		lampe.shadow_enabled = fiche.get("ombre", false)
		lampe.shadow_blur = 1.5
		lampe.shadow_bias = 0.04
		parent.add_child(lampe, true)


## Lampe de secours rouge, sous un plafond à la hauteur donnée.
func secours(parent: Node3D, position: Vector3, portee: float = 7.0) -> void:
	var lampe: LampeSecours = LampeSecours.new()
	lampe.name = "Secours"
	lampe.position = position
	parent.add_child(lampe, true)
	objet(lampe, "Cage", "Gyrophare", Transform3D.IDENTITY)
	var ampoule: MeshInstance3D = cylindre(lampe, "Ampoule", 0.07, 0.12, Vector3(0, -0.12, 0), "voyant_rouge", false)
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
	elif couleur != Color.WHITE and couleur.s < 0.5:
		# Tout ce qui est peint sur la station l'est au pochoir : voir tools/police_pochoir.gd.
		label.font = load("res://assets/polices/pochoir.res")
		label.font_size = 128
		label.pixel_size = taille / 128.0
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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
	var forme: SphereMesh = SphereMesh.new()
	forme.radius = 0.030
	forme.height = 0.060
	forme.radial_segments = 20
	forme.rings = 10
	v.mesh = forme
	v.position = position
	# Une lentille dans sa bague, pas un cube.
	var bague: MeshInstance3D = MeshInstance3D.new()
	bague.name = "Bague"
	var rond: TorusMesh = TorusMesh.new()
	rond.inner_radius = 0.027
	rond.outer_radius = 0.044
	rond.rings = 24
	rond.ring_segments = 8
	bague.mesh = rond
	bague.rotation.x = PI / 2.0
	bague.material_override = matiere("sombre")
	v.add_child(bague)
	v.vert = matiere("voyant_vert")
	v.orange = matiere("voyant_orange")
	v.rouge = matiere("voyant_rouge")
	v.material_override = v.orange
	parent.add_child(v)


## Modèles de tools/objets/ventilateurs.py -> demi-taille du trou au plafond, et milieu de chaque hélice.
const VENTILATEURS: Dictionary[String, Array] = {"Cercle": [Vector2(0.42, 0.42), [0.0]], "Carre": [Vector2(0.41, 0.41), [0.0]],
	"Double": [Vector2(0.60, 0.29), [-0.31, 0.31]]}


## Pose le ventilateur du module, s'il en a un dans data/ambiance.json. Rend les trous à percer au plafond.
func _ventiler(racine: Node3D, hauteur: float) -> Array[Rect2]:
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["ventilateurs"]
	if not (regles["modules"] as Dictionary).has(_module):
		return []
	var fiche: Array = regles["modules"][_module]
	var modele: String = fiche[2] if fiche.size() > 2 else regles["modele"]
	var demi: Vector2 = VENTILATEURS[modele][0]
	var v: VentilateurVue = VentilateurVue.new()
	v.name = "Ventilateur"
	v.position = Vector3(fiche[0], hauteur, fiche[1])
	racine.add_child(v)
	objet(v, "Bati", modele, Transform3D.IDENTITY)
	objet(v, "Grille", modele + "_grille", Transform3D.IDENTITY)
	for x: float in VENTILATEURS[modele][1]:
		var helice: MeshInstance3D = objet(v, "Helice", modele + "_helice", Transform3D(Basis.IDENTITY, Vector3(x, 0.16, 0)))
		helice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var lampe: SpotLight3D = SpotLight3D.new()
		lampe.name = "Lampe_ventilateur"
		lampe.position = Vector3(x, 0.42, 0)
		lampe.rotation.x = -PI / 2.0
		lampe.light_color = Color(regles["couleur"][0], regles["couleur"][1], regles["couleur"][2])
		lampe.light_energy = float(regles["lumiere"]) / float(VENTILATEURS[modele][1].size())
		lampe.light_volumetric_fog_energy = 1.6
		lampe.spot_range = 6.0
		lampe.spot_angle = 47.0
		lampe.spot_angle_attenuation = 0.6
		lampe.spot_attenuation = 0.7
		lampe.shadow_enabled = true
		lampe.shadow_blur = 2.0
		lampe.shadow_bias = 0.03
		v.add_child(lampe, true)
	return [Rect2(Vector2(fiche[0], fiche[1]) - demi, demi * 2.0)]


## Le logo de la compagnie, usé, contre une surface : « pose » à son milieu, +Z vers celui qui le lit. En plaque
## peinte et vissée, ou au pochoir à même la tôle.
func logo(parent: Node3D, pose: Transform3D, largeur: float, plaque: bool = false) -> void:
	var image: QuadMesh = QuadMesh.new()
	image.size = Vector2(largeur, largeur * 250.0 / 380.0)
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = "Logo"
	piece.mesh = image
	piece.material_override = matiere("logo_plaque" if plaque else "logo_pochoir")
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.018 if plaque else 0.006))
	parent.add_child(piece, true)
	if plaque:
		var tole: BoxMesh = BoxMesh.new()
		tole.size = Vector3(image.size.x * 0.99, image.size.y * 0.99, 0.014)
		var fond: MeshInstance3D = _piece(parent, "Tole_logo", tole, null, Vector3.ZERO, "rouille") as MeshInstance3D
		fond.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.008))


## L'oiseau de la station, au pochoir bleu : quelqu'un l'a peint à quelques endroits, sans explication. Toujours au milieu
## d'une plaque carrée, voulu par Julien. « mur » : un appui au milieu d'un mur ; « rang » : 0 pour la plaque du milieu, 1 et
## -1 pour ses voisines.
func oiseau(mur: Node3D, rang: int = 0) -> void:
	_pochoir(mur, "Oiseau", "oiseau_pochoir", Transform3D(Basis.IDENTITY, Vector3(rang * TOLES["mur"], PLAQUE_HAUTEUR, 0)),
		Vector2(OISEAU, OISEAU * 622.0 / 1024.0))


## Plaque vissée de data/signaletique.json, dessinée par tools/signaletique.gd. « pose » : contre son support.
func signe(parent: Node3D, nom: String, pose: Transform3D, largeur: float) -> void:
	if not _matieres.has("signe_" + nom):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/signes/%s.png" % nom)
		# Un émail un peu terne : sous une lampe, le blanc éblouirait.
		m.albedo_color = Color(0.74, 0.74, 0.74)
		m.roughness = 0.6
		_matieres["signe_" + nom] = m
	var support: MeshInstance3D = objet(parent, "Plaque_" + nom, "Plaque_signal", pose * Transform3D(Basis.from_scale(Vector3.ONE * largeur / 0.6), Vector3.ZERO))
	var image: MeshInstance3D = MeshInstance3D.new()
	image.name = "Image"
	var carre: QuadMesh = QuadMesh.new()
	carre.size = Vector2(0.592, 0.592 * 300.0 / 840.0)
	image.mesh = carre
	image.material_override = matiere("signe_" + nom)
	image.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	image.position.z = 0.0236
	support.add_child(image)


## Symbole peint au pochoir, dessiné par tools/logo.gd : « douche », « toilettes », « eclair » ou « extincteur ».
func symbole(parent: Node3D, nom: String, pose: Transform3D, largeur: float) -> void:
	_pochoir(parent, "Symbole", "%s_pochoir" % nom, pose, Vector2(largeur, largeur))


## La photo d'Ève (tools/photo_eve.gd), collée de travers avec un bout de ruban ; le bas se décolle un peu du mur.
func photo(parent: Node3D, pose: Transform3D, largeur: float) -> void:
	var taille: Vector2 = Vector2(largeur, largeur * 1.25)
	var outil: SurfaceTool = SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: int in 9:
		for x: int in 9:
			var uv: Vector2 = Vector2(x, y) / 8.0
			outil.set_uv(uv)
			outil.add_vertex(Vector3((uv.x - 0.5) * taille.x, (0.5 - uv.y) * taille.y, 0.09 * largeur * pow(uv.y, 3.0) * (0.35 + 0.65 * uv.x)))
	for y: int in 8:
		for x: int in 8:
			var i: int = y * 9 + x
			for k: int in [i, i + 1, i + 10, i, i + 10, i + 9]:
				outil.add_index(k)
	outil.generate_normals()
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = "Photo"
	piece.mesh = outil.commit()
	piece.material_override = matiere("photo_eve")
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.004))
	parent.add_child(piece, true)
	boite(piece, "Ruban", Vector3(largeur * 0.42, largeur * 0.13, 0.0008), Vector3(-0.02 * largeur, taille.y * 0.485, 0.0006), "etiquette", false).rotation.z = 0.12


## L'affiche « Kestrel 512 » (tools/affiche_kestrel.gd), tenue par trois bouts de ruban jauni. Le coin du bas à droite
## s'est décollé et se recourbe, celui du haut à gauche bâille un peu.
func affiche(parent: Node3D, pose: Transform3D, largeur: float) -> void:
	var taille: Vector2 = Vector2(largeur, largeur * 4.0 / 3.0)
	var cases: Vector2i = Vector2i(24, 32)
	var outil: SurfaceTool = SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: int in cases.y + 1:
		for x: int in cases.x + 1:
			var uv: Vector2 = Vector2(x, y) / Vector2(cases)
			var ici: Vector2 = uv * taille
			var coin: float = clampf(1.0 - (taille.x - ici.x + taille.y - ici.y) / (0.42 * largeur), 0.0, 1.0)
			var haut: float = clampf(1.0 - (ici.x + ici.y) / (0.16 * largeur), 0.0, 1.0)
			var vague: float = 0.0016 * (1.0 + sin(uv.x * 9.0 + uv.y * 4.0) * sin(uv.y * 11.0))
			# Le papier se recourbe : le coin monte et revient vers le milieu.
			var retour: float = 0.05 * largeur * coin * coin
			outil.set_uv(uv)
			outil.add_vertex(Vector3(ici.x - taille.x / 2.0 - retour, taille.y / 2.0 - ici.y + retour,
				vague + 0.11 * largeur * coin * coin + 0.018 * largeur * haut * haut))
	for y: int in cases.y:
		for x: int in cases.x:
			var i: int = y * (cases.x + 1) + x
			var dessous: int = i + cases.x + 1
			for k: int in [i, i + 1, dessous + 1, i, dessous + 1, dessous]:
				outil.add_index(k)
	outil.generate_normals()
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = "Affiche"
	piece.mesh = outil.commit()
	piece.material_override = matiere("affiche_kestrel")
	piece.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.004))
	parent.add_child(piece, true)
	for bout: Array in [[Vector2(-0.44, 0.47), 0.72], [Vector2(0.455, 0.475), -0.80], [Vector2(-0.45, -0.465), -0.70]]:
		boite(piece, "Ruban", Vector3(0.095, 0.026, 0.0008), Vector3(bout[0].x * taille.x, bout[0].y * taille.y, 0.0050), "etiquette", false).rotation.z = bout[1]


func _pochoir(parent: Node3D, nom: String, mat: String, pose: Transform3D, taille: Vector2) -> void:
	var image: QuadMesh = QuadMesh.new()
	image.size = taille
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = nom
	piece.mesh = image
	piece.material_override = matiere(mat)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.transform = pose * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.007))
	parent.add_child(piece, true)


## Goutte qui tombe de ce point, de « chute » mètres. « mouille » : elle laisse le sol humide.
func goutte(parent: Node3D, position: Vector3, chute: float, mouille: bool = false) -> void:
	var g: GoutteVue = GoutteVue.new()
	g.name = "Goutte_eau"
	g.position = position
	g.chute = chute
	parent.add_child(g, true)
	var forme: SphereMesh = SphereMesh.new()
	forme.radius = 0.011
	forme.height = 0.03
	forme.radial_segments = 8
	forme.rings = 4
	_piece(g, "Goutte", forme, null, Vector3.ZERO, "eau")
	son(g, "Son", Vector3.DOWN * chute, -14.0)
	if mouille:
		var tache: QuadMesh = QuadMesh.new()
		tache.size = Vector2(0.62, 0.5)
		tache.orientation = PlaneMesh.FACE_Y
		_piece(g, "Humide", tache, null, Vector3.DOWN * (chute - 0.008), "humide")


func son(parent: Node3D, nom: String, position: Vector3, volume: float) -> void:
	var lecteur: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	lecteur.name = nom
	lecteur.position = position
	lecteur.volume_db = volume
	lecteur.max_distance = 14.0
	parent.add_child(lecteur)


## Conduite qui suit ces points, avec un coude à chacun, des manchons et des suspentes. Sans collision. L'eau passe dans « tuyau »,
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
		_equiper_le_tuyau(parent, points[i - 1], points[i])


## Ce qui tient et assemble un tuyau : un manchon près de chaque coude, et des suspentes quand il court sous le plafond.
func _equiper_le_tuyau(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var longueur: float = a.distance_to(b)
	if longueur < 0.4:
		return
	var sens: Vector3 = a.direction_to(b)
	var droit: Basis = Basis(Quaternion(Vector3.UP, sens)) if sens.y > -0.99 else Basis.IDENTITY
	for place: float in ([0.12, longueur - 0.12] if longueur > 0.7 else [longueur / 2.0]):
		objet(parent, "Manchon", "Manchon", Transform3D(droit, a + sens * place))
	if absf(sens.y) > 0.05 or float(gabarit["hauteur"]) - a.y > 0.2 or a.y > float(gabarit["hauteur"]):
		return
	var nombre: int = maxi(1, roundi(longueur / 1.5))
	for k: int in nombre:
		objet(parent, "Suspente", "Suspente", Transform3D(Basis(Quaternion(Vector3.RIGHT, sens)) if sens.x > -0.99 else Basis.IDENTITY,
			a + sens * longueur * (k + 0.5) / nombre))


## Radiateur à eau, plaqué contre le mur du repère « appui », centré à cette distance.
func radiateur(appui: Node3D, x: float) -> void:
	objet(appui, "Radiateur", "Radiateur", Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))


## Tuyau vertical plaqué contre un mur, avec un raccord qui peut fuir. « appui » : repère au sol
## contre le mur, +Z vers la pièce. « flaque » : son centre, dans ce repère.
## Trois modèles de raccord se suivent : petite vanne de laiton, raccord union, manchon soudé. L'eau est ajoutée par
## construire_scenes.gd.
func point_fuite(appui: Node3D, centre_flaque: Vector3, rayon_flaque: float) -> PointFuite:
	var p: PointFuite = PointFuite.new()
	p.name = "Point_fuite"
	appui.add_child(p)
	objet(p, "Tuyau", "Tuyau_arrivee", Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.08)))
	objet(p, "Raccord", "Raccord_%d" % (_raccords % 3), Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0.08)))
	_raccords += 1
	for y: float in [0.45, 2.0]:
		objet(p, "Collier", "Collier_mur", Transform3D(Basis.IDENTITY, Vector3(0, y, 0.08)))
	var forme: BoxShape3D = BoxShape3D.new()
	forme.size = Vector3(0.45, 0.6, 0.3)
	commande(p, "Commande", Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0.16)), forme)
	var flaque: Node3D = Node3D.new()
	flaque.name = "Flaque"
	flaque.position = centre_flaque
	flaque.visible = false
	p.add_child(flaque)
	var nappe: QuadMesh = QuadMesh.new()
	nappe.size = Vector2.ONE * rayon_flaque * 2.3
	nappe.orientation = PlaneMesh.FACE_Y
	var eau: MeshInstance3D = _piece(flaque, "Eau", nappe, null, Vector3.ZERO, "flaque") as MeshInstance3D
	eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	son(p, "Son", Vector3(0, 1.2, 0.2), 0.0)
	return p


## Boîtier électrique d'un module, contre un mur : il se répare quand il grille. « appui » : repère au sol
## contre le mur, +Z vers la pièce.
func boitier_electrique(appui: Node3D) -> void:
	var b: BoitierVue = BoitierVue.new()
	b.name = "Boitier_electrique"
	appui.add_child(b)
	objet(b, "Coffret", "Coffret_electrique", Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0)))
	cylindre(b, "Gaine", 0.025, float(gabarit["hauteur"]) - 1.7, Vector3(0, (float(gabarit["hauteur"]) + 1.7) / 2.0, 0.05), "sombre", false)
	# Un mot et un symbole au pochoir au milieu de la porte, voulus par Julien : pas de phrase. Le mot est posé à la main, un rien penché.
	_pochoir(b, "Danger", "danger_pochoir", Transform3D(Basis(Vector3.BACK, 0.010), Vector3(0, 1.535, 0.1165)), Vector2(0.224, 0.224 * 124.0 / 500.0))
	symbole(b, "eclair", Transform3D(Basis.IDENTITY, Vector3(0, 1.36, 0.1155)), 0.17)
	var forme: BoxShape3D = BoxShape3D.new()
	forme.size = Vector3(0.42, 0.6, 0.24)
	var geste: Interactif = commande(b, "Commande", Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0.12)), forme)
	voyant(geste, Vector3(0.12, 0.18, 0.0))
	var etincelle: SphereMesh = SphereMesh.new()
	etincelle.radius = 0.008
	etincelle.height = 0.016
	etincelle.radial_segments = 4
	etincelle.rings = 2
	etincelle.material = matiere("neon_chaud")
	var gerbe: CPUParticles3D = CPUParticles3D.new()
	gerbe.name = "Etincelles"
	gerbe.position = Vector3(0, 1.3, 0.14)
	gerbe.mesh = etincelle
	gerbe.emitting = false
	gerbe.amount = 60
	gerbe.lifetime = 0.8
	gerbe.explosiveness = 0.6
	gerbe.direction = Vector3(0, 0.2, 1)
	gerbe.spread = 50.0
	gerbe.initial_velocity_min = 1.0
	gerbe.initial_velocity_max = 2.6
	b.add_child(gerbe)
	var eclair: OmniLight3D = OmniLight3D.new()
	eclair.name = "Eclair"
	eclair.position = Vector3(0, 1.4, 0.35)
	eclair.light_color = Color(0.7, 0.85, 1.0)
	eclair.light_energy = 2.0
	eclair.omni_range = 4.0
	eclair.visible = false
	b.add_child(eclair)
	son(b, "Son", Vector3(0, 1.4, 0.15), -6.0)


## Verre de jus protéiné, posé à l'origine du nœud rendu.
func verre(parent: Node3D, nom: String, position: Vector3) -> Node3D:
	var p: Node3D = Node3D.new()
	p.name = nom
	p.position = position
	parent.add_child(p, true)
	objet(p, "Verre", "Verre_flux", Transform3D.IDENTITY)
	return p


## Assiette de pâte, posée à l'origine du nœud rendu.
func portion(parent: Node3D, nom: String, position: Vector3) -> Node3D:
	var p: Node3D = Node3D.new()
	p.name = nom
	p.position = position
	parent.add_child(p, true)
	objet(p, "Plateau", "Portion_nutri_g", Transform3D.IDENTITY)
	return p


## Bouton mural. Sa face utile regarde +Z dans le repère donné.
func bouton(parent: Node3D, nom: String, pose: Transform3D, mat: String, libelle: String = "") -> Interactif:
	var corps: Interactif = Interactif.new()
	corps.name = nom
	corps.transform = pose
	corps.libelle = libelle
	parent.add_child(corps)
	boite(corps, "Boitier", Vector3(0.2, 0.28, 0.08), Vector3.ZERO, "machine", false)
	# Gros bouton rond dans sa collerette.
	cylindre(corps, "Touche", 0.042, 0.04, Vector3(0, 0, 0.055), mat, false).rotation.x = PI / 2.0
	var collerette: MeshInstance3D = MeshInstance3D.new()
	collerette.name = "Collerette"
	var rond: TorusMesh = TorusMesh.new()
	rond.inner_radius = 0.042
	rond.outer_radius = 0.066
	rond.rings = 28
	rond.ring_segments = 8
	collerette.mesh = rond
	collerette.position = Vector3(0, 0, 0.045)
	collerette.rotation.x = PI / 2.0
	collerette.material_override = matiere("sombre")
	corps.add_child(collerette)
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
