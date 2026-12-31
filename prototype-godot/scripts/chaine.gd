class_name Chaine
extends RefCounted
## Programme de Canal K-M, l'écran du réfectoire, sans affichage : quelle séquence passe, et le bandeau
## qui défile. Les textes sont dans data/programmes.json ; la station y mêle ses vraies informations.

## Genres de séquence qui puisent dans une liste du même fichier.
const LISTES: Dictionary[String, String] = {"journal": "journal", "affiche": "affiches", "publicite": "publicites",
	"consigne": "consignes", "horoscope": "horoscope", "meteo": "meteo", "cinema": "cinema", "clients": "clients",
	"avis": "avis", "depeches": "depeches", "presentateurs": "presentateurs"}

## Genre de la séquence : ceux de « durees » dans data/programmes.json.
var genre: String = ""
## Ce que montre la séquence : un élément de la liste de son genre, ou ce que calcule _composer.
var contenu: Variant = null
## Secondes depuis le début de la séquence.
var temps: float = 0.0
var presentateur: Dictionary = {}

var _regles: Dictionary
var _identites: Dictionary
var _hasard: RandomNumberGenerator
var _simulation: Simulation
var _arrimage: Arrimage
var _fuites: Fuites
var _journal: Journal
var _rang: int = -1
## Genre -> éléments, et nombre déjà passés.
var _listes: Dictionary[String, Array] = {}
var _passes: Dictionary[String, int] = {}


func _init(regles: Dictionary, simulation: Simulation, arrimage: Arrimage, fuites: Fuites, journal: Journal,
		hasard: RandomNumberGenerator, identites: Dictionary = Reglages.charger("res://data/visiteurs.json")) -> void:
	_regles = regles
	_identites = identites
	_hasard = hasard
	_simulation = simulation
	_arrimage = arrimage
	_fuites = fuites
	_journal = journal
	for liste: String in LISTES:
		_listes[liste] = _melanger(regles[LISTES[liste]], hasard)
	_suivante()


func avancer(delta: float) -> void:
	temps += delta
	if temps >= duree():
		_suivante()


func duree() -> float:
	return _regles["durees"][genre]


## Où se trouve la station : « geante », la planète dont elle longe les anneaux, et « systeme ».
func lieu() -> Dictionary:
	return _regles["lieu"]


func date() -> String:
	return _journal.date()


## Réplique du film en ce moment.
func replique() -> String:
	var repliques: Array = contenu["repliques"]
	return repliques[mini(int(temps / duree() * repliques.size()), repliques.size() - 1)]


## Ce qu'un client peut acheter : « nom », « prix » et « reste », en portions.
func menu() -> Array[Dictionary]:
	var tarif: Dictionary[String, float] = _arrimage.prix if _arrimage.etat == Arrimage.Etat.LIBRE else _arrimage.prix_dus
	var liste: Array[Dictionary] = []
	for plat: String in tarif:
		liste.append({"nom": _simulation.description(plat)["nom"], "prix": tarif[plat], "reste": floori(_simulation.reserves[plat])})
	return liste


## Le vaisseau à quai, vu par ses clients.
func quai() -> String:
	if _arrimage.etat == Arrimage.Etat.A_QUAI:
		return "%s : départ dans %d h" % [_arrimage.vaisseau, ceili(_arrimage.attente)]
	return "Aucun vaisseau à quai"


func air() -> String:
	var taux: String = ("%.1f %%" % _simulation.taux_oxygene).replace(".", ",")
	if _simulation.taux_oxygene < _simulation.taux_alerte():
		return "Oxygène : %s, respirez avec modération" % taux
	return "Oxygène : %s, offert par la maison" % taux


## Le problème du moment, ou rien.
func probleme() -> String:
	if _fuites.coule():
		return "fuite"
	var alertes: Array[String] = Annonces.alertes(_simulation)
	return "" if alertes.is_empty() else alertes[0]


