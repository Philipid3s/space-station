class_name ImageReservoir
extends Control
## Image de l'écran d'un réservoir de gaz : la cuve et son niveau, ce qu'elle contient et la pression.
## Ne fait que dessiner.

const CUVE: Rect2 = Rect2(70, 92, 170, 330)
## Hauteur d'une tranche du niveau, et vide entre deux.
const TRANCHE: float = 10.0
const VIDE: float = 3.0

## De 0 à 1.
var part: float = 0.0
var titre: String = ""
## Ce que la cuve contient, et la précision écrite dessous.
var valeur: String = ""
var detail: String = ""
## -1 si ce n'est pas un gaz comprimé.
var bars: int = 0
var message: String = ""
## Le message clignote ; en rouge, avec tout le niveau, si c'est un danger.
var alerte: bool = false
var danger: bool = false


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	var cadre: Rect2 = Rect2(20, 20, size.x - 40, size.y - 40)
	var couleur: Color = EcranPoste.ROUGE if danger else EcranPoste.CLAIR
	draw_rect(cadre, EcranPoste.CLAIR, false, 3.0)
	draw_rect(Rect2(cadre.position, Vector2(cadre.size.x, 46)), EcranPoste.CHOISI)
	_centrer(55, titre, EcranPoste.GRAND, EcranPoste.FOND)
	_dessiner_cuve(couleur)
	_centrer(490, valeur, ImageMoniteur.ENORME, couleur)
	_centrer(526, detail, EcranPoste.PETIT, EcranPoste.SOMBRE)
	if bars >= 0:
		_centrer(592, "%d bar" % bars, ImageMoniteur.ENORME, couleur)
	if not alerte:
		_centrer(660, message, EcranPoste.PETIT, EcranPoste.SOMBRE)
	elif EcranPoste._clignote():
		draw_rect(Rect2(cadre.position.x + 14, 634, cadre.size.x - 28, 38), couleur)
		_centrer(661, message, EcranPoste.PETIT, EcranPoste.FOND)


func _dessiner_cuve(couleur: Color) -> void:
	var rayon: float = CUVE.size.x / 2.0
	var haut: Vector2 = CUVE.position + Vector2(rayon, rayon)
	var pied: Vector2 = Vector2(haut.x, CUVE.end.y - rayon)
	var contour: PackedVector2Array = []
	for k: int in 17:
		contour.append(haut + Vector2.from_angle(PI + k * PI / 16.0) * rayon)
	for k: int in 17:
		contour.append(pied + Vector2.from_angle(k * PI / 16.0) * rayon)
	contour.append(contour[0])
	# Le niveau, en tranches qui suivent les bouts arrondis.
	var dedans: float = rayon - 8.0
	var fond: float = pied.y + dedans
	var plein: float = fond - (haut.y - dedans)
	var y: float = 0.0
	while y < plein * part:
		var epaisseur: float = minf(TRANCHE - VIDE, plein * part - y)
		var milieu: float = fond - y - epaisseur / 2.0
		var ecart: float = maxf(maxf(milieu - pied.y, haut.y - milieu), 0.0)
		var demi: float = sqrt(maxf(dedans * dedans - ecart * ecart, 0.0))
		draw_rect(Rect2(haut.x - demi, fond - y - epaisseur, demi * 2.0, epaisseur), couleur)
		y += TRANCHE
	draw_polyline(contour, EcranPoste.CLAIR, 3.0)
	for k: int in 5:
		var repere: float = fond - plein * k / 4.0
		draw_line(Vector2(CUVE.end.x + 14, repere), Vector2(CUVE.end.x + (34 if k % 2 == 0 else 26), repere), EcranPoste.SOMBRE, 3.0)
		if k % 2 == 0:
			draw_string(EcranPoste.POLICE, Vector2(CUVE.end.x + 42, repere + 8), "%d" % (k * 25), HORIZONTAL_ALIGNMENT_LEFT, -1,
				EcranPoste.PETIT, EcranPoste.SOMBRE)


func _centrer(y: float, texte: String, corps: int, couleur: Color) -> void:
	draw_string(EcranPoste.POLICE, Vector2(20, y), tr(texte), HORIZONTAL_ALIGNMENT_CENTER, size.x - 40, corps, couleur)
