class_name EcranOs
extends Control
## Image du terminal du bureau : un petit système à fenêtre, avec une barre de programmes en bas.
## Ne fait que dessiner. Le contenu vient de Terminal, les touches de TerminalVue.

const TAILLE: Vector2 = Vector2(1040, 800)
const CLAIR: Color = Color(0.5, 1.0, 0.62)
const SOMBRE: Color = Color(0.24, 0.66, 0.38)
## Fond de ce qui est choisi, moins vif que le texte pour rester lisible.
const CHOISI: Color = Color(0.36, 0.82, 0.48)
const FOND: Color = Color(0.008, 0.05, 0.03)
const ROUGE: Color = Color(1.0, 0.24, 0.16)
const FENETRE: Rect2 = Rect2(30, 62, 980, 540)
const LIGNE: float = 42.0
const CORPS: int = 29
## Un carré par signe « # ».
const ICONES: Array[Array] = [
	["###########", "##.......##", "#.#.....#.#", "#..#...#..#", "#...#.#...#", "#....#....#", "#.........#", "#.........#", "###########"],
	[".....#.....", "....###....", "....###....", "...#####...", "...##.##...", "..#######..", ".#########.", ".##.###.##.", ".#..#.#..#."],
	["###.....###", ".#.......#.", ".#########.", "...#####...", "...#.#.#...", "...#####...", "....###....", "...#...#...", "..##...##.."],
	["###########", "#...###...#", "#...###...#", "#...###...#", "###########", "#.........#", "#.###.....#", "#.........#", "###########"],
	[".....#.....", "....###....", "...#####...", "..#######..", ".#########.", "....###....", "....###....", "....###....", "....###...."],
	["...##......", "##.##.#####", "...##......", ".......##..", "######.##.#", ".......##..", "....##.....", "###.##.####", "....##....."],
	["####...####", "#..#...#..#", "#..#####..#", "#..#...#..#", "####...####", "..#.....#..", "..#######..", "..#.....#..", "..#######.."]]

var logique: Terminal
var assis: bool = false
var aide: String = ""

var _police: SystemFont = SystemFont.new()


func _init() -> void:
	# Police du système pour le prototype. Le jeu publié aura une police libre, livrée avec lui.
	_police.font_names = PackedStringArray(["Consolas", "Lucida Console", "monospace"])
	size = TAILLE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, TAILLE), FOND)
	if logique == null:
		return
	_barre_du_haut()
	_fenetre()
	_programmes()
	_ecrire(34, 786, aide if assis else "Terminal en veille", 18, SOMBRE)


func _ecrire(x: float, y: float, texte: String, corps: int, couleur: Color, largeur: float = -1.0,
		cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_police, Vector2(x, y), texte, cote, largeur, corps, couleur)


func _clignote() -> bool:
	return fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5


func _barre_du_haut() -> void:
	_ecrire(34, 40, "KM-OS 2.1", 24, CLAIR)
	var alertes: PackedStringArray = logique.alertes()
	if not alertes.is_empty():
		if _clignote():
			draw_rect(Rect2(290, 14, 460, 34), ROUGE)
		_ecrire(290, 39, alertes[0], 22, FOND if _clignote() else ROUGE, 460, HORIZONTAL_ALIGNMENT_CENTER)
	_ecrire(760, 40, "%d cr   %s" % [logique.credits(), logique.journal.date()], 24, CLAIR, 246, HORIZONTAL_ALIGNMENT_RIGHT)


func _fenetre() -> void:
	draw_rect(FENETRE, CLAIR, false, 3.0)
	draw_rect(Rect2(FENETRE.position, Vector2(FENETRE.size.x, 36)), CHOISI)
	for k: int in 4:
		draw_rect(Rect2(FENETRE.position + Vector2(12, 8 + k * 6), Vector2(FENETRE.size.x - 24, 2)), FOND)
	var titre: String = Terminal.TITRES[logique.page]
	var largeur: float = titre.length() * 14.0 + 40.0
	draw_rect(Rect2(FENETRE.get_center().x - largeur / 2.0, FENETRE.position.y, largeur, 36), CHOISI)
	_ecrire(FENETRE.position.x, FENETRE.position.y + 27, titre, 25, FOND, FENETRE.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var gauche: float = FENETRE.position.x + 28.0
	var utile: float = FENETRE.size.x - 56.0
	var rang: int = logique.rang() if assis else -1
	var lignes: Array[Dictionary] = logique.lignes()
	for i: int in lignes.size():
		var base: float = FENETRE.position.y + 76.0 + i * LIGNE
		var couleur: Color = SOMBRE if lignes[i]["action"] == "" else CLAIR
		var valeur: String = lignes[i]["valeur"]
		if valeur in Terminal.PANNES or String(lignes[i]["titre"]).begins_with("Alerte"):
			couleur = ROUGE
		if i == rang:
			draw_rect(Rect2(gauche - 12, base - 30, utile + 24, LIGNE - 2), ROUGE if couleur == ROUGE else CHOISI)
			couleur = FOND
			if logique.en_reglage:
				valeur = "<  %s  >" % valeur
		_ecrire(gauche, base, lignes[i]["titre"], CORPS, couleur)
		_ecrire(gauche, base, valeur, CORPS, couleur, utile, HORIZONTAL_ALIGNMENT_RIGHT)
	if logique.message != "":
		_ecrire(gauche, FENETRE.end.y - 16, "> " + logique.message, 22, CLAIR)


func _programmes() -> void:
	var largeur: float = FENETRE.size.x / Terminal.TITRES.size()
	for i: int in Terminal.TITRES.size():
		var cadre: Rect2 = Rect2(FENETRE.position.x + i * largeur + 4, 618, largeur - 8, 140)
		var ouvert: bool = i == logique.page
		var signal_page: String = logique.a_signaler(i as Terminal.Page)
		if ouvert:
			draw_rect(cadre, CHOISI)
		else:
			draw_rect(cadre, SOMBRE, false, 2.0)
		var couleur: Color = FOND if ouvert else CLAIR
		var coin: Vector2 = Vector2(cadre.get_center().x - 44, cadre.position.y + 18)
		for y: int in ICONES[i].size():
			for x: int in String(ICONES[i][y]).length():
				if ICONES[i][y][x] == "#":
					draw_rect(Rect2(coin + Vector2(x, y) * 8.0, Vector2(7, 7)), couleur)
		_ecrire(cadre.position.x, cadre.end.y - 14, Terminal.TITRES[i], 16, couleur, cadre.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if signal_page != "":
			var pastille: Vector2 = cadre.position + Vector2(cadre.size.x - 18, 18)
			draw_circle(pastille, 15.0, ROUGE)
			_ecrire(pastille.x - 15, pastille.y + 8, signal_page, 22, FOND, 30, HORIZONTAL_ALIGNMENT_CENTER)
