class_name BancVue
extends Interactif
## Banc où le joueur s'assoit pour regarder dehors. Rien à faire, rien à l'écran : il tourne la tête, et se lève en marchant.
##
## Enfant attendu : Place (Node3D), au sol, -Z vers ce qu'on regarde.


func _ready() -> void:
	utilise.connect(func(joueur: Joueur) -> void: joueur.se_poser($Place))
