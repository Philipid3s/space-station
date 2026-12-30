class_name EcranOs
extends EcranPoste
## Image d'un terminal : la fenêtre du programme ouvert, et une barre de programmes en bas.
## Modules est un plan filaire où l'on zoome sur une pièce, Station une vue de dessus, étage par étage.

## Titres raccourcis, pour tenir sous une icône.
const COURTS: Dictionary[String, String] = {"ADMINISTRATION": "ADMIN."}
## Secondes pour zoomer sur un module.
const DUREE_ZOOM: float = 0.35
## Un carré par signe « # ».
const ICONES: Array[Array] = [
	["###########", "##.......##", "#.#.....#.#", "#..#...#..#", "#...#.#...#", "#....#....#", "#.........#", "#.........#", "###########"],
	[".....#.....", "....###....", "....###....", "...#####...", "...##.##...", "..#######..", ".#########.", ".##.###.##.", ".#..#.#..#."],
	["###########", "#...###...#", "#...###...#", "#...###...#", "###########", "#.........#", "#.###.....#", "#.........#", "###########"],
	["...##......", "##.##.#####", "...##......", ".......##..", "######.##.#", ".......##..", "....##.....", "###.##.####", "....##....."],
	["....###....", "....#.#....", "....###....", "###..#..###", "#.#######.#", "###..#..###", "....###....", "....#.#....", "....###...."],
	["####...####", "#..#...#..#", "#..#####..#", "#..#...#..#", "####...####", "..#.....#..", "..#######..", "..#.....#..", "..#######.."]]

## 0 : toute la station, 1 : la pièce ouverte remplit le cadre.
var _zoom: float = 0.0
var _dernier: int = 0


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


## Plus rapide pendant le zoom.
func periode() -> float:
	return 0.03 if logique != null and _zoom != _zoom_voulu() else super()


func _zoom_voulu() -> float:
	return 1.0 if _terminal().page == Terminal.Page.MODULES and _terminal().profondeur == 2 else 0.0


func _cadre() -> Rect2:
	return Rect2(30, 62, size.x - 60, size.y - 260)


func _contenu(place: Rect2) -> void:
	var ecoule: float = minf((Time.get_ticks_msec() - _dernier) / 1000.0, 0.1)
	_dernier = Time.get_ticks_msec()
	_zoom = move_toward(_zoom, _zoom_voulu(), ecoule / DUREE_ZOOM)
	var page: Terminal.Page = _terminal().page
	if page != Terminal.Page.MODULES and page != Terminal.Page.STATION:
		super(place)
		return
	var dessin: Rect2 = Rect2(place.position + Vector2(-8, 16), Vector2(530, place.size.y - 66))
	if page == Terminal.Page.STATION:
		_vue_de_dessus(dessin)
	elif _terminal().article_choisi() != "" and _zoom >= 1.0:
		_appareil(dessin)
	else:
		_plan(dessin)
	_fiche(Rect2(place.position.x + 540, place.position.y + 8, place.size.x - 540, place.size.y))


