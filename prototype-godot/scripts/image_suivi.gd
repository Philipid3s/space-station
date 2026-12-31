class_name ImageSuivi
extends Control
## Image d'un écran de suivi du bureau : un gros chiffre avec sa barre. Ne fait que dessiner.

const BARRE_TITRE: float = 46.0
const MARGE: float = 24.0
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
	_jauger(contenu.lignes()[0])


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
	draw_string(EcranPoste.POLICE, Vector2(MARGE, y), tr(texte), cote, size.x - 2.0 * MARGE, corps, couleur)
