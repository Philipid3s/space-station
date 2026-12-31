class_name Rythme
extends RefCounted
## Compte à rebours qui recommence, avec une durée tirée au hasard entre deux bornes à chaque fois.

var _bornes: Array
var _hasard: RandomNumberGenerator = RandomNumberGenerator.new()
var _reste: float


func _init(bornes: Array, graine: int) -> void:
	_bornes = bornes
	_hasard.seed = graine
	# La première fois arrive plus tôt, à un moment différent pour chacun.
	_reste = _tirer() * _hasard.randf()


## Vrai quand le moment est venu.
func avancer(delta: float) -> bool:
	_reste -= delta
	if _reste > 0.0:
		return false
	_reste = _tirer()
	return true


func _tirer() -> float:
	return _hasard.randf_range(_bornes[0], _bornes[1])