## À droite d'un plan : ce qu'on sait, puis ce qu'on peut faire, en négatif si c'est choisi.
func _fiche(place: Rect2) -> void:
	var lignes: Array[Dictionary] = _terminal().lignes()
	var rang: int = _terminal().rang() if assis else -1
	# Une liste d'offres trop longue défile avec la ligne choisie ; les informations dessous restent.
	var offres: int = lignes.filter(func(l: Dictionary) -> bool: return l["action"] != "").size()
	var visibles: int = offres - maxi(0, lignes.size() - floori((place.size.y - 58.0) / LIGNE))
	if visibles < offres and lignes[0]["action"] != "":
		var premiere: int = clampi(rang - floori(visibles / 2.0), 0, offres - visibles)
		lignes = lignes.slice(premiere, premiere + visibles) + lignes.slice(offres)
		rang -= premiere
	for i: int in lignes.size():
		var base: float = place.position.y + 36.0 + i * LIGNE
		var valeur: String = lignes[i]["valeur"]
		if lignes[i]["action"] == "":
			_ecrire(place.position.x, base, lignes[i]["titre"], PETIT, SOMBRE)
			_ecrire(place.position.x, base, valeur, GRAND, ROUGE if valeur in Terminal.PANNES else CLAIR, place.size.x, HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		if i == rang:
			draw_rect(Rect2(place.position.x - 10, base - 31, place.size.x + 20, LIGNE - 2), CHOISI)
		_ecrire(place.position.x, base, lignes[i]["titre"], GRAND, FOND if i == rang else CLAIR)
		_ecrire(place.position.x, base, valeur, GRAND, FOND if i == rang else CLAIR, place.size.x, HORIZONTAL_ALIGNMENT_RIGHT)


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


## La station en fil de fer. La maquette oscille un peu, pour que l'œil voie le relief. En zoomant, les
## autres pièces s'effacent et les meubles de la pièce choisie apparaissent.
func _plan(dessin: Rect2) -> void:
	var terminal: Terminal = _terminal()
	var carte: CarteStation = terminal.carte
	var part: float = smoothstep(0.0, 1.0, _zoom)
	var ecart: float = (7.0 + 13.0 * part) * sin(Time.get_ticks_msec() / 2600.0)
	var tout: Rect2 = Rect2(carte.centre(PlanStation.COLONNE), Vector2.ZERO)
	for id: String in carte.volumes:
		tout = tout.merge(_bornes(carte.volumes[id]))
	# Un peu de marge pour l'oscillation.
	tout = tout.grow(1.2)
	var piece: Rect2 = _bornes(carte.volumes[terminal.module]).grow(1.0)
	var bornes: Rect2 = Rect2(tout.position.lerp(piece.position, part), tout.size.lerp(piece.size, part))
	var poser: Callable = _cadrer(bornes, dessin)
	# La maquette tourne autour de la colonne : on suit la pièce pour qu'elle reste au centre.
	var suivi: Vector2 = (poser.call(carte.centre(terminal.module)) - poser.call(carte.centre(terminal.module, ecart))) * part
	var placer: Callable = func(point: Vector2) -> Vector2: return poser.call(point) + suivi
	var autres: float = clampf(1.0 - part * 2.0, 0.0, 1.0)
	for id: String in carte.volumes:
		var choisie: bool = id == terminal.module
		if not choisie and autres <= 0.0:
			continue
		var couleur: Color = CLAIR if choisie else SOMBRE
		if not terminal.module_allume(id) or (id in [terminal.piece_qui_fuit(), terminal.piece_envahie()] and _clignote()):
			couleur = ROUGE
		_volume(carte.volumes[id], ecart, placer, couleur if choisie else Color(couleur, autres),
			choisie and part <= 0.0 and (assis or _clignote()))
	if part > 0.0:
		var meubles: PackedVector3Array = terminal.meubles(terminal.module)
		for k: int in range(0, meubles.size(), 2):
			draw_line(placer.call(CarteStation.projeter(meubles[k], ecart)), placer.call(CarteStation.projeter(meubles[k + 1], ecart)),
				Color(SOMBRE, part), 2.0)
		return
	for id: String in carte.volumes:
		if terminal.numero(id) != "":
			var milieu: Vector2 = placer.call(carte.centre(id, ecart))
			_ecrire(milieu.x - 30, milieu.y + 8, terminal.numero(id), PETIT, FOND if id == terminal.module and assis else CLAIR,
				60, HORIZONTAL_ALIGNMENT_CENTER)


## Place d'une pièce à l'écran, avant la mise à l'échelle.
static func _bornes(tranches: Array) -> Rect2:
	var bornes: Rect2 = Rect2(CarteStation.projeter(tranches[0][0][0]), Vector2.ZERO)
	for tranche: Array in tranches:
		for contour: PackedVector3Array in tranche:
			for point: Vector3 in contour:
				bornes = bornes.expand(CarteStation.projeter(point))
	return bornes


## Fonction qui fait tenir ces bornes au milieu de ce cadre.
static func _cadrer(bornes: Rect2, dessin: Rect2) -> Callable:
	var echelle: float = minf(dessin.size.x / bornes.size.x, dessin.size.y / bornes.size.y)
	return func(point: Vector2) -> Vector2: return dessin.get_center() + (point - bornes.get_center()) * echelle


## Un étage vu de dessus : les pièces en place, et en pointillé les emplacements libres.
func _vue_de_dessus(dessin: Rect2) -> void:
	var terminal: Terminal = _terminal()
	var pieces: Dictionary[String, PackedVector2Array] = terminal.pieces_de_l_etage()
	var places: Array[PackedVector2Array] = terminal.places()
	var travaux: PackedVector2Array = terminal.contour_en_travaux()
	var bornes: Rect2 = Rect2()
	for contour: PackedVector2Array in pieces.values() + places + [travaux]:
		for point: Vector2 in contour:
			bornes = bornes.expand(point)
	var poser: Callable = _cadrer(bornes.grow(1.0), dessin)
	var choisie: int = terminal.place_choisie() if assis and terminal.profondeur > 0 else -1
	for i: int in places.size():
		if i != choisie:
			_pointiller(_poser(places[i], poser), SOMBRE)
	for id: String in pieces:
		var contour: PackedVector2Array = _poser(pieces[id], poser)
		draw_colored_polygon(contour, Color(SOMBRE, 0.28))
		_fermer(contour, CLAIR if terminal.module_allume(id) else ROUGE, 3.0)
		_nommer(contour, terminal.numero(id), CLAIR)
	if not travaux.is_empty():
		var chantier: PackedVector2Array = _poser(travaux, poser)
		if _clignote():
			draw_colored_polygon(chantier, Color(CHOISI, 0.3))
		_pointiller(chantier, CLAIR)
	if choisie < 0:
		return
	var tient: bool = true
	var place: PackedVector2Array = places[choisie]
	if terminal.module_propose() != "":
		place = terminal.contour_propose()
		tient = terminal.propose_tient()
	place = _poser(place, poser)
	if tient:
		draw_colored_polygon(place, CHOISI)
	_fermer(place, CLAIR if tient else ROUGE, 4.0)
	_nommer(place, "+" if tient else "X", FOND if tient else ROUGE, GRAND)


static func _poser(contour: PackedVector2Array, poser: Callable) -> PackedVector2Array:
	var places: PackedVector2Array = []
	for point: Vector2 in contour:
		places.append(poser.call(point))
	return places


func _fermer(contour: PackedVector2Array, couleur: Color, epaisseur: float) -> void:
	for k: int in contour.size():
		draw_line(contour[k], contour[(k + 1) % contour.size()], couleur, epaisseur)


func _pointiller(contour: PackedVector2Array, couleur: Color) -> void:
	for k: int in contour.size():
		draw_dashed_line(contour[k], contour[(k + 1) % contour.size()], couleur, 2.0, 8.0)


func _nommer(contour: PackedVector2Array, texte: String, couleur: Color, corps: int = PETIT) -> void:
	var milieu: Vector2 = Vector2.ZERO
	for point: Vector2 in contour:
		milieu += point / contour.size()
	_ecrire(milieu.x - 40, milieu.y + corps * 0.36, texte, corps, couleur, 80, HORIZONTAL_ALIGNMENT_CENTER)


## À la place du module ouvert : l'appareil choisi tourne lentement, avec dessous ce que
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
