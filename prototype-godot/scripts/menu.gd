class_name Menu
extends CanvasLayer
## Menu du jeu : l'écran-titre au lancement, la pause avec Échap, les options et la liste des touches.
## Il arrête le temps. Les choix du joueur sont gardés d'une partie à l'autre par Reglages.
##
## À l'écran-titre, une caméra regarde la planète par la baie vitrée : place et balancement dans
## data/prototype.json, « accueil ».

const JOURNEE: String = "minutes_par_journee"
const LOGO: String = "res://assets/interface/logo-km-halcyon.png"
const CLAIR: Color = Color(0.94, 0.89, 0.78)
const ORANGE: Color = Color(0.96, 0.56, 0.22)
const LARGEUR: float = 480.0
## Curseurs des options : choix gardé -> [titre, minimum, maximum, pas, valeur de départ, unité].
const CURSEURS: Dictionary[String, Array] = {
	"volume": ["Volume général", 0.0, 100.0, 5.0, 100.0, "%d %%"],
	"volume_voix": ["Voix de la station", 0.0, 100.0, 5.0, 100.0, "%d %%"],
	"volume_pas": ["Bruits de pas", 0.0, 100.0, 5.0, 100.0, "%d %%"],
	"souris": ["Vitesse de la souris", 25.0, 250.0, 5.0, 100.0, "%d %%"],
}
## Action -> ce qu'elle fait, dans l'ordre de la liste.
const TOUCHES: Dictionary[String, String] = {
	"courir": "Courir", "interagir": "Interagir, s'asseoir", "sac": "Sac à dos", "reperer": "Repérer ce qui est à faire",
	"tourner": "Tourner un objet dans le sac", "masquer": "Masquer un conseil",
}

## Mentions demandées par les licences, voir CREDITS.md : [ce que c'est, d'où ça vient].
const CREDITS: Array[Array] = [
	["Voix française", "Piper « siwis », SIWIS French Speech Synthesis Database, University of Edinburgh, CC BY 4.0"],
	["Voix anglaise", "Piper « ljspeech », LJ Speech Dataset"],
	["Personnages", "Microsoft Rocketbox Avatar Library, MIT"],
	["Objets", "Poly Haven, CC0"],
	["Moteur", "Godot Engine, MIT"],
]

## Vrai une fois la partie lancée : perdre connaissance recommence sans repasser par l'écran-titre.
static var _en_partie: bool = false

var accueil: bool = false

var _simulation: Simulation
var _joueur: Joueur
var _station: Station
var _pages: Dictionary[String, VBoxContainer] = {}
var _page: String = ""
var _confirmer: Callable
var _question: Label
var _logo: TextureRect = TextureRect.new()
var _fond: ColorRect = ColorRect.new()
var _voile: TextureRect = TextureRect.new()
var _titre: Label
var _vue: Camera3D
var _pose: Transform3D
var _temps: float = 0.0
var _duree: HSlider
var _lettre: Lettre


func _ready() -> void:
	layer = 10
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.color = Color(0.01, 0.015, 0.015, 0.55)
	add_child(_fond)
	# Plus sombre à gauche, derrière les textes : l'image reste visible à droite.
	var degrade: Gradient = Gradient.new()
	degrade.set_color(0, Color(0.0, 0.005, 0.01, 0.9))
	degrade.set_color(1, Color(0.0, 0.005, 0.01, 0.0))
	var image: GradientTexture2D = GradientTexture2D.new()
	image.gradient = degrade
	_voile.texture = image
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.anchor_right = 0.62
	add_child(_voile)
	_logo.texture = load(LOGO)
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_logo.position = Vector2(110, 90)
	_logo.size = Vector2(530, 420)
	add_child(_logo)
	_mention()


## « PRÉ-ALPHA », en bas à droite de l'écran-titre et de toutes les pages du menu de pause.
func _mention() -> void:
	var cadre: PanelContainer = PanelContainer.new()
	cadre.name = "Mention"
	var fond: StyleBoxFlat = StyleBoxFlat.new()
	fond.bg_color = Color(0.02, 0.02, 0.02, 0.7)
	fond.border_color = ORANGE
	fond.set_border_width_all(2)
	fond.set_corner_radius_all(4)
	fond.set_content_margin_all(14)
	cadre.add_theme_stylebox_override("panel", fond)
	cadre.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cadre.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cadre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cadre.offset_right = -60
	cadre.offset_bottom = -50
	cadre.offset_left = cadre.offset_right
	cadre.offset_top = cadre.offset_bottom
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lignes: VBoxContainer = VBoxContainer.new()
	lignes.add_child(_texte("PRÉ-ALPHA", 33, ORANGE))
	lignes.add_child(_texte("Jeu en développement, version %s" % ProjectSettings.get_setting("application/config/version"), 22, CLAIR))
	for ligne: Label in lignes.get_children():
		ligne.custom_minimum_size = Vector2.ZERO
		ligne.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cadre.add_child(lignes)
	add_child(cadre)


