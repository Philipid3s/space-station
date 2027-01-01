class_name ClienteleVue
extends Node3D
## Fait apparaître les clients dans la station, et leur ouvre la porte du sas et l'armoire froide.

var logique: Clientele

var _station: Station
var _joueur: Joueur
var _regles: Dictionary
var _vues: Dictionary[Client, ClientVue] = {}
var _porte: Porte
var _armoire: ArmoireFroide
var _machine: MachineVue
## Vrai si un client a ouvert le sas : il se referme derrière eux.
var _ouvert_par_eux: bool = false


func _init(station: Station, joueur: Joueur) -> void:
	_station = station
	_joueur = joueur
	name = "Clientele"


## Relève la station et met la logique en route. À appeler pendant une étape de physique.
func demarrer() -> void:
	_regles = Reglages.charger("res://data/clients.json")
	var trajet: Trajet = ReleveTrajet.relever(_station, _station.plan)
	var portail: PortailVue = _station.find_children("Portail", "PortailVue", true, false)[0]
	logique = Clientele.new(_regles, trajet, _station.arrimage, portail.logique,
		(_station.get_node("colonne/Ascenseur_clients") as AscenseurVue).logique)
	_porte = _station.find_children("Porte_sas", "Porte", true, false)[0]
	_armoire = _station.find_children("*", "ArmoireFroide", true, false)[0]
	_machine = _station.find_children("*", "MachineVue", true, false)[0]
	logique.machine = _machine.logique
	_station.arrimage.vendu.connect(func(_plat: String, a_la_machine: bool) -> void:
		if a_la_machine:
			_machine.encaisser())
	logique.descendu.connect(func(client: Client) -> void:
		var vue: ClientVue = ClientVue.new(client, _joueur, _armoire, _machine, _regles)
		_vues[client] = vue
		vue.aborde.connect(func() -> void: _station.discussion.aborder(vue))
		add_child(vue))
	logique.remonte.connect(func(client: Client) -> void:
		if _vues.has(client):
			_vues[client].queue_free()
			_vues.erase(client))


func vue_de(client: Client) -> ClientVue:
	return _vues.get(client)


func avancer(delta: float) -> void:
	logique.joueur = ReleveTrajet.plat(_joueur.global_position)
	logique.niveau_joueur = -1
	for niveau: int in logique.trajet.hauteurs.size():
		if absf(_joueur.global_position.y - logique.trajet.hauteurs[niveau]) < 1.0:
			logique.niveau_joueur = niveau
	logique.avancer(delta)
	_tenir_le_sas()
	for client: Client in _vues:
		_vues[client].approche.collision_layer = Interactif.COUCHE if logique.interlocuteur == null and logique.abordable(client) else 0
	for client: Client in logique.clients:
		if client.etat == Client.Etat.SE_SERT and client.geste == Client.Geste.SE_SERT and not _armoire.est_ouverte():
			_armoire.ouvrir()


func _tenir_le_sas() -> void:
	var pres: bool = logique.clients.any(func(c: Client) -> bool:
		return c.niveau == 0 and c.etat != Client.Etat.DEHORS and not c.dans_cabine and c.position.distance_to(logique.trajet.sas) < 2.4)
	if pres and not _porte.ouverte:
		_porte.basculer()
		_ouvert_par_eux = true
	elif not pres and _ouvert_par_eux:
		_ouvert_par_eux = false
		if _porte.ouverte:
			_porte.basculer()
