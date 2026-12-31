class_name UsureTube
extends RefCounted
## Clarté d'un tube de néon qui vieillit, sans affichage. Réglages : « neons » de data/ambiance.json.

const SAIN: String = ""
const MORT: String = "mort"
const CLIGNOTE: String = "clignote"
const FAIBLE: String = "faible"

var etat: String
## De 0, éteint, à 1.
var clarte: float = 1.0
## Vrai au moment où le tube se coupe ou se rallume : le relais claque.
var claque: bool = false

var _regles: Dictionary
var _hasard: RandomNumberGenerator = RandomNumberGenerator.new()
var _attente: float = 0.0
var _coupures: int = 0
var _temps: float = 0.0


func _init(son_etat: String, regles: Dictionary, graine: int) -> void:
	etat = son_etat
	_regles = regles
	_hasard.seed = graine
	if etat == MORT:
		clarte = 0.0
	elif etat == CLIGNOTE:
		_attente = _entre("attente") * _hasard.randf()
	_temps = _hasard.randf() * 100.0


func avancer(delta: float) -> void:
	claque = false
	if etat == FAIBLE:
		_temps += delta
		var r: Dictionary = _regles["faible"]
		var pas: float = TAU * _temps / float(r["periode"])
		# Deux ondes sans rapport entre elles : la respiration ne se répète pas.
		clarte = lerpf(r["bas"], r["haut"], 0.5 + 0.3 * sin(pas) + 0.2 * sin(pas * 2.7 + 1.0))
	elif etat == CLIGNOTE:
		_attente -= delta
		if _attente <= 0.0:
			_basculer()


func _basculer() -> void:
	claque = true
	if clarte > 0.0:
		if _coupures == 0:
			_coupures = _hasard.randi_range(_regles["clignote"]["coupures"][0], _regles["clignote"]["coupures"][1])
		clarte = 0.0
		_attente = _entre("coupure")
		return
	clarte = 1.0
	_coupures -= 1
	_attente = _entre("entre") if _coupures > 0 else _entre("attente")


func _entre(nom: String) -> float:
	var bornes: Array = _regles["clignote"][nom]
	return _hasard.randf_range(bornes[0], bornes[1])
