class_name DroneVue
extends Node3D
## Affiche le drone sur son berceau, dans la baie d'arrimage. Il s'envoie depuis le terminal du bureau.
## Les règles sont dans Drone.
##
## Enfants attendus : Appareil (Node3D, le drone), Etat (Label3D), Son (AudioStreamPlayer3D), et Commande
## (Interactif) avec Voyant.

var _drone: Drone

@onready var _appareil: Node3D = $Appareil
@onready var _etat: Label3D = $Etat
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant


func relier(drone: Drone) -> void:
	_drone = drone


## État du drone, en toutes lettres.
static func texte(drone: Drone) -> String:
	match drone.etat():
		Drone.Etat.EN_VOL:
			return "en vol, retour dans %d h" % ceili(drone.attente)
		Drone.Etat.EN_CHARGE:
			return "en charge, %d %%" % floori(drone.charge * 100.0)
		Drone.Etat.SOUTE_PLEINE:
			return "réserve de glace pleine"
		Drone.Etat.SANS_COURANT:
			return "pas de courant à la baie"
	return "prêt"


func _process(_delta: float) -> void:
	if _drone == null:
		return
	var etat: Drone.Etat = _drone.etat()
	var a_quai: bool = etat != Drone.Etat.EN_VOL
	if a_quai != _appareil.visible:
		_appareil.visible = a_quai
		_son.stream = Sons.pret() if a_quai else Sons.jet()
		_son.play()
	_etat.text = "DRONE\n" + texte(_drone).to_upper()
	_commande.informer("Drone : %s%s" % [texte(_drone), ". Envoyez-le du terminal du bureau." if etat == Drone.Etat.PRET else ""])
	if etat == Drone.Etat.SANS_COURANT:
		_voyant.montrer(_voyant.rouge)
	else:
		_voyant.montrer(_voyant.vert if etat == Drone.Etat.PRET else _voyant.orange)
