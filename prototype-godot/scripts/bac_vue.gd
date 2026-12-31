class_name BacVue
extends Node3D
## Affiche un bac d'algues et sa récolte. Les règles sont dans BacAlgues.
##
## Enfants attendus : Algues (Node3D étiré en hauteur), Crasse, Son (AudioStreamPlayer3D) et Commande
## (Interactif) avec Voyant.

## Rang du bac, pour son avancement au départ.
@export var numero: int = 0

var logique: BacAlgues

var _mains: Mains
var _etat: BacAlgues.Etat

@onready var _algues: Node3D = $Algues
@onready var _crasse: GeometryInstance3D = $Crasse
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant


func relier(simulation: Simulation, piece: String, mains: Mains) -> void:
	var regles: Dictionary = Reglages.charger("res://data/simulation.json")["culture"]
	var departs: Array = regles["pousse_depart"]
	logique = BacAlgues.new(regles, simulation, piece, departs[numero % departs.size()], numero)
	_mains = mains
	_etat = logique.etat()
	_commande.maintenu.connect(_nettoyer)
	_commande.utilise.connect(func(_joueur: Joueur) -> void: _recolter())
	_afficher()


func _recolter() -> void:
	if _mains.refus(Mains.ALGUES) == "" and logique.recolter():
		_mains.prendre(Mains.ALGUES)
	_afficher()


## Un bac mûr se récolte d'abord.
func _nettoyer(delta: float) -> void:
	if not _mains.libres() or logique.etat() == BacAlgues.Etat.MUR:
		return
	if logique.usure.nettoyer(delta):
		_son.stream = Sons.pret()
		_son.play()


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	_afficher()


func _afficher() -> void:
	var etat: BacAlgues.Etat = logique.etat()
	if etat != _etat and etat != BacAlgues.Etat.POUSSE:
		_son.stream = Sons.pret() if etat == BacAlgues.Etat.MUR else Sons.arret()
		_son.play()
	_etat = etat
	_crasse.visible = logique.usure.part > 0.02
	_crasse.transparency = 1.0 - 0.9 * logique.usure.part
	_algues.scale.y = lerpf(0.08, 1.0, logique.pousse)
	match etat:
		BacAlgues.Etat.MUR:
			_voyant.montrer(_voyant.vert)
			var refus: String = _mains.refus(Mains.ALGUES)
			if refus == "":
				_commande.proposer("Récolter les algues")
			else:
				_commande.informer("Algues mûres. " + refus)
		BacAlgues.Etat.POUSSE:
			_voyant.montrer(_voyant.orange)
			_commande.informer("Les algues sont presque mûres" if logique.pousse > 0.75 else "Les algues poussent")
		BacAlgues.Etat.SANS_EAU:
			_voyant.montrer(_voyant.rouge)
			_commande.informer("Pousse arrêtée : pas d'eau")
		BacAlgues.Etat.SANS_COURANT:
			_voyant.montrer(_voyant.rouge)
			_commande.informer("Pousse arrêtée : pas de courant")
	if etat != BacAlgues.Etat.MUR and logique.usure.a_nettoyer():
		if _mains.libres():
			_commande.proposer(logique.usure.geste(), logique.usure.nettoyage)
		else:
			_commande.informer("Cuve encrassée. " + _mains.mains_prises())
