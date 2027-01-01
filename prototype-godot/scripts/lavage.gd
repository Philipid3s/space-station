class_name Lavage
extends Node3D
## La saleté des murs et des sols, et le nettoyeur haute pression qui l'enlève. Les règles sont dans Crasse, le
## dessin dans shaders/crasse.gdshader.

const MATIERE: String = "res://shaders/crasse.gdshader"
## Secondes entre deux calculs de la propreté affichée.
const PERIODE: float = 0.2

## Pièce -> sa saleté.
var crasses: Dictionary[String, Crasse] = {}

var _station: Station
var _joueur: Joueur
var _regles: Dictionary
var _buse: Dictionary
var _matieres: Dictionary[String, ShaderMaterial] = {}
var _images: Dictionary[String, ImageTexture] = {}
var _gelees: Dictionary[String, ImageTexture] = {}
## Pièce -> les formes de chacune de ses surfaces.
var _formes: Dictionary[String, Array] = {}
var _grain: NoiseTexture2D = NoiseTexture2D.new()
var _eclats: CPUParticles3D
var _brume: CPUParticles3D
var _ding: AudioStreamPlayer = AudioStreamPlayer.new()
## Où le jet touchait à l'étape d'avant, ou INF s'il ne tirait pas.
var _avant: Vector3 = Vector3.INF
var _attente: float = 0.0
var _suivi: float = 0.0
var _reperage: float = 0.0
## La pièce qu'on nettoie : celle que vise le joueur, sinon celle où il est.
var _piece: String = ""
## Surfaces dont on ne sait pas encore ce que le joueur atteint : pièce et rang. Une par étape de physique.
var _a_relever: Array[Array] = []
var _yeux: Dictionary[String, PackedVector3Array] = {}


func _init(station: Station, joueur: Joueur) -> void:
	name = "Lavage"
	_station = station
	_joueur = joueur
	_regles = Reglages.charger("res://data/simulation.json")["lavage"]
	_buse = _regles["buse"]
	var bruit: FastNoiseLite = FastNoiseLite.new()
	bruit.seed = 9
	bruit.frequency = 0.014
	bruit.fractal_octaves = 5
	_grain.seamless = true
	_grain.generate_mipmaps = true
	_grain.noise = bruit
	_eclats = (load("res://scenes/eclats.tscn") as PackedScene).instantiate()
	add_child(_eclats)
	_brume = _eclats.get_node("Brume")
	add_child(_ding)


func _ready() -> void:
	for id: String in _station.plan.pieces:
		equiper(id, false)
	_station.defense.intrus.eclate.connect(_souiller)


## Un module qu'on vient de poser est propre.
func equiper(id: String, neuf: bool) -> void:
	var type: String = _station.plan.types[id]
	var module: Node3D = _station.get_node(id)
	var vers_piece: Transform3D = module.global_transform.affine_inverse()
	var surfaces: Array[Node] = module.find_children("*", "SurfaceLavable", true, false)
	if surfaces.is_empty():
		return
	var crasse: Crasse = Crasse.new(_regles, _station.plan.noms[id], 0.0 if neuf else _selon("depart", type), _selon("heures", type))
	var noms: PackedStringArray = []
	var reperes: Array[Transform3D] = []
	var tailles: Array[Vector2] = []
	for surface: SurfaceLavable in surfaces:
		noms.append(surface.designation)
		reperes.append(vers_piece * surface.global_transform)
		# Le haut des murs reste propre.
		var debout: bool = absf(reperes[-1].basis.z.y) < 0.7
		tailles.append(Vector2(surface.largeur, minf(surface.hauteur, _regles["depot"]["mur"][1]) if debout else surface.hauteur))
	var definition: Dictionary = _station.plan.pieces[id]
	crasse.etaler(noms, reperes, tailles, Depot.new(_regles["depot"], PlanStation.interieur(definition), Depot.passages_de(definition), hash(id)))
	crasses[id] = crasse
	var matiere: ShaderMaterial = ShaderMaterial.new()
	matiere.shader = load(MATIERE)
	# Avant les vitres et les flammes, qui sont devant.
	matiere.render_priority = -10
	_images[id] = ImageTexture.create_from_image(_image(crasse, crasse.octets))
	_gelees[id] = ImageTexture.create_from_image(_image(crasse, crasse.restes))
	matiere.set_shader_parameter("gelee", _gelees[id])
	matiere.set_shader_parameter("masque", _images[id])
	matiere.set_shader_parameter("depot", ImageTexture.create_from_image(_image(crasse, crasse.depots)))
	matiere.set_shader_parameter("zones", ImageTexture.create_from_image(_image(crasse, crasse.zones)))
	matiere.set_shader_parameter("montee", float(_regles["zones"]["montee"]))
	matiere.set_shader_parameter("grain", _grain)
	matiere.set_shader_parameter("maille", float(_regles["maille"]))
	matiere.set_shader_parameter("vers_piece", Projection(vers_piece))
	matiere.set_shader_parameter("niveau", crasse.niveau)
	_matieres[id] = matiere
	_formes[id] = []
	for k: int in surfaces.size():
		var pan: Crasse.Pan = crasse.pans[k]
		var formes: Array[MeshInstance3D] = _habiller(surfaces[k] as SurfaceLavable, matiere)
		for forme: MeshInstance3D in formes:
			forme.set_instance_shader_parameter("coin", pan.repere.origin)
			forme.set_instance_shader_parameter("axe_x", pan.repere.basis.x)
			forme.set_instance_shader_parameter("axe_y", pan.repere.basis.y)
			forme.set_instance_shader_parameter("place", Vector2(pan.place))
			forme.set_instance_shader_parameter("taille", pan.taille)
		_formes[id].append(formes)
		_a_relever.append([id, k])


