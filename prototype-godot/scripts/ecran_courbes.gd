class_name EcranCourbes
extends Control
## Image de l'écran de suivi de l'air : la courbe du taux d'oxygène et celle de l'oxygène stocké. Ne fait
## que dessiner. Les mesures viennent de SuiviAir.

const MARGE: float = 110.0
const HAUTEUR: float = 210.0
## Bornes de la courbe du taux, en pour cent.
const TAUX_BAS: float = 14.0
const TAUX_HAUT: float = 22.0

var suivi: SuiviAir
var simulation: Simulation


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	if suivi == null:
		return
	var large: float = size.x - MARGE - 50.0
	var plein: float = simulation.heures_d_air_au_plus()
	_courbe(Rect2(MARGE, 84, large, HAUTEUR), "TAUX D'OXYGÈNE", "%.1f %%" % simulation.taux_oxygene, suivi.taux(),
		TAUX_BAS, TAUX_HAUT, [simulation.taux_normal(), simulation.taux_minimum()], simulation.taux_alerte(), false)
	_courbe(Rect2(MARGE, 404, large, HAUTEUR), "OXYGÈNE STOCKÉ", "%d h sur %d h" % [floori(simulation.heures_d_air()), floori(plein)],
		suivi.stock(), 0.0, plein, [plein, 0.0], plein * Annonces.RESERVE_BASSE, true)
	for part: float in [0.0, 0.5, 1.0]:
		var texte: String = "maintenant" if part == 1.0 else "-%d h" % roundi(suivi.duree * (1.0 - part))
		_ecrire(Vector2(MARGE + large * part - 100.0, 652), texte, EcranPoste.PETIT, EcranPoste.SOMBRE, 200.0 if part < 1.0 else 130.0,
			HORIZONTAL_ALIGNMENT_CENTER if part < 1.0 else HORIZONTAL_ALIGNMENT_RIGHT)


## « reperes » : valeurs écrites à gauche. Sous « seuil », la courbe passe au rouge.
func _courbe(cadre: Rect2, titre: String, valeur: String, points: PackedVector2Array, bas: float, haut: float,
		reperes: Array[float], seuil: float, pleine: bool) -> void:
	var couleur: Color = EcranPoste.ROUGE if points[-1].y < seuil else EcranPoste.CLAIR
	_ecrire(Vector2(cadre.position.x, cadre.position.y - 18), titre, EcranPoste.GRAND, EcranPoste.CLAIR)
	_ecrire(Vector2(cadre.position.x, cadre.position.y - 18), valeur, EcranPoste.GRAND, couleur, cadre.size.x, HORIZONTAL_ALIGNMENT_RIGHT)
	var placer: Callable = func(point: Vector2) -> Vector2:
		return Vector2(cadre.end.x - point.x / suivi.duree * cadre.size.x,
			cadre.end.y - clampf((point.y - bas) / (haut - bas), 0.0, 1.0) * cadre.size.y)
	for k: int in range(1, 8):
		var x: float = cadre.position.x + cadre.size.x * k / 8.0
		draw_dashed_line(Vector2(x, cadre.position.y), Vector2(x, cadre.end.y), Color(EcranPoste.SOMBRE, 0.35), 2.0, 6.0)
	for repere: float in reperes:
		var y: float = placer.call(Vector2(0, repere)).y
		draw_dashed_line(Vector2(cadre.position.x, y), Vector2(cadre.end.x, y), EcranPoste.SOMBRE, 2.0, 6.0)
		_ecrire(Vector2(0, y + 8), "%d" % floori(repere), EcranPoste.PETIT, EcranPoste.SOMBRE, MARGE - 14, HORIZONTAL_ALIGNMENT_RIGHT)
	var limite: float = placer.call(Vector2(0, seuil)).y
	draw_dashed_line(Vector2(cadre.position.x, limite), Vector2(cadre.end.x, limite), EcranPoste.ROUGE, 2.0, 12.0)
	draw_rect(cadre, EcranPoste.CLAIR, false, 3.0)
	var trace: PackedVector2Array = []
	for point: Vector2 in points:
		trace.append(placer.call(point))
	if pleine:
		for i: int in trace.size() - 1:
			draw_rect(Rect2(trace[i], Vector2(trace[i + 1].x - trace[i].x, cadre.end.y - trace[i].y)), Color(couleur, 0.22))
	draw_polyline(trace, couleur, 5.0)
	if EcranPoste._clignote():
		draw_rect(Rect2(trace[-1] - Vector2(8, 8), Vector2(16, 16)), couleur)


func _ecrire(place: Vector2, texte: String, corps: int, couleur: Color, largeur: float = -1.0,
		cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(EcranPoste.POLICE, place, tr(texte), cote, largeur, corps, couleur)
