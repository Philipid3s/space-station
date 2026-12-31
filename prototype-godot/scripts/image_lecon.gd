class_name ImageLecon
extends Control
## Image de la fiche d'une leçon : son nom, l'étape et la consigne. Ne fait que dessiner.

## La plus grande fiche possible : elle s'arrête sous son texte.
const TAILLE: Vector2 = Vector2(620, 216)
const MARGE: float = 20.0

var _nom: String = ""
var _texte: String = ""
var _etape: int = 0
var _etapes: int = 0


func _init() -> void:
	size = TAILLE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Un texte vide : la leçon est finie.
func montrer(nom: String, texte: String, etape: int, etapes: int) -> void:
	if nom == _nom and texte == _texte and etape == _etape and etapes == _etapes:
		return
	_nom = nom
	_texte = texte
	_etape = etape
	_etapes = etapes
	queue_redraw()


func _draw() -> void:
	var large: float = size.x - 2.0 * MARGE
	var bas: float = 112.0
	if _texte != "":
		bas = minf(size.y, 106.0 + EcranPoste.POLICE.get_multiline_string_size(_texte, HORIZONTAL_ALIGNMENT_LEFT, large, EcranPoste.PETIT).y)
	draw_rect(Rect2(0, 0, size.x, bas), EcranPoste.FOND)
	draw_rect(Rect2(3, 3, size.x - 6, bas - 6), EcranPoste.CLAIR, false, 2.0)
	draw_rect(Rect2(4, 4, size.x - 8, 38), EcranPoste.CHOISI)
	_ecrire(31, _nom.to_upper(), EcranPoste.FOND)
	if _etapes > 1:
		_ecrire(31, "%d/%d" % [_etape, _etapes], EcranPoste.FOND, HORIZONTAL_ALIGNMENT_RIGHT)
	if _texte == "":
		_ecrire(84, tr("C'est fait."), EcranPoste.CLAIR)
		return
	draw_multiline_string(EcranPoste.POLICE, Vector2(MARGE, 74), _texte, HORIZONTAL_ALIGNMENT_LEFT, large,
		EcranPoste.PETIT, -1, EcranPoste.CLAIR)
	_ecrire(bas - 16, "%s   %s" % [Joueur.touche("masquer"), tr("masquer ce conseil")], EcranPoste.SOMBRE, HORIZONTAL_ALIGNMENT_RIGHT)


func _ecrire(y: float, texte: String, couleur: Color, cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(EcranPoste.POLICE, Vector2(MARGE, y), texte, cote, size.x - 2.0 * MARGE, EcranPoste.PETIT, couleur)
