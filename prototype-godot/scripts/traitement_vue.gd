class_name TraitementVue
extends AppareilVue
## Affiche la machine qui retraite les déchets et enrichit le minerai d'uranium. Les règles sont dans
## Traitement.
##
## Enfant attendu en plus : Barres (Node3D), les barres usées visibles dans la piscine selon ce qu'elle
## contient.

const TEXTES: Dictionary[Traitement.Etat, String] = {
	Traitement.Etat.ATTENTE: "EN ATTENTE",
	Traitement.Etat.EN_MARCHE: "TRAITEMENT",
	Traitement.Etat.RESERVE_PLEINE: "RÉSERVE PLEINE",
	Traitement.Etat.SANS_COURANT: "PAS DE COURANT",
	Traitement.Etat.ARRETE: "ARRÊTÉ",
}

var logique: Traitement

var _simulation: Simulation


func relier(simulation: Simulation, piece: String, _mains: Mains) -> void:
	logique = Traitement.new(Reglages.charger("res://data/simulation.json")["traitement"], simulation, piece)
	_simulation = simulation
	_commande.utilise.connect(func(_joueur: Joueur) -> void: logique.basculer())


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	var etat: Traitement.Etat = logique.etat()
	var marche: bool = etat == Traitement.Etat.EN_MARCHE
	_montrer("%s\nMINERAI  %d kg" % ["ENRICHISSEMENT" if marche and logique.enrichit() else TEXTES[etat],
		floori(_simulation.reserves["minerai"])], marche, etat == Traitement.Etat.SANS_COURANT)
	if etat == Traitement.Etat.SANS_COURANT:
		_commande.informer("Traitement de l'uranium : pas de courant")
	else:
		_commande.proposer("Remettre en service le traitement" if etat == Traitement.Etat.ARRETE else "Arrêter le traitement")
	var part: float = _simulation.reserves["dechets"] / _simulation.capacite("dechets")
	var barres: Array[Node] = $Barres.get_children()
	for i: int in barres.size():
		(barres[i] as Node3D).visible = part * barres.size() > i
