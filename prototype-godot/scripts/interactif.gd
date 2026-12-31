class_name Interactif
extends StaticBody3D
## Objet que le joueur utilise avec la touche d'interaction quand il le vise.

signal utilise(joueur: Joueur)
## Émis à chaque instant tant que la touche d'interaction reste enfoncée sur l'objet.
signal maintenu(delta: float)

const COUCHE: int = 2

## Ce que fait l'objet, affiché près du viseur.
@export var libelle: String = ""
@export var actif: bool = true
## Ce qu'on lit en visant l'objet quand il n'y a rien à faire : « Algues : 60 % ».
var info: String = ""
## Avancement, de 0 à 1, d'un geste à maintenir : un anneau se remplit autour du viseur.
var avancement: float = 0.0


func _init() -> void:
	collision_layer = COUCHE
	collision_mask = 0


## Propose une action.
func proposer(action: String, fait: float = 0.0) -> void:
	libelle = action
	avancement = fait
	actif = true


## Montre seulement un état, sans action possible.
func informer(etat: String) -> void:
	info = etat
	actif = false


func maintenir(delta: float) -> void:
	if actif:
		maintenu.emit(delta)


func utiliser(joueur: Joueur) -> void:
	if actif:
		utilise.emit(joueur)
