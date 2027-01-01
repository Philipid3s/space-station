class_name Viseur
extends Control
## Indicateur discret : un petit cercle et un texte, seulement quand un objet est utilisable.

## Coin et largeur de la jauge de propreté.
const COIN: Vector2 = Vector2(28, 24)
const LARGEUR: float = 300.0

var _texte: String = ""
var _cercle: bool = false
var _avancement: float = 0.0
var _part: float = -1.0
var _nom: String = ""
var _pointe: Vector2 = Vector2.INF


## « avancement » : part déjà faite d'un geste à maintenir, de 0 à 1.
func afficher(texte: String, cercle: bool, avancement: float = 0.0) -> void:
	if texte == _texte and cercle == _cercle and avancement == _avancement:
		return
	_texte = texte
	_cercle = cercle
	_avancement = avancement
	queue_redraw()


## Jauge de propreté de la pièce, en haut à gauche : le milieu de l'écran reste libre pour viser. « part » négative : rien.
func mesurer(part: float, nom: String) -> void:
	if is_equal_approx(part, _part) and nom == _nom:
		return
	_part = part
	_nom = nom
	queue_redraw()


## Point de l'écran que vise l'outil quand il bouge sans la tête, ou INF.
func pointer(ou: Vector2) -> void:
	if ou != _pointe:
		_pointe = ou
		queue_redraw()


func _draw() -> void:
	var centre: Vector2 = size / 2.0
	var couleur: Color = Color(1.0, 0.85, 0.45, 0.85)
	if _cercle:
		draw_arc(centre, 9.0, 0.0, TAU, 32, couleur, 2.0, true)
	if _avancement > 0.0:
		draw_arc(centre, 20.0, 0.0, TAU, 48, Color(couleur, 0.2), 4.0, true)
		draw_arc(centre, 20.0, -PI / 2.0, -PI / 2.0 + TAU * _avancement, 48, couleur, 4.0, true)
	if _texte != "":
		draw_string(ThemeDB.fallback_font, centre + Vector2(-400, 48), tr(_texte),
			HORIZONTAL_ALIGNMENT_CENTER, 800, 22, couleur)
	if _pointe.is_finite():
		draw_arc(_pointe, 5.0, 0.0, TAU, 20, Color(couleur, 0.55), 1.5, true)
	if _part < 0.0:
		return
	# Même vert et même police que la barre d'objets.
	draw_string(EcranPoste.POLICE, COIN + Vector2(0, 18), tr(_nom).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, LARGEUR, 22, EcranPoste.CLAIR)
	var cadre: Rect2 = Rect2(COIN + Vector2(0, 28), Vector2(LARGEUR, 18))
	draw_rect(cadre, Color(EcranPoste.FOND, 0.65))
	draw_rect(cadre, EcranPoste.CLAIR, false, 2.0)
	draw_rect(Rect2(cadre.position + Vector2(4, 4), Vector2((LARGEUR - 8.0) * _part, 10)), EcranPoste.CHOISI)
