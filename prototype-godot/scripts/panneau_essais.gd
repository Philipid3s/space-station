class_name PanneauEssais
extends CanvasLayer
## Panneau de test ouvert par F1, qui arrête le temps. Ses onglets : aller dans une salle, lancer un scénario, suivre une
## leçon, changer une chose (temps, réserves, objet en main, saleté, joueur), régler la lumière de la pièce.
## En jeu : Page préc. et Page suiv. passent d'une salle à l'autre, F2 relance le dernier scénario.
## Seulement dans les versions de travail du jeu.

const VERT: Color = Color(0.45, 1.0, 0.5)
## Nom du réglage -> [titre, minimum, maximum, texte à gauche, texte à droite].
const CURSEURS: Dictionary[String, Array] = {
	"force": ["Force des lampes", 0.0, 3.0, "éteintes", "très fortes"],
	"teinte": ["Teinte", -1.0, 1.0, "froide", "chaude"],
	"ambiante": ["Clarté des ombres", 0.0, 6.0, "noires", "claires"],
}
## Largeur d'une colonne de boutons.
const LARGEUR: float = 385.0
## Secondes sans changement avant d'écrire le fichier.
const DELAI: float = 0.5

var essais: Essais
var ajustements: Ajustements

var _station: Station
var _menu: Menu
var _module: String = ""
var _avant_ecriture: float = -1.0
var _salles: HBoxContainer = HBoxContainer.new()
var _onglets: TabContainer = TabContainer.new()
var _visite: CheckButton = CheckButton.new()
var _detail: Label = Label.new()
var _piece: Label = Label.new()
var _curseurs: Dictionary[String, HSlider] = {}
var _valeurs: Dictionary[String, Label] = {}
var _remarque: LineEdit = LineEdit.new()
var _etat: Label = Label.new()


func _init(station: Station, joueur: Joueur, menu: Menu, lumieres: Ajustements) -> void:
	name = "Essais"
	_station = station
	_menu = menu
	essais = Essais.new(station, joueur)
	ajustements = lumieres
	layer = 11
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var cadre: PanelContainer = PanelContainer.new()
	cadre.name = "Cadre"
	cadre.position = Vector2(40, 40)
	var fond: StyleBoxFlat = StyleBoxFlat.new()
	fond.bg_color = Color(0.02, 0.04, 0.03, 0.92)
	fond.border_color = Color(VERT, 0.5)
	fond.set_border_width_all(2)
	fond.set_content_margin_all(20)
	cadre.add_theme_stylebox_override("panel", fond)
	add_child(cadre)
	_onglets.name = "Onglets"
	# Le panneau prend la taille de l'onglet montré : celui de la lumière laisse voir la pièce.
	_onglets.use_hidden_tabs_for_min_size = false
	_onglets.add_theme_font_size_override("font_size", 26)
	_onglets.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_onglets.tab_changed.connect(func(_onglet: int) -> void: cadre.reset_size.call_deferred())
	cadre.add_child(_onglets)
	_onglets.add_child(_page_salles())
	_onglets.add_child(_page_scenarios())
	_onglets.add_child(_page_tutoriel())
	_onglets.add_child(_page_outils())
	_onglets.add_child(_page_lumiere())


func _page_salles() -> Control:
	var page: VBoxContainer = _colonne("Salles", 16)
	_salles.add_theme_constant_override("separation", 28)
	page.add_child(_salles)
	page.add_child(_texte("En jeu : Page préc. et Page suiv. changent de salle, F2 relance le dernier scénario.", 24))
	page.add_child(_texte("F1 ou Échap : fermer sans rien lancer", 20, 0.6))
	return page