func _habiller(surface: SurfaceLavable, matiere: ShaderMaterial) -> Array[MeshInstance3D]:
	var formes: Array[MeshInstance3D] = []
	for chemin: NodePath in surface.formes:
		var forme: MeshInstance3D = surface.get_node(chemin)
		forme.material_overlay = matiere
		formes.append(forme)
	for plaque: Rect2 in surface.plaques:
		var voile: MeshInstance3D = MeshInstance3D.new()
		var carre: QuadMesh = QuadMesh.new()
		carre.size = plaque.size
		voile.mesh = carre
		voile.material_override = matiere
		voile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		voile.position = Vector3(plaque.get_center().x, plaque.get_center().y, 0.004)
		surface.add_child(voile)
		formes.append(voile)
	return formes


func _selon(reglage: String, type: String) -> float:
	return _regles[reglage].get(type, _regles[reglage]["defaut"])


func _image(crasse: Crasse, cases: PackedByteArray) -> Image:
	return Image.create_from_data(crasse.dimensions.x, crasse.dimensions.y, false, Image.FORMAT_R8, cases)


## Le temps passe. À appeler pendant une étape de physique.
func avancer(delta: float) -> void:
	var heures: float = _station.simulation.heures(delta)
	for id: String in crasses:
		crasses[id].avancer(heures)
	if not _a_relever.is_empty():
		var suivant: Array = _a_relever.pop_front()
		_relever(suivant[0], suivant[1])
	_suivi -= delta
	if _suivi <= 0.0 and _a_relever.is_empty():
		_suivi = 1.0
		_station.simulation.souillee = ""
		for id: String in crasses:
			if crasses[id].souillee:
				crasses[id].souillee = crasses[id].gelee_a_laver()
			if crasses[id].souillee:
				_station.simulation.souillee = id


## Un amas du blob éclate : il éclabousse autour de lui, et le sol en dessous.
func _souiller(id: String, point: Vector3) -> void:
	if not crasses.has(id):
		return
	var ici: Vector3 = _station.plan.poses[id].affine_inverse() * point
	var rayon: float = randf_range(_regles["restes"]["rayon"][0], _regles["restes"]["rayon"][1])
	crasses[id].souiller(ici, rayon)
	if ici.y > 0.2:
		crasses[id].souiller(Vector3(ici.x, 0.02, ici.z), rayon)


