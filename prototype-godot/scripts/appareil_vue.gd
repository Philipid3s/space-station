class_name AppareilVue
extends Node3D
## Base des machines murales du local technique : un petit écran, un voyant, un son de démarrage et un
## moteur qui tourne.
##
## Enfants attendus : Etat (Label3D), Son et Moteur (AudioStreamPlayer3D), et Commande (Interactif)
## avec Voyant.

var _tournait: bool = false

@onready var _ecran: Label3D = $Etat
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _moteur: AudioStreamPlayer3D = $Moteur
@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant


func _ready() -> void:
	_moteur.stream = Sons.moteur()


## Rouge en panne, orange en marche, vert au repos.
func _montrer(texte: String, tourne: bool, panne: bool) -> void:
	_ecran.text = texte
	_voyant.montrer(_voyant.rouge if panne else (_voyant.orange if tourne else _voyant.vert))
	if tourne == _tournait:
		return
	_tournait = tourne
	_moteur.playing = tourne
	_jouer(Sons.pret() if tourne else Sons.arret())


func _jouer(son: AudioStreamWAV) -> void:
	_son.stream = son
	_son.play()
