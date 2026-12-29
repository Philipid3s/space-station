class_name DiffuseurVue
extends AppareilVue
## Affiche et commande le diffuseur d'air. Les règles sont dans Diffuseur.

const TEXTES: Dictionary[Diffuseur.Etat, String] = {
	Diffuseur.Etat.ARRETE: "ARRÊTÉ",
	Diffuseur.Etat.EN_MARCHE: "EN MARCHE",
	Diffuseur.Etat.RESERVOIR_VIDE: "RÉSERVOIR VIDE",
	Diffuseur.Etat.SANS_COURANT: "PAS DE COURANT",
}

var logique: Diffuseur

var _simulation: Simulation


func relier(simulation: Simulation, piece: String, _mains: Mains) -> void:
	logique = Diffuseur.new(Reglages.charger("res://data/simulation.json")["diffuseur"], simulation, piece)
	_simulation = simulation
	_commande.utilise.connect(func(_joueur: Joueur) -> void: logique.basculer())


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	var etat: Diffuseur.Etat = logique.etat()
	_montrer("%s\nAIR  %.1f %%\nNORMAL  %.0f %%" % [TEXTES[etat], _simulation.taux_oxygene, _simulation.taux_normal()],
		etat == Diffuseur.Etat.EN_MARCHE, etat != Diffuseur.Etat.EN_MARCHE)
	if etat == Diffuseur.Etat.SANS_COURANT:
		_commande.informer("Diffuseur d'air : pas de courant")
	else:
		_commande.proposer("%s le diffuseur d'air" % ("Arrêter" if logique.actif else "Démarrer"))
