class_name RaffinerieVue
extends AppareilVue
## Affiche la machine qui fait du carburant. Les règles sont dans Raffinerie.
##
## Enfants attendus en plus : Niveau_2 et Niveau_3 (Node3D), les colonnes posées par les améliorations.
## Le méthane en stock se voit dans la trémie de la même pièce, Glace_methane.

const TEXTES: Dictionary[Raffinerie.Etat, String] = {
	Raffinerie.Etat.EN_MARCHE: "RAFFINAGE",
	Raffinerie.Etat.RALENTIE: "AU RALENTI",
	Raffinerie.Etat.CUVE_PLEINE: "CUVE PLEINE",
	Raffinerie.Etat.SANS_MATIERE: "RIEN À RAFFINER",
	Raffinerie.Etat.SANS_COURANT: "PAS DE COURANT",
	Raffinerie.Etat.ARRETE: "ARRÊTÉE",
}

var logique: Raffinerie

var _simulation: Simulation
var _glace: Node3D


func relier(simulation: Simulation, piece: String, _mains: Mains) -> void:
	logique = Raffinerie.new(Reglages.charger("res://data/simulation.json")["raffinerie"], simulation, piece)
	_simulation = simulation
	_glace = get_node("../..").find_child("Glace_methane", true, false)
	_commande.utilise.connect(func(_joueur: Joueur) -> void: logique.basculer())


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	var etat: Raffinerie.Etat = logique.etat()
	var marche: bool = etat in [Raffinerie.Etat.EN_MARCHE, Raffinerie.Etat.RALENTIE]
	var matiere: String = "MÉTHANE" if logique.matiere() == "methane" else "EAU"
	_montrer("%s\n%s  %s" % [TEXTES[etat], matiere, ("%.1f kg/h" % (logique.debit() if marche else 0.0)).replace(".", ",")],
		marche, etat == Raffinerie.Etat.SANS_COURANT)
	if etat == Raffinerie.Etat.SANS_COURANT:
		_commande.informer("Raffinerie : pas de courant")
	else:
		_commande.proposer("Remettre en service la raffinerie" if etat == Raffinerie.Etat.ARRETE else "Arrêter la raffinerie")
	_glace.visible = _simulation.reserves["methane"] > 0.0
	for rang: int in [2, 3]:
		(get_node("Niveau_%d" % rang) as Node3D).visible = _simulation.niveaux_machines["raffinerie"] >= rang - 1
