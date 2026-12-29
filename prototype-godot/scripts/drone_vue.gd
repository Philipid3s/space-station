class_name DroneVue
extends Node3D
## Affiche le drone sur son berceau, dans le hangar. Il s'envoie depuis l'écran voisin (PupitreDrone).
## Les règles sont dans Drone.
##
## Enfants attendus : Appareil (Node3D, le drone), Son (AudioStreamPlayer3D), et Commande (Interactif)
## avec Voyant.

var _drone: Drone

@onready var _appareil: Node3D = $Appareil
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant


func relier(drone: Drone) -> void:
	_drone = drone


func _process(_delta: float) -> void:
	if _drone == null:
		return
	var etat: Drone.Etat = _drone.etat()
	var a_quai: bool = etat != Drone.Etat.EN_VOL
	if a_quai != _appareil.visible:
		_appareil.visible = a_quai
		_son.stream = Sons.pret() if a_quai else Sons.depart()
		_son.play()
	_commande.informer("Drone : " + PupitreDrone.texte(_drone))
	if etat == Drone.Etat.SANS_COURANT:
		_voyant.montrer(_voyant.rouge)
	else:
		_voyant.montrer(_voyant.vert if etat == Drone.Etat.PRET else _voyant.orange)
