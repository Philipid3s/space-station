class_name Discussion
extends CanvasLayer
## Le joueur parle avec un client : la vue glisse vers son visage, ses réponses s'écrivent en bas, et le joueur choisit
## ses questions. Le temps de la station continue ; seul ce client s'arrête. Ce qu'il dit vient d'Avis.

const CLAIR: Color = Color(0.92, 0.89, 0.80)
const PASSE: Color = Color(0.52, 0.51, 0.47)
const ORANGE: Color = Color(1.0, 0.60, 0.22)

## Discussions menées jusqu'à une vraie question, pour le tutoriel.
var menees: int = 0
var client: Client = null
var choisie: int = 0
## Ce que le client vient de dire, en français ou à trous ; pour les tests.
var derniere: String = ""

var _station: Station
var _joueur: Joueur
var _vue: ClientVue
var _avis: Avis
var _textes: Dictionary
var _cadre: Dictionary
var _camera: Camera3D = Camera3D.new()
var _lampe: OmniLight3D = OmniLight3D.new()
## De 0, la vue du joueur, à 1, le visage.
var _part: float = 0.0
var _finit: bool = false
var _lettres: float = 0.0
var _depuis: float = 0.0
var _axe: Vector3 = Vector3.FORWARD
var _panneau: PanelContainer = PanelContainer.new()
var _nom: Label
var _phrase: Label
var _lignes: Array[Label] = []
var _posees: Array[int] = []


func _init(station: Station, joueur: Joueur) -> void:
	_station = station
	_joueur = joueur
	name = "Discussion"
	layer = 3
	_textes = Reglages.charger("res://data/paroles.json")
	_cadre = _textes["cadre"]
	_avis = Avis.new(_textes["reponses"], Reglages.charger("res://data/simulation.json")["lavage"]["avis"])


func _ready() -> void:
	_camera.name = "Visage"
	_camera.top_level = true
	add_child(_camera)
	# Une lampe douce, un peu de côté, pour que le visage ne reste pas dans le noir.
	_lampe.position = Vector3(-0.35, 0.25, 0.0)
	_lampe.light_color = Color(1.0, 0.87, 0.72)
	_lampe.light_specular = 0.15
	_lampe.omni_range = 1.7
	_lampe.visible = false
	_camera.add_child(_lampe)
	_dessiner()
	_panneau.visible = false


# --- Parler ---

func aborder(vue: ClientVue) -> void:
	if client != null or not _station.clientele.logique.abordable(vue.client):
		return
	_vue = vue
	client = vue.client
	_station.clientele.logique.interlocuteur = client
	_joueur.discussion = self
	_vue.parle = true
	_finit = false
	_part = 0.0
	_posees.clear()
	_axe = _direction()
	var sienne: Camera3D = _joueur.camera()
	_camera.cull_mask = sienne.cull_mask
	_camera.near = sienne.near
	_camera.far = sienne.far
	_camera.attributes = _flou(sienne)
	_cadrer()
	_camera.make_current()
	var v: Visiteur = client.visiteur
	_nom.text = "%s   %s" % [v.nom_complet(), tr(v.profession)]
	_dire("bonjour")
	_choisir(0)


## Pose la question choisie.
func demander() -> void:
	if client == null or _finit:
		return
	if _ecrit():
		_lettres = INF
		return
	var question: String = _textes["questions"][choisie][0]
	if question == "fin":
		_finit = true
	else:
		menees += 1
		if choisie not in _posees:
			_posees.append(choisie)
	_dire(question)
	_choisir(choisie)


func quitter() -> void:
	_finit = true
	_lettres = INF
	_depuis = INF


## Ce que le client sait de la station en ce moment.
func etat() -> Dictionary:
	var a: Arrimage = _station.arrimage
	var s: Simulation = _station.simulation
	var v: Visiteur = client.visiteur
	var surcout: float = 0.0
	for plat: String in a.prix_dus:
		if plat in v.envies or v.servi.has(plat):
			surcout = maxf(surcout, a.prix_dus[plat] - a.prix_normal(plat))
	var piece: String = _station.plan.piece_au_point(_vue.global_position + Vector3.UP * 0.5)
	return {
		"entre": client.est_entre(),
		"danger": _station.defense.incendie.piece != "" or _station.defense.intrus.piece != "",
		"gelee": _station.lavage.gelee_sur_le_chemin(),
		"noir": piece != "" and not s.est_alimente(piece),
		"vue": _station.lavage.belle_vue(),
		"proprete": _station.lavage.proprete_accueil(),
		"surcout": surcout,
		"armoire": s.reserves["pate"] >= 1.0 and s.reserves["jus"] >= 1.0,
		"envies": v.envies.size(),
		"servi": v.servi,
	}


