class_name PortraitPoints
extends TextureRect
## Buste en gros points verts, dessiné par shaders/portrait.gdshader. Il est calculé à sa vraie taille,
## puis agrandi : l'image est la même, pour seize fois moins de calculs.

const POINTS: Vector2i = Vector2i(92, 116)

var _studio: SubViewport = SubViewport.new()
var _trouble: ShaderMaterial = ShaderMaterial.new()


func _init(place: Rect2) -> void:
	position = place.position
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = place.size
	# Le dessin de l'écran passe devant.
	show_behind_parent = true


func _ready() -> void:
	_studio.size = POINTS
	_studio.disable_3d = true
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	var modele: ColorRect = ColorRect.new()
	modele.size = POINTS
	_trouble.shader = load("res://shaders/portrait.gdshader")
	_trouble.set_shader_parameter("points", Vector2(POINTS))
	modele.material = _trouble
	_studio.add_child(modele)
	texture = _studio.get_texture()


## « visage » : réglages du portrait. « devoile » : part déjà balayée. « lacet » : rotation de la tête.
## « parole » : ouverture de la bouche, de 0 à 1.
func montrer(visage: Dictionary, devoile: float, lacet: float, parole: float = 0.0) -> void:
	for reglage: String in visage:
		_trouble.set_shader_parameter(reglage, visage[reglage])
	_trouble.set_shader_parameter("devoile", devoile)
	_trouble.set_shader_parameter("lacet", lacet)
	_trouble.set_shader_parameter("parole", parole)
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
