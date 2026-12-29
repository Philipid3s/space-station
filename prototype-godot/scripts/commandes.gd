class_name Commandes
extends RefCounted
## Règles des commandes passées depuis le bureau, sans affichage. Expliquées dans tests/simulation.md,
## chiffrées dans data/simulation.json. Une seule livraison à la fois.

signal livree(article: String)

## Article commandé, ou texte vide.
var article: String = ""
## Heures de la station avant l'arrivée de la livraison.
var attente: float = 0.0
## Quantité qui reste à décharger.
var reste: float = 0.0

var _regles: Dictionary
var _simulation: Simulation


func _init(regles: Dictionary, simulation: Simulation) -> void:
	_regles = regles
	_simulation = simulation


## La compagnie qui livre tout ce que la station commande.
func fournisseur() -> String:
	return _regles["fournisseur"]


## Nom, quantité, prix et réserve d'un article.
func fiche(nom: String) -> Dictionary:
	return _regles["articles"][nom]


## Ce qui empêche de commander : « livraison », « argent », ou texte vide si c'est possible.
func manque(nom: String) -> String:
	if article != "":
		return "livraison"
	return "argent" if _simulation.reserves["argent"] < float(fiche(nom)["prix"]) else ""


## Paie et lance la livraison. Renvoie faux si ce n'est pas possible.
func passer(nom: String) -> bool:
	if manque(nom) != "":
		return false
	_simulation.prelever("argent", fiche(nom)["prix"])
	article = nom
	attente = _regles["delai"]
	reste = fiche(nom)["quantite"]
	return true


## Fait passer le temps, en secondes réelles. Ce qui ne tient pas dans la réserve attend à quai.
func avancer(delta: float) -> void:
	if article == "":
		return
	var arrivee: bool = attente > 0.0
	attente = maxf(0.0, attente - _simulation.heures(delta))
	if attente > 0.0:
		return
	if arrivee:
		livree.emit(article)
	reste -= _simulation.ajouter(fiche(article)["reserve"], reste)
	if reste <= Simulation.ARRONDI:
		article = ""
		reste = 0.0
