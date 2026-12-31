class_name Viseur
extends Control
## Indicateur discret : un petit cercle et un texte, seulement quand un objet est utilisable.

var _texte: String = ""
var _cercle: bool = false
var _avancement: float = 0.0
var _parts: Vector2 = Vector2(-1, -1)
var _noms: PackedStringArray = ["", ""]


## « avancement » : part déjà faite d'un geste à maintenir, de 0 à 1.
func afficher(texte: String, cercle: bool, avancement: float = 0.0) -> void:
	if texte == _texte and cercle == _cercle and avancement == _avancement:
		return
	_texte = texte
	_cercle = cercle
	_avancement = avancement
	queue_redraw()


## Deux jauges de propreté, sous le texte : la surface, puis la pièce.
func mesurer(parts: Vector2, noms: PackedStringArray) -> void:
	if parts == _parts and noms == _noms:
		return
	_parts = parts
	_noms = noms.duplicate()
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
	if _parts.x < 0.0:
		return
	# Même vert et même police que la barre d'objets.
	for k: int in 2:
		var coin: Vector2 = centre + Vector2(-150, 78 + k * 34)
		var teinte: Color = Color(EcranPoste.CHOISI if k == 0 else EcranPoste.CLAIR, 0.95 if k == 0 else 0.7)
		draw_string(EcranPoste.POLICE, coin + Vector2(-210, 17), tr(_noms[k].to_upper()), HORIZONTAL_ALIGNMENT_RIGHT, 200, 22, teinte)
		draw_rect(Rect2(coin, Vector2(300, 18)), Color(EcranPoste.FOND, 0.65))
		draw_rect(Rect2(coin, Vector2(300, 18)), teinte, false, 2.0)
		draw_rect(Rect2(coin + Vector2(4, 4), Vector2(292.0 * _parts[k], 10)), teinte)
