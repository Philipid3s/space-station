class_name Annonces
extends RefCounted
## Décide de ce que dit la voix de la station, et quand. Sans son ni affichage. Expliqué dans
## tests/simulation.md, textes et durées dans data/annonces.json.

## Sous cette part de la réserve, l'oxygène ou l'eau déclenche une alerte.
const RESERVE_BASSE: float = 0.2
## Sous cette part de place libre, la cuve de déchets du réacteur en déclenche une aussi.
const DECHETS_BAS: float = 0.15
## Sous cette part de vie, la voix envoie le joueur dans sa chambre.
const SANTE_BASSE: float = 0.35

var _regles: Dictionary
## Alerte connue -> secondes avant de la dire (ou de la redire).
var _attentes: Dictionary[String, float] = {}
var _silence: float = 0.0
## Événements qui attendent d'être dits, après les alertes en cours.
var _evenements: Array[String] = []


func _init(regles: Dictionary) -> void:
	_regles = regles


## Alertes de la station en ce moment, hors fuites.
static func alertes(simulation: Simulation) -> Array[String]:
	var liste: Array[String] = []
	if simulation.intrusion >= 0:
		liste.append("intrus_%d" % simulation.intrusion)
	if simulation.sante < SANTE_BASSE:
		liste.append("sante")
	if not simulation.reacteur_actif:
		liste.append("reacteur")
	elif simulation.ralenti:
		liste.append("ralenti")
	if simulation.secours_actif:
		liste.append("secours")
	if not simulation.air_respirable():
		liste.append("air")
	elif simulation.taux_oxygene < simulation.taux_alerte():
		liste.append("taux")
	if simulation.reserves["oxygene"] < RESERVE_BASSE * simulation.capacite("oxygene"):
		liste.append("oxygene")
	if simulation.reserves["eau_propre"] < RESERVE_BASSE * simulation.capacite("eau_propre"):
		liste.append("eau")
	if simulation.reserves.has("uranium"):
		if simulation.reserves["uranium"] < RESERVE_BASSE * simulation.capacite("uranium"):
			liste.append("uranium")
		if simulation.reserves["dechets"] > (1.0 - DECHETS_BAS) * simulation.capacite("dechets"):
			liste.append("dechets")
	return liste


## Un événement à dire dès que la voix est libre, après ceux qui attendent déjà.
func signaler(evenement: String) -> void:
	if evenement not in _evenements:
		_evenements.append(evenement)


## Un événement qui attendait et n'a plus lieu d'être dit.
func annuler(evenement: String) -> void:
	_evenements.erase(evenement)


## Renvoie l'alerte ou l'événement à dire maintenant, ou un texte vide.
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
	if _evenements.is_empty():
		return ""
	_silence = _regles["ecart"]
	return _evenements.pop_front()


## Phrases à dire pour cette alerte, dans l'ordre. Chacune a son fichier son, à son nom.
## Une fuite donne aussi l'eau restante, « part » de 0 à 1.
func phrases(alerte: String, part: float) -> Array[String]:
	var liste: Array[String] = [alerte]
	if alerte.begins_with("fuite"):
		var pas: int = _regles["reste"]["pas"]
		liste.append("reste_vide" if part <= 0.0
			else "reste_%d" % (floori(part * 100.0 / pas + Simulation.ARRONDI) * pas))
	return liste


## Texte d'une phrase.
func texte(phrase: String) -> String:
	var reste: Dictionary = _regles["reste"]
	match phrase:
		"reste_vide":
			return reste["vide"]
		"reste_0":
			return reste["presque_vide"]
	if phrase.begins_with("reste_"):
		return reste["texte"] % phrase.get_slice("_", 1).to_int()
	var groupe: String = "evenements" if _regles["evenements"].has(phrase) else "alertes"
	return _regles[groupe][phrase]["texte"]


func _repetition(alerte: String) -> float:
	return _regles["alertes"][alerte]["repetition"]
