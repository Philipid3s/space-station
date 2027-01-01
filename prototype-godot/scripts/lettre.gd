class_name Lettre
extends Control
## La lettre du groupe au nouvel employé, sur un vieil écran cathodique : elle s'écrit seule au début d'une partie.
## Textes au choix dans data/bienvenue.json. Le tube et son cadre : shaders/lettre_crt.gdshader.

const FICHIER: String = "res://data/bienvenue.json"
const TAILLE: Vector2i = Vector2i(1560, 1040)
const VERT: Color = Color(0.86, 0.86, 0.86)
const MARGE: float = 150.0

var _regles: Dictionary = Reglages.charger(FICHIER)
var _vue: SubViewport = SubViewport.new()
var _page: VBoxContainer = VBoxContainer.new()
var _invite: Label
var _tube: ShaderMaterial = ShaderMaterial.new()
var _ecriture: Tween
## Le grand logo du groupe, avant la lettre : part de l'orbite déjà dessinée.
var _enseigne: Control = Control.new()
var _part: float = 0.0
## Mise sous tension du tube, puis son ronflement tant que la lettre est là.
var _allumage: AudioStreamPlayer = AudioStreamPlayer.new()
var _ronflement: AudioStreamPlayer = AudioStreamPlayer.new()
## Bruit du terminal pendant que la lettre s'écrit.
var _bruit: AudioStreamPlayer = AudioStreamPlayer.new()
var _ecrites: int = 0
var _lignes: int = 0
var _attente: float = 0.0


func _init(date: String) -> void:
	name = "Lettre"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	var noir: ColorRect = ColorRect.new()
	noir.color = Color(0.004, 0.005, 0.005)
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(noir)
	_vue.size = TAILLE
	_vue.transparent_bg = false
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vue)
	var fond: ColorRect = ColorRect.new()
	fond.color = Color.BLACK
	fond.size = TAILLE
	_vue.add_child(fond)
	_page.position = Vector2(MARGE, 92.0)
	_page.size = Vector2(TAILLE.x - 2.0 * MARGE, 0)
	_page.add_theme_constant_override("separation", 7)
	_vue.add_child(_page)
	_enseigne.size = TAILLE
	_enseigne.draw.connect(func() -> void: LogoCompagnie.dessiner(_enseigne, Vector2(TAILLE.x / 2.0, 400.0), 3.4, _part))
	_vue.add_child(_enseigne)
	for ligne: Array in [["Kessler-Moriyama", 77, 720.0], ["Nous comptons sur vous. Nous comptons tout.", 33, 830.0]]:
		var nom: Label = _texte(ligne[0], ligne[1])
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nom.position = Vector2(0, ligne[2])
		nom.size.x = TAILLE.x
		_enseigne.add_child(nom)
	_page.add_child(_en_tete(date))
	_page.add_child(_vide(16.0))
	for ligne: String in _regles["textes"][_regles["choisi"]]:
		_page.add_child(_vide(9.0) if ligne == "" else _texte(ligne))
	_page.add_child(_vide(12.0))
	_invite = _texte("Prendre mon poste : Entrée")
	_page.add_child(_invite)
	var ecran: TextureRect = TextureRect.new()
	ecran.texture = _vue.get_texture()
	_tube.shader = load("res://shaders/lettre_crt.gdshader")
	_tube.set_shader_parameter("image", _vue.get_texture())
	_tube.set_shader_parameter("format", float(TAILLE.x) / TAILLE.y)
	ecran.material = _tube
	ecran.set_anchors_preset(Control.PRESET_CENTER)
	ecran.offset_left = -TAILLE.x / 2.0
	ecran.offset_right = TAILLE.x / 2.0
	ecran.offset_top = -TAILLE.y / 2.0
	ecran.offset_bottom = TAILLE.y / 2.0
	add_child(ecran)
	_bruit.stream = Sons.caractere()
	_bruit.max_polyphony = 4
	_allumage.stream = Sons.allumage()
	_ronflement.stream = Sons.tube()
	for cas: Array in [[_bruit, "volume_db"], [_allumage, "allumage_db"], [_ronflement, "ronflement_db"]]:
		(cas[0] as AudioStreamPlayer).volume_db = _regles["bruit"][cas[1]]
		add_child(cas[0])


## Le logo du groupe, puis un bandeau plein comme sur les autres écrans de la station.
func _en_tete(date: String) -> Control:
	var tete: HBoxContainer = HBoxContainer.new()
	tete.add_theme_constant_override("separation", 26)
	var logo: Control = Control.new()
	logo.custom_minimum_size = Vector2(124, 116)
	logo.draw.connect(func() -> void: LogoCompagnie.dessiner(logo, Vector2(64, 58), 0.72))
	tete.add_child(logo)
	var bandeau: Control = _bandeau(["Kessler-Moriyama", _regles["matricule"], date])
	bandeau.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bandeau.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tete.add_child(bandeau)
	return tete


