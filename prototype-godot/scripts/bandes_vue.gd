class_name BandesVue
extends Node3D
## Armoire à bandes magnétiques : ses bobines avancent par à-coups, comme sur les ordinateurs des années 70, tant que la
## pièce a du courant. Un simple décor : elle ne donne aucune information au joueur. Modèles dans
## tools/objets/mobilier.py, durées dans « bandes » de data/ambiance.json.
##
## Enfants attendus : deux Bobine (MeshInstance3D), qui tournent autour de leur axe Z.

var _regles: Dictionary
var _attente: Rythme
var _hasard: RandomNumberGenerator = RandomNumberGenerator.new()
var _bobines: Array[Node] = []
var _reste: float = 0.0
var _sens: float = 1.0
var _vitesse: float = 0.0


func _ready() -> void:
	_regles = Reglages.charger("res://data/ambiance.json")["bandes"]
	var graine: int = hash(global_position) if is_inside_tree() else 0
	_hasard.seed = graine
	_attente = Rythme.new(_regles["attente"], graine)
	_bobines = find_children("Bobine*", "MeshInstance3D", false, false)


func vivre(delta: float, courant: bool) -> void:
	_reste = maxf(0.0, _reste - delta) if courant else 0.0
	if courant and _reste == 0.0 and _attente.avancer(delta):
		_reste = _hasard.randf_range(_regles["marche"][0], _regles["marche"][1])
		# De temps en temps, elle revient en arrière.
		_sens = -1.0 if _hasard.randf() < 0.3 else 1.0
	_vitesse = move_toward(_vitesse, _sens * float(_regles["tours"]) if _reste > 0.0 else 0.0, delta * float(_regles["tours"]) / 0.4)
	for i: int in _bobines.size():
		# La bobine pleine tourne moins vite que l'autre.
		(_bobines[i] as Node3D).rotate_object_local(Vector3.BACK, -TAU * _vitesse * delta * (1.0 if i == 0 else 1.45))
