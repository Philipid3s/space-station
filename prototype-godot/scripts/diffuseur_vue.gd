class_name DiffuseurVue
extends AppareilVue
## Affiche et commande le diffuseur d'air. Les règles sont dans Diffuseur, les chiffres sur l'écran
## au-dessus (EcranAir).
##
## Enfants attendus, en plus des sons : Commande (Interactif) avec Levier, Voyant_marche et Voyant_arret.

const TEXTES: Dictionary[Diffuseur.Etat, String] = {
	Diffuseur.Etat.ARRETE: "ARRÊTÉ",
	Diffuseur.Etat.EN_MARCHE: "EN MARCHE",
	Diffuseur.Etat.RESERVOIR_VIDE: "RÉSERVOIR VIDE",
	Diffuseur.Etat.SANS_COURANT: "PAS DE COURANT",
}

var logique: Diffuseur

@onready var _levier: Levier = $Commande/Levier
@onready var _marche: Node3D = $Commande/Voyant_marche
@onready var _arret: Node3D = $Commande/Voyant_arret


func relier(simulation: Simulation, piece: String, _mains: Mains) -> void:
	logique = Diffuseur.new(Reglages.charger("res://data/simulation.json")["diffuseur"], simulation, piece)
	_commande.utilise.connect(func(_joueur: Joueur) -> void: logique.basculer())


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	var etat: Diffuseur.Etat = logique.etat()
	var tourne: bool = etat == Diffuseur.Etat.EN_MARCHE
	_tourner(tourne)
	_levier.marche = logique.actif
	_marche.visible = tourne
	# Rouge fixe : arrêté par le joueur. Rouge clignotant : en marche, mais quelque chose lui manque.
	_arret.visible = not tourne and (not logique.actif or EcranPoste._clignote())
	if etat == Diffuseur.Etat.SANS_COURANT:
		_commande.informer("Diffuseur d'air : pas de courant")
	else:
		_commande.proposer("%s le diffuseur d'air%s" % ["Arrêter" if logique.actif else "Démarrer",
			" : réservoir vide" if etat == Diffuseur.Etat.RESERVOIR_VIDE else ""])
