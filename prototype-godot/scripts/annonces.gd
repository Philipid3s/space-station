class_name Annonces
extends RefCounted
## Décide de ce que dit la voix de la station, et quand. Sans son ni affichage. Expliqué dans
## tests/simulation.md, textes et durées dans data/annonces.json.

## Sous cette part de la réserve, l'oxygène ou l'eau déclenche une alerte.
const RESERVE_BASSE: float = 0.2

var _regles: Dictionary
## Alerte connue -> secondes avant de la dire (ou de la redire).
var _attentes: Dictionary[String, float] = {}
var _silence: float = 0.0


func _init(regles: Dictionary) -> void:
	_regles = regles


## Alertes de la station en ce moment, hors fuites.
static func alertes(simulation: Simulation) -> Array[String]:
	var liste: Array[String] = []
	if not simulation.reacteur_actif:
		liste.append("reacteur")
	if not simulation.air_respirable():
		liste.append("air")
	elif simulation.reserves["oxygene"] < RESERVE_BASSE * simulation.capacite("oxygene"):
		liste.append("oxygene")
	if simulation.reserves["eau_propre"] < RESERVE_BASSE * simulation.capacite("eau_propre"):
		liste.append("eau")
	return liste


## Renvoie l'alerte à dire maintenant, ou un texte vide.
func avancer(delta: float, en_cours: Array[String]) -> String:
	_silence -= delta
	for alerte: String in _attentes.keys():
		_attentes[alerte] -= delta
		if alerte in en_cours:
			continue
		if _repetition(alerte) > 0.0 or _attentes[alerte] <= 0.0:
			_attentes.erase(alerte)
		else:
			_attentes[alerte] = minf(_attentes[alerte], _regles["calme"])
	for alerte: String in en_cours:
		if not _attentes.has(alerte):
			_attentes[alerte] = _regles["delai"]
	if _silence > 0.0:
		return ""
	for alerte: String in _regles["alertes"]:
		if alerte in en_cours and _attentes[alerte] <= 0.0:
			_attentes[alerte] = _repetition(alerte) if _repetition(alerte) > 0.0 else INF
			_silence = _regles["ecart"]
			return alerte
	return ""


## Ce que dit la voix pour cette alerte. Une fuite donne aussi l'eau restante, « part » de 0 à 1.
func texte(alerte: String, part: float) -> String:
	var phrase: String = _regles["alertes"][alerte]["texte"]
	if not alerte.begins_with("fuite"):
		return phrase
	var reste: Dictionary = _regles["reste"]
	if part <= 0.0:
		return phrase + " " + reste["vide"]
	var pour_cent: int = floori(part * 100.0 + Simulation.ARRONDI)
	return phrase + " " + (reste["presque_vide"] if pour_cent == 0 else reste["texte"] % pour_cent)


func _repetition(alerte: String) -> float:
	return _regles["alertes"][alerte]["repetition"]
