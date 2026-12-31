class_name EcranOs
extends EcranPoste
## Image d'un terminal : la fenêtre du programme ouvert, et une barre de programmes en bas.
## Station est une vue de dessus, étage par étage ; un module ouvert s'y montre en fil de fer, avec ses meubles.

## Titres raccourcis, pour tenir sous une icône.
const COURTS: Dictionary[String, String] = {"ADMINISTRATION": "ADMIN."}
## Secondes pour zoomer sur un module.
const DUREE_ZOOM: float = 0.35
## Un carré par signe « # ».
const ICONES: Array[Array] = [
	["###########", "##.......##", "#.#.....#.#", "#..#...#..#", "#...#.#...#", "#....#....#", "#.........#", "#.........#", "###########"],
	[".....#.....", "....###....", "....###....", "...#####...", "...##.##...", "..#######..", ".#########.", ".##.###.##.", ".#..#.#..#."],
	["###.###.###", "#.#.#.#.#.#", "#.#.#.#.#.#", "#.#.###.#.#", "#.#.###.#.#", "###.###.#.#", "###.###.###", "###.###.###", "###.###.###"],
	["###########", "#...###...#", "#...###...#", "#...###...#", "###########", "#.........#", "#.###.....#", "#.........#", "###########"],
	["...##......", "##.##.#####", "...##......", ".......##..", "######.##.#", ".......##..", "....##.....", "###.##.####", "....##....."],
	["....###....", "....#.#....", "....###....", "###..#..###", "#.#######.#", "###..#..###", "....###....", "....#.#....", "....###...."]]

## 0 : tout l'étage vu de dessus, 1 : le module ouvert remplit le cadre, en fil de fer.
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
	return 0.0 if _terminal().module_ouvert() == "" else 1.0


func _cadre() -> Rect2:
	return Rect2(30, 62, size.x - 60, size.y - 260)


func _contenu(place: Rect2) -> void:
	var ecoule: float = minf((Time.get_ticks_msec() - _dernier) / 1000.0, 0.1)
	_dernier = Time.get_ticks_msec()
	_zoom = 0.0 if _zoom_voulu() == 0.0 else move_toward(_zoom, 1.0, ecoule / DUREE_ZOOM)
	if _terminal().page == Terminal.Page.RESSOURCES:
		_reserves(place)
		return
	if _terminal().page != Terminal.Page.STATION:
		super(place)
		return
	var dessin: Rect2 = Rect2(place.position + Vector2(-8, 16), Vector2(530, place.size.y - 66))
	if _zoom < 1.0:
		_vue_de_dessus(dessin)
	elif _terminal().article_choisi() != "":
		_appareil(dessin)
	else:
		_maquette(dessin)
	_fiche(Rect2(place.position.x + 540, place.position.y + 8, place.size.x - 540, place.size.y))


## Les réserves sur deux colonnes, chacune avec sa barre. En rouge, celles qui sont basses.
func _reserves(place: Rect2) -> void:
	var lignes: Array[Dictionary] = _terminal().lignes()
	var par_colonne: int = ceili(lignes.size() / 2.0)
	var largeur: float = place.size.x / 2.0 - 24.0
	var pas: float = minf(72.0, (place.size.y - 24.0) / par_colonne)
	for i: int in lignes.size():
		var x: float = place.position.x + floorf(i / float(par_colonne)) * (largeur + 48.0)
		var base: float = place.position.y + 44.0 + (i % par_colonne) * pas
		var grave: bool = lignes[i]["grave"]
		_ecrire(x, base, lignes[i]["titre"], PETIT, ROUGE if grave else SOMBRE)
		_ecrire(x, base, lignes[i]["valeur"], GRAND, ROUGE if grave else CLAIR, largeur, HORIZONTAL_ALIGNMENT_RIGHT)
		var part: float = lignes[i]["part"]
		if part >= 0.0:
			draw_rect(Rect2(x, base + 10, largeur, 8), Color(SOMBRE, 0.35))
			draw_rect(Rect2(x, base + 10, largeur * minf(part, 1.0), 8), ROUGE if grave else CHOISI)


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
		var couleur: Color = ROUGE if valeur in Terminal.PANNES else CLAIR
		_ecrire(place.position.x, base, valeur, GRAND, FOND if i == rang else couleur, place.size.x, HORIZONTAL_ALIGNMENT_RIGHT)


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


