class_name PortailVue
extends Node3D
## Affiche le portail de sécurité. Il s'ouvre depuis l'écran du pupitre, voir PupitreVisiteurs.
##
## Enfants attendus : Porte (Porte sans bouton) et Feu (Label3D, vu par les visiteurs).

const VERT: Color = Color(0.45, 1.0, 0.5)
const ROUGE: Color = Color(1.0, 0.25, 0.15)

var logique: Portail

@onready var _porte: Porte = $Porte
@onready var _feu: Label3D = $Feu


func _ready() -> void:
	logique = Portail.new(Reglages.charger("res://data/prototype.json")["portail"]["duree_ouverture"])
	_afficher()


func alimenter(courant: bool) -> void:
	logique.alimente = courant


func _physics_process(delta: float) -> void:
	logique.avancer(delta, _porte.est_occupee())
	_porte.ouverte = logique.ouvert
	_afficher()


func _afficher() -> void:
	# Sans courant, l'éclairage de la pièce a déjà éteint ce texte.
	if not logique.alimente:
		return
	_feu.text = "PASSEZ" if logique.ouvert else "ATTENDEZ"
	_feu.modulate = VERT if logique.ouvert else ROUGE
