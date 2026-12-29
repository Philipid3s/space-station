class_name ElectrolyseurVue
extends AppareilVue
## Affiche et commande l'électrolyseur. Les règles sont dans Electrolyseur.

const TEXTES: Dictionary[Electrolyseur.Etat, String] = {
	Electrolyseur.Etat.ARRETE: "ARRÊTÉ",
	Electrolyseur.Etat.EN_MARCHE: "EN MARCHE",
	Electrolyseur.Etat.SANS_EAU: "PAS D'EAU",
	Electrolyseur.Etat.SANS_COURANT: "PAS DE COURANT",
}

var logique: Electrolyseur

var _simulation: Simulation


func relier(simulation: Simulation, piece: String, _mains: Mains) -> void:
	logique = Electrolyseur.new(Reglages.charger("res://data/simulation.json")["electrolyseur"], simulation, piece)
	_simulation = simulation
	_commande.utilise.connect(func(_joueur: Joueur) -> void:
		if not logique.basculer():
			_jouer(Sons.arret()))


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	var etat: Electrolyseur.Etat = logique.etat()
	# L'oxygène stocké se lit sur le réservoir, juste à côté.
	var jours: int = floori(_simulation.jours_d_air_dans_l_eau())
	_montrer("%s\nL'EAU PEUT DONNER\n%d %s D'AIR\nHYDROGÈNE  %d %%" % [TEXTES[etat], jours, "JOURS" if jours > 1 else "JOUR",
			roundi(100.0 * _simulation.reserves["hydrogene"] / _simulation.capacite("hydrogene"))],
		etat == Electrolyseur.Etat.EN_MARCHE, etat in [Electrolyseur.Etat.SANS_COURANT, Electrolyseur.Etat.SANS_EAU])
	if etat == Electrolyseur.Etat.SANS_COURANT:
		_commande.informer("Électrolyseur : pas de courant")
	elif logique.actif:
		_commande.proposer("Arrêter l'électrolyseur")
	else:
		_commande.proposer("Démarrer l'électrolyseur, %d kW%s" % [roundi(logique.puissance()),
			" : des modules vont s'éteindre" if logique.manque_de_courant() else ""])
