class_name Apparence
extends RefCounted
## À quoi ressemble une personne : visage, cheveux, barbe, cicatrices, lunettes, corpulence, tenue.
## Ne fait que tirer et garder des valeurs ; Personnage les affiche. Réglages dans data/personnages.json.

const FICHIER: String = "res://data/personnages.json"

var sexe: String = "homme"
## Taille en centimètres.
var taille: float = 178.0
## Visage -> part dans le mélange, et visage dont viennent la peau et ses rides.
var visages: Dictionary = {}
var peau: String = ""
var sculpture: Dictionary = {}
var corpulence: Dictionary = {}
var teint: Color = Color(0.8, 0.6, 0.48)
var coiffure: String = ""
## Vrai si la coiffure a des mèches découpées.
var meches: bool = false
## Vrai si la coiffure est un bonnet ou une casquette.
var chapeau: bool = false
var couleur_cheveux: Color = Color(0.17, 0.115, 0.08)
var couleur_barbe: Color = Color(0.17, 0.115, 0.08)
var couleur_tissu: Color = Color(0.1, 0.1, 0.1)
var gris: float = 0.0
var calvitie: float = 0.0
## Épaisseur des cheveux : 0 pour un crâne nu.
var coupe: float = 1.0
var couleur_yeux: Color = Color(0.3, 0.36, 0.22)
var barbe: String = "rasee"
## Moustache, menton, joues.
var barbe_forme: Vector3 = Vector3.ZERO
var barbe_longueur: float = 0.0
var texture_barbe: String = "serree"
## Six cicatrices possibles, dont une brûlure en dernier.
var cicatrices: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## Taches de rousseur, grains de beauté, tatouages.
var marques: Vector3 = Vector3.ZERO
var fatigue: float = 0.3
var suie: float = 0.0
## Nom du modèle porté sur le visage, ou rien.
var accessoire: String = ""
var tenue: String = ""
var couleur_haut: Color = Color(0.35, 0.35, 0.35)
var couleur_bas: Color = Color(0.25, 0.25, 0.25)


## La même graine donne toujours la même personne.
static func au_hasard(regles: Dictionary, graine: int, sexe_voulu: String, age: int, centimetres: float) -> Apparence:
	var a: Apparence = Apparence.new()
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = graine
	var modele: Dictionary = regles["sexes"][sexe_voulu]
	a.sexe = sexe_voulu
	a.taille = centimetres
	a._tirer_visage(regles, modele, hasard, age)
	a._tirer_poils(regles, modele, hasard, age)
	a._tirer_marques(regles, hasard)
	var tenues: Dictionary[String, float] = {}
	for nom: String in modele["tenues"]:
		# Un col très ouvert ne va qu'avec la tête du même modèle.
		if modele["tenues"][nom].size() < 3 or modele["tenues"][nom][2] == a.coiffure:
			tenues[nom] = modele["tenues"][nom][1]
	a.tenue = _choisir(tenues, hasard)
	var palettes: Array = regles["palettes"][modele["tenues"][a.tenue][0]]
	var palette: Array = palettes[hasard.randi_range(0, palettes.size() - 1)]
	a.couleur_haut = _couleur(palette[0], hasard, 0.12)
	a.couleur_bas = _couleur(palette[1], hasard, 0.12)
	return a


## Une personne décrite dans les réglages : le joueur, ou les présentateurs de Canal K-M.
static func decrite(regles: Dictionary, fiche: Dictionary) -> Apparence:
	var a: Apparence = Apparence.new()
	for nom: String in fiche:
		var valeur: Variant = fiche[nom]
		if nom in ["teint", "couleur_cheveux", "couleur_barbe", "couleur_yeux", "couleur_tissu", "couleur_haut", "couleur_bas"]:
			a.set(nom, Color(valeur[0], valeur[1], valeur[2]))
		elif nom != "barbe":
			a.set(nom, valeur)
	if not fiche.has("couleur_barbe"):
		a.couleur_barbe = a.couleur_cheveux
	a._porter_barbe(regles, fiche.get("barbe", "rasee"))
	return a


func _tirer_visage(regles: Dictionary, modele: Dictionary, hasard: RandomNumberGenerator, age: int) -> void:
	var possibles: Array[String] = []
	for nom: String in modele["visages"]:
		var bornes: Array = modele["ages"].get(nom, [0, 999])
		if age >= bornes[0] and age <= bornes[1]:
			possibles.append(nom)
	peau = possibles[hasard.randi_range(0, possibles.size() - 1)]
	var autre: String = modele["visages"][hasard.randi_range(0, modele["visages"].size() - 1)]
	var part: float = hasard.randf_range(regles["melange"][0], regles["melange"][1])
	visages = {peau: 1.0} if autre == peau else {peau: 1.0 - part, autre: part}
	var force: float = float(regles["sculpture_femme"]) if sexe == "femme" else 1.0
	for nom: String in regles["sculpture"]:
		sculpture[nom] = hasard.randf_range(regles["sculpture"][nom][0], regles["sculpture"][nom][1]) * force
	for nom: String in regles["corpulence"]:
		# Le carré : peu de gens aux extrêmes.
		var tire: float = hasard.randf()
		corpulence[nom] = lerpf(regles["corpulence"][nom][0], regles["corpulence"][nom][1], tire * tire)
	corpulence["maigre"] = maxf(0.0, hasard.randf_range(-1.0, 1.0)) if corpulence["ventre"] < 0.1 else 0.0
	var teints: Array = regles["teints"]
	var rang: int = hasard.randi_range(0, teints.size() - 1)
	teint = _couleur(teints[rang], hasard, 0.04)
	set_meta("rang_teint", rang)
	couleur_yeux = _couleur(regles["yeux"][hasard.randi_range(0, 2 if rang > 4 else regles["yeux"].size() - 1)], hasard, 0.1)
	fatigue = clampf(0.25 + (age - 25) * 0.012 + hasard.randf_range(-0.2, 0.35), 0.0, 1.0)