func _dire(question: String) -> void:
	var v: Visiteur = client.visiteur
	derniere = _avis.repondre(question, etat(), v.matricule.hash())
	var phrase: String = tr(derniere)
	_phrase.text = phrase % [tr(v.profession), tr(v.origine)] if question == "qui" else phrase
	_phrase.visible_characters = 0
	_lettres = 0.0
	_depuis = 0.0


func _ecrit() -> bool:
	return _lettres < _phrase.text.length()


# --- Touches ---

## Toutes les touches et les boutons de la souris passent par ici tant que dure la discussion.
func recevoir(evenement: InputEvent) -> void:
	if not evenement.is_pressed() or evenement.is_echo():
		return
	var nombre: int = _lignes.size()
	if evenement is InputEventMouseButton:
		match (evenement as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				demander()
			MOUSE_BUTTON_WHEEL_UP:
				_choisir(posmod(choisie - 1, nombre))
			MOUSE_BUTTON_WHEEL_DOWN:
				_choisir((choisie + 1) % nombre)
	elif evenement.is_action_pressed("ui_cancel"):
		quitter()
	elif evenement.is_action_pressed("interagir") or evenement.is_action_pressed("ui_accept"):
		demander()
	elif evenement.is_action_pressed("avancer") or evenement.is_action_pressed("ui_up"):
		_choisir(posmod(choisie - 1, nombre))
	elif evenement.is_action_pressed("reculer") or evenement.is_action_pressed("ui_down"):
		_choisir((choisie + 1) % nombre)
	elif evenement is InputEventKey:
		var rang: int = (evenement as InputEventKey).physical_keycode - KEY_1
		if rang >= 0 and rang < nombre:
			_choisir(rang)
			demander()


func _choisir(rang: int) -> void:
	choisie = rang
	for k: int in _lignes.size():
		_lignes[k].add_theme_color_override("font_color", ORANGE if k == rang else (PASSE if k in _posees else CLAIR))


# --- Vue ---

func _process(delta: float) -> void:
	if client == null:
		return
	if not is_instance_valid(_vue) or client not in _station.clientele.logique.clients or _joueur.evanoui:
		_finir()
		return
	_lettres += delta * float(_cadre["lettres"])
	_phrase.visible_characters = mini(int(minf(_lettres, 9999.0)), _phrase.text.length())
	if not _ecrit():
		_depuis += delta
	var parti: bool = _finit and _depuis > 1.1
	_part = move_toward(_part, 0.0 if parti else 1.0, delta / float(_cadre["glisse"]))
	_panneau.visible = not parti and _part > 0.5
	_lampe.visible = true
	_lampe.light_energy = float(_cadre["lumiere"]) * _part
	_vue.regarde_vers = _camera.global_position + Vector3.UP * (float(_cadre["tete_assise"]) if client.est_assis() else 0.0)
	# La bouche suit les mots, avec des reprises.
	_vue.paroles = (0.10 + 0.24 * absf(sin(_lettres * 0.55))) * (0.35 + 0.65 * absf(sin(_lettres * 0.13))) if _ecrit() and _part > 0.5 else 0.0
	_cadrer(delta)
	if parti and _part <= 0.0:
		_finir()


func _finir() -> void:
	_station.clientele.logique.interlocuteur = null
	if is_instance_valid(_vue):
		_vue.parle = false
		_vue.paroles = 0.0
	client = null
	_lampe.visible = false
	_panneau.visible = false
	_joueur.camera().make_current()
	_joueur.discussion = null


## Du visage vers la caméra : du côté du joueur, mais jamais dans le dos de quelqu'un d'attablé.
func _direction() -> Vector3:
	var vers: Vector3 = _joueur.camera().global_position - _vue.global_position
	var devant: Vector2 = client.face
	var ecart: float = devant.angle_to(Vector2(vers.x, vers.z))
	var biais: float = deg_to_rad(_cadre["biais"])
	var axe: Vector2 = devant.normalized().rotated(clampf(ecart, -biais, biais))
	return Vector3(axe.x, 0.06, axe.y).normalized()


func _cadrer(delta: float = 1.0) -> void:
	var sienne: Camera3D = _joueur.camera()
	var visage: Vector3 = _vue.personnage.bouche() + Vector3.UP * 0.02
	_axe = _axe.slerp(_direction(), 1.0 - exp(-delta * 5.0)).normalized()
	var loin: float = _cadre["distance"]
	var rayon: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(visage, visage + _axe * (loin + 0.15), 1, [_vue.get_rid(), _joueur.get_rid()])
	var choc: Dictionary = _vue.get_world_3d().direct_space_state.intersect_ray(rayon)
	if not choc.is_empty():
		loin = clampf(visage.distance_to(choc["position"]) - 0.15, 0.45, loin)
	var place: Vector3 = visage + _axe * loin
	var cote: Vector3 = Vector3.UP.cross(_axe).normalized()
	# Le visage reste au-dessus du texte, un peu décalé.
	var vise: Transform3D = Transform3D(Basis.IDENTITY, place).looking_at(visage + cote * float(_cadre["decentre"]) + Vector3.DOWN * 0.07)
	var t: float = smoothstep(0.0, 1.0, _part)
	_camera.global_transform = sienne.global_transform.interpolate_with(vise, t)
	_camera.fov = lerpf(sienne.fov, float(_cadre["champ"]), t)


## Le fond se trouble derrière le visage.
func _flou(sienne: Camera3D) -> CameraAttributes:
	var base: CameraAttributes = sienne.attributes if sienne.attributes != null else _station.attributs_de_vue()
	var reglages: CameraAttributesPractical = base.duplicate() if base is CameraAttributesPractical else CameraAttributesPractical.new()
	reglages.dof_blur_far_enabled = true
	reglages.dof_blur_far_distance = 1.3
	reglages.dof_blur_far_transition = 2.5
	reglages.dof_blur_amount = 0.06
	return reglages


# --- Panneau ---

func _dessiner() -> void:
	var fond: StyleBoxFlat = StyleBoxFlat.new()
	fond.bg_color = Color(0.03, 0.035, 0.035, 0.82)
	fond.border_color = ORANGE
	fond.border_width_top = 2
	fond.set_content_margin_all(26)
	_panneau.add_theme_stylebox_override("panel", fond)
	_panneau.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panneau.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panneau)
	var milieu: CenterContainer = CenterContainer.new()
	_panneau.add_child(milieu)
	var pile: VBoxContainer = VBoxContainer.new()
	pile.add_theme_constant_override("separation", 14)
	milieu.add_child(pile)
	_nom = _texte(22, ORANGE)
	# Un nom ne se traduit pas ; la profession l'est déjà.
	_nom.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pile.add_child(_nom)
	_phrase = _texte(33, CLAIR)
	_phrase.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_phrase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_phrase.custom_minimum_size = Vector2(1180, 92)
	pile.add_child(_phrase)
	var grille: GridContainer = GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 40)
	grille.add_theme_constant_override("v_separation", 12)
	pile.add_child(grille)
	for k: int in _textes["questions"].size():
		var ligne: HBoxContainer = HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 14)
		var numero: Label = _texte(22, PASSE)
		numero.text = str(k + 1)
		ligne.add_child(numero)
		var question: Label = _texte(22, CLAIR)
		question.text = _textes["questions"][k][1]
		question.custom_minimum_size = Vector2(540, 0)
		ligne.add_child(question)
		grille.add_child(ligne)
		_lignes.append(question)


func _texte(corps: int, couleur: Color) -> Label:
	var etiquette: Label = Label.new()
	etiquette.add_theme_font_override("font", EcranPoste.POLICE)
	etiquette.add_theme_font_size_override("font_size", corps)
	etiquette.add_theme_color_override("font_color", couleur)
	return etiquette
