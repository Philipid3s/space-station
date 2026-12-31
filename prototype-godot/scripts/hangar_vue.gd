class_name HangarVue
extends Node3D
## Affiche le rack, les drones et le sas de lancement. Les règles sont dans Hangar.
##
## Enfants attendus : Place_1, Place_2... avec chacune Appareil et Chariot (Node3D) et Commande
## (Interactif) avec Voyant ; Porte_interieure et Porte_exterieure (AnimatableBody3D) ; Commande_sas
## (Interactif) avec Voyant ; Moteur et Son (AudioStreamPlayer3D).

## Course des chariots et des portes, et chemin du drone le long de Z, en mètres.
@export var levee: float = 1.45
@export var course_interieure: float = -1.3
@export var course_exterieure: float = 2.45
@export var z_sas: float = 0.0
@export var z_dehors: float = 0.0

var _hangar: Hangar
var _depart_interieure: Vector3
var _depart_exterieure: Vector3

@onready var _interieure: AnimatableBody3D = $Porte_interieure
@onready var _exterieure: AnimatableBody3D = $Porte_exterieure
@onready var _sas: Interactif = $Commande_sas
@onready var _moteur: AudioStreamPlayer3D = $Moteur
@onready var _son: AudioStreamPlayer3D = $Son


func _ready() -> void:
	_depart_interieure = _interieure.position
	_depart_exterieure = _exterieure.position
	_moteur.stream = Sons.moteur()


func relier(hangar: Hangar) -> void:
	_hangar = hangar
	hangar.mouvement.connect(_accompagner)
	hangar.rentre.connect(func(_numero: int, _quantite: float, _chargement: String) -> void: _jouer(Sons.pret()))


func _accompagner(partie: String, cible: float) -> void:
	if partie == "pression":
		# Rien ne souffle si le sas est déjà à la bonne pression.
		if _hangar.pression != cible:
			_jouer(Sons.air())
	elif partie == "place" and cible == 2.0:
		_jouer(Sons.depart())


func _jouer(son: AudioStreamWAV) -> void:
	_son.stream = son
	_son.play()


func _physics_process(_delta: float) -> void:
	if _hangar == null:
		return
	_interieure.position = _depart_interieure + Vector3.UP * course_interieure * _hangar.interieure
	_exterieure.position = _depart_exterieure + Vector3.UP * course_exterieure * _hangar.exterieure


func _process(_delta: float) -> void:
	if _hangar == null:
		return
	for i: int in _hangar.places():
		_montrer(get_node("Place_%d" % (i + 1)), i)
	var partie: String = _hangar.partie_en_mouvement()
	var bruyant: bool = partie not in ["", "pression"]
	if bruyant != _moteur.playing:
		_moteur.playing = bruyant
	_sas.informer("Sas : " + PupitreDrone.sas(_hangar))
	var voyant: Voyant = _sas.get_node("Voyant")
	if _hangar.pression < 1.0:
		voyant.montrer(voyant.rouge)
	else:
		voyant.montrer(voyant.vert if _hangar.en_manoeuvre == null else voyant.orange)


func _montrer(place: Node3D, rang: int) -> void:
	var appareil: Node3D = place.get_node("Appareil")
	var chariot: Node3D = place.get_node("Chariot")
	var commande: Interactif = place.get_node("Commande")
	var voyant: Voyant = commande.get_node("Voyant")
	if rang >= _hangar.drones.size():
		appareil.visible = false
		chariot.position.y = levee
		commande.informer("Place %d : libre. Un drone s'achète au bureau." % (rang + 1))
		voyant.visible = false
		return
	var drone: Drone = _hangar.drones[rang]
	voyant.visible = true
	chariot.position.y = levee * drone.hauteur
	appareil.visible = drone.place < 2.0
	# Dans le sas, il se met au centre, puis se tourne vers la sortie s'il part.
	var entree: float = clampf(drone.place / 0.45, 0.0, 1.0)
	var centrage: float = smoothstep(0.45, 0.75, drone.place)
	var sortie: float = clampf(drone.place - 1.0, 0.0, 1.0)
	appareil.position = Vector3(-place.position.x * centrage, levee * drone.hauteur,
		lerpf(lerpf(0.0, z_sas - place.position.z, entree), z_dehors - place.position.z, sortie * sortie))
	appareil.rotation.y = PI * smoothstep(0.75, 1.0, drone.place) if drone.lieu == Drone.Lieu.DEPART else 0.0
	commande.informer("Drone %d : %s" % [_hangar.numero(rang), PupitreDrone.texte(drone)])
	match drone.etat():
		Drone.Etat.PRET:
			voyant.montrer(voyant.vert)
		Drone.Etat.SANS_COURANT:
			voyant.montrer(voyant.rouge)
		_:
			voyant.montrer(voyant.orange)
