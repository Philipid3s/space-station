class_name Visiteur
extends RefCounted
## Une personne qui se présente au portail : son identité, son visage et ce qu'elle voudra acheter.
## Tirée au hasard dans data/visiteurs.json.

const VIERGE: String = "Vierge"
## Formes que le portrait sait dessiner, voir shaders/portrait.gdshader.
const COIFFURES: int = 6
const BARBES: int = 2
const LUNETTES: int = 3
const COLS: int = 3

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
## Réglage du portrait -> valeur.
var visage: Dictionary[String, float] = {}
## Plats que cette personne achètera au réfectoire, si elle entre.
var envies: Array[String] = []


static func au_hasard(regles: Dictionary, graine: int) -> Visiteur:
	var v: Visiteur = Visiteur.new()
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = graine
	var tirer: Callable = func(liste: String) -> String:
		return regles[liste][hasard.randi_range(0, regles[liste].size() - 1)]
	var entre: Callable = func(bornes: String) -> int:
		return hasard.randi_range(regles[bornes][0], regles[bornes][1])
	v.prenom = tirer.call("prenoms")
	v.nom = tirer.call("noms")
	v.origine = tirer.call("origines")
	v.profession = tirer.call("professions")
	v.motif = tirer.call("motifs")
	v.sang = tirer.call("sangs")
	if hasard.randf() < float(regles["casiers_charges"]):
		v.casier = tirer.call("casiers")
	v.age = entre.call("age")
	v.taille = entre.call("taille")
	v.pouls = entre.call("pouls")
	v.matricule = "%s%d-%04d-%s" % [char(65 + hasard.randi_range(0, 25)), hasard.randi_range(1, 9),
		hasard.randi_range(0, 9999), char(65 + hasard.randi_range(0, 25))]
	for trait_visage: String in regles["visage"]:
		v.visage[trait_visage] = hasard.randf_range(regles["visage"][trait_visage][0], regles["visage"][trait_visage][1])
	v.visage["cheveux"] = float(hasard.randi_range(0, COIFFURES - 1))
	v.visage["barbe"] = float(hasard.randi_range(0, BARBES - 1))
	v.visage["lunettes"] = float(maxi(0, hasard.randi_range(-2, LUNETTES - 1)))
	v.visage["col"] = float(hasard.randi_range(0, COLS - 1))
	v.visage["clairs"] = 1.0 if v.age > 55 or hasard.randf() < 0.25 else 0.0
	return v


func nom_complet() -> String:
	return "%s %s" % [prenom, nom]


## Vrai si son casier n'est pas vierge.
func signale() -> bool:
	return casier != VIERGE