## Ce que le dernier vaisseau a laissé, ou rien.
func derniere_visite() -> String:
	if _arrimage.etat == Arrimage.Etat.A_QUAI or _arrimage.ventes <= 0.0:
		return ""
	return "%s a dépensé %d cr ici, merci" % [_arrimage.vaisseau, int(_arrimage.ventes)]


## Combien de personnes ont passé le portail, ou rien.
func frequentation() -> String:
	if _arrimage.admis + _arrimage.refuses == 0:
		return ""
	return "Visiteurs admis à bord : %d, refusés : %d" % [_arrimage.admis, _arrimage.refuses]


## Texte du bandeau pour un passage : des dépêches, entre lesquelles viennent les nouvelles de la station.
func bandeau() -> String:
	var phrases: PackedStringArray = []
	for vraie: String in [quai(), derniere_visite(), air(), frequentation()]:
		if vraie != "":
			phrases.append_array([vraie, _prochaine("depeches")])
	# Traduites une par une : le bandeau entier n'est pas au catalogue.
	return "   +++   ".join(Array(phrases).map(func(phrase: String) -> String: return tr(phrase))) + "   +++   "


func _suivante() -> void:
	temps = 0.0
	_rang = (_rang + 1) % _regles["ordre"].size()
	genre = _regles["ordre"][_rang]
	var souci: String = probleme()
	if genre == "affiche" and souci != "":
		genre = "flash"
		var phrases: Array = _regles["flash"][souci]
		contenu = phrases[_hasard.randi_range(0, phrases.size() - 1)]
	else:
		contenu = _prochaine(genre) if genre in _listes else _composer()
	if genre == "journal":
		presentateur = _prochaine("presentateurs")


## Contenu des séquences qui ne viennent pas d'une liste.
func _composer() -> Variant:
	match genre:
		"client":
			return _portraiturer()
		"classement":
			return _classer()
		"cours":
			return _coter()
	return null


## La dernière personne admise dans la station, remerciée à l'antenne. S'il n'y en a pas : un avis de
## recherche, avec une personne tirée au hasard.
func _portraiturer() -> Dictionary:
	if _arrimage.dernier_admis != null:
		return {"visiteur": _arrimage.dernier_admis, "texte": _prochaine("clients"), "prime": ""}
	var avis: Dictionary = _prochaine("avis")
	return {"visiteur": Visiteur.au_hasard(_identites, _hasard.randi()), "texte": avis["texte"], "prime": avis["prime"]}


## La station prend sa place parmi les autres, selon ses crédits.
func _classer() -> Dictionary:
	var stations: Array = _regles["classement"].duplicate()
	stations.append({"nom": "Votre station", "credits": _simulation.reserves["argent"], "ici": true})
	stations.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["credits"] > b["credits"])
	var rang: int = stations.find_custom(func(station: Dictionary) -> bool: return station.has("ici"))
	var phrases: Array = _regles["commentaires"]
	return {"stations": stations, "rang": rang,
		"commentaire": phrases[roundi(float(rang) / (stations.size() - 1) * (phrases.size() - 1))]}


## Les cours bougent un peu à chaque passage. Un cours à zéro est suspendu, et le reste.
func _coter() -> Array[Dictionary]:
	var valeurs: Array[Dictionary] = []
	for valeur: Dictionary in _regles["cours"]:
		var variation: float = valeur["variation"]
		if variation != 0.0:
			variation = signf(variation) * maxf(0.1, absf(variation) + _hasard.randf_range(-0.9, 0.9))
		valeurs.append({"nom": valeur["nom"], "variation": variation})
	return valeurs


func _prochaine(liste: String) -> Variant:
	var rang: int = _passes.get(liste, 0)
	_passes[liste] = rang + 1
	return _listes[liste][rang % _listes[liste].size()]


static func _melanger(liste: Array, hasard: RandomNumberGenerator) -> Array:
	var reste: Array = liste.duplicate()
	var melange: Array = []
	while not reste.is_empty():
		melange.append(reste.pop_at(hasard.randi_range(0, reste.size() - 1)))
	return melange
