class_name Echelle
extends Node3D
## Échelle entre deux niveaux. Son origine est au pied, là où se tient le joueur qui grimpe.
##
## Enfants attendus : Prise et Prise_haut (Interactif), pour la saisir d'en bas ou d'en haut, et Puits
## (Area3D), qui rattrape le joueur s'il tombe dedans.

const HAUTEUR_CHUTE: float = 1.0

@export var hauteur: float = 9.0
## Où le joueur est déposé en haut, par rapport à l'origine.
@export var palier_haut: Vector3 = Vector3.ZERO
## Où il est déposé en bas. Au-dessus d'une autre échelle, c'est à côté du puits.
@export var palier_bas: Vector3 = Vector3.ZERO

@onready var _puits: Area3D = $Puits


func _ready() -> void:
	for prise: Interactif in [$Prise, $Prise_haut]:
		prise.libelle = "Monter à l'échelle" if prise.name == "Prise" else "Descendre à l'échelle"
		prise.utilise.connect(func(joueur: Joueur) -> void: joueur.prendre_echelle(self))


func _physics_process(_delta: float) -> void:
	for corps: Node3D in _puits.get_overlapping_bodies():
		var joueur: Joueur = corps as Joueur
		# Seulement en pleine chute : au pied de l'échelle, on ne rattrape pas celui qui vient d'en descendre.
		if joueur != null and joueur.echelle == null and not joueur.is_on_floor() \
				and to_local(joueur.global_position).y > HAUTEUR_CHUTE:
			joueur.prendre_echelle(self)
