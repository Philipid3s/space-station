class_name PupitreDrone
extends Poste
## Contenu de l'écran du hangar, qui gère le drone, sans affichage. Expliqué dans tests/simulation.md.

var _drone: Drone
var _simulation: Simulation


func _init(drone: Drone, simulation: Simulation) -> void:
	_drone = drone
	_simulation = simulation


## État d'un drone, en toutes lettres.
static func texte(drone: Drone) -> String:
	match drone.etat():
		Drone.Etat.EN_VOL:
			return "en vol, retour dans %d h" % ceili(drone.attente)
		Drone.Etat.EN_CHARGE:
			return "en charge, %d %%" % floori(drone.charge * 100.0)
		Drone.Etat.SOUTE_PLEINE:
			return "réserve de glace pleine"
		Drone.Etat.SANS_COURANT:
			return "pas de courant au hangar"
	return "prêt"


func systeme() -> PackedStringArray:
	return ["KM-DRONE", "1 appareil"]


func titre() -> String:
	return "DRONES"


func lignes() -> Array[Dictionary]:
	return [_ligne("Drone 1", texte(_drone)),
		_ligne("Batterie", "%d %%" % floori(_drone.charge * 100.0)),
		_ligne("Glace par voyage", "%d kg" % int(_drone.cargaison())),
		_ligne("Glace en réserve", "%d / %d kg" % [floori(_simulation.reserves["glace"]), int(_simulation.capacite("glace"))]),
		_ligne("Envoyer aux anneaux", "%d h" % int(_drone.duree_vol()), "envoyer")]


func valider() -> bool:
	return _repondre(_drone.envoyer(), "Drone parti, retour dans %d h" % int(_drone.duree_vol()),
		"Impossible : %s" % texte(_drone))
