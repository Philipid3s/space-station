class_name Chaine
extends RefCounted
## Programme de Canal K-M, l'écran du réfectoire, sans affichage : quelle séquence passe, et le bandeau
## qui défile. Les textes sont dans data/programmes.json ; la station y mêle ses vraies informations.

## Genre de la séquence : indicatif, station, journal, affiche, meteo, cours, cinema ou flash.
var genre: String = ""
## Ce que montre la séquence : un élément de la liste de son genre.
var contenu: Variant = null
## Secondes depuis le début de la séquence.
var temps: float = 0.0
var presentateur: Dictionary = {}

var _regles: Dictionary
var _simulation: Simulation
var _arrimage: Arrimage
var _fuites: Fuites
var _journal: Journal
var _rang: int = -1
## Genre -> éléments, et nombre déjà passés.
var _listes: Dictionary[String, Array] = {}
var _passes: Dictionary[String, int] = {}


func _init(regles: Dictionary, simulation: Simulation, arrimage: Arrimage, fuites: Fuites, journal: Journal,
		hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_simulation = simulation
	_arrimage = arrimage
	_fuites = fuites
	_journal = journal
	_listes = {"journal": _melanger(regles["journal"], hasard), "affiche": _melanger(regles["affiches"], hasard),
		"meteo": _melanger(regles["meteo"], hasard), "cinema": _melanger(regles["cinema"], hasard),
		"depeches": _melanger(regles["depeches"], hasard), "presentateurs": regles["presentateurs"]}
	_suivante()


func avancer(delta: float) -> void:
	temps += delta
	if temps >= duree():
		_suivante()


func duree() -> float:
	return _regles["durees"][genre]


func date() -> String:
	return _journal.date()


func cours() -> Array:
	return _regles["cours"]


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


## Texte du bandeau pour un passage : des dépêches, entre lesquelles viennent les nouvelles de la station.
func bandeau() -> String:
	var phrases: PackedStringArray = [quai(), _prochaine("depeches"), _prochaine("depeches"), air(), _prochaine("depeches")]
	return "   +++   ".join(phrases) + "   +++   "


func _suivante() -> void:
	temps = 0.0
	_rang = (_rang + 1) % _regles["ordre"].size()
	genre = _regles["ordre"][_rang]
	contenu = null
	var souci: String = probleme()
	if genre == "affiche" and souci != "":
		genre = "flash"
		contenu = _regles["flash"][souci]
	elif genre in _listes:
		contenu = _prochaine(genre)
	if genre == "journal":
		presentateur = _prochaine("presentateurs")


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
