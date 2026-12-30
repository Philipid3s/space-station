class_name CorpsJoueur
extends Node3D
## Le corps du joueur, en uniforme de la compagnie. Les caméras de sécurité le voient en entier ; lui-même en voit
## les bras et les jambes, jamais la tête. Il marche, s'arrête, s'assoit et grimpe comme le joueur.

## Couche de rendu que seule la caméra du joueur ignore.
const CACHE: int = 1 << 10

var personnage: Personnage

var _joueur: Joueur
var _reglages: Dictionary
var _assis: float = 0.0
var _siege: float = 0.5
var _phase: float = 0.0
## Secondes restantes du geste vers un bouton, et l'endroit touché.
var _geste: float = 0.0
var _touche: Vector3
var _mains: Array[Vector3] = [Vector3(-0.2, 0.9, 0), Vector3(0.2, 0.9, 0)]


func _init(joueur: Joueur, reglages: Dictionary) -> void:
	_joueur = joueur
	_reglages = reglages
	name = "Corps"
	top_level = true


func _ready() -> void:
	personnage = Personnage.new()
	add_child(personnage)
	personnage.tete.layers = CACHE


## Tend la main vers ce que le joueur vient d'actionner.
func toucher(point: Vector3) -> void:
	_touche = point
	_geste = _reglages["duree_geste"]


func _process(delta: float) -> void:
	var j: Joueur = _joueur
	var assis: bool = false
	if j.terminal != null:
		var yeux: Vector3 = j.terminal.assise.global_position
		var haut: float = yeux.y - j.global_position.y
		# Devant un écran bas, il s'assoit ; devant un écran haut, il reste debout.
		assis = haut < 1.45
		var vers: Vector3 = j.terminal.global_position - yeux
		rotation = Vector3(0, atan2(-vers.x, -vers.z), 0)
		global_position = Vector3(yeux.x, j.global_position.y, yeux.z) + global_basis.z * _reglages["recul"]
		_siege = haut - float(_reglages["yeux_assis"])
		personnage.jouer("assis" if assis else "attente")
	else:
		rotation = j.rotation
		global_position = j.global_position + j.global_basis.z * _reglages["recul"]
		_marcher()
	_assis = move_toward(_assis, 1.0 if assis else 0.0, delta / 0.6)
	personnage.recaler(_assis, _siege)
	_placer_les_mains(delta)


func _marcher() -> void:
	var j: Joueur = _joueur
	var vitesse: Vector3 = j.velocity * Vector3(1, 0, 1)
	if j.evanoui:
		rotation.x = PI / 2.0
		personnage.jouer("attente", 0.0)
	elif j.echelle != null:
		personnage.jouer("marche", 0.8 if absf(Input.get_axis("reculer", "avancer")) > 0.1 else 0.0)
	elif vitesse.length() > 0.3:
		# À reculons, les pas aussi.
		var sens: float = -1.0 if vitesse.normalized().dot(j.global_basis.z) > 0.5 else 1.0
		personnage.jouer("marche", clampf(personnage.cadence("marche", vitesse.length()), 0.5, 2.4) * sens)
	else:
		personnage.jouer("attente")


func _placer_les_mains(delta: float) -> void:
	var j: Joueur = _joueur
	var camera: Transform3D = j.camera().global_transform
	var buts: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var forces: Array[float] = [0.0, 0.0]
	_geste = maxf(0.0, _geste - delta)
	if j.terminal != null:
		# Sur le clavier.
		_phase += delta
		for k: int in 2:
			var cote: float = -0.16 if k == 0 else 0.16
			buts[k] = to_global(Vector3(cote + 0.02 * sin(_phase * (5.0 + k)), j.terminal.assise.global_position.y - global_position.y - 0.33 + 0.012 * sin(_phase * (9.0 + k)), -0.5))
			forces[k] = 0.9
	elif j.echelle != null:
		var pas: float = fposmod(j.global_position.y / 0.6, 1.0)
		for k: int in 2:
			var haut: float = absf(fposmod(pas + 0.5 * k, 1.0) - 0.5) * 2.0
			buts[k] = to_global(Vector3(-0.19 if k == 0 else 0.19, 1.45 + 0.35 * haut, -0.42))
			forces[k] = 1.0
	else:
		if j.mains.objet != "":
			for k: int in 2:
				var prise: Array = _reglages["prises"].get(j.mains.objet, _reglages["prises"]["defaut"])[k]
				if not prise.is_empty():
					buts[k] = camera * Vector3(prise[0], prise[1], prise[2])
					forces[k] = 1.0
		if _geste > 0.0:
			# La main libre va au bouton et revient.
			var main: int = 0 if forces[1] > 0.0 else 1
			var portee: Vector3 = _touche - camera.origin
			buts[main] = camera.origin + portee.limit_length(0.62) + camera.basis.y * -0.02
			forces[main] = 1.0 if _geste > float(_reglages["duree_geste"]) * 0.45 else 0.0
	for k: int in 2:
		var bras: Bras = personnage.bras
		bras.forces[k] = move_toward(bras.forces[k], forces[k], delta * 5.0)
		if forces[k] > 0.0:
			_mains[k] = to_local(buts[k]) if bras.forces[k] < 0.1 else _mains[k].lerp(to_local(buts[k]), 1.0 - exp(-delta * 30.0))
		bras.cibles[k] = to_global(_mains[k])
