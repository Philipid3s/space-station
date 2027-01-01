class_name RadarVue
extends Node3D
## Radar d'approche de la salle de contrôle. Il montre un vrai état de la station : rien quand l'espace est vide, un écho
## au bord quand un vaisseau appelle, un écho près du centre quand il est à quai. Il s'éteint avec le courant.
## Réglages : « radar » de data/ambiance.json.
##
## Enfants attendus : Ecran (MeshInstance3D), avec shaders/radar.gdshader, et Lueur (OmniLight3D), ce que le tube éclaire.

var _regles: Dictionary
var _arrimage: Arrimage
var _angle: float = 0.0
var _force: float = 0.0
var _place: Vector2 = Vector2(0.72, 0.4)
var _eclat: float = 0.0

@onready var _ecran: ShaderMaterial = ($Ecran as MeshInstance3D).material_override
@onready var _lueur: OmniLight3D = $Lueur
@onready var _lueur_pleine: float = _lueur.light_energy


func _ready() -> void:
	_regles = Reglages.charger("res://data/ambiance.json")["radar"]


func relier(arrimage: Arrimage) -> void:
	_arrimage = arrimage


## Où est l'écho dans l'écran, de -1 à 1, pour cet état.
func place_voulue() -> Vector2:
	if _arrimage != null and _arrimage.etat == Arrimage.Etat.A_QUAI:
		return Vector2(0.12, 0.07)
	return Vector2(0.72, 0.4)


func voit_un_vaisseau() -> bool:
	return _arrimage != null and _arrimage.etat != Arrimage.Etat.LIBRE


func vivre(delta: float, courant: bool) -> void:
	_force = move_toward(_force, 1.0 if courant else 0.0, delta / 0.5)
	_angle = fposmod(_angle + TAU * delta / float(_regles["tour"]), TAU)
	# Un nouvel écho naît au bord ; accepté, il glisse vers le quai.
	if _eclat <= 0.0:
		_place = place_voulue()
	_place = _place.move_toward(place_voulue(), delta * float(_regles["approche"]))
	_eclat = move_toward(_eclat, 1.0 if voit_un_vaisseau() else 0.0, delta)
	_ecran.set_shader_parameter("force", _force)
	_lueur.light_energy = _lueur_pleine * _force
	_lueur.visible = _force > 0.0
	_ecran.set_shader_parameter("angle", _angle)
	_ecran.set_shader_parameter("echo", _place)
	_ecran.set_shader_parameter("eclat", _eclat)
