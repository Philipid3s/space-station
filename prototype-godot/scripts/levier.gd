class_name Levier
extends Node3D
## Levier de marche et d'arrêt : relevé en marche, baissé à l'arrêt. L'origine est son axe.

var marche: bool = true

var _duree: float = 1.0
var _inclinaison: float = 0.0
## 1 : en position marche, 0 : arrêt.
var _position: float = 1.0


func _ready() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")["levier"]
	_duree = reglages["duree"]
	_inclinaison = deg_to_rad(reglages["inclinaison"])


func _process(delta: float) -> void:
	_position = move_toward(_position, 1.0 if marche else 0.0, delta / _duree)
	rotation.x = lerpf(_inclinaison, -_inclinaison, _position)


## Vrai si la poignée est vers le haut.
func releve() -> bool:
	return rotation.x < 0.0
