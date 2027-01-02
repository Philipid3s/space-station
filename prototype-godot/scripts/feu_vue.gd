class_name FeuVue
extends IntrusVue
## Montre l'incendie : des flammes, de la fumée et de la suie sur chaque foyer. Ses règles sont celles d'Intrus, avec les réglages
## « incendie ».

var _flammes: PackedScene = load("res://scenes/flammes.tscn")
var _temps: float = 0.0


func _init(feu: Intrus) -> void:
	super(feu)
	name = "Incendie"
	_lueur.light_color = Color(1.0, 0.5, 0.15)
	_lueur.omni_range = 7.0
	_son.stream = Sons.flamme()
	_murs = false


func _process(delta: float) -> void:
	super(delta)
	if not _lueur.visible:
		return
	_temps += delta
	# La lueur danse sans à-coups, et grandit avec le feu.
	var danse: float = 0.5 * sin(_temps * 7.1) + 0.3 * sin(_temps * 12.7 + 1.3) + 0.2 * sin(_temps * 21.3 + 0.4)
	var ampleur: float = clampf(_intrus.amas.size() / 6.0, 0.35, 1.0)
	_lueur.light_energy = lerpf(0.9, 1.7, ampleur) * (1.0 + 0.22 * danse)
	_lueur.global_position += Vector3(sin(_temps * 5.3), 0.6 * sin(_temps * 8.9), cos(_temps * 4.1)) * 0.06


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
	foyer.rotation.y = rang * 2.4
	return foyer
