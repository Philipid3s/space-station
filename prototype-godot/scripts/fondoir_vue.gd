class_name FondoirVue
extends AppareilVue
## Affiche la machine qui fait fondre la glace. Les règles sont dans Fondoir.
##
## Enfant attendu en plus : Glace (Node3D), les blocs visibles tant qu'il reste de la glace.

const TEXTES: Dictionary[Fondoir.Etat, String] = {
	Fondoir.Etat.SANS_GLACE: "PAS DE GLACE",
	Fondoir.Etat.EN_MARCHE: "FONTE",
	Fondoir.Etat.CUVE_PLEINE: "CUVE PLEINE",
	Fondoir.Etat.SANS_COURANT: "PAS DE COURANT",
	Fondoir.Etat.ARRETE: "ARRÊTÉ",
}

var logique: Fondoir

var _simulation: Simulation


func relier(simulation: Simulation, piece: String, _mains: Mains) -> void:
	logique = Fondoir.new(Reglages.charger("res://data/simulation.json")["fondoir"], simulation, piece)
	_simulation = simulation


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	var etat: Fondoir.Etat = logique.etat()
	var glace: int = floori(_simulation.reserves["glace"])
	_montrer("%s\nGLACE  %d kg" % [TEXTES[etat], glace], etat == Fondoir.Etat.EN_MARCHE, etat == Fondoir.Etat.SANS_COURANT)
	($Glace as Node3D).visible = glace > 0
	_commande.informer("Fondoir : %s, %d kg de glace. Le drone en rapporte." % [TEXTES[etat].to_lower(), glace])
