class_name Voile
extends Control
## Assombrit la vue quand l'air manque, jusqu'à la perte de connaissance.

var _souffle: float = 1.0
var _message: String = ""
var _sante: float = 1.0
## Le joueur est blessé en ce moment, de 0 à 1, puis la douleur passe.
var _douleur: float = 0.0
## Il revient à lui : de 1, tout noir, à 0.
var _reveil: float = 0.0


func afficher(souffle: float, message: String) -> void:
	if souffle == _souffle and message == _message:
		return
	_souffle = souffle
	_message = message
	queue_redraw()


func blesser(sante: float, maintenant: bool) -> void:
	if maintenant:
		_douleur = 1.0
	if absf(sante - _sante) > 0.004 or (sante == 1.0 and _sante != 1.0):
		_sante = sante
		queue_redraw()


func rouvrir_les_yeux() -> void:
	_reveil = 1.0


func _process(delta: float) -> void:
	if _douleur > 0.0 or _reveil > 0.0:
		_douleur = maxf(0.0, _douleur - delta * 1.5)
		_reveil = maxf(0.0, _reveil - delta / 3.0)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, maxf(1.0 - _souffle, _reveil)))
	# Le bord de la vue rougit quand il est touché.
	for k: int in 8:
		var epais: float = size.y * 0.014
		draw_rect(Rect2(Vector2.ONE * epais * (k + 0.5), size - Vector2.ONE * epais * (2 * k + 1)),
			Color(0.75, 0.05, 0.02, 0.42 * _douleur * (1.0 - k / 8.0)), false, epais)
	if _sante < 0.995:
		var barre: Rect2 = Rect2(40.0, size.y - 60.0, 220.0, 10.0)
		draw_rect(barre, Color(0.0, 0.0, 0.0, 0.5))
		draw_rect(Rect2(barre.position, Vector2(barre.size.x * _sante, barre.size.y)), Color(0.85, 0.2, 0.12, 0.85))
		draw_string(ThemeDB.fallback_font, barre.position - Vector2(0, 8), tr("VIE  %d %%" % ceili(_sante * 100.0)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.75, 0.65))
	if _message != "":
		draw_string(ThemeDB.fallback_font, Vector2(size.x / 2.0 - 500.0, size.y * 0.3), tr(_message),
			HORIZONTAL_ALIGNMENT_CENTER, 1000, 28, Color(1.0, 0.3, 0.2))
