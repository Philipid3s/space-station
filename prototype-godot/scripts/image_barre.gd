class_name ImageBarre
extends Control
## Image de la barre rapide : une case par touche, son objet et ce qu'il lui reste. Ne fait que dessiner.

const CASE: float = 84.0
const ECART: float = 8.0
const MARGE: float = 12.0

var mains: Mains
var icones: Dictionary[String, Icone]


func _init(du_joueur: Mains, dessins: Dictionary[String, Icone]) -> void:
	mains = du_joueur
	icones = dessins
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(mains.barre.size() * (CASE + ECART) - ECART + 2.0 * MARGE, CASE + 2.0 * MARGE)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	draw_rect(Rect2(Vector2.ONE * 3.0, size - Vector2.ONE * 6.0), EcranPoste.SOMBRE, false, 2.0)
	for touche: int in mains.barre.size():
		case(self, Rect2(MARGE + touche * (CASE + ECART), MARGE, CASE, CASE), touche, mains, icones)


## Une case de la barre, en négatif si son objet est en main.
static func case(toile: CanvasItem, cadre: Rect2, touche: int, mains: Mains, icones: Dictionary[String, Icone]) -> void:
	var paquet: Mains.Paquet = mains.barre[touche]
	var en_main: bool = paquet != null and paquet == mains.tenu
	var encre: Color = EcranPoste.FOND if en_main else EcranPoste.CLAIR
	var fond: Color = EcranPoste.CHOISI if en_main else EcranPoste.FOND
	toile.draw_rect(cadre, fond)
	toile.draw_rect(cadre, EcranPoste.CLAIR if paquet != null else EcranPoste.SOMBRE, false, 2.0)
	if paquet != null:
		icones[paquet.objet].dessiner(toile, Rect2(cadre.position + Vector2(12, 18), cadre.size - Vector2(24, 34)), false, encre, fond)
		jauge(toile, Rect2(cadre.position.x + 8, cadre.end.y - 12, cadre.size.x - 16, 6), mains.charge.call(paquet), encre)
	toile.draw_string(EcranPoste.POLICE, cadre.position + Vector2(8, 24), str(touche + 1), HORIZONTAL_ALIGNMENT_LEFT, -1,
		EcranPoste.PETIT, encre if paquet != null else EcranPoste.SOMBRE)


## Ce qu'il reste dans l'objet, de 0 à 1. Rien pour un objet sans réservoir.
static func jauge(toile: CanvasItem, cadre: Rect2, part: float, couleur: Color) -> void:
	if part < 0.0:
		return
	toile.draw_rect(cadre, couleur, false, 1.0)
	toile.draw_rect(Rect2(cadre.position, Vector2(cadre.size.x * part, cadre.size.y)), couleur)
