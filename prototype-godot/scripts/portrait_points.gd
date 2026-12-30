class_name PortraitPoints
extends TextureRect
## Buste en points verts : la vraie personne, la même qui marche dans la station, filmée dans un petit studio
## à part. L'image est minuscule, puis shaders/portrait.gdshader la réduit à quelques verts et l'agrandit.

const POINTS: Vector2i = Vector2i(138, 174)
## De l'objectif au visage, en mètres, et hauteur visée sous les yeux.
const RECUL: float = 1.9
const SOUS_LES_YEUX: float = 0.055

var _studio: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()
var _trouble: ShaderMaterial = ShaderMaterial.new()
var _modele: Personnage = null
var _apparence: Apparence = null


func _init(place: Rect2) -> void:
	position = place.position
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = place.size
	# Le dessin de l'écran passe devant.
	show_behind_parent = true


func _ready() -> void:
	_studio.size = POINTS
	_studio.own_world_3d = true
	_studio.transparent_bg = true
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	_camera.fov = 14.5
	_studio.add_child(_camera)
	var ambiance: Environment = Environment.new()
	ambiance.background_mode = Environment.BG_COLOR
	ambiance.background_color = Color.BLACK
	ambiance.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiance.ambient_light_color = Color.WHITE
	ambiance.ambient_light_energy = 0.22
	_camera.environment = ambiance
	# Une lampe de côté, une autre derrière pour détacher les contours.
	for lampe: Array in [[Vector3(-0.75, 0.7, -0.9), 1.65, true], [Vector3(1.0, 0.35, 0.55), 1.5, false], [Vector3(0.5, 0.0, -1.0), 0.45, false]]:
		var lumiere: DirectionalLight3D = DirectionalLight3D.new()
		lumiere.light_energy = lampe[1]
		lumiere.shadow_enabled = lampe[2]
		lumiere.directional_shadow_max_distance = 4.0
		_studio.add_child(lumiere)
		lumiere.look_at_from_position(lampe[0], Vector3.ZERO)
	_trouble.shader = load("res://shaders/portrait.gdshader")
	_trouble.set_shader_parameter("points", Vector2(POINTS))
	material = _trouble
	texture = _studio.get_texture()


## « devoile » : part déjà balayée. « lacet » : rotation de la tête. « parole » : ouverture de la bouche, de 0 à 1.
func montrer(apparence: Apparence, devoile: float, lacet: float, parole: float = 0.0) -> void:
	if apparence != _apparence:
		_apparence = apparence
		if _modele != null:
			_modele.queue_free()
		_modele = Personnage.new(apparence)
		_studio.add_child(_modele)
		var yeux: float = _modele.hauteur_des_yeux()
		_camera.look_at_from_position(Vector3(0, yeux - SOUS_LES_YEUX + 0.02, -RECUL), Vector3(0, yeux - SOUS_LES_YEUX, 0))
	_modele.rotation.y = lacet
	_modele.regard.parole = parole
	_trouble.set_shader_parameter("devoile", devoile)
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
