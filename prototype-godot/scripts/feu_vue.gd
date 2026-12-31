class_name FeuVue
extends IntrusVue
## Montre l'incendie : des flammes sur chaque foyer. Ses règles sont celles d'Intrus, avec les réglages
## « incendie ».

var _flammes: PackedScene = load("res://scenes/flammes.tscn")


func _init(feu: Intrus) -> void:
	super(feu)
	name = "Incendie"
	_lueur.light_color = Color(1.0, 0.5, 0.15)
	_lueur.omni_range = 7.0
	_son.stream = Sons.flamme()
	_murs = false


func _process(delta: float) -> void:
	super(delta)
	_lueur.light_energy = randf_range(1.2, 2.0)


func _habiller(rang: int, delta: float) -> void:
	# Sous le jet, les flammes se couchent.
	_chauds[rang] = move_toward(_chauds.get(rang, 0.0), 0.0, delta * 2.0)
	var taille: float = _intrus.amas[rang] * lerpf(1.0, 0.6, _chauds[rang])
	_masses[rang].scale = _masses[rang].scale.lerp(Vector3.ONE * (0.35 + 0.65 * taille), 1.0 - exp(-delta * 4.0))


func _pousser(rang: int) -> Node3D:
	var foyer: Node3D = _flammes.instantiate()
	add_child(foyer)
	foyer.global_position = _intrus.position(rang)
	foyer.scale = Vector3.ONE * 0.2
	return foyer
