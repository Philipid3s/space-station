class_name PortailVue
extends Node3D
## Affiche le portail de sécurité et transmet le bouton du pupitre à la logique (classe Portail).
##
## Enfants attendus : Porte (Porte sans bouton), Commande (Interactif), Etat (Label3D, au pupitre)
## et Feu (Label3D, vu par les visiteurs).

const VERT: Color = Color(0.45, 1.0, 0.5)
const ROUGE: Color = Color(1.0, 0.25, 0.15)

var logique: Portail

@onready var _porte: Porte = $Porte
@onready var _commande: Interactif = $Commande
@onready var _etat: Label3D = $Etat
@onready var _feu: Label3D = $Feu


func _ready() -> void:
	logique = Portail.new(Reglages.charger("res://data/prototype.json")["portail"]["duree_ouverture"])
	_commande.libelle = "Autoriser une personne"
	_commande.utilise.connect(func(_joueur: Joueur) -> void: logique.autoriser())
	_afficher()


func alimenter(courant: bool) -> void:
	logique.alimente = courant


func _physics_process(delta: float) -> void:
	logique.avancer(delta, _porte.est_occupee())
	_porte.ouverte = logique.ouvert
	_afficher()


func _afficher() -> void:
	_commande.actif = logique.alimente and not logique.ouvert
	# Sans courant, l'éclairage de la pièce a déjà éteint ces textes.
	if not logique.alimente:
		return
	_etat.text = "PORTAIL %s\nPASSAGES %d" % ["OUVERT" if logique.ouvert else "VERROUILLÉ", logique.passages]
	_feu.text = "PASSEZ" if logique.ouvert else "ATTENDEZ"
	_feu.modulate = VERT if logique.ouvert else ROUGE
