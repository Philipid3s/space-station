class_name EcranOs
extends EcranPoste
## Image d'un terminal : la fenêtre du programme ouvert, et une barre de programmes en bas.
## La page des modules est un plan filaire de la station, celle des améliorations dessine l'appareil choisi.

## Titres raccourcis, pour tenir sous une icône.
const COURTS: Dictionary[String, String] = {"AMÉLIORATIONS": "AMÉLIOR.", "ADMINISTRATION": "ADMIN."}
## Un carré par signe « # ».
const ICONES: Array[Array] = [
	["###########", "##.......##", "#.#.....#.#", "#..#...#..#", "#...#.#...#", "#....#....#", "#.........#", "#.........#", "###########"],
	[".....#.....", "....###....", "....###....", "...#####...", "...##.##...", "..#######..", ".#########.", ".##.###.##.", ".#..#.#..#."],
	["###########", "#...###...#", "#...###...#", "#...###...#", "###########", "#.........#", "#.###.....#", "#.........#", "###########"],
	[".....#.....", "....###....", "...#####...", "..#######..", ".#########.", "....###....", "....###....", "....###....", "....###...."],
	["...##......", "##.##.#####", "...##......", ".......##..", "######.##.#", ".......##..", "....##.....", "###.##.####", "....##....."],
	["####...####", "#..#...#..#", "#..#####..#", "#..#...#..#", "####...####", "..#.....#..", "..#######..", "..#.....#..", "..#######.."]]


func _draw() -> void:
	super()
	if logique == null:
		return
	var alertes: PackedStringArray = _terminal().alertes()
	if not alertes.is_empty():
		if _clignote():
			draw_rect(Rect2(260, 14, 460, 36), ROUGE)
		_ecrire(260, 42, alertes[0], PETIT, FOND if _clignote() else ROUGE, 460, HORIZONTAL_ALIGNMENT_CENTER)
	_programmes()


func _terminal() -> Terminal:
	return logique as Terminal


func _cadre() -> Rect2:
	return Rect2(30, 62, size.x - 60, size.y - 260)


func _contenu(place: Rect2) -> void:
	if _terminal().page == Terminal.Page.MODULES:
		_plan(place)
	elif _terminal().page == Terminal.Page.AMELIORATIONS:
		super(Rect2(place.position, Vector2(560, place.size.y)))
		_appareil(Rect2(place.position + Vector2(596, 18), Vector2(place.size.x - 596, place.size.y - 70)))
	else:
		super(place)


