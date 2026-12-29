class_name MachineVue
extends Node3D
## Affiche la machine à pâte. Les règles sont dans MachinePate.
##
## Enfants attendus : Tremie, Commande (avec Voyant) et Sortie (avec Portion), des Interactif ;
## Etat (Label3D) ; Son et Moteur (AudioStreamPlayer3D).

const TEXTES: Dictionary[MachinePate.Etat, String] = {
	MachinePate.Etat.PRETE: "PRÊTE",
	MachinePate.Etat.EN_COURS: "EN COURS",
	MachinePate.Etat.PORTION_PRETE: "PORTION PRÊTE",
	MachinePate.Etat.SANS_ALGUES: "PAS D'ALGUES",
	MachinePate.Etat.SANS_EAU: "PAS D'EAU",
	MachinePate.Etat.SANS_COURANT: "PAS DE COURANT",
}

var logique: MachinePate

var _simulation: Simulation
var _mains: Mains
var _recolte: float = 0.0
var _etat: MachinePate.Etat

@onready var _tremie: Interactif = $Tremie
@onready var _commande: Interactif = $Commande
@onready var _sortie: Interactif = $Sortie
@onready var _portion: Node3D = $Sortie/Portion
@onready var _voyant: Voyant = $Commande/Voyant
@onready var _ecran: Label3D = $Etat
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _moteur: AudioStreamPlayer3D = $Moteur


func relier(simulation: Simulation, piece: String, mains: Mains) -> void:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	logique = MachinePate.new(reglages["machine_a_pate"], simulation, piece)
	_recolte = reglages["culture"]["recolte"]
	_simulation = simulation
	_mains = mains
	_etat = logique.etat()
	_moteur.stream = Sons.moteur()
	_tremie.utilise.connect(func(_joueur: Joueur) -> void: _verser())
	_commande.utilise.connect(func(_joueur: Joueur) -> void: logique.lancer())
	_sortie.utilise.connect(func(_joueur: Joueur) -> void: _prendre())
	_afficher()


func _verser() -> void:
	if _mains.deposer(Mains.ALGUES):
		logique.verser(_recolte)


func _prendre() -> void:
	if _mains.libres() and logique.retirer_portion():
		_mains.prendre(Mains.PORTION)


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	_afficher()


func _afficher() -> void:
	var etat: MachinePate.Etat = logique.etat()
	var tourne: bool = etat == MachinePate.Etat.EN_COURS
	if tourne != _moteur.playing:
		_moteur.playing = tourne
	if etat != _etat and etat in [MachinePate.Etat.PORTION_PRETE, MachinePate.Etat.SANS_COURANT]:
		_son.stream = Sons.pret() if etat == MachinePate.Etat.PORTION_PRETE else Sons.arret()
		_son.play()
	_etat = etat

	var algues: String = "%.1f kg" % _simulation.reserves["algues"]
	_ecran.text = "%s\nALGUES  %s" % [
		"EN COURS  %d %%" % floori(logique.avancement * 100.0) if tourne else TEXTES[etat], algues]
	if etat in [MachinePate.Etat.PRETE, MachinePate.Etat.PORTION_PRETE]:
		_voyant.montrer(_voyant.vert)
	else:
		_voyant.montrer(_voyant.orange if tourne else _voyant.rouge)

	if _mains.objet == Mains.ALGUES:
		var place: float = _simulation.capacite("algues") - _simulation.reserves["algues"]
		_tremie.proposer("Verser les algues" if place >= _recolte else "Verser les algues (trémie pleine, surplus perdu)")
	else:
		_tremie.informer("Trémie : %s d'algues" % algues)

	if etat == MachinePate.Etat.PRETE:
		_commande.proposer("Faire une portion de pâte")
	else:
		_commande.informer("Machine à pâte : " + TEXTES[etat].to_lower())

	var prete: bool = etat == MachinePate.Etat.PORTION_PRETE
	_portion.visible = prete
	if prete and _mains.libres():
		_sortie.proposer("Prendre la portion")
	else:
		_sortie.informer("Portion prête, mais vous avez les mains pleines" if prete else "Plateau vide")