## Refaite à chaque ouverture : des modules ont pu être posés. Celle où se trouve le joueur est marquée d'une flèche.
func _lister_les_salles() -> void:
	for ancienne: Node in _salles.get_children():
		_salles.remove_child(ancienne)
		ancienne.queue_free()
	var ici: String = _station.piece_du_joueur()
	for etage: Array in essais.salles():
		if (etage[1] as Array).is_empty():
			continue
		var colonne: VBoxContainer = _colonne(etage[0], 8)
		_salles.add_child(colonne)
		colonne.add_child(_texte(etage[0], 28))
		for salle: Array in etage[1]:
			var id: String = salle[0]
			var type: String = salle[2]
			var bouton: Button = _bouton(salle[1], func() -> void:
				ouvrir(false)
				if id == "":
					essais.poser_et_aller(type)
				else:
					essais.aller(id))
			bouton.name = ("salle_" + (id if id != "" else type)).replace(":", "_")
			bouton.custom_minimum_size = Vector2(LARGEUR, 0)
			if id != "" and id == ici:
				bouton.add_theme_color_override("font_color", VERT)
			colonne.add_child(bouton)


## Chaque bouton change une chose et laisse la station comme elle est.
func _page_outils() -> Control:
	var page: VBoxContainer = _colonne("Outils", 16)
	var colonnes: HBoxContainer = HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 28)
	page.add_child(colonnes)
	var temps: VBoxContainer = _groupe(colonnes, "Temps et réserves")
	for duree: Array in [["Passer 1 heure", 1.0], ["Passer 6 heures", 6.0], ["Passer un jour", 24.0]]:
		_outil(temps, duree[0], essais.passer.bind(duree[1]))
	_outil(temps, "1 000 crédits de plus", essais.crediter.bind(1000.0))
	_outil(temps, "Réserves pleines", essais._reserves_pleines)
	_outil(temps, "Réserves presque vides", essais._reserves_basses)
	var mains: VBoxContainer = _groupe(colonnes, "Prendre en main")
	var objets: Dictionary = Reglages.charger("res://data/prototype.json")["inventaire"]["objets"]
	for objet: String in objets:
		if objets[objet] is Dictionary:
			_outil(mains, objets[objet]["nom"], essais.en_main.bind(objet))
	var piece: VBoxContainer = _groupe(colonnes, "Cette pièce")
	for salete: Array in [["Toute propre", 0.0], ["Trois jours sans laver", 0.22], ["Tout à fait sale", 1.0]]:
		_outil(piece, salete[0], essais.salir_ici.bind(salete[1]))
	var joueur: VBoxContainer = _groupe(colonnes, "Joueur")
	_outil(joueur, "Soigner", essais.soigner)
	_interrupteur(joueur, "Invincible", func(oui: bool) -> void: essais.invincible = oui)
	_interrupteur(joueur, "Cacher l'affichage", func(oui: bool) -> void:
		(_station.get_node("Joueur/Interface") as CanvasLayer).visible = not oui
		_station.tutoriel.visible = not oui)
	page.add_child(_texte("F1 ou Échap : fermer sans rien lancer", 20, 0.6))
	return page


func _groupe(colonnes: HBoxContainer, titre: String) -> VBoxContainer:
	var colonne: VBoxContainer = _colonne(titre, 8)
	colonne.custom_minimum_size = Vector2(LARGEUR, 0)
	colonnes.add_child(colonne)
	colonne.add_child(_texte(titre, 28))
	return colonne


func _outil(colonne: VBoxContainer, titre: String, action: Callable) -> void:
	colonne.add_child(_bouton(titre, func() -> void:
		ouvrir(false)
		action.call()))


func _interrupteur(colonne: VBoxContainer, titre: String, action: Callable) -> void:
	var bouton: CheckButton = CheckButton.new()
	bouton.text = titre
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.add_theme_font_size_override("font_size", 24)
	bouton.toggled.connect(action)
	colonne.add_child(bouton)


