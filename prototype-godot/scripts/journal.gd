class_name Journal
extends RefCounted
## Messages reçus par la station, datés, sans affichage. Expliqué dans tests/simulation.md.

## Nombre de messages gardés.
const MAXIMUM: int = 10

## Du plus récent au plus ancien : « texte » et « date ».
var messages: Array[Dictionary] = []
var non_lus: int = 0
## Heures passées depuis l'arrivée du joueur.
var heures: float = 0.0

var _alertes: PackedStringArray = []


## Date de la station, comme « J1 08:30 ».
func date() -> String:
	return "J%d %02d:%02d" % [floori(heures / 24.0) + 1, floori(fmod(heures, 24.0)), floori(fmod(heures * 60.0, 60.0))]


func ajouter(texte: String) -> void:
	messages.push_front({"texte": texte, "date": date()})
	if messages.size() > MAXIMUM:
		messages.pop_back()
	non_lus = mini(non_lus + 1, messages.size())


func lire() -> void:
	non_lus = 0


## Fait passer le temps, en heures de la station, et note les alertes qui commencent ou finissent.
func avancer(duree: float, alertes: PackedStringArray) -> void:
	heures += duree
	for alerte: String in alertes:
		if alerte not in _alertes:
			ajouter("Alerte : " + alerte)
	for alerte: String in _alertes:
		if alerte not in alertes:
			ajouter("Fin d'alerte : " + alerte)
	_alertes = alertes
