class_name Repere
extends Control
## Indicateur posé sur l'objet à trouver, à travers les murs : un losange et sa distance. Hors de la vue, une flèche au
## bord de l'écran dit de quel côté se tourner. À un autre étage, il montre l'ascenseur du personnel et le niveau.

const COULEUR: Color = Color(1.0, 0.85, 0.45, 0.95)
## Distance au bord de l'écran, en pixels.
const BORD: float = 90.0
## Plus près que cela, l'objet se voit : le viseur prend le relais.
const PRES: float = 1.6
## Au-dessus de cette différence de hauteur, l'objet est à un autre étage.
const ETAGE: float = 4.5

var _place: Vector2
var _sens: Vector2 = Vector2.ZERO
var _texte: String = ""


func _init() -> void:
	name = "Repere"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


## « point » : Vector3.INF s'il n'y a rien à montrer.
func montrer(point: Vector3, joueur: Joueur, station: Station) -> void:
	visible = point != Vector3.INF
	if not visible:
		return
	var pieds: Vector3 = joueur.global_position
	var but: Vector3 = point
	var niveau: int = -1
	if absf(point.y - pieds.y - 1.0) > ETAGE:
		var ascenseur: Vector3 = (station.get_node("colonne/Ascenseur_personnel") as Node3D).global_position
		but = Vector3(ascenseur.x, pieds.y + 1.3, ascenseur.z)
		niveau = _niveau(point.y, station)
	var loin: float = joueur.camera().global_position.distance_to(but)
	visible = niveau >= 0 or loin > PRES
	_viser(joueur.camera(), but)
	_texte = tr("Niveau %d" % niveau) if niveau >= 0 else "%d m" % roundi(loin)
	queue_redraw()


static func _niveau(hauteur: float, station: Station) -> int:
	var sols: Array = (station.plan.pieces[PlanStation.COLONNE]["niveaux"] as Dictionary).values()
	return sols.filter(func(sol: float) -> bool: return sol <= hauteur + 0.5).size() - 1


## Place du repère à l'écran, et sens de la flèche s'il est hors de la vue.
func _viser(camera: Camera3D, but: Vector3) -> void:
	var milieu: Vector2 = size / 2.0
	var local: Vector3 = camera.global_transform.affine_inverse() * but
	_place = camera.unproject_position(but)
	_sens = Vector2.ZERO
	if local.z < 0.0 and Rect2(Vector2.ZERO, size).grow(-BORD).has_point(_place):
		return
	_sens = Vector2(local.x, -local.y)
	# Dans le dos, il faut se tourner, pas lever la tête.
	if local.z >= 0.0:
		_sens.y *= 0.2
	_sens = _sens.normalized() if _sens.length() > 0.01 else Vector2.RIGHT
	var place: Vector2 = milieu - Vector2.ONE * BORD
	_place = milieu + _sens * minf(place.x / maxf(absf(_sens.x), 0.001), place.y / maxf(absf(_sens.y), 0.001))


func _draw() -> void:
	var ombre: Color = Color(0, 0, 0, 0.55)
	if _sens == Vector2.ZERO:
		for passe: Array in [[ombre, 7.0], [COULEUR, 3.0]]:
			draw_polyline([_place + Vector2(0, -16), _place + Vector2(16, 0), _place + Vector2(0, 16), _place + Vector2(-16, 0),
				_place + Vector2(0, -16)] as PackedVector2Array, passe[0], passe[1], true)
		draw_circle(_place, 3.5, COULEUR)
	else:
		var cote: Vector2 = _sens.orthogonal()
		draw_colored_polygon([_place + _sens * 24.0, _place + cote * 18.0 - _sens * 12.0, _place - cote * 18.0 - _sens * 12.0] as PackedVector2Array, ombre)
		draw_colored_polygon([_place + _sens * 19.0, _place + cote * 13.0 - _sens * 9.0, _place - cote * 13.0 - _sens * 9.0] as PackedVector2Array, COULEUR)
	var bas: Vector2 = _place + Vector2(-100, 50)
	draw_string(EcranPoste.POLICE, bas + Vector2(2, 2), _texte, HORIZONTAL_ALIGNMENT_CENTER, 200, EcranPoste.PETIT, ombre)
	draw_string(EcranPoste.POLICE, bas, _texte, HORIZONTAL_ALIGNMENT_CENTER, 200, EcranPoste.PETIT, COULEUR)