func _page_scenarios() -> Control:
	var page: VBoxContainer = _colonne("Scénarios", 16)
	_visite.name = "Visite_libre"
	_visite.text = "Visite libre : ni événement ni alerte"
	_visite.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_visite.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_visite.add_theme_font_size_override("font_size", 26)
	_visite.toggled.connect(func(libre: bool) -> void:
		ouvrir(false)
		essais.visiter(libre))
	page.add_child(_visite)
	var colonnes: HBoxContainer = HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 28)
	page.add_child(colonnes)
	for groupe: Dictionary in essais.groupes:
		var colonne: VBoxContainer = _colonne(groupe["nom"], 8)
		colonnes.add_child(colonne)
		colonne.add_child(_texte(groupe["nom"], 28))
		for scenario: Dictionary in groupe["scenarios"]:
			colonne.add_child(_bouton_de_scenario(scenario, _detail))
	_finir(page, _detail)
	return page


## Une leçon par bouton, dans l'ordre de data/lecons.json, sur deux colonnes.
func _page_tutoriel() -> Control:
	var page: VBoxContainer = _colonne("Tutoriel", 16)
	page.add_child(_texte("Suivre une leçon", 28))
	var grille: GridContainer = GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 28)
	grille.add_theme_constant_override("v_separation", 8)
	page.add_child(grille)
	var detail: Label = Label.new()
	for lecon: Dictionary in essais.lecons:
		grille.add_child(_bouton_de_scenario(lecon, detail))
	_finir(page, detail)
	return page


func _bouton_de_scenario(scenario: Dictionary, detail: Label) -> Button:
	var bouton: Button = _bouton(scenario["nom"], func() -> void: lancer(scenario["id"]))
	bouton.name = scenario["id"]
	bouton.custom_minimum_size = Vector2(LARGEUR, 0)
	var montrer: Callable = func() -> void: detail.text = scenario["detail"]
	bouton.mouse_entered.connect(montrer)
	bouton.focus_entered.connect(montrer)
	return bouton


## Le bas d'une page de scénarios : ce que fait celui qu'on désigne, et comment fermer.
func _finir(page: VBoxContainer, detail: Label) -> void:
	detail.add_theme_font_size_override("font_size", 24)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(1624 if detail == _detail else 788, 72)
	page.add_child(detail)
	page.add_child(_texte("F1 ou Échap : fermer sans rien lancer", 20, 0.6))


func _page_lumiere() -> Control:
	var page: VBoxContainer = _colonne("Lumière", 12)
	page.custom_minimum_size = Vector2(560, 0)
	_piece.add_theme_font_size_override("font_size", 30)
	_piece.add_theme_color_override("font_color", VERT)
	page.add_child(_piece)
	for nom: String in CURSEURS:
		var fiche: Array = CURSEURS[nom]
		_valeurs[nom] = _texte("", 24)
		page.add_child(_valeurs[nom])
		var curseur: HSlider = HSlider.new()
		curseur.name = nom
		curseur.min_value = fiche[1]
		curseur.max_value = fiche[2]
		curseur.step = 0.05
		curseur.custom_minimum_size = Vector2(0, 32)
		curseur.value_changed.connect(func(_valeur: float) -> void: _changer())
		_curseurs[nom] = curseur
		page.add_child(curseur)
		var bouts: HBoxContainer = HBoxContainer.new()
		page.add_child(bouts)
		bouts.add_child(_texte(fiche[3], 18, 0.6))
		bouts.add_spacer(false)
		bouts.add_child(_texte(fiche[4], 18, 0.6))
	page.add_child(_texte("Remarque pour Claude", 24))
	_remarque.name = "Remarque"
	_remarque.placeholder_text = "Par exemple : un spot sur le comptoir"
	_remarque.add_theme_font_size_override("font_size", 22)
	_remarque.text_changed.connect(func(_nouveau: String) -> void: _changer())
	page.add_child(_remarque)
	page.add_child(_bouton("Revenir à la lumière d'origine", func() -> void:
		_montrer(Ajustements.NEUTRE.merged({"remarque": _remarque.text}, true))
		_changer()))
	page.add_child(_bouton("Fermer", ouvrir.bind(false)))
	_etat.add_theme_font_size_override("font_size", 20)
	_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_etat)
	return page