## Le module ouvert, en fil de fer, avec ses meubles. Il oscille un peu, pour que l'œil voie le relief.
func _maquette(dessin: Rect2) -> void:
	var terminal: Terminal = _terminal()
	var carte: CarteStation = terminal.carte
	var ecart: float = 20.0 * sin(Time.get_ticks_msec() / 2600.0)
	var poser: Callable = PlanFilaire.cadrer(PlanFilaire.bornes(carte.volumes[terminal.module]).grow(1.0), dessin)
	# La maquette tourne autour de la colonne : on suit la pièce pour qu'elle reste au centre.
	var suivi: Vector2 = poser.call(carte.centre(terminal.module)) - poser.call(carte.centre(terminal.module, ecart))
	var placer: Callable = func(point: Vector2) -> Vector2: return poser.call(point) + suivi
	PlanFilaire.volume(self, carte.volumes[terminal.module], ecart, placer, CLAIR if _saine(terminal.module) else ROUGE, false)
	var meubles: PackedVector3Array = terminal.meubles(terminal.module)
	for k: int in range(0, meubles.size(), 2):
		draw_line(placer.call(CarteStation.projeter(meubles[k], ecart)), placer.call(CarteStation.projeter(meubles[k + 1], ecart)),
			SOMBRE, 2.0)


## Faux si la pièce a un défaut. Une pièce qui fuit ou envahie clignote.
func _saine(id: String) -> bool:
	return _terminal().defauts(id).is_empty() and not (_terminal().en_danger(id) and _clignote())


## Un étage vu de dessus : les pièces en place, et en pointillé les emplacements libres. Quand un module
## s'ouvre, la vue zoome sur lui et le reste s'efface.
func _vue_de_dessus(dessin: Rect2) -> void:
	var terminal: Terminal = _terminal()
	var pieces: Dictionary[String, PackedVector2Array] = terminal.pieces_de_l_etage()
	var places: Array[PackedVector2Array] = terminal.places()
	var travaux: PackedVector2Array = terminal.contour_en_travaux()
	var bornes: Rect2 = Rect2()
	# Ce qui reste visible de l'étage pendant le zoom.
	var autres: float = 1.0
	for contour: PackedVector2Array in pieces.values() + places + [travaux]:
		for point: Vector2 in contour:
			bornes = bornes.expand(point)
	bornes = bornes.grow(1.0)
	if _zoom > 0.0:
		var part: float = smoothstep(0.0, 1.0, _zoom)
		var ouvert: Rect2 = Rect2(pieces[terminal.module][0], Vector2.ZERO)
		for point: Vector2 in pieces[terminal.module]:
			ouvert = ouvert.expand(point)
		ouvert = ouvert.grow(1.0)
		bornes = Rect2(bornes.position.lerp(ouvert.position, part), bornes.size.lerp(ouvert.size, part))
		autres = clampf(1.0 - part * 2.0, 0.0, 1.0)
	var poser: Callable = PlanFilaire.cadrer(bornes, dessin)
	var choisie: int = terminal.place_choisie() if assis and terminal.profondeur > 0 else -1
	for i: int in places.size():
		if i != choisie:
			_pointiller(_poser(places[i], poser), Color(SOMBRE, autres))
	for id: String in pieces:
		var contour: PackedVector2Array = _poser(pieces[id], poser)
		var ici: bool = id == terminal.module
		var visee: bool = assis and terminal.profondeur == 1 and ici
		var force: float = 1.0 if ici else autres
		draw_colored_polygon(contour, CHOISI if visee else Color(SOMBRE, 0.28 * force))
		_fermer(contour, Color(CLAIR if _saine(id) else ROUGE, force), 3.0 if _saine(id) else 5.0)
		_nommer(contour, terminal.numero(id), FOND if visee else Color(CLAIR, force))
	if not travaux.is_empty() and autres >= 1.0:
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
