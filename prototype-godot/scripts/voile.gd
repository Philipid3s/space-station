class_name Voile
extends Control
## Assombrit la vue quand l'air manque, jusqu'à la perte de connaissance.

const COLONNES: int = 48

var _souffle: float = 1.0
var _message: String = ""
var _sante: float = 1.0
## Le joueur est blessé en ce moment, de 0 à 1, puis la douleur passe.
var _douleur: float = 0.0
## Il revient à lui : de 1, tout noir, à 0.
var _reveil: float = 0.0
## Les paupières : [seconde, ouverture de 0 à 1], et le temps écoulé. Vide : grandes ouvertes.
var _paupieres: Array = []
var _temps: float = 0.0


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


func ouvrir_les_paupieres(etapes: Array) -> void:
	_paupieres = etapes
	_temps = 0.0
	queue_redraw()


func _ouverture() -> float:
	for k: int in range(1, _paupieres.size()):
		if _temps < _paupieres[k][0]:
			return lerpf(_paupieres[k - 1][1], _paupieres[k][1], smoothstep(_paupieres[k - 1][0], _paupieres[k][0], _temps))
	return 1.0


## Deux paupières au bord flou, qui se rejoignent au milieu de la vue.
func _dessiner_les_paupieres() -> void:
	var ouverture: float = _ouverture()
	if ouverture >= 1.0:
		return
	var bord: Callable = func(k: int) -> float:
		var u: float = k / float(COLONNES) * 2.0 - 1.0
		return size.y * (0.5 - ouverture * (0.62 + 0.3 * (1.0 - u * u)))
	var flou: float = size.y * 0.09 * minf(1.0, ouverture * 6.0)
	for k: int in COLONNES:
		var x: Vector2 = Vector2(k, k + 1) * size.x / COLONNES
		var y: Vector2 = Vector2(bord.call(k), bord.call(k + 1))
		_bande(x, Vector2(-flou, -flou) * 2.0, y - Vector2.ONE * flou, Color.BLACK)
		_bande(x, y - Vector2.ONE * flou, y + Vector2.ONE * flou, Color(0.0, 0.0, 0.0, 0.0))


## Une colonne des deux paupières, de « haut » à « bas » à ses deux bords ; elle finit sur cette couleur.
func _bande(x: Vector2, haut: Vector2, bas: Vector2, fin: Color) -> void:
	var points: PackedVector2Array = [Vector2(x.x, haut.x), Vector2(x.y, haut.y), Vector2(x.y, bas.y), Vector2(x.x, bas.x)]
	var teintes: PackedColorArray = [Color.BLACK, Color.BLACK, fin, fin]
	draw_primitive(points, teintes, PackedVector2Array())
	for k: int in 4:
		points[k].y = size.y - points[k].y
	draw_primitive(points, teintes, PackedVector2Array())


func _process(delta: float) -> void:
	if not _paupieres.is_empty():
		_temps += delta
		queue_redraw()
	if _douleur > 0.0 or _reveil > 0.0:
		_douleur = maxf(0.0, _douleur - delta * 1.5)
		_reveil = maxf(0.0, _reveil - delta / 3.0)
		queue_redraw()


func _draw() -> void:
	_dessiner_les_paupieres()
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
		draw_string(ThemeDB.fallback_font, barre.position - Vector2(0, 8), tr("VIE"),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95, 0.75, 0.65))
	if _message != "":
		draw_string(ThemeDB.fallback_font, Vector2(size.x / 2.0 - 500.0, size.y * 0.3), tr(_message),
			HORIZONTAL_ALIGNMENT_CENTER, 1000, 28, Color(1.0, 0.3, 0.2))
