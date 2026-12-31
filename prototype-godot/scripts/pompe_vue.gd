class_name PompeVue
extends Node3D
## La pompe à carburant et son tuyau, à brancher à la main sur le vaisseau. Les règles sont dans
## Ravitaillement.
##
## Enfants attendus : Etat (Label3D), Commande (Interactif à maintenir) avec Voyant, Tuyau_range et
## Tuyau_branche (Node3D), Son et Moteur (AudioStreamPlayer3D).

var logique: Ravitaillement

var _simulation: Simulation
var _mains: Mains
## Vrai pendant l'étape où le joueur visse.
var _visse: bool = false
var _branche: bool = false

@onready var _ecran: Label3D = $Etat
@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _moteur: AudioStreamPlayer3D = $Moteur


func relier(pompe: Ravitaillement, simulation: Simulation, mains: Mains) -> void:
	logique = pompe
	_simulation = simulation
	_mains = mains
	_moteur.stream = Sons.moteur()
	_commande.maintenu.connect(func(delta: float) -> void:
		if _mains.libres():
			_visse = true
			logique.brancher(delta))
	_afficher()


func _physics_process(_delta: float) -> void:
	if logique != null:
		_afficher()


func _afficher() -> void:
	var etat: Ravitaillement.Etat = logique.etat()
	var pompe: bool = etat == Ravitaillement.Etat.POMPE
	if pompe != _moteur.playing:
		_moteur.playing = pompe
	if logique.branche != _branche:
		_branche = logique.branche
		_jouer(Sons.verrou() if _branche else Sons.pret())
	elif _visse and not _son.playing:
		_jouer(Sons.bip())
	_visse = false
	($Tuyau_branche as Node3D).visible = _branche
	($Tuyau_range as Node3D).visible = not _branche
	match etat:
		Ravitaillement.Etat.HORS_SERVICE:
			_montrer("HORS SERVICE", _voyant.rouge, "Pompe hors service : à réparer au bureau, dans Station")
		Ravitaillement.Etat.SANS_COURANT:
			_montrer("PAS DE COURANT", _voyant.rouge, "Pompe à carburant : pas de courant")
		Ravitaillement.Etat.CUVE_VIDE:
			_montrer("CUVE VIDE\nVOULU  %d kg" % ceili(logique.reste()), _voyant.rouge, "La station n'a plus de carburant")
		Ravitaillement.Etat.LIBRE:
			_montrer("PRÊTE\nCUVE  %d kg" % floori(_simulation.reserves["carburant"]), _voyant.vert,
				"Pompe à carburant : aucun vaisseau à ravitailler")
		Ravitaillement.Etat.POMPE:
			_montrer("%d / %d kg\n%d cr" % [floori(logique.livre), int(logique.voulu), floori(logique.livre * logique.prix_du)],
				_voyant.orange, "Le plein se fait tout seul : %d kg sur %d" % [floori(logique.livre), int(logique.voulu)])
		Ravitaillement.Etat.DEMANDE:
			_montrer("TUYAU À BRANCHER\nVOULU  %d kg" % ceili(logique.reste()), _voyant.orange, "")
			if _mains.libres():
				_commande.proposer("Brancher le tuyau (maintenir) : %d %%" % floori(logique.branchement * 100.0))
			else:
				_commande.informer("Il faut avoir les mains libres pour brancher le tuyau")


func _montrer(texte: String, couleur: Material, info: String) -> void:
	_ecran.text = texte
	_voyant.montrer(couleur)
	_commande.informer(info)


func _jouer(son: AudioStreamWAV) -> void:
	_son.stream = son
	_son.play()