func _bandeau(textes: Array) -> Control:
	var bandeau: PanelContainer = PanelContainer.new()
	var plein: StyleBoxFlat = StyleBoxFlat.new()
	plein.bg_color = VERT
	plein.set_content_margin_all(5)
	plein.content_margin_left = 14
	plein.content_margin_right = 14
	bandeau.add_theme_stylebox_override("panel", plein)
	var ligne: HBoxContainer = HBoxContainer.new()
	for texte: String in textes:
		var etiquette: Label = _texte(texte)
		etiquette.add_theme_color_override("font_color", Color.BLACK)
		etiquette.autowrap_mode = TextServer.AUTOWRAP_OFF
		etiquette.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][ligne.get_child_count()]
		ligne.add_child(etiquette)
	bandeau.add_child(ligne)
	return bandeau


func _texte(texte: String, corps: int = _regles["corps"]) -> Label:
	var etiquette: Label = Label.new()
	etiquette.text = texte
	etiquette.uppercase = true
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette.add_theme_font_override("font", EcranPoste.POLICE)
	etiquette.add_theme_font_size_override("font_size", corps)
	etiquette.add_theme_constant_override("line_spacing", 2)
	etiquette.add_theme_color_override("font_color", VERT)
	return etiquette


func _vide(haut: float) -> Control:
	var vide: Control = Control.new()
	vide.custom_minimum_size.y = haut
	return vide


## Le tube s'allume, le logo du groupe se dessine, puis la lettre s'écrit ligne après ligne.
func ouvrir() -> void:
	visible = true
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_ecriture = create_tween()
	_ecrites = 0
	_lignes = 0
	_attente = 0.0
	_tube.set_shader_parameter("allume", 0.0)
	_ecriture.tween_interval(0.25)
	_ecriture.tween_callback(func() -> void:
		_allumage.play()
		_ronflement.play())
	_ecriture.tween_interval(0.1)
	_ecriture.tween_method(func(part: float) -> void: _tube.set_shader_parameter("allume", part), 0.0, 1.0, 0.7)
	_enseigne.visible = true
	_page.visible = false
	_ecriture.tween_method(func(part: float) -> void:
		_part = part
		_enseigne.queue_redraw(), 0.0, 1.0, 1.6)
	_ecriture.tween_interval(1.8)
	_ecriture.tween_callback(func() -> void:
		_enseigne.visible = false
		_page.visible = true)
	_ecriture.tween_interval(0.3)
	for ligne: Node in _page.get_children():
		if ligne is Label:
			(ligne as Label).visible_ratio = 0.0
			_ecriture.tween_property(ligne, "visible_ratio", 1.0, tr((ligne as Label).text).length() / float(_regles["lettres"]))


func fermer() -> void:
	visible = false
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for son: AudioStreamPlayer in [_bruit, _allumage, _ronflement]:
		son.stop()
	if _ecriture != null:
		_ecriture.kill()


## Une touche finit d'écrire la lettre ; la suivante la quitte. Renvoie vrai quand le joueur en a fini.
func avancer() -> bool:
	if _ecriture == null or not _ecriture.is_running():
		return true
	_ecriture.custom_step(1000.0)
	return false


## Un bip pendant que les lettres arrivent, plus grave au début de chaque ligne.
## Les lettres vont trop vite pour un bruit chacune : « par_seconde » en limite le nombre.
func _bruiter(delta: float) -> void:
	_attente -= delta
	var ecrites: int = 0
	var lignes: int = 0
	for ligne: Node in _page.get_children():
		if ligne is Label and (ligne as Label).visible_ratio > 0.0:
			ecrites += roundi(tr((ligne as Label).text).length() * (ligne as Label).visible_ratio)
			lignes += 1
	if ecrites <= _ecrites or _attente > 0.0:
		return
	_bruit.pitch_scale = 0.5 if lignes > _lignes else [1.0, 1.0, 1.0, 1.125, 0.89].pick_random()
	_ecrites = ecrites
	_lignes = lignes
	_attente = 1.0 / float(_regles["bruit"]["par_seconde"])
	_bruit.play()


func _process(delta: float) -> void:
	if visible and _ecriture != null and _ecriture.is_running():
		_bruiter(delta)
	if visible and (_ecriture == null or not _ecriture.is_running()):
		_invite.visible_ratio = 1.0 if Time.get_ticks_msec() % 1100 < 750 else 0.0
