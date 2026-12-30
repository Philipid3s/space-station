class_name PupitreDrone
extends Poste
## Contenu de l'écran du hangar, qui gère les drones, sans affichage. Expliqué dans tests/simulation.md.

## Partie en mouvement -> ce que dit l'écran, quand elle va vers 0 puis vers 1 ou plus.
const MOUVEMENTS: Dictionary[String, Array] = {
	"hauteur": ["descente du rack", "remontée dans le rack"],
	"interieure": ["porte intérieure", "porte intérieure"],
	"exterieure": ["porte extérieure", "porte extérieure"],
	"place": ["transfert", "transfert"],
	"pression": ["on vide l'air", "on remet l'air"]}

var _hangar: Hangar
var _simulation: Simulation


func _init(hangar: Hangar, simulation: Simulation) -> void:
	_hangar = hangar
	_simulation = simulation


## État d'un drone, en toutes lettres.
static func texte(drone: Drone) -> String:
	match drone.etat():
		Drone.Etat.AU_DEPART:
			return "au départ"
		Drone.Etat.EN_VOL:
			return "en vol, retour dans %d h" % ceili(drone.attente)
		Drone.Etat.AU_RETOUR:
			return "au retour, il passe le sas"
		Drone.Etat.EN_CHARGE:
			return "en charge"
		Drone.Etat.SOUTE_PLEINE:
			return "réserve de glace pleine"
		Drone.Etat.SANS_COURANT:
			return "pas de courant au hangar"
	return "prêt"


## Ce que fait le sas, en toutes lettres.
static func sas(hangar: Hangar) -> String:
	if hangar.en_manoeuvre == null:
		return "fermé"
	if hangar.partie_en_mouvement() == "":
		return "bloqué, pas de courant"
	return MOUVEMENTS[hangar.partie_en_mouvement()][1 if hangar.cible() > 0.0 else 0]


func systeme() -> PackedStringArray:
	return ["KM-DRONE", "rack %d / %d" % [_hangar.drones.size(), _hangar.places()]]


func titre() -> String:
	return "DRONES"


func gestes() -> Dictionary[String, String]:
	rang()
	return {"cotes": "", "lignes": "ligne",
		"valider": "changer de mode" if _choix.begins_with("mode") else "envoyer aux anneaux", "echap": "quitter"}


func lignes() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for i: int in _hangar.places():
		if i >= _hangar.drones.size():
			liste.append(_ligne("Place %d" % (i + 1), "libre"))
			continue
		liste.append(_ligne("Drone %d" % (i + 1), _etat(_hangar.drones[i]), "envoyer:%d" % i))
		liste.append(_ligne("   Mode", "autonome" if _hangar.drones[i].autonome else "manuel", "mode:%d" % i))
		liste.append(_ligne("   Batterie", "%d %%" % floori(_hangar.drones[i].charge * 100.0)))
	liste.append(_ligne("Sas", sas(_hangar)))
	liste.append(_ligne("Glace par voyage", "%d kg" % int(_hangar.drones[0].cargaison())))
	liste.append(_ligne("Glace en réserve", "%d / %d kg" % [floori(_simulation.reserves["glace"]), int(_simulation.capacite("glace"))]))
	return liste


## Un drone autonome prêt dit pourquoi il reste là.
func _etat(drone: Drone) -> String:
	if drone.autonome and drone.etat() == Drone.Etat.PRET and _hangar.eau_suffisante():
		return "attend, assez d'eau"
	return texte(drone)


func valider() -> bool:
	if rang() < 0:
		return false
	var choisi: int = int(_choix.get_slice(":", 1))
	var drone: Drone = _hangar.drones[choisi]
	if _choix.begins_with("mode"):
		drone.autonome = not drone.autonome
		return _repondre(true, ("Drone %d : il repart seul, tant qu'il faut de l'eau" if drone.autonome
			else "Drone %d : il attend vos ordres") % (choisi + 1))
	return _repondre(_hangar.envoyer(choisi), "Drone %d au départ, %d h de voyage" % [choisi + 1, int(drone.duree_vol())],
		"Impossible : %s" % texte(drone))