func _programmes() -> void:
	var pages: Array[Terminal.Page] = _terminal().pages
	var largeur: float = _cadre().size.x / pages.size()
	for rang: int in pages.size():
		var i: Terminal.Page = pages[rang]
		var cadre: Rect2 = Rect2(_cadre().position.x + rang * largeur + 4, 618, largeur - 8, 140)
		var ouvert: bool = i == _terminal().page
		var signal_page: String = _terminal().a_signaler(i)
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
		_ecrire(cadre.position.x, cadre.end.y - 14, COURTS.get(Terminal.TITRES[i], Terminal.TITRES[i]), PETIT, couleur,
			cadre.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if signal_page != "":
			var pastille: Rect2 = Rect2(cadre.end.x - 34, cadre.position.y + 2, 32, 32)
			draw_rect(pastille, ROUGE)
			_ecrire(pastille.position.x + 1, pastille.position.y + 25, signal_page, PETIT, FOND, 32, HORIZONTAL_ALIGNMENT_CENTER)


## La station en fil de fer à gauche, la pièce choisie à droite. La maquette oscille un peu, pour que
## l'œil voie le relief.
func _plan(place: Rect2) -> void:
	var terminal: Terminal = _terminal()
	var carte: CarteStation = terminal.carte
	var dessin: Rect2 = Rect2(place.position + Vector2(-8, 16), Vector2(600, place.size.y - 66))
	var ecart: float = 7.0 * sin(Time.get_ticks_msec() / 2600.0)
	var bornes: Rect2 = Rect2(carte.centre(PlanStation.COLONNE), Vector2.ZERO)
	for id: String in carte.volumes:
		for tranche: Array in carte.volumes[id]:
			for contour: PackedVector3Array in tranche:
				for point: Vector3 in contour:
					bornes = bornes.expand(CarteStation.projeter(point))
	# Un peu de marge pour l'oscillation.
	bornes = bornes.grow(1.2)
	var echelle: float = minf(dessin.size.x / bornes.size.x, dessin.size.y / bornes.size.y)
	var poser: Callable = func(point: Vector2) -> Vector2: return dessin.get_center() + (point - bornes.get_center()) * echelle
	for id: String in carte.volumes:
		var choisie: bool = id == terminal.module
		var couleur: Color = CLAIR if choisie else SOMBRE
		if not terminal.module_allume(id):
			couleur = ROUGE
		if id == terminal.piece_qui_fuit() and _clignote():
			couleur = ROUGE
		_volume(carte.volumes[id], ecart, poser, couleur, choisie and (assis or _clignote()))
	for id: String in carte.volumes:
		if terminal.numero(id) != "":
			var milieu: Vector2 = poser.call(carte.centre(id, ecart))
			_ecrire(milieu.x - 30, milieu.y + 8, terminal.numero(id), PETIT, FOND if id == terminal.module and assis else CLAIR,
				60, HORIZONTAL_ALIGNMENT_CENTER)
	var fiche: Rect2 = Rect2(place.position.x + 610, place.position.y, place.size.x - 610, place.size.y)
	var lignes: Array[Dictionary] = terminal.lignes()
	for i: int in lignes.size():
		var base: float = fiche.position.y + 36.0 + i * 76.0
		if lignes[i]["action"] != "":
			if assis:
				draw_rect(Rect2(fiche.position.x - 10, base - 28, fiche.size.x + 20, 44), CHOISI)
			_ecrire(fiche.position.x, base + 5, lignes[i]["titre"], GRAND, FOND if assis else CLAIR)
			continue
		_ecrire(fiche.position.x, base, lignes[i]["titre"], PETIT, SOMBRE)
		_ecrire(fiche.position.x, base + 34, lignes[i]["valeur"], GRAND, ROUGE if lignes[i]["valeur"] in Terminal.PANNES else CLAIR)


## Petit écran à droite de la liste : l'appareil choisi tourne lentement, avec dessous ce que
## l'amélioration change. En clair, les parties neuves.
func _appareil(cadre: Rect2) -> void:
	var nom: String = _terminal().article_choisi()
	if nom == "":
		return
	var gains: Array[Dictionary] = _terminal().gains()
	draw_rect(cadre, SOMBRE, false, 2.0)
	var pied: float = cadre.end.y - gains.size() * 42.0 - 12.0
	draw_line(Vector2(cadre.position.x, pied), Vector2(cadre.end.x, pied), SOMBRE, 2.0)
	var dessin: Rect2 = Rect2(cadre.position, Vector2(cadre.size.x, pied - cadre.position.y)).grow(-22.0)
	var schema: Schema = _terminal().schemas[nom]
	var bornes: Rect2 = schema.cadre()
	var echelle: float = minf(dessin.size.x / bornes.size.x, dessin.size.y / bornes.size.y)
	var angle: float = fmod(Time.get_ticks_msec() * 0.02, 360.0)
	var decalage: Vector2 = dessin.get_center() - bornes.get_center() * echelle
	for arete: Dictionary in schema.aretes:
		draw_line(CarteStation.projeter(arete["de"], angle) * echelle + decalage,
			CarteStation.projeter(arete["a"], angle) * echelle + decalage, CLAIR if arete["neuf"] else SOMBRE, 2.0)
	for i: int in gains.size():
		var base: float = pied + 38.0 + i * 42.0
		_ecrire(cadre.position.x + 14, base, gains[i]["titre"], PETIT, SOMBRE)
		_ecrire(cadre.position.x, base, gains[i]["valeur"], GRAND, CLAIR, cadre.size.x - 14, HORIZONTAL_ALIGNMENT_RIGHT)


## Arêtes d'une pièce, étage par étage. Les étages de la colonne sont reliés entre eux.
func _volume(tranches: Array, ecart: float, poser: Callable, couleur: Color, pleine: bool) -> void:
	var epaisseur: float = 3.0 if pleine else 2.0
	var dessous: PackedVector2Array = []
	for tranche: Array in tranches:
		var sol: PackedVector2Array = _placer(tranche[0], ecart, poser)
		var plafond: PackedVector2Array = _placer(tranche[1], ecart, poser)
		if pleine:
			draw_colored_polygon(plafond, couleur)
		for k: int in sol.size():
			var suivant: int = (k + 1) % sol.size()
			draw_line(sol[k], sol[suivant], couleur, epaisseur)
			draw_line(plafond[k], plafond[suivant], couleur, epaisseur)
			draw_line(sol[k], plafond[k], couleur, epaisseur)
			if not dessous.is_empty():
				draw_line(dessous[k], sol[k], couleur * Color(1, 1, 1, 0.5), 1.0)
		dessous = plafond


func _placer(points: PackedVector3Array, ecart: float, poser: Callable) -> PackedVector2Array:
	var places: PackedVector2Array = []
	for point: Vector3 in points:
		places.append(poser.call(CarteStation.projeter(point, ecart)))
	return places
