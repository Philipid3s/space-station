class_name Joueur
extends CharacterBody3D
## Joueur à la première personne : marche, regard, interaction et échelle.

const GRAVITE: float = 9.8
const REGARD_MAX: float = 1.5

var echelle: Echelle = null
var cible: Interactif = null

var _reglages: Dictionary
var _hauteur_echelle: float = 0.0
var _dernier_sol: Vector3

@onready var _camera: Camera3D = $Camera
@onready var _visee: RayCast3D = $Camera/Visee
@onready var _viseur: Viseur = $Interface/Viseur


func _ready() -> void:
	_reglages = Reglages.charger("res://data/prototype.json")["joueur"]
	_camera.fov = _reglages["champ_de_vision"]
	_visee.target_position = Vector3.FORWARD * float(_reglages["portee_interaction"])
	_dernier_sol = global_position
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(evenement: InputEvent) -> void:
	if evenement is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mouvement: Vector2 = (evenement as InputEventMouseMotion).screen_relative
		var sensibilite: float = _reglages["sensibilite_souris"]
		tourner(-mouvement.x * sensibilite, -mouvement.y * sensibilite)
	elif evenement is InputEventMouseButton and evenement.is_pressed():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evenement.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evenement.is_action_pressed("interagir") and cible != null and echelle == null:
		cible.utiliser(self)


func tourner(lacet: float, tangage: float) -> void:
	rotate_y(lacet)
	_camera.rotation.x = clampf(_camera.rotation.x + tangage, -REGARD_MAX, REGARD_MAX)


func prendre_echelle(nouvelle: Echelle) -> void:
	echelle = nouvelle
	velocity = Vector3.ZERO
	_hauteur_echelle = clampf(echelle.to_local(global_position).y, 0.0, echelle.hauteur)


func _physics_process(delta: float) -> void:
	if echelle != null:
		_grimper(delta)
	else:
		_marcher(delta)
	_viser()


func _marcher(delta: float) -> void:
	var entree: Vector2 = Input.get_vector("gauche", "droite", "avancer", "reculer")
	var direction: Vector3 = global_basis * Vector3(entree.x, 0, entree.y)
	var vitesse: float = _reglages["vitesse_course" if Input.is_action_pressed("courir") else "vitesse_marche"]
	var plat: Vector3 = Vector3(velocity.x, 0, velocity.z).move_toward(
		direction * vitesse, float(_reglages["acceleration"]) * delta)
	velocity = Vector3(plat.x, velocity.y, plat.z)
	if is_on_floor():
		_dernier_sol = global_position
	else:
		velocity.y -= GRAVITE * delta
	move_and_slide()
	# Filet de sécurité : si le joueur sort du décor, il revient au dernier sol touché.
	if global_position.y < _dernier_sol.y - 20.0:
		global_position = _dernier_sol
		velocity = Vector3.ZERO


## Sur l'échelle, avancer monte et reculer descend. On la quitte en arrivant au bout.
func _grimper(delta: float) -> void:
	var sens: float = Input.get_axis("reculer", "avancer")
	_hauteur_echelle += sens * float(_reglages["vitesse_echelle"]) * delta
	var arrivee: Vector3 = echelle.to_global(Vector3.UP * clampf(_hauteur_echelle, 0.0, echelle.hauteur))
	global_position = global_position.move_toward(arrivee, 4.0 * delta)
	if _hauteur_echelle >= echelle.hauteur and sens > 0.0 and global_position.distance_to(arrivee) < 0.05:
		global_position = echelle.to_global(echelle.palier_haut)
		echelle = null
	elif _hauteur_echelle <= 0.0 and sens < 0.0 and global_position.distance_to(arrivee) < 0.05:
		echelle = null


func _viser() -> void:
	var visee: Interactif = _visee.get_collider() as Interactif
	cible = visee if visee != null and visee.actif and echelle == null else null
	if echelle != null:
		_viseur.afficher("%s monter   %s descendre" % [_touche("avancer"), _touche("reculer")], false)
	elif cible != null:
		_viseur.afficher("%s   %s" % [_touche("interagir"), cible.libelle], true)
	else:
		_viseur.afficher("", false)


## Lettre de la touche sur le clavier du joueur (Z sur un clavier français, W sur un américain).
func _touche(action: String) -> String:
	var evenement: InputEventKey = InputMap.action_get_events(action)[0] as InputEventKey
	var touche: Key = evenement.physical_keycode
	if DisplayServer.get_name() != "headless":
		touche = DisplayServer.keyboard_get_keycode_from_physical(touche)
	return OS.get_keycode_string(touche)