func _process(delta: float) -> void:
	_reperage = move_toward(_reperage, float(_joueur.mains.objet == Mains.NETTOYEUR and _joueur.repere_la_salete()), delta * 5.0)
	for id: String in crasses:
		if crasses[id].change:
			crasses[id].change = false
			_images[id].update(_image(crasses[id], crasses[id].octets))
		if crasses[id].restes_changent:
			crasses[id].restes_changent = false
			_gelees[id].update(_image(crasses[id], crasses[id].restes))
		_matieres[id].set_shader_parameter("niveau", crasses[id].niveau)
		_matieres[id].set_shader_parameter("reperage", _reperage)


# --- Avis des visiteurs ---

## Propreté des pièces où passent les clients, de 0 à 1.
func proprete_accueil() -> float:
	var total: float = 0.0
	var nombre: int = 0
	for id: String in crasses:
		var type: String = _station.plan.types[id]
		if type in Defense.CHEMIN_CLIENTS or id == PlanStation.COLONNE:
			total += crasses[id].proprete()
			nombre += 1
	return total / nombre if nombre > 0 else 1.0


## Ce qui reste du contentement d'un client dans une station dans cet état : 1 dans une station propre, plus avec une belle vue.
func accueil() -> float:
	return note_d_accueil(_regles["avis"], proprete_accueil(), belle_vue())


static func note_d_accueil(regles: Dictionary, proprete: float, vue: bool) -> float:
	return 1.0 - float(regles["effet"]) * (1.0 - proprete) + (float(regles["vue"]) if vue else 0.0)


## Vrai si les clients ont un observatoire éclairé où passer le temps.
func belle_vue() -> bool:
	var id: Variant = _station.plan.types.find_key("observatoire")
	return id != null and _station.simulation.est_alimente(id)


## Vrai si un blob a laissé sa gelée là où passent les clients.
func gelee_sur_le_chemin() -> bool:
	return crasses.has(_station.simulation.souillee) and _station.plan.types[_station.simulation.souillee] in Defense.CHEMIN_CLIENTS


## Ce que les clients d'un vaisseau disent en partant : ce qui leur a déplu, ou leur plaisir.
func remarque(arrimage: Arrimage) -> String:
	if arrimage.satisfaction() < 0.0:
		return ""
	var plaintes: Array[String] = arrimage.reproches.duplicate()
	if proprete_accueil() < float(_regles["avis"]["sale"]):
		plaintes.push_front("de la saleté")
	if gelee_sur_le_chemin():
		plaintes.push_front("de la gelée verte par terre")
	if plaintes.is_empty() and belle_vue():
		return "Ils ont adoré la vue depuis l'observatoire."
	if plaintes.is_empty():
		return "Ils ont trouvé la station impeccable." if proprete_accueil() >= float(_regles["avis"]["impeccable"]) else ""
	return "Ils se plaignent %s." % (plaintes[0] if plaintes.size() == 1 else ", ".join(plaintes.slice(0, -1)) + " et " + plaintes[-1])


# --- Jet ---

## Le jet, quand le joueur l'a en main. À appeler pendant une étape de physique, après Defense.vivre.
func vivre(delta: float) -> void:
	var vue: LanceFlammesVue = _joueur.arme(Mains.NETTOYEUR)
	vue.tire = false
	vue.decape = move_toward(vue.decape, 0.0, delta * 6.0)
	_joueur.progres = -1.0
	_joueur.conseil = []
	if _joueur.mains.objet != Mains.NETTOYEUR:
		_couper()
		return
	var choc: Dictionary = _viser()
	_mesurer(delta, choc)
	if crasses.has(_piece):
		_joueur.progres = crasses[_piece].proprete()
		_joueur.progres_nom = crasses[_piece].nom
	var simulation: Simulation = _station.simulation
	if simulation.reserves["eau_propre"] <= 0.0:
		_joueur.conseil = ["Nettoyeur haute pression", "Plus d'eau propre."]
		_couper()
		return
	_joueur.conseil = ["Nettoyeur haute pression", "{tirer} : laver.\n{reperer}, maintenu : voir la saleté et guider le jet sans tourner la tête."]
	if not _joueur.appuie_sur_la_detente():
		_couper()
		return
	var eau: float = simulation.prelever("eau_propre", float(_buse["debit"]) * delta)
	simulation.ajouter("eau_usee", eau * float(_regles["eau_rendue"]))
	vue.tire = true
	_arroser(vue, choc, delta)