## Prépare les pages et applique les choix gardés.
func relier(simulation: Simulation, joueur: Joueur, station: Station) -> void:
	_simulation = simulation
	_joueur = joueur
	_station = station
	Langue.appliquer(Langue.choisie())
	_lettre = Lettre.new(station.journal.date())
	_page_principale()
	_page_options()
	_page_touches()
	_page_credits()
	_page_question()
	add_child(_lettre)
	for nom: String in CURSEURS:
		_appliquer(nom, Reglages.choix(nom, CURSEURS[nom][4]))
	if Reglages.choix("plein_ecran", 0.0) > 0.0:
		_plein_ecran(true)


## Écran-titre. Le jeu tourne deux secondes derrière, le temps que la pièce s'allume, puis s'arrête.
func accueillir() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		return
	if _en_partie:
		_station.reveiller()
	else:
		montrer_l_accueil()


func montrer_l_accueil() -> void:
	accueil = true
	var regles: Dictionary = Reglages.charger("res://data/prototype.json")["accueil"]
	var module: Transform3D = (_station.get_node(regles["piece"]) as Node3D).global_transform
	var yeux: Vector3 = module * Vector3(regles["yeux"][0], regles["yeux"][1], regles["yeux"][2])
	var vers: Vector3 = module * Vector3(regles["vers"][0], regles["vers"][1], regles["vers"][2])
	_pose = Transform3D(Basis.looking_at(vers - yeux), yeux)
	var depart: Transform3D = _joueur.global_transform
	# Le joueur attend dans la pièce : c'est elle que la station éclaire.
	_joueur.global_position = Vector3(yeux.x, module.origin.y + 0.05, yeux.z)
	_joueur.look_at(Vector3(vers.x, _joueur.global_position.y, vers.z))
	_joueur.process_mode = Node.PROCESS_MODE_DISABLED
	_joueur.visible = false
	_montrer_l_interface(false)
	_vue = Camera3D.new()
	_vue.fov = regles["champ"]
	_vue.cull_mask = _joueur.camera().cull_mask
	_vue.set_meta("depart", depart)
	add_child(_vue)
	_vue.global_transform = _pose
	_vue.make_current()
	_station.ambiance.process_mode = Node.PROCESS_MODE_ALWAYS
	_ouvrir_page("principale")
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().create_timer(regles["allumage"]).timeout
	if accueil:
		get_tree().paused = true


## Une nouvelle partie commence par la lettre du groupe, puis le joueur se réveille dans son lit.
func _jouer() -> void:
	if accueil and not _lettre.visible:
		_lettre.ouvrir()
		return
	_lettre.fermer()
	_en_partie = true
	var nouvelle: bool = accueil
	if accueil:
		accueil = false
		_joueur.global_transform = _vue.get_meta("depart")
		_joueur.process_mode = Node.PROCESS_MODE_INHERIT
		_joueur.visible = true
		_montrer_l_interface(true)
		_joueur.camera().make_current()
		_vue.queue_free()
		_vue = null
		_station.ambiance.process_mode = Node.PROCESS_MODE_INHERIT
	ouvrir(false)
	if nouvelle:
		_station.reveiller()


func _montrer_l_interface(oui: bool) -> void:
	for calque: Node in _joueur.find_children("*", "CanvasLayer", true, false):
		if calque.name != "Pellicule" and not (calque is Inventaire and not oui):
			(calque as CanvasLayer).visible = oui
	_joueur.inventaire.visible = oui


func _process(delta: float) -> void:
	if _vue == null:
		return
	# Un lent balancement, comme quelqu'un qui regarde dehors.
	_temps += delta
	_vue.cull_mask = _joueur.camera().cull_mask
	_vue.global_transform = _pose * Transform3D(Basis.from_euler(Vector3(sin(_temps * 0.11) * 0.012, sin(_temps * 0.07) * 0.035, 0.0)),
		Vector3(sin(_temps * 0.07) * 0.09, sin(_temps * 0.13) * 0.02, 0.0))


