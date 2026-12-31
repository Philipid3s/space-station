class_name Hangar
extends RefCounted
## Règles du hangar : les drones de son rack et le sas qui les mène dehors, sans affichage. Expliquées
## dans tests/simulation.md, chiffrées dans data/simulation.json.
##
## Le sas a deux portes. L'intérieure ne s'ouvre que s'il est plein d'air, l'extérieure que s'il est vide.
## Un seul drone passe à la fois.

## Un mouvement commence : une clé de DEPART ou RETOUR, et la valeur à atteindre.
signal mouvement(partie: String, cible: float)
signal rentre(numero: int, quantite: float, chargement: String)
signal pret(numero: int)

## Ce qui bouge, dans l'ordre, et jusqu'où. « hauteur » et « place » sont au drone, le reste au sas.
const DEPART: Array[Array] = [["pression", 1.0], ["hauteur", 0.0], ["interieure", 1.0], ["place", 1.0],
	["interieure", 0.0], ["pression", 0.0], ["exterieure", 1.0], ["place", 2.0], ["exterieure", 0.0],
	["pression", 1.0]]
const RETOUR: Array[Array] = [["pression", 0.0], ["exterieure", 1.0], ["place", 1.0], ["exterieure", 0.0],
	["pression", 1.0], ["interieure", 1.0], ["place", 0.0], ["interieure", 0.0], ["hauteur", 1.0]]

var drones: Array[Drone] = []
## Tous les drones de la station, dans l'ordre de leurs numéros. Les hangars partagent cette liste.
var flotte: Array[Drone]
## Portes : 0 fermée, 1 ouverte.
var interieure: float = 0.0
var exterieure: float = 0.0
## Air du sas : 1 plein, 0 vide.
var pression: float = 1.0
## Drone qui utilise le sas, ou rien.
var en_manoeuvre: Drone = null
## Vrai si le hangar est envahi ou fermé : aucun drone ne part.
var bloque: bool = false

var _regles: Dictionary
var _simulation: Simulation
var _piece: String
## Drones qui attendent le sas, le premier d'abord.
var _file: Array[Drone] = []
var _etapes: Array[Array] = []


func _init(regles: Dictionary, simulation: Simulation, piece: String, partagee: Array[Drone] = []) -> void:
	flotte = partagee
	_regles = regles
	_simulation = simulation
	_piece = piece
	_completer()


func piece() -> String:
	return _piece


## Nombre de drones que le rack peut porter.
func places() -> int:
	return int(_regles["places"])


## Numéro d'un drone de ce rack dans toute la station, à partir de 1.
func numero(rang: int) -> int:
	return flotte.find(drones[rang]) + 1


## Ce qu'un drone peut rapporter : « nom », « quantite » et « reserve ».
func chargement(nom: String) -> Dictionary:
	return _regles["chargements"][nom]


## Chargements utiles : la glace, et ce que savent traiter les modules que possède la station.
func chargements() -> Array[String]:
	var liste: Array[String] = []
	for nom: String in _regles["chargements"]:
		if not chargement(nom).has("module") or _simulation.possede(chargement(nom)["module"]):
			liste.append(nom)
	return liste


## Donne au drone le chargement utile suivant. Renvoie faux s'il n'y en a qu'un.
func changer_mission(rang: int) -> bool:
	var choix: Array[String] = chargements()
	drones[rang].mission = choix[posmod(choix.find(drones[rang].mission) + 1, choix.size())]
	return choix.size() > 1


## Vrai si la réserve ne pourrait pas recevoir un voyage de plus de ce chargement, en comptant ce qui est
## dans les soutes et en route, tous hangars compris. La glace remplit la cuve d'eau : un kilogramme donne au plus un litre. Les
## drones autonomes attendent.
func reserve_suffisante(nom: String) -> bool:
	var reserve: String = chargement(nom)["reserve"]
	var attendue: float = _simulation.reserves[reserve] + float(chargement(nom)["quantite"])
	for drone: Drone in flotte:
		if drone.chargement == nom:
			attendue += drone.soute if drone.lieu == Drone.Lieu.RACK else drone.cargaison()
	if reserve == "glace":
		return _simulation.reserves["eau_propre"] + attendue > _simulation.capacite("eau_propre")
	return attendue > _simulation.capacite(reserve)


## Demande le départ d'un drone, compté à partir de 0. Renvoie faux s'il n'est pas prêt.
func envoyer(rang: int) -> bool:
	if bloque or rang >= drones.size() or drones[rang].etat() != Drone.Etat.PRET:
		return false
	drones[rang].partir()
	_file.append(drones[rang])
	return true


## Partie du sas ou du rack qui bouge, ou texte vide. Sans courant, tout s'arrête où il est.
func partie_en_mouvement() -> String:
	return "" if _etapes.is_empty() or not _simulation.est_alimente(_piece) else String(_etapes[0][0])


## Valeur que cette partie va atteindre.
func cible() -> float:
	return 0.0 if _etapes.is_empty() else float(_etapes[0][1])


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	_completer()
	for drone: Drone in drones:
		drone.avancer(delta)
		if drone.lieu == Drone.Lieu.RETOUR and drone != en_manoeuvre and drone not in _file:
			_file.append(drone)
		if drone.autonome and not reserve_suffisante(drone.mission):
			envoyer(drones.find(drone))
	if _simulation.est_alimente(_piece):
		_manoeuvrer(delta)


## Un drone acheté se range dans le premier rack qui a de la place, prêt à partir.
func _completer() -> void:
	while drones.size() < places() and flotte.size() < int(_simulation.niveau_machine("drone")["appareils"]):
		var drone: Drone = Drone.new(_regles, _simulation, _piece)
		drones.append(drone)
		flotte.append(drone)
		# Des méthodes et non des fonctions anonymes : celles-ci garderaient le hangar en mémoire.
		drone.rentre.connect(_signaler_retour.bind(flotte.size()))
		drone.pret.connect(_signaler_pret.bind(flotte.size()))


func _signaler_retour(quantite: float, chargement_rentre: String, numero: int) -> void:
	rentre.emit(numero, quantite, chargement_rentre)


func _signaler_pret(numero: int) -> void:
	pret.emit(numero)


func _manoeuvrer(delta: float) -> void:
	var reste: float = delta
	while reste > 0.0:
		if en_manoeuvre == null:
			if _file.is_empty():
				return
			en_manoeuvre = _file.pop_front()
			_etapes = (DEPART if en_manoeuvre.lieu == Drone.Lieu.DEPART else RETOUR).duplicate()
			_annoncer()
		var partie: String = _etapes[0][0]
		var cible: float = _etapes[0][1]
		var objet: RefCounted = en_manoeuvre if partie in ["hauteur", "place"] else self
		var duree: float = _regles["sas"][partie]
		var besoin: float = absf(cible - float(objet.get(partie))) * duree
		if besoin > reste:
			objet.set(partie, move_toward(objet.get(partie), cible, reste / duree))
			return
		objet.set(partie, cible)
		reste -= besoin
		if partie == "place" and cible == 2.0:
			en_manoeuvre.s_envoler()
		_etapes.pop_front()
		if not _etapes.is_empty():
			_annoncer()
			continue
		if en_manoeuvre.lieu == Drone.Lieu.RETOUR:
			en_manoeuvre.se_ranger()
		en_manoeuvre = null


func _annoncer() -> void:
	mouvement.emit(_etapes[0][0], _etapes[0][1])
