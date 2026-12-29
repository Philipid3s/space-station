class_name SuiviAir
extends RefCounted
## Mémoire des dernières heures : taux d'oxygène de la station et oxygène stocké. Sans affichage.

## Heures montrées, et heures entre deux relevés.
var duree: float
var _pas: float
var _simulation: Simulation
var _horloge: float = 0.0
## Heure du relevé, taux en pour cent, réserve en heures d'air.
var _releves: Array[Vector3] = []


func _init(regles: Dictionary, simulation: Simulation) -> void:
	duree = regles["duree"]
	_pas = regles["pas"]
	_simulation = simulation
	_relever()


## Fait passer des heures de la station.
func avancer(heures: float) -> void:
	_horloge += heures
	if _horloge - _releves[-1].x < _pas:
		return
	_relever()
	while _horloge - _releves[0].x > duree:
		_releves.pop_front()


## Du plus ancien à maintenant : âge en heures, puis taux d'oxygène en pour cent.
func taux() -> PackedVector2Array:
	return _courbe(1)


## Du plus ancien à maintenant : âge en heures, puis heures d'air stockées.
func stock() -> PackedVector2Array:
	return _courbe(2)


func _mesure() -> Vector3:
	return Vector3(_horloge, _simulation.taux_oxygene, _simulation.heures_d_air())


func _relever() -> void:
	_releves.append(_mesure())


func _courbe(axe: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for releve: Vector3 in _releves + ([_mesure()] as Array[Vector3]):
		points.append(Vector2(_horloge - releve.x, releve[axe]))
	return points