## Ouvre ou ferme le menu de pause.
func ouvrir(ouvert: bool) -> void:
	visible = ouvert
	get_tree().paused = ouvert
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ouvert else Input.MOUSE_MODE_CAPTURED
	if ouvert:
		_ouvrir_page("principale")


func _input(evenement: InputEvent) -> void:
	if _lettre.visible:
		if evenement.is_action_pressed("ui_cancel"):
			_lettre.fermer()
		elif evenement.is_action_pressed("ui_accept") or evenement.is_action_pressed("interagir") or evenement.is_action_pressed("tirer"):
			if _lettre.avancer():
				_jouer()
		get_viewport().set_input_as_handled()
		return
	if not evenement.is_action_pressed("ui_cancel"):
		return
	if visible and _page != "principale":
		_ouvrir_page("principale")
	elif not accueil:
		ouvrir(not visible)
	get_viewport().set_input_as_handled()


# --- Pages ---

func _ouvrir_page(nom: String) -> void:
	_page = nom
	for autre: String in _pages:
		_pages[autre].visible = autre == nom
	var principale: VBoxContainer = _pages["principale"]
	_titre.visible = not accueil
	(principale.get_node("Reprendre") as Button).text = "Nouvelle partie" if accueil else "Reprendre"
	(principale.get_node("Titre_jeu") as Button).visible = not accueil
	_fond.color.a = 0.0 if accueil and nom == "principale" else (0.55 if nom == "principale" else 0.72)
	_logo.visible = nom == "principale" or nom == "question"
	for enfant: Node in _pages[nom].get_children():
		if enfant is Button and (enfant as Button).visible:
			(enfant as Button).grab_focus()
			return
		if enfant is HBoxContainer:
			(enfant.get_child(1) as Control).grab_focus()
			return


func _page_principale() -> void:
	var page: VBoxContainer = _nouvelle_page("principale", 540.0)
	_titre = _texte("En pause", 22, ORANGE)
	page.add_child(_titre)
	_bouton(page, "Reprendre", "Reprendre", _jouer)
	_bouton(page, "Options", "Options", _ouvrir_page.bind("options"))
	_bouton(page, "Touches", "Commandes", _ouvrir_page.bind("touches"))
	_bouton(page, "Credits", "Crédits", _ouvrir_page.bind("credits"))
	_bouton(page, "Titre_jeu", "Menu principal", _demander.bind("Revenir au menu principal ? La partie en cours sera perdue.", func() -> void:
		_en_partie = false
		get_tree().paused = false
		get_tree().reload_current_scene()))
	_bouton(page, "Quitter", "Quitter le jeu", func() -> void:
		if accueil:
			get_tree().quit()
		else:
			_demander("Quitter le jeu ? La partie en cours sera perdue.", func() -> void: get_tree().quit()))


func _page_options() -> void:
	var page: VBoxContainer = _nouvelle_page("options", 170.0)
	page.add_child(_texte("Options", 44, CLAIR))
	page.add_child(_vide(18.0))
	_choix(page, "Langue", Langue.NOMS, Langue.LANGUES.find(Langue.courante()), func(rang: int) -> void:
		Reglages.garder_choix(Langue.CHOIX, rang)
		Langue.appliquer(Langue.LANGUES[rang])
		_redessiner())
	var temps: Dictionary = Reglages.charger("res://data/simulation.json")["temps"]
	_simulation.minutes_par_journee = Reglages.choix(JOURNEE, _simulation.minutes_par_journee)
	_duree = _curseur(page, "Journee", ["Durée d'une journée", temps["minimum"], temps["maximum"], temps["pas"],
		_simulation.minutes_par_journee, "%d minutes"], func(valeur: float) -> void: _simulation.minutes_par_journee = valeur, JOURNEE)
	for nom: String in CURSEURS:
		var regles: Array = CURSEURS[nom].duplicate()
		regles[4] = Reglages.choix(nom, regles[4])
		_curseur(page, nom.to_pascal_case(), regles, _changer.bind(nom), nom)
	_choix(page, "Conseils du débutant", ["Non", "Oui"], int(Reglages.choix(Tutoriel.CHOIX, 1.0)), func(rang: int) -> void:
		Tutoriel.choisir(rang == 1, _station.tutoriel))
	_choix(page, "Plein écran", ["Non", "Oui"], int(Reglages.choix("plein_ecran", 0.0)), func(rang: int) -> void:
		Reglages.garder_choix("plein_ecran", rang)
		_plein_ecran(rang == 1))
	page.add_child(_vide(18.0))
	_bouton(page, "Retour", "Retour", _ouvrir_page.bind("principale"))


