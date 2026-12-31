class_name FiltrationVue
extends Node3D
## Affiche la machine qui recycle l'eau usée. Les règles sont dans Filtration.
##
## Enfants attendus : Etat (Label3D), Son et Moteur (AudioStreamPlayer3D), et Commande (Interactif)
## avec Voyant.

const TEXTES: Dictionary[Filtration.Etat, String] = {
	Filtration.Etat.ATTENTE: "EN ATTENTE",
	Filtration.Etat.EN_MARCHE: "RECYCLAGE",
	Filtration.Etat.CUVE_PLEINE: "CUVE PLEINE",
	Filtration.Etat.SANS_COURANT: "PAS DE COURANT",
	Filtration.Etat.ARRETE: "ARRÊTÉE",
}

var logique: Filtration

var _simulation: Simulation
var _mains: Mains
var _etat: Filtration.Etat

@onready var _ecran: Label3D = $Etat
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _moteur: AudioStreamPlayer3D = $Moteur
@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant


func relier(simulation: Simulation, piece: String, mains: Mains) -> void:
	logique = Filtration.new(Reglages.charger("res://data/simulation.json")["filtration"], simulation, piece)
	_simulation = simulation
	_mains = mains
	_commande.maintenu.connect(_changer_les_filtres)
	_etat = logique.etat()
	_moteur.stream = Sons.moteur()
	_afficher()


func _changer_les_filtres(delta: float) -> void:
	if _mains.libres() and logique.usure.nettoyer(delta):
		_son.stream = Sons.pret()
		_son.play()


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	_afficher()


func _afficher() -> void:
	var etat: Filtration.Etat = logique.etat()
	var tourne: bool = etat == Filtration.Etat.EN_MARCHE
	if tourne != _moteur.playing:
		_moteur.playing = tourne
	if etat != _etat and etat == Filtration.Etat.SANS_COURANT:
		_son.stream = Sons.arret()
		_son.play()
	_etat = etat
	if etat == Filtration.Etat.SANS_COURANT:
		_voyant.montrer(_voyant.rouge)
	else:
		_voyant.montrer(_voyant.orange if tourne else _voyant.vert)
	_ecran.text = "%s  %d %%\nEAU USÉE  %d L" % [TEXTES[etat], roundi(logique.rendement() * 100.0), floori(_simulation.reserves["eau_usee"])]
	_commande.informer("Filtration : %s, rend %d %% de l'eau usée, %d L dans la cuve" % [
		TEXTES[etat].to_lower(), roundi(logique.rendement() * 100.0), floori(_simulation.reserves["eau_propre"])])
	if logique.usure.a_nettoyer():
		_voyant.montrer(_voyant.rouge)
		if _mains.libres():
			_commande.proposer(logique.usure.geste())
		else:
			_commande.informer("Filtres encrassés. " + _mains.mains_prises())
