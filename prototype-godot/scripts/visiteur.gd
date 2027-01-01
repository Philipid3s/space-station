class_name Visiteur
extends RefCounted
## Une personne qui se présente au portail : son identité, son visage et ce qu'elle voudra acheter.
## Tirée au hasard dans data/visiteurs.json.

const VIERGE: String = "Vierge"

## Réglages des visages, lus une seule fois.
static var _allures: Dictionary = {}

var prenom: String = ""
var nom: String = ""
var matricule: String = ""
var origine: String = ""
var profession: String = ""
var motif: String = ""
var sang: String = ""
var casier: String = VIERGE
var age: int = 0
var taille: int = 0
var pouls: int = 0
## Faux tant que la personne n'est pas arrivée au portail : sa fiche ne s'affiche pas encore.
var present: bool = true
## Vrai une fois autorisée à entrer.
var admis: bool = false
## « homme » ou « femme ».
var sexe: String = ""
## Son visage et sa tenue : les mêmes sur sa fiche, sur Canal K-M et dans la station.
var apparence: Apparence
## Plats que cette personne achètera au réfectoire, si elle entre.
var envies: Array[String] = []
## Ce que cette personne a eu, et comment : plat -> « armoire », « machine », ou « rien » si elle ne l'a pas trouvé.
var servi: Dictionary[String, String] = {}


static func au_hasard(regles: Dictionary, graine: int) -> Visiteur:
	var v: Visiteur = Visiteur.new()
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = graine
	var tirer: Callable = func(liste: String) -> String:
		return regles[liste][hasard.randi_range(0, regles[liste].size() - 1)]
	var entre: Callable = func(bornes: String) -> int:
		return hasard.randi_range(regles[bornes][0], regles[bornes][1])
	v.sexe = "femme" if hasard.randf() < float(regles["femmes"]) else "homme"
	var prenoms: Array = regles["prenoms"][v.sexe]
	v.prenom = prenoms[hasard.randi_range(0, prenoms.size() - 1)]
	v.nom = tirer.call("noms")
	v.origine = tirer.call("origines")
	v.profession = tirer.call("professions")
	v.motif = tirer.call("motifs")
	v.sang = tirer.call("sangs")
	if hasard.randf() < float(regles["casiers_charges"]):
		v.casier = tirer.call("casiers")
	v.age = entre.call("age")
	v.taille = hasard.randi_range(regles["taille"][v.sexe][0], regles["taille"][v.sexe][1])
	v.pouls = entre.call("pouls")
	v.matricule = "%s%d-%04d-%s" % [char(65 + hasard.randi_range(0, 25)), hasard.randi_range(1, 9),
		hasard.randi_range(0, 9999), char(65 + hasard.randi_range(0, 25))]
	if _allures.is_empty():
		_allures = Reglages.charger(Apparence.FICHIER)
	v.apparence = Apparence.au_hasard(_allures, graine, v.sexe, v.age, v.taille)
	return v


func nom_complet() -> String:
	return "%s %s" % [prenom, nom]


## Vrai si son casier n'est pas vierge.
func signale() -> bool:
	return casier != VIERGE
