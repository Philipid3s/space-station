class_name Avis
extends RefCounted
## Ce qu'un client répond au joueur, sans affichage. Rien n'est inventé : chaque réponse vient de l'état réel de la
## station, et la même personne le dit toujours de la même façon. Textes dans data/paroles.json, règles expliquées dans
## tests/simulation.md, « Discuter avec un client ».
##
## « etat » attend : entre (bool), danger, gelee, noir, vue (bool), proprete (0 à 1), surcout (crédits au-dessus du prix
## normal), armoire (ce qu'il voudrait y est), envies (nombre de plats encore voulus), servi (plat -> armoire, machine ou rien).

var _reponses: Dictionary
var _seuils: Dictionary


## « seuils » : « lavage », « avis » de data/simulation.json.
func _init(reponses: Dictionary, seuils: Dictionary) -> void:
	_reponses = reponses
	_seuils = seuils


## La phrase de cette personne pour cette question. Un texte à trous pour « qui ».
func repondre(question: String, etat: Dictionary, graine: int) -> String:
	var phrases: Array = _reponses[situation(question, etat)]
	return phrases[posmod(graine, phrases.size())]


func situation(question: String, etat: Dictionary) -> String:
	match question:
		"station":
			return _station(etat)
		"repas":
			return _repas(etat)
		"proprete":
			return _proprete(etat)
		"manque":
			return _manque(etat)
	return question


## Le plus gênant d'abord ; sinon, ce qui lui a plu.
func _station(etat: Dictionary) -> String:
	if etat["danger"]:
		return "danger"
	if etat["gelee"]:
		return "gelee"
	if float(etat["proprete"]) < float(_seuils["sale"]):
		return "sale"
	if etat["noir"]:
		return "noir"
	if not etat["entre"]:
		return "dehors"
	var moyens: Array = (etat["servi"] as Dictionary).values()
	if "rien" in moyens:
		return "faim"
	if not moyens.is_empty() and float(etat["surcout"]) > 0.0:
		return "cher"
	if "machine" in moyens:
		return "machine"
	if etat["vue"]:
		return "vue"
	return "impeccable" if float(etat["proprete"]) > float(_seuils["impeccable"]) else "bien"


func _repas(etat: Dictionary) -> String:
	var moyens: Array = (etat["servi"] as Dictionary).values()
	if "rien" in moyens:
		return "repas_rien"
	if moyens.is_empty():
		return "pas_mange" if int(etat["envies"]) > 0 else "repas_non"
	if float(etat["surcout"]) > 0.0:
		return "repas_cher"
	return "repas_machine" if "machine" in moyens else "repas_bien"


func _proprete(etat: Dictionary) -> String:
	if etat["gelee"]:
		return "gelee"
	if float(etat["proprete"]) < float(_seuils["sale"]):
		return "propre_sale"
	return "propre_oui" if float(etat["proprete"]) > float(_seuils["impeccable"]) else "propre_moyen"


func _manque(etat: Dictionary) -> String:
	if etat["noir"]:
		return "manque_lumiere"
	if not etat["armoire"]:
		return "manque_plat"
	if float(etat["surcout"]) > 0.0:
		return "manque_prix"
	return "manque_rien" if etat["vue"] else "manque_vue"