func _page_touches() -> void:
	var page: VBoxContainer = _nouvelle_page("touches", 170.0)
	page.add_child(_texte("Commandes", 44, CLAIR))
	page.add_child(_vide(18.0))
	var marche: String = " ".join(["avancer", "gauche", "reculer", "droite"].map(Joueur.touche))
	_ligne_de_touche(page, marche, "Se déplacer")
	for action: String in TOUCHES:
		_ligne_de_touche(page, Joueur.touche(action), TOUCHES[action])
	_ligne_de_touche(page, "1 - 6", "Barre rapide")
	_ligne_de_touche(page, "Clic gauche", "Utiliser l'objet en main")
	_ligne_de_touche(page, "Échap", "Menu, ou quitter un écran")
	page.add_child(_vide(18.0))
	_bouton(page, "Retour", "Retour", _ouvrir_page.bind("principale"))


func _page_credits() -> void:
	var page: VBoxContainer = _nouvelle_page("credits", 170.0)
	page.add_child(_texte("Crédits", 44, CLAIR))
	page.add_child(_vide(18.0))
	for mention: Array in CREDITS:
		page.add_child(_texte(mention[0], 22, ORANGE))
		var source: Label = _texte(mention[1], 22, CLAIR)
		source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		source.custom_minimum_size.x = 900
		page.add_child(source)
	page.add_child(_vide(18.0))
	_bouton(page, "Retour", "Retour", _ouvrir_page.bind("principale"))


func _page_question() -> void:
	var page: VBoxContainer = _nouvelle_page("question", 540.0)
	_question = _texte("", 22, ORANGE)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_question)
	_bouton(page, "Non", "Annuler", _ouvrir_page.bind("principale"))
	_bouton(page, "Oui", "Confirmer", func() -> void: _confirmer.call())


func _demander(question: String, suite: Callable) -> void:
	_question.text = question
	_confirmer = suite
	_ouvrir_page("question")


# --- Réglages ---

func _changer(valeur: float, nom: String) -> void:
	_appliquer(nom, valeur)


func _appliquer(nom: String, valeur: float) -> void:
	match nom:
		"volume":
			AudioServer.set_bus_volume_db(0, linear_to_db(valeur / 100.0))
		"volume_voix":
			var sortie: int = AudioServer.get_bus_index(VoixStation.SORTIE)
			if sortie >= 0:
				AudioServer.set_bus_volume_db(sortie, linear_to_db(valeur / 100.0))
		"volume_pas":
			_joueur.volume_des_pas = valeur / 100.0
		"souris":
			_joueur.sensibilite = valeur / 100.0


func _plein_ecran(oui: bool) -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if oui else DisplayServer.WINDOW_MODE_WINDOWED)


## Les écrans dessinés à la main ne suivent pas seuls un changement de langue.
func _redessiner() -> void:
	for dessin: Node in _station.find_children("*", "Control", true, false):
		(dessin as Control).queue_redraw()


# --- Éléments ---

func _nouvelle_page(nom: String, haut: float) -> VBoxContainer:
	var page: VBoxContainer = VBoxContainer.new()
	page.name = nom.to_pascal_case()
	page.position = Vector2(120, haut)
	page.custom_minimum_size = Vector2(LARGEUR, 0)
	page.add_theme_constant_override("separation", 10)
	page.visible = false
	add_child(page)
	_pages[nom] = page
	return page


func _texte(texte: String, corps: int, couleur: Color) -> Label:
	var etiquette: Label = Label.new()
	etiquette.text = texte
	etiquette.custom_minimum_size = Vector2(LARGEUR, 0)
	_habiller(etiquette, corps)
	etiquette.add_theme_color_override("font_color", couleur)
	return etiquette


func _habiller(element: Control, corps: int) -> void:
	element.add_theme_font_override("font", EcranPoste.POLICE)
	element.add_theme_font_size_override("font_size", corps)


func _vide(haut: float) -> Control:
	var espace: Control = Control.new()
	espace.custom_minimum_size = Vector2(0, haut)
	return espace


