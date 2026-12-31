class_name ImagePlan
extends Control
## Image du plan mural du bureau : la station en fil de fer. Une pièce en défaut est en rouge, avec un
## symbole par défaut ; les symboles sont expliqués en bas. L'image est fixe : ni oscillation ni
## clignotement. Ne fait que dessiner, voir Terminal.defauts.

## Un carré par signe « # ».
const SYMBOLES: Dictionary[String, Array] = {
	Terminal.SAS: ["..#####..", ".##...##.", ".#.....#.", "#########", "#########", "####.####", "####.####", "#########", "#########"],
	Terminal.AIR: ["###...##.", "#.#..#..#", "#.#.....#", "#.#....#.", "#.#...#..", "#.#..#...", "###..####", ".........", "#########"],
	Terminal.COURANT: ["....###..", "...###...", "..###....", ".#######.", "....###..", "...###...", "..###....", ".###.....", ".#......."]}
const LEGENDES: Dictionary[String, String] = {Terminal.SAS: "SAS FERMÉS", Terminal.AIR: "SANS OXYGÈNE", Terminal.COURANT: "SANS COURANT"}
const COTE: int = 9
const PIED: float = 96.0

var logique: Terminal


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	if logique == null:
		return
	var carte: CarteStation = logique.carte
	var poser: Callable = PlanFilaire.cadrer(PlanFilaire.bornes_de_tout(carte), Rect2(24, 20, size.x - 48, size.y - PIED - 30))
	var presents: Array[String] = []
	var rouges: Dictionary[String, bool] = {}
	for id: String in carte.volumes:
		rouges[id] = logique.en_danger(id) or not logique.defauts(id).is_empty()
	# Les pièces en défaut par-dessus les autres.
	for rouge: bool in [false, true]:
		for id: String in carte.volumes:
			if rouges[id] == rouge:
				PlanFilaire.volume(self, carte.volumes[id], 0.0, poser, EcranPoste.ROUGE if rouge else EcranPoste.SOMBRE, false)
	for id: String in carte.volumes:
		var defauts: Array[String] = logique.defauts(id)
		for defaut: String in defauts:
			if defaut not in presents:
				presents.append(defaut)
		_nommer(poser.call(carte.centre(id)), logique.numero(id), defauts, rouges[id])
	_legende(presents)


## Le numéro de la pièce, et ses symboles dessous.
func _nommer(milieu: Vector2, numero: String, defauts: Array[String], rouge: bool) -> void:
	if numero != "":
		_ecrire(Vector2(milieu.x - 30, milieu.y + 8), numero, EcranPoste.ROUGE if rouge else EcranPoste.CLAIR, 60)
	var pas: float = COTE * 3.0 + 7.0
	for i: int in defauts.size():
		var coin: Vector2 = Vector2(milieu.x + (i - defauts.size() / 2.0) * pas + 3.5, milieu.y + 14).round()
		draw_rect(Rect2(coin - Vector2(3, 3), Vector2.ONE * (COTE * 3.0 + 6.0)), EcranPoste.FOND)
		_symbole(defauts[i], coin, 3.0, EcranPoste.ROUGE)


## En bas, le sens de chaque symbole, en rouge s'il est quelque part sur le plan.
func _legende(presents: Array[String]) -> void:
	var haut: float = size.y - PIED
	draw_line(Vector2(24, haut), Vector2(size.x - 24, haut), EcranPoste.SOMBRE, 2.0)
	var largeur: float = (size.x - 48.0) / SYMBOLES.size()
	var rang: int = 0
	for defaut: String in SYMBOLES:
		var couleur: Color = EcranPoste.ROUGE if defaut in presents else EcranPoste.SOMBRE
		var coin: Vector2 = Vector2(44.0 + rang * largeur, haut + 26.0)
		_symbole(defaut, coin, 4.0, couleur)
		draw_string(EcranPoste.POLICE, coin + Vector2(52, 27), tr(LEGENDES[defaut]), HORIZONTAL_ALIGNMENT_LEFT, -1, EcranPoste.PETIT, couleur)
		rang += 1


func _symbole(defaut: String, coin: Vector2, carre: float, couleur: Color) -> void:
	for y: int in COTE:
		for x: int in COTE:
			if SYMBOLES[defaut][y][x] == "#":
				draw_rect(Rect2(coin + Vector2(x, y) * carre, Vector2.ONE * carre), couleur)


func _ecrire(place: Vector2, texte: String, couleur: Color, largeur: float) -> void:
	draw_string(EcranPoste.POLICE, place, tr(texte), HORIZONTAL_ALIGNMENT_CENTER, largeur, EcranPoste.PETIT, couleur)