func _tirer_poils(regles: Dictionary, modele: Dictionary, hasard: RandomNumberGenerator, age: int) -> void:
	var rang: int = get_meta("rang_teint")
	var chances: Dictionary[String, float] = {}
	for nom: String in regles["cheveux"]:
		if rang <= int(regles["cheveux"][nom].get("teint_max", 99)):
			chances[nom] = regles["cheveux"][nom]["poids"]
	var naturelle: String = _choisir(chances, hasard)
	couleur_cheveux = _couleur(regles["cheveux"][naturelle]["couleur"], hasard, 0.15)
	# La barbe ne se teint pas en bleu.
	couleur_barbe = couleur_cheveux.darkened(0.15) if naturelle not in ["bleu", "rouge", "platine"] else Color(0.17, 0.115, 0.08)
	var vieux: float = clampf((age - float(regles["gris"]["debut"])) / (float(regles["gris"]["fin"]) - float(regles["gris"]["debut"])), 0.0, 1.0)
	gris = clampf(vieux * hasard.randf_range(0.3, 1.3), 0.0, 1.0)
	chances.clear()
	for nom: String in modele["coiffures"]:
		chances[nom] = modele["coiffures"][nom]["poids"]
	coiffure = _choisir(chances, hasard)
	meches = modele["coiffures"][coiffure].get("meches", false)
	chapeau = modele["coiffures"][coiffure].get("tissu", false)
	var tissus: Array = regles["tissus"]
	couleur_tissu = _couleur(tissus[hasard.randi_range(0, tissus.size() - 1)], hasard, 0.1)
	if not chapeau:
		if hasard.randf() < float(modele["chauve"]):
			coiffure = "massif"
			meches = false
			coupe = 0.0
		elif age > 35 and hasard.randf() < float(modele["calvitie"]):
			# Dégarni : la couronne du crâne rasé, plus ou moins fournie.
			coiffure = "massif"
			meches = false
			calvitie = 1.0
	if sexe == "homme":
		chances.clear()
		for nom: String in regles["barbes"]:
			chances[nom] = regles["barbes"][nom]["poids"]
		_porter_barbe(regles, _choisir(chances, hasard))
		texture_barbe = regles["textures_barbe"][hasard.randi_range(0, regles["textures_barbe"].size() - 1)]


func _porter_barbe(regles: Dictionary, nom: String) -> void:
	barbe = nom
	var forme: Array = regles["barbes"][nom]["forme"]
	barbe_forme = Vector3(forme[0], forme[1], forme[2])
	barbe_longueur = regles["barbes"][nom]["longueur"]


func _tirer_marques(regles: Dictionary, hasard: RandomNumberGenerator) -> void:
	if hasard.randf() > float(regles["visage_nu"]):
		var chances: Dictionary[String, float] = {}
		for nom: String in regles["accessoires"]:
			chances[nom] = regles["accessoires"][nom]
		accessoire = _choisir(chances, hasard)
	var reglage: Dictionary = regles["cicatrices"]
	if hasard.randf() < float(reglage["chance"]):
		cicatrices[hasard.randi_range(0, 4)] = hasard.randf_range(0.7, 1.0)
		if hasard.randf() < float(reglage["seconde"]):
			cicatrices[hasard.randi_range(0, 4)] = hasard.randf_range(0.5, 1.0)
		if hasard.randf() < float(reglage["brulure"]):
			cicatrices[5] = hasard.randf_range(0.7, 1.0)
	reglage = regles["marques"]
	var rang: int = get_meta("rang_teint")
	marques = Vector3(hasard.randf_range(0.5, 1.0) if rang <= int(reglage["rousseur_teint_max"]) and hasard.randf() < float(reglage["rousseur"]) else 0.0,
		hasard.randf_range(0.6, 1.0) if hasard.randf() < float(reglage["grains"]) else 0.0,
		1.0 if hasard.randf() < float(reglage["tatouage"]) else 0.0)
	suie = hasard.randf_range(0.4, 1.0) if hasard.randf() < float(regles["suie"]) else 0.0


## Ce qui se voit du visage, en une ligne : deux personnes de même signature seraient des sosies.
func signature() -> String:
	return "%s %s %s %s %.2f %s %.1f %s %s %s %s %s" % [sexe, visages, coiffure, couleur_cheveux.to_html(false), gris, teint.to_html(false),
		calvitie + coupe, barbe, accessoire, cicatrices, marques, sculpture]


static func _choisir(chances: Dictionary[String, float], hasard: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for nom: String in chances:
		total += chances[nom]
	var tire: float = hasard.randf() * total
	for nom: String in chances:
		tire -= chances[nom]
		if tire <= 0.0:
			return nom
	return chances.keys().back()


## Une couleur des réglages, un peu plus claire ou plus sombre.
static func _couleur(valeurs: Array, hasard: RandomNumberGenerator, ecart: float) -> Color:
	var force: float = 1.0 + hasard.randf_range(-ecart, ecart)
	return Color(valeurs[0] * force, valeurs[1] * force, valeurs[2] * force)