func _colonne(nom: String, ecart: int) -> VBoxContainer:
	var colonne: VBoxContainer = VBoxContainer.new()
	colonne.name = nom
	colonne.add_theme_constant_override("separation", ecart)
	return colonne


func _texte(contenu: String, taille: int, force: float = 1.0) -> Label:
	var texte: Label = Label.new()
	texte.text = contenu
	texte.add_theme_font_size_override("font_size", taille)
	texte.add_theme_color_override("font_color", Color(VERT, force))
	return texte


func _bouton(contenu: String, action: Callable) -> Button:
	var bouton: Button = Button.new()
	bouton.text = contenu
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.add_theme_font_size_override("font_size", 24)
	bouton.pressed.connect(action)
	return bouton


func ouvrir(ouvert: bool) -> void:
	if ouvert == visible:
		return
	if ouvert:
		(_station.get_node("Joueur") as Joueur).inventaire.ouvrir(false)
	if ouvert and _menu.visible:
		_menu.ouvrir(false)
	if not ouvert:
		_enregistrer()
	visible = ouvert
	get_tree().paused = ouvert
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ouvert else Input.MOUSE_MODE_CAPTURED
	if ouvert:
		_lister_les_salles()
		_visite.set_pressed_no_signal(_station.visite_libre)
		_choisir_la_piece()
		_onglets.get_tab_bar().grab_focus()


func lancer(id: String) -> void:
	ouvrir(false)
	essais.lancer(id)


func _input(evenement: InputEvent) -> void:
	if evenement.is_action_pressed("essais"):
		ouvrir(not visible)
		get_viewport().set_input_as_handled()
	elif visible and evenement.is_action_pressed("ui_cancel"):
		ouvrir(false)
		get_viewport().set_input_as_handled()
	elif not visible and not _menu.visible and evenement is InputEventKey and evenement.is_pressed() and not evenement.is_echo():
		match (evenement as InputEventKey).keycode:
			KEY_PAGEDOWN:
				essais.aller_a_cote(1)
			KEY_PAGEUP:
				essais.aller_a_cote(-1)
			KEY_F2 when essais.dernier != "":
				lancer(essais.dernier)


# --- Lumière ---

func _choisir_la_piece() -> void:
	var piece: String = _station.piece_du_joueur()
	# Dans une porte, on garde la dernière pièce.
	if piece != "":
		_module = _station.plan.types[piece]
		_piece.text = _station.plan.definitions[_module]["nom"] if _station.plan.definitions.has(_module) else _station.plan.noms[piece]
	_etat.text = "" if _module != "" else "Entrez dans une pièce pour régler sa lumière."
	if _module != "":
		_montrer(ajustements.de(_module))


func _montrer(valeurs: Dictionary) -> void:
	for nom: String in _curseurs:
		_curseurs[nom].set_value_no_signal(valeurs[nom])
	if _remarque.text != valeurs["remarque"]:
		_remarque.text = valeurs["remarque"]
	_ecrire_les_valeurs()


func _ecrire_les_valeurs() -> void:
	for nom: String in _curseurs:
		_valeurs[nom].text = "%s : %d %%" % [CURSEURS[nom][0], roundi(_curseurs[nom].value * 100.0)]


func _changer() -> void:
	_ecrire_les_valeurs()
	if _module == "":
		return
	var valeurs: Dictionary = {"remarque": _remarque.text}
	for nom: String in _curseurs:
		valeurs[nom] = _curseurs[nom].value
	ajustements.regler(_module, valeurs)
	_station.eclairer(_module)
	_avant_ecriture = DELAI


func _process(delta: float) -> void:
	if _avant_ecriture > 0.0:
		_avant_ecriture -= delta
		if _avant_ecriture <= 0.0:
			_enregistrer()


func _enregistrer() -> void:
	if _avant_ecriture == -1.0:
		return
	_avant_ecriture = -1.0
	_etat.text = "Enregistré." if ajustements.enregistrer() else "Réglages non enregistrés : le fichier est bloqué."
