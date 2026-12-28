class_name Viseur
extends Control
## Indicateur discret : un petit cercle et un texte, seulement quand un objet est utilisable.

var _texte: String = ""
var _cercle: bool = false


func afficher(texte: String, cercle: bool) -> void:
	if texte == _texte and cercle == _cercle:
		return
	_texte = texte
	_cercle = cercle
	queue_redraw()


func _draw() -> void:
	var centre: Vector2 = size / 2.0
	var couleur: Color = Color(1.0, 0.85, 0.45, 0.85)
	if _cercle:
		draw_arc(centre, 9.0, 0.0, TAU, 32, couleur, 2.0, true)
	if _texte != "":
		draw_string(ThemeDB.fallback_font, centre + Vector2(-400, 48), _texte,
			HORIZONTAL_ALIGNMENT_CENTER, 800, 22, couleur)