func _viser() -> Dictionary:
	var camera: Transform3D = _joueur.camera().global_transform
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		camera.origin, camera.origin - _joueur.visee().z * float(_buse["portee"]), 1, [_joueur.get_rid()]))


func _arroser(vue: LanceFlammesVue, choc: Dictionary, delta: float) -> void:
	var camera: Transform3D = _joueur.camera().global_transform
	var portee: float = _buse["portee"]
	_eclats.emitting = not choc.is_empty()
	_brume.emitting = _eclats.emitting
	vue.viser(choc.get("position", camera.origin - _joueur.visee().z * portee))
	if choc.is_empty():
		_avant = Vector3.INF
		return
	var point: Vector3 = choc["position"]
	_eclats.global_position = point + (choc["normal"] as Vector3) * 0.03
	_eclats.direction = choc["normal"]
	var rayon: float = lerpf(_buse["rayon"][0], _buse["rayon"][1], camera.origin.distance_to(point) / portee)
	# Le mouvement du poignet entre deux étapes laisse une trace continue, sauf s'il saute d'un objet à l'autre.
	var de: Vector3 = point if _avant.distance_to(point) > float(_buse["trace"]) else _avant
	var enleve: float = 0.0
	var gelee: float = 0.0
	for id: String in crasses:
		var pose: Transform3D = _station.plan.poses[id].affine_inverse()
		enleve += crasses[id].laver(pose * de, pose * point, rayon, delta / float(_buse["duree"]))
		gelee += crasses[id].gelee
	_avant = point
	if enleve > 0.0005:
		vue.decape = 1.0
	# Les gouttes emportent la crasse.
	_eclats.color = Color(0.85, 0.93, 1.0).lerp(Color(0.3, 0.55, 0.1) if gelee > 0.5 else Color(0.42, 0.33, 0.2), vue.decape)


func _couper() -> void:
	_avant = Vector3.INF
	_eclats.emitting = false
	_brume.emitting = false


## Retient la pièce qu'on nettoie, et fête les surfaces qui viennent d'être finies.
func _mesurer(delta: float, choc: Dictionary) -> void:
	_attente -= delta
	if _attente > 0.0:
		return
	_attente = PERIODE
	for id: String in crasses:
		for pan: int in crasses[id].surfaces_finies():
			_feter(id, pan)
	var ici: Vector3 = _joueur.camera().global_position
	if not choc.is_empty():
		ici = (choc["position"] as Vector3) + (choc["normal"] as Vector3) * 0.1
	_piece = _station.plan.piece_au_point(ici)


## Une surface est finie : elle brille un instant, avec une note claire ; toute la pièce, un petit air.
func _feter(id: String, pan: int) -> void:
	var toute: bool = crasses[id].proprete() >= float(_regles["fini"])
	_ding.stream = Sons.piece_propre() if toute else Sons.surface_propre()
	_ding.play()
	if toute:
		_station.voix().montrer("%s : comme neuf." % crasses[id].nom)
	var briller: Tween = create_tween()
	briller.tween_method(func(valeur: float) -> void:
		for forme: MeshInstance3D in _formes[id][pan]:
			forme.set_instance_shader_parameter("eclat", valeur), 1.0, 0.0, 0.7).set_ease(Tween.EASE_OUT)


func _relever(id: String, pan: int) -> void:
	var espace: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var plan: PlanStation = _station.plan
	var pose: Transform3D = plan.poses[id]
	if not _yeux.has(id):
		var dedans: PackedVector2Array = Geometry2D.offset_polygon(PlanStation.interieur(plan.pieces[id]), -0.45, Geometry2D.JOIN_MITER)[0]
		_yeux[id] = Portee.yeux(espace, pose, dedans, plan.pieces[id]["niveaux"].values() if id == PlanStation.COLONNE else [0.0])
	# Le point est pris juste sous la surface, pour que le rayon la touche.
	crasses[id].relever(pan, func(point: Vector3, normale: Vector3) -> bool:
		return Portee.atteint(espace, pose * (point - normale * 0.02), _yeux[id], float(_buse["portee"]) - 0.3, 0.1, true))
	if not _a_relever.any(func(reste: Array) -> bool: return reste[0] == id):
		_yeux.erase(id)
