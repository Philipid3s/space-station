class_name EcranCamera
extends Node3D
## Écran du bureau qui montre en direct ce que voit une caméra de sécurité. On n'y agit pas.
## L'image n'est refaite que quelques fois par seconde, et seulement si le joueur est au bureau.
##
## Une ligne claire traverse parfois l'image, comme sur un vieux moniteur (« cameras » de data/prototype.json).
##
## Enfants attendus : Image (MeshInstance3D), Vue (SubViewport) avec Oeil (Camera3D), et Nom (Label3D).

const PERIODE: float = 0.25
## Au-delà de cette distance, en mètres, personne ne regarde.
const PORTEE: float = 9.0

@export var numero: int = 1

var _simulation: Simulation
var _camera: CameraSecurite = null
## Pièce filmée, et pièce de l'écran.
var _filmee: String
var _piece: String
var _designation: String
var _joueur: Joueur
var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _oeil: Camera3D = $Vue/Oeil
@onready var _nom: Label3D = $Nom
@onready var _image: MeshInstance3D = $Image


func _ready() -> void:
	var verre: ShaderMaterial = _image.material_override
	verre.set_shader_parameter("image", _vue.get_texture())
	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")["cameras"]
	for nom: String in ["periode", "chance", "duree_min", "duree_max", "force"]:
		verre.set_shader_parameter("bande_" + nom, float(reglages[nom]))
	verre.set_shader_parameter("bande_phase", numero * 0.37)
	_image.visible = false


func relier(simulation: Simulation, piece: String, joueur: Joueur) -> void:
	_simulation = simulation
	_piece = piece
	_joueur = joueur
	# Les écrans se relaient, pour ne pas dessiner toutes les images au même moment.
	_attente = PERIODE * numero / 4.0


## Suit une autre caméra, choisie à la régie (RegieCameras).
func montrer(camera: CameraSecurite, filmee: String, designation: String) -> void:
	_camera = camera
	_filmee = filmee
	_designation = designation
	_attente = 0.0


## Vrai si l'écran montre l'image de la caméra.
func en_direct() -> bool:
	return _camera != null and _simulation.est_alimente(_piece) and _simulation.est_alimente(_filmee)


func _process(delta: float) -> void:
	_attente -= delta
	if _camera == null or _attente > 0.0:
		return
	_attente = PERIODE
	_image.visible = en_direct()
	_nom.text = "%d  %s%s" % [numero, _designation.to_upper(), "" if en_direct() else "\nSIGNAL PERDU"]
	if en_direct() and _joueur.global_position.distance_to(global_position) < PORTEE:
		_oeil.global_transform = _camera.global_transform
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
