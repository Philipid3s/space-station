class_name AlarmeIncendie
extends RefCounted
## L'alarme que le joueur tire à la main, sans affichage. Expliquée dans tests/simulation.md, réglée par « alarme » de
## data/simulation.json. La sirène, les lampes et les messages suivent Simulation.alarme.

signal changee(active: bool)

var active: bool = false
## Secondes réelles avant qu'elle s'arrête d'elle-même.
var reste: float = 0.0

var _regles: Dictionary
var _simulation: Simulation


func _init(regles: Dictionary, simulation: Simulation) -> void:
	_regles = regles
	_simulation = simulation


func basculer() -> void:
	_regler(not active)


func arreter() -> void:
	if active:
		_regler(false)


## Tant qu'un vrai feu brûle, elle ne s'arrête pas toute seule.
func avancer(delta: float) -> void:
	if not active or _simulation.incendie != "":
		return
	reste -= delta
	if reste <= 0.0:
		_regler(false)


func _regler(voulue: bool) -> void:
	active = voulue
	_simulation.alarme = voulue
	reste = float(_regles["duree"]) if voulue else 0.0
	changee.emit(active)
