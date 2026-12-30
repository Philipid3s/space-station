class_name ImageSuivi
extends Control
## Image d'un écran de suivi du bureau : une liste, ou un gros chiffre avec sa barre. Ne fait que dessiner.

const BARRE_TITRE: float = 46.0
const MARGE: float = 24.0
## Écart entre deux lignes d'une liste, au plus.
const PAS: float = 60.0
## En dessous, la liste passe en petit, sur deux colonnes.
const PAS_MINIMUM: float = 36.0
## Tranches de la barre d'une jauge.
const TRANCHES: int = 20

var contenu: Suivi


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	if contenu == null:
		return
	var cadre: Rect2 = Rect2(10, 10, size.x - 20, size.y - 20)
	draw_rect(cadre, EcranPoste.CLAIR, false, 3.0)
	draw_rect(Rect2(cadre.position, Vector2(cadre.size.x, BARRE_TITRE)), EcranPoste.CHOISI)
	_ecrire(cadre.position.y + 35, contenu.titre(), EcranPoste.GRAND, EcranPoste.FOND, HORIZONTAL_ALIGNMENT_CENTER)
	var lignes: Array[Dictionary] = contenu.lignes()
	if contenu.est_une_jauge():
		_jauger(lignes[0])
	else:
		_lister(lignes, cadre.position.y + BARRE_TITRE + 6.0, cadre.end.y - 6.0)


func _lister(lignes: Array[Dictionary], haut: float, bas: float) -> void:
	var pas: float = minf(PAS, (bas - haut) / lignes.size())
	if pas < PAS_MINIMUM:
		_lister_en_petit(lignes, haut)
		return
	for i: int in lignes.size():
		var ligne: Dictionary = lignes[i]
		var couleur: Color = EcranPoste.ROUGE if ligne["grave"] else EcranPoste.CLAIR
		var y: float = roundf(haut + i * pas + pas / 2.0 + 10.0)
		_ecrire(y, ligne["titre"], EcranPoste.GRAND, EcranPoste.ROUGE if ligne["grave"] else EcranPoste.SOMBRE)
		_ecrire(y, ligne["valeur"], EcranPoste.GRAND, couleur, HORIZONTAL_ALIGNMENT_RIGHT)
		var part: float = ligne["part"]
		if part >= 0.0:
			draw_rect(Rect2(MARGE, y + 10, size.x - 2.0 * MARGE, 5), Color(EcranPoste.SOMBRE, 0.35))
			draw_rect(Rect2(MARGE, y + 10, (size.x - 2.0 * MARGE) * minf(part, 1.0), 5), couleur)


func _lister_en_petit(lignes: Array[Dictionary], haut: float) -> void:
	var par_colonne: int = ceili(lignes.size() / 2.0)
	var largeur: float = size.x / 2.0 - MARGE - 10.0
	for i: int in lignes.size():
		var place: Vector2 = Vector2(MARGE + floori(i / float(par_colonne)) * (largeur + 20.0), haut + 34.0 + (i % par_colonne) * PAS_MINIMUM)
		var grave: bool = lignes[i]["grave"]
		draw_string(EcranPoste.POLICE, place, lignes[i]["titre"], HORIZONTAL_ALIGNMENT_LEFT, largeur, EcranPoste.PETIT,
			EcranPoste.ROUGE if grave else EcranPoste.SOMBRE)
		draw_string(EcranPoste.POLICE, place, lignes[i]["valeur"], HORIZONTAL_ALIGNMENT_RIGHT, largeur, EcranPoste.PETIT,
			EcranPoste.ROUGE if grave else EcranPoste.CLAIR)


func _jauger(ligne: Dictionary) -> void:
	var couleur: Color = EcranPoste.ROUGE if ligne["grave"] else EcranPoste.CLAIR
	_ecrire(140, ligne["valeur"], EcranPoste.GRAND * 2, couleur, HORIZONTAL_ALIGNMENT_CENTER)
	_ecrire(190, ligne["titre"], EcranPoste.GRAND, EcranPoste.SOMBRE, HORIZONTAL_ALIGNMENT_CENTER)
	var barre: Rect2 = Rect2(MARGE + 8, size.y - 96, size.x - 2.0 * MARGE - 16, 54)
	draw_rect(barre, EcranPoste.SOMBRE, false, 3.0)
	var pas: float = (barre.size.x - 12.0) / TRANCHES
	for k: int in ceili(float(ligne["part"]) * TRANCHES):
		draw_rect(Rect2(barre.position.x + 8 + k * pas, barre.position.y + 8, pas - 4.0, barre.size.y - 16), couleur)


func _ecrire(y: float, texte: String, corps: int, couleur: Color, cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(EcranPoste.POLICE, Vector2(MARGE, y), texte, cote, size.x - 2.0 * MARGE, corps, couleur)
