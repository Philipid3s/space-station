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
## Heures de la station entre la commande et la livraison.
var delai: float

var _regles: Dictionary
var _simulation: Simulation


func _init(regles: Dictionary, simulation: Simulation) -> void:
	_regles = regles
	delai = regles["delai"]
	_simulation = simulation


## La compagnie qui livre tout ce que la station commande.
func fournisseur() -> String:
	return _regles["fournisseur"]


## Nom, quantité, prix et réserve d'un article.
func fiche(nom: String) -> Dictionary:
	return _regles["articles"][nom]


func articles() -> Array:
	return _regles["articles"].keys()


## Ce qui sera livré, en toutes lettres.
func designation(nom: String) -> String:
	if fiche(nom).has("libelle") and not fiche(nom).has("ameliore"):
		return fiche(nom)["libelle"]
	if not fiche(nom).has("ameliore"):
		return "%s, %d %s" % [fiche(nom)["nom"], int(fiche(nom)["quantite"]), _simulation.description(fiche(nom)["reserve"])["unite"]]
	var suivant: String = performance(nom, 1)
	var libelle: String = fiche(nom).get("libelle", fiche(nom)["nom"] + " %s")
	if suivant == "":
		return fiche(nom)["nom"]
	return libelle % suivant if libelle.contains("%s") else libelle


## Ce que vaut une machine à son niveau actuel, ou plus haut avec « plus » : son rendement, ou son nombre
## d'appareils, ou les kilowatts qu'elle produit. Vide si ce niveau n'existe pas.
func performance(nom: String, plus: int = 0) -> String:
	var niveau: Dictionary = _simulation.niveau_machine(fiche(nom)["ameliore"], plus)
	if niveau.has("appareils"):
		return "%d" % int(niveau["appareils"])
	if niveau.has("production"):
		return "%d kW" % int(niveau["production"])
	if niveau.has("debit"):
		return "%d kg/h" % int(niveau["debit"])
	return "%d %%" % roundi(niveau["rendement"] * 100.0) if niveau.has("rendement") else ""


## Ce qu'une amélioration change, sous son schéma : « titre » et « valeur », avant et après. Au dernier
## niveau, seulement ce qui est en place.
func gains(nom: String) -> Array[Dictionary]:
	var actuel: Dictionary = _simulation.niveau_machine(fiche(nom)["ameliore"])
	var suivant: Dictionary = _simulation.niveau_machine(fiche(nom)["ameliore"], 1)
	var liste: Array[Dictionary] = []
	for genre: Array in [["appareils", "En place", 1.0, ""], ["production", "Produit", 1.0, " kW"],
			["debit", "Carburant", 1.0, " kg/h"], ["rendement", "Eau rendue", 100.0, " %"], ["puissance", "Courant", 1.0, " kW"]]:
		if not actuel.has(genre[0]):
			continue
		var valeur: String = "%d" % roundi(actuel[genre[0]] * genre[2])
		if not suivant.is_empty():
			valeur += " > %d" % roundi(suivant[genre[0]] * genre[2])
		liste.append({"titre": genre[1], "valeur": valeur + genre[3]})
	return liste


## Prix d'un article. Pour une amélioration, celui du niveau suivant.
func prix(nom: String) -> float:
	if fiche(nom).has("ameliore"):
		return _simulation.niveau_machine(fiche(nom)["ameliore"], 1).get("prix", 0.0)
	return fiche(nom)["prix"]


## Ce qui empêche de commander : « module » s'il manque celui que l'article exige, « maximum » si la machine est déjà la meilleure, « vide » s'il n'y a pas
## assez à évacuer, « livraison », « argent », ou texte vide si c'est possible.
func manque(nom: String) -> String:
	if fiche(nom).has("exige") and not _simulation.possede(fiche(nom)["exige"]):
		return "module"
	if fiche(nom).has("ameliore") and _simulation.niveau_machine(fiche(nom)["ameliore"], 1).is_empty():
		return "maximum"
	if fiche(nom).has("evacue") and _simulation.reserves[fiche(nom)["evacue"]] < float(fiche(nom)["quantite"]):
		return "vide"
	if article != "":
		return "livraison"
	return "argent" if _simulation.reserves["argent"] < prix(nom) and not a_credit(nom) else ""


## Vrai si le fournisseur livre même sans l'argent : de l'uranium, quand le réacteur n'en a plus. Sinon la
## station, sans courant ni clients, ne pourrait jamais repartir. Le compte passe sous zéro.
func a_credit(nom: String) -> bool:
	return _simulation.a_sec and fiche(nom).get("reserve", "") == "uranium" and _simulation.reserves["argent"] < prix(nom)


## Paie et lance la livraison. Renvoie faux si ce n'est pas possible.
func passer(nom: String) -> bool:
	if manque(nom) != "":
		return false
	_simulation.reserves["argent"] -= prix(nom)
	article = nom
	attente = delai
	reste = fiche(nom).get("quantite", 0.0)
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
	# Une machine se pose dès son arrivée.
	if fiche(article).has("ameliore"):
		_simulation.ameliorer(fiche(article)["ameliore"])
	elif fiche(article).has("evacue"):
		_simulation.prelever(fiche(article)["evacue"], reste)
		reste = 0.0
	else:
		reste -= _simulation.ajouter(fiche(article)["reserve"], reste)
	if reste <= Simulation.ARRONDI:
		article = ""
		reste = 0.0
