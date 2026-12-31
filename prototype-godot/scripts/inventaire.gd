class_name Inventaire
extends CanvasLayer
## Le sac à dos ouvert et la barre rapide, dans le style des écrans de la station. Les règles sont dans Mains, les
## dessins dans ImageSac et ImageBarre. Le temps continue pendant que le sac est ouvert.

const VERRE: String = "res://shaders/crt_interface.gdshader"
## Secondes entre deux images d'un panneau qui ne change pas.
const PERIODE: float = 0.25
## Au-delà de cette distance, la souris traîne l'objet au lieu de cliquer dessus.
const DEBUT_GLISSE: float = 8.0

var ouvert: bool = false

var _mains: Mains
var _icones: Dictionary[String, Icone] = {}
var _sac: ImageSac
var _barre: ImageBarre
var _panneaux: Dictionary[Control, TextureRect] = {}
var _attente: float = 0.0
## Où la souris a appuyé, et si elle a bougé depuis.
var _appui: Vector2
var _glisse: bool = false
var _depuis_barre: int = -1


## « modeles » : un enfant par objet qu'on peut porter, à son nom.
func _init(mains: Mains, modeles: Node3D) -> void:
	name = "Inventaire"
	layer = 2
	_mains = mains
	for modele: Node in modeles.get_children():
		_icones[String(modele.name)] = Icone.new(modele as Node3D, _mains.fiche(modele.name)["lacet"])


func _ready() -> void:
	_barre = ImageBarre.new(_mains, _icones)
	_sac = ImageSac.new(_mains, _icones)
	for image: Control in [_barre, _sac]:
		var vue: SubViewport = SubViewport.new()
		vue.size = Vector2i(image.size)
		vue.disable_3d = true
		vue.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vue)
		vue.add_child(image)
		var verre: TextureRect = TextureRect.new()
		verre.texture = vue.get_texture()
		verre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var matiere: ShaderMaterial = ShaderMaterial.new()
		matiere.shader = load(VERRE)
		matiere.set_shader_parameter("balayage", roundf(image.size.y / 3.0))
		matiere.set_shader_parameter("opacite", 0.82 if image == _barre else 0.96)
		verre.material = matiere
		add_child(verre)
		_panneaux[image] = verre
	_panneaux[_sac].visible = false


func ouvrir(ouvrir_le_sac: bool) -> void:
	if ouvert == ouvrir_le_sac:
		return
	ouvert = ouvrir_le_sac
	_lacher()
	_panneaux[_sac].visible = ouvert
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ouvert else Input.MOUSE_MODE_CAPTURED
	_redessiner()


## Coin du sac à l'écran.
func coin() -> Vector2:
	return _panneaux[_sac].position


## Cache la barre quand le joueur est assis devant un écran.
func montrer_la_barre(montrer: bool) -> void:
	_panneaux[_barre].visible = montrer and not ouvert


func _process(delta: float) -> void:
	var ecran: Vector2 = get_viewport().get_visible_rect().size
	_panneaux[_sac].position = ((ecran - _sac.size) / 2.0).round()
	_panneaux[_barre].position = Vector2((ecran.x - _barre.size.x) / 2.0, ecran.y - _barre.size.y - 18.0).round()
	_attente -= delta
	if _attente <= 0.0:
		_redessiner()


func _redessiner() -> void:
	_attente = PERIODE
	for image: Control in _panneaux:
		if _panneaux[image].visible or image == _barre:
			image.queue_redraw()
			(image.get_parent() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## Renvoie vrai si le sac ou la barre s'est servi de cette touche.
func recevoir(evenement: InputEvent) -> bool:
	if evenement.is_action_pressed("sac") or (ouvert and evenement.is_action_pressed("ui_cancel")):
		ouvrir(not ouvert)
		return true
	for touche: int in _mains.barre.size():
		if evenement.is_action_pressed("barre_%d" % (touche + 1)):
			var vise: Mains.Paquet = _sac.paquet_vise() if ouvert else null
			if vise != null:
				_mains.affecter(vise, touche)
			else:
				_mains.basculer(touche)
			_redessiner()
			return true
	if not ouvert:
		return false
	if evenement is InputEventMouse:
		_souris(evenement as InputEventMouse)
		_redessiner()
		return true
	if evenement.is_action_pressed("tourner"):
		_tourner()
		_redessiner()
		return true
	# Le panneau de test s'ouvre par-dessus une vue sans sac.
	if evenement.is_action_pressed("essais"):
		ouvrir(false)
		return false
	return evenement is InputEventKey


func _souris(evenement: InputEventMouse) -> void:
	_sac.souris = evenement.position - _panneaux[_sac].position
	if evenement is InputEventMouseMotion:
		_glisse = _glisse or _sac.souris.distance_to(_appui) > DEBUT_GLISSE
		return
	var bouton: InputEventMouseButton = evenement as InputEventMouseButton
	if bouton.button_index == MOUSE_BUTTON_RIGHT and bouton.pressed:
		_tourner()
	elif bouton.button_index == MOUSE_BUTTON_LEFT:
		if bouton.pressed:
			_saisir()
		else:
			_poser()


func _saisir() -> void:
	_appui = _sac.souris
	_glisse = false
	_sac.traine = _sac.paquet_vise()
	if _sac.traine == null:
		return
	_depuis_barre = _sac.touche_visee()
	_sac.taille = _sac.traine.taille
	_sac.prise = Vector2(_sac.taille) * ImageSac.CASE / 2.0 if _depuis_barre >= 0 \
		else _sac.souris - ImageSac.GRILLE - Vector2(_sac.traine.place) * ImageSac.CASE


func _poser() -> void:
	var paquet: Mains.Paquet = _sac.traine
	if paquet == null:
		return
	if not _glisse:
		_mains.tenir(paquet)
	elif _sac.touche_visee() >= 0:
		_mains.affecter(paquet, _sac.touche_visee())
	elif _sac.sur_la_grille():
		_mains.deplacer(paquet, _sac.arrivee())
	elif _depuis_barre >= 0:
		_mains.liberer(_depuis_barre)
	_lacher()


## Un quart de tour. L'objet reste centré sous la souris.
func _tourner() -> void:
	if _sac.traine != null:
		_sac.taille = Vector2i(_sac.taille.y, _sac.taille.x)
		_sac.prise = Vector2(_sac.taille) * ImageSac.CASE / 2.0
		_glisse = true


func _lacher() -> void:
	_sac.traine = null
	_glisse = false
	_depuis_barre = -1
