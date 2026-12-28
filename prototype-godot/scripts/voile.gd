class_name Voile
extends Control
## Assombrit la vue quand l'air manque, jusqu'à la perte de connaissance.

var _souffle: float = 1.0
var _message: String = ""


func afficher(souffle: float, message: String) -> void:
	if souffle == _souffle and message == _message:
		return
	_souffle = souffle
	_message = message
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 1.0 - _souffle))
	if _message != "":
		draw_string(ThemeDB.fallback_font, Vector2(size.x / 2.0 - 500.0, size.y * 0.3), _message,
			HORIZONTAL_ALIGNMENT_CENTER, 1000, 28, Color(1.0, 0.3, 0.2))
