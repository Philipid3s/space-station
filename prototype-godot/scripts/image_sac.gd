class_name ImageSac
extends Control
## Image du sac à dos ouvert : ses cases, l'objet désigné, et la barre rapide en dessous. Ne fait que dessiner,
## et dire ce qui se trouve sous la souris.

const CASE: float = 100.0
const ECART: float = 12.0
const GRILLE: Vector2 = Vector2(36, 120)
const BARRE: Vector2 = Vector2(36, 604)

var mains: Mains
var icones: Dictionary[String, Icone]
## Souris, dans cette image.
var souris: Vector2 = Vector2.ZERO
## Objet que la souris traîne, sa taille une fois tourné, et où elle l'a pris.
var traine: Mains.Paquet = null
var taille: Vector2i
var prise: Vector2


func _init(du_joueur: Mains, dessins: Dictionary[String, Icone]) -> void:
	mains = du_joueur
	icones = dessins
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(960, 800)


func paquet_vise() -> Mains.Paquet:
	for paquet: Mains.Paquet in mains.sac:
		if _cadre(paquet.cases()).has_point(souris):
			return paquet
	var touche: int = touche_visee()
	return mains.barre[touche] if touche >= 0 else null


## Rang de la case de la barre sous la souris, ou -1.
func touche_visee() -> int:
	for touche: int in mains.barre.size():
		if _case_barre(touche).has_point(souris):
			return touche
	return -1


func sur_la_grille() -> bool:
	return Rect2(GRILLE, Vector2(mains.dimensions()) * CASE).has_point(souris)


## Cases où tomberait l'objet traîné.
func arrivee() -> Rect2i:
	return Rect2i(Vector2i(((souris - prise - GRILLE) / CASE).round()), taille)


func _cadre(cases: Rect2i) -> Rect2:
	return Rect2(GRILLE + Vector2(cases.position) * CASE, Vector2(cases.size) * CASE)


func _case_barre(touche: int) -> Rect2:
	return Rect2(BARRE + Vector2(touche * (CASE + ECART), 0), Vector2.ONE * CASE)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	var cadre: Rect2 = Rect2(12, 12, size.x - 24, size.y - 24)
	draw_rect(cadre, EcranPoste.CLAIR, false, 3.0)
	draw_rect(Rect2(cadre.position, Vector2(cadre.size.x, 44)), EcranPoste.CHOISI)
	_ecrire(Vector2(36, 45), "SAC À DOS", EcranPoste.GRAND, EcranPoste.FOND)
	var cases: Vector2i = mains.dimensions()
	_ecrire(Vector2(36, 45), "%d / %d CASES" % [mains.remplies(), cases.x * cases.y], EcranPoste.GRAND, EcranPoste.FOND,
		size.x - 72, HORIZONTAL_ALIGNMENT_RIGHT)
	for x: int in cases.x + 1:
		draw_line(GRILLE + Vector2(x * CASE, 0), GRILLE + Vector2(x, cases.y) * CASE, EcranPoste.SOMBRE.darkened(0.45), 2.0)
	for y: int in cases.y + 1:
		draw_line(GRILLE + Vector2(0, y * CASE), GRILLE + Vector2(cases.x, y) * CASE, EcranPoste.SOMBRE.darkened(0.45), 2.0)
	for paquet: Mains.Paquet in mains.sac:
		if paquet != traine:
			_objet(paquet, _cadre(paquet.cases()), paquet.taille)
	_ecrire(BARRE + Vector2(0, -20), "BARRE RAPIDE", EcranPoste.PETIT, EcranPoste.CLAIR)
	for touche: int in mains.barre.size():
		ImageBarre.case(self, _case_barre(touche), touche, mains, icones)
		if traine != null and touche == touche_visee():
			draw_rect(_case_barre(touche).grow(5.0), EcranPoste.CLAIR, false, 3.0)
	_detail(traine if traine != null else paquet_vise())
	_ecrire(Vector2(36, size.y - 32), "Glisser  Clic : en main  R : tourner  1-6 : sur la barre  TAB : fermer",
		EcranPoste.PETIT, EcranPoste.SOMBRE, size.x - 72)
	if traine == null:
		return
	if sur_la_grille():
		var place: Rect2i = arrivee()
		draw_rect(_cadre(place), EcranPoste.CLAIR if mains.tient(place, traine) else EcranPoste.ROUGE, false, 4.0)
	_objet(traine, Rect2(souris - prise, Vector2(taille) * CASE), taille)


func _objet(paquet: Mains.Paquet, cadre: Rect2, sens: Vector2i) -> void:
	var en_main: bool = paquet == mains.tenu
	var encre: Color = EcranPoste.FOND if en_main else EcranPoste.CLAIR
	var fond: Color = EcranPoste.CHOISI if en_main else Color(EcranPoste.SOMBRE.darkened(0.8))
	var dedans: Rect2 = cadre.grow(-5.0)
	draw_rect(dedans, fond)
	draw_rect(dedans, EcranPoste.CLAIR, false, 2.0)
	var cases: Array = mains.fiche(paquet.objet)["cases"]
	icones[paquet.objet].dessiner(self, dedans.grow(-14.0), sens != Vector2i(cases[0], cases[1]), encre, fond)
	ImageBarre.jauge(self, Rect2(dedans.position.x + 10, dedans.end.y - 14, dedans.size.x - 20, 7), mains.charge.call(paquet), encre)


## À droite des cases : l'objet désigné par la souris.
func _detail(paquet: Mains.Paquet) -> void:
	var x: float = GRILLE.x + mains.dimensions().x * CASE + 32.0
	var large: float = size.x - 36.0 - x
	if paquet == null:
		_ecrire(Vector2(x, 146), "Sac vide" if mains.sac.is_empty() else "Désignez un objet", EcranPoste.PETIT, EcranPoste.SOMBRE, large)
		return
	var y: float = 150.0
	for morceau: String in ImageAlertes._couper(mains.fiche(paquet.objet)["nom"], large, EcranPoste.GRAND):
		_ecrire(Vector2(x, y), morceau, EcranPoste.GRAND, EcranPoste.CLAIR, large)
		y += 40.0
	var lignes: PackedStringArray = ["%d case%s" % [paquet.taille.x * paquet.taille.y, "s" if paquet.taille.x * paquet.taille.y > 1 else ""]]
	var touche: int = mains.barre.find(paquet)
	lignes.append("Touche %d" % (touche + 1) if touche >= 0 else "Pas sur la barre")
	if paquet == mains.tenu:
		lignes.append("En main")
	var charge: float = mains.charge.call(paquet)
	if charge >= 0.0:
		lignes.append("Réservoir : %s" % LanceFlammes.niveau(charge))
	for ligne: String in lignes:
		y += 32.0
		_ecrire(Vector2(x, y), ligne, EcranPoste.PETIT, EcranPoste.CLAIR, large)


func _ecrire(place: Vector2, texte: String, corps: int, couleur: Color, largeur: float = -1.0,
		cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(EcranPoste.POLICE, place, tr(texte), cote, largeur, corps, couleur)