func _bouton(page: Node, nom: String, texte: String, geste: Callable) -> Button:
	var bouton: Button = Button.new()
	bouton.name = nom
	bouton.text = texte
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.focus_mode = Control.FOCUS_ALL
	bouton.custom_minimum_size = Vector2(LARGEUR, 0)
	bouton.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_habiller(bouton, 33)
	var plat: StyleBoxFlat = StyleBoxFlat.new()
	plat.bg_color = Color(0, 0, 0, 0)
	plat.set_content_margin_all(6)
	plat.content_margin_left = 14
	# Choisi : une bande orange pleine, comme une touche enfoncée.
	var choisi: StyleBoxFlat = plat.duplicate()
	choisi.bg_color = ORANGE
	for etat: String in ["normal", "hover", "pressed"]:
		bouton.add_theme_stylebox_override(etat, plat)
	bouton.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	bouton.add_theme_color_override("font_color", CLAIR)
	bouton.add_theme_color_override("font_hover_color", CLAIR)
	bouton.focus_entered.connect(func() -> void:
		for etat: String in ["normal", "hover", "pressed"]:
			bouton.add_theme_stylebox_override(etat, choisi)
		for etat: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			bouton.add_theme_color_override(etat, Color(0.06, 0.05, 0.04)))
	bouton.focus_exited.connect(func() -> void:
		for etat: String in ["normal", "hover", "pressed"]:
			bouton.add_theme_stylebox_override(etat, plat)
		for etat: String in ["font_color", "font_hover_color"]:
			bouton.add_theme_color_override(etat, CLAIR))
	bouton.mouse_entered.connect(bouton.grab_focus)
	bouton.pressed.connect(geste)
	page.add_child(bouton)
	return bouton


func _ligne(page: Node, titre: String) -> HBoxContainer:
	var ligne: HBoxContainer = HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 24)
	var nom: Label = _texte(titre, 22, CLAIR)
	nom.custom_minimum_size = Vector2(380, 46)
	nom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ligne.add_child(nom)
	page.add_child(ligne)
	return ligne


func _ligne_de_touche(page: Node, touche: String, effet: String) -> void:
	var ligne: HBoxContainer = _ligne(page, touche)
	(ligne.get_child(0) as Label).add_theme_color_override("font_color", ORANGE)
	ligne.get_child(0).custom_minimum_size.x = 260
	ligne.add_child(_texte(effet, 22, CLAIR))


## Une option à plusieurs valeurs : le bouton passe à la suivante.
func _choix(page: Node, titre: String, valeurs: Array, depart: int, geste: Callable) -> void:
	var ligne: HBoxContainer = _ligne(page, titre)
	var bouton: Button = _bouton(ligne, titre.to_pascal_case(), valeurs[depart], func() -> void: pass)
	_habiller(bouton, 22)
	bouton.custom_minimum_size = Vector2(300, 0)
	bouton.pressed.connect(func() -> void:
		var rang: int = (valeurs.find(bouton.text) + 1) % valeurs.size()
		bouton.text = valeurs[rang]
		geste.call(rang))


func _curseur(page: Node, nom: String, regles: Array, geste: Callable, garde: String) -> HSlider:
	var ligne: HBoxContainer = _ligne(page, regles[0])
	var curseur: HSlider = HSlider.new()
	curseur.name = nom
	curseur.custom_minimum_size = Vector2(300, 46)
	curseur.min_value = regles[1]
	curseur.max_value = regles[2]
	curseur.step = regles[3]
	curseur.value = regles[4]
	var fond: StyleBoxFlat = StyleBoxFlat.new()
	fond.bg_color = Color(CLAIR, 0.22)
	fond.content_margin_top = 4
	fond.content_margin_bottom = 4
	curseur.add_theme_stylebox_override("slider", fond)
	var plein: StyleBoxFlat = fond.duplicate()
	plein.bg_color = ORANGE
	curseur.add_theme_stylebox_override("grabber_area", plein)
	curseur.add_theme_stylebox_override("grabber_area_highlight", plein)
	curseur.mouse_entered.connect(curseur.grab_focus)
	ligne.add_child(curseur)
	var valeur: Label = _texte(String(regles[5]) % roundi(regles[4]), 22, CLAIR)
	valeur.custom_minimum_size = Vector2(170, 46)
	valeur.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ligne.add_child(valeur)
	curseur.focus_entered.connect(func() -> void: valeur.add_theme_color_override("font_color", ORANGE))
	curseur.focus_exited.connect(func() -> void: valeur.add_theme_color_override("font_color", CLAIR))
	curseur.value_changed.connect(func(nouvelle: float) -> void:
		valeur.text = String(regles[5]) % roundi(nouvelle)
		geste.call(nouvelle)
		Reglages.garder_choix(garde, nouvelle))
	return curseur


## Ces nœuds ne sont ajoutés que dans _ready : si le menu est libéré sans être entré dans l'arbre,
## ils resteraient orphelins.
func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_PREDELETE:
		for noeud: Node in [_fond, _voile, _logo]:
			if noeud.get_parent() == null:
				noeud.free()
