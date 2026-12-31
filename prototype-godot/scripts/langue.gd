class_name Langue
extends Translation
## Traduit les textes du jeu au moment de les afficher, à partir d'un catalogue français -> autre langue
## (data/textes_en.json, et data/annonces_en.json pour ce que dit la voix). Le jeu écrit tout en français : rien ne change dans ses règles ni dans ses tests.
##
## Un texte composé (« Cuve 3 : 45 % ») se retrouve par son modèle (« Cuve %d : %d %% »). Dans la traduction,
## les %d et %s reprennent les valeurs dans l'ordre, ou {1}, {2}… quand l'ordre change.
## Les Label, Label3D et Button se traduisent seuls ; ce qui est dessiné à la main passe par tr().

const CHOIX: String = "langue"
const LANGUES: Array[String] = ["fr", "en"]
const NOMS: Array[String] = ["Français", "English"]
const CATALOGUES: Array[String] = ["res://data/textes_%s.json", "res://data/annonces_%s.json"]
## Au-delà, la mémoire des textes déjà traduits repart de zéro : les chiffres en font sans cesse de nouveaux.
const MEMOIRE: int = 4000
const PROFONDEUR: int = 4
## Écart entre deux morceaux d'une barre d'aide : chacun se traduit seul.
const ECART: String = "   "
## En dessous de ce nombre de lettres fixes, un modèle (« %s : %s ») pourrait couper une barre d'aide au mauvais endroit.
const VAGUE: int = 5

static var _installees: Dictionary[String, Langue] = {}

## Textes affichés sans traduction, pour les contrôles.
var manquants: Dictionary[String, bool] = {}

var _textes: Dictionary[String, String] = {}
var _sans_casse: Dictionary[String, String] = {}
var _modeles: Array[Dictionary] = []
var _connus: Dictionary[String, String] = {}


static func courante() -> String:
	return "en" if TranslationServer.get_locale().begins_with("en") else "fr"


## Langue gardée d'une partie à l'autre ; à la première, celle de l'ordinateur. Les essais se font en français.
static func choisie() -> String:
	return LANGUES[int(Reglages.choix(CHOIX, 0.0 if OS.is_debug_build() or OS.get_locale_language() == "fr" else 1.0))]


static func appliquer(code: String) -> void:
	if code != "fr" and not _installees.has(code):
		_installees[code] = Langue.new(code)
		TranslationServer.add_translation(_installees[code])
	TranslationServer.set_locale(code)


static func catalogue(code: String) -> Langue:
	return _installees.get(code)


func _init(code: String = "en", textes: Dictionary = {}) -> void:
	locale = code
	if textes.is_empty():
		for fichier: String in CATALOGUES:
			textes.merge(Reglages.charger(fichier % code))
	for source: String in textes:
		if source == "_note":
			continue
		_textes[source] = textes[source]
		_sans_casse[source.to_lower()] = textes[source]
		if source.contains("%"):
			_modeles.append(_modele(source, textes[source]))
	# Le modèle le plus précis d'abord.
	_modeles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["poids"] > b["poids"])


func _get_message(source: StringName, _contexte: StringName) -> StringName:
	return traduire(source)


func traduire(source: String) -> String:
	if _connus.has(source):
		return _connus[source]
	if _connus.size() > MEMOIRE:
		_connus.clear()
	var texte: String = _chercher(source, 0)
	_connus[source] = texte
	return texte


func _chercher(source: String, profondeur: int) -> String:
	if _textes.has(source):
		return _textes[source].replace("%%", "%") if source.contains("%%") else _textes[source]
	if source.to_lower() == source.to_upper():
		return source.replace(" %", "%").replace(",", ".")
	var net: String = source.strip_edges()
	if net != source:
		return source.replace(net, _chercher(net, profondeur))
	if _sans_casse.has(source.to_lower()):
		var texte: String = _sans_casse[source.to_lower()]
		if source == source.to_upper():
			return texte.to_upper()
		return texte.to_lower() if source == source.to_lower() else texte
	if profondeur < PROFONDEUR:
		for modele: Dictionary in _modeles:
			if modele["poids"] < VAGUE and source.contains(ECART):
				return _par_morceaux(source, ECART, profondeur)
			if source.begins_with(modele["debut"]) and source.ends_with(modele["fin"]):
				var trouve: RegExMatch = (modele["forme"] as RegEx).search(source)
				if trouve != null:
					return _remplir(modele, trouve, profondeur + 1)
	if source.contains("\n"):
		return _par_morceaux(source, "\n", profondeur)
	if manquants.size() < MEMOIRE:
		manquants[source] = true
	return source


func _par_morceaux(source: String, entre: String, profondeur: int) -> String:
	return entre.join(Array(source.split(entre)).map(func(part: String) -> String: return _chercher(part, profondeur)))


func _remplir(modele: Dictionary, trouve: RegExMatch, profondeur: int) -> String:
	var texte: String = ""
	var morceaux: Array = modele["morceaux"]
	for morceau: Variant in morceaux:
		if morceau is String:
			texte += morceau
			continue
		var valeur: String = trouve.get_string(int(morceau))
		texte += "" if valeur == "" else _chercher(valeur, profondeur)
	return texte


static func _modele(source: String, cible: String) -> Dictionary:
	var trou: RegEx = RegEx.create_from_string("%%|%[+0-9.]*[dsf]|\\{(\\d+)\\}")
	var forme: String = ""
	var fixes: Array[String] = [""]
	var place: int = 0
	for m: RegExMatch in trou.search_all(source):
		var avant: String = source.substr(place, m.get_start() - place)
		place = m.get_end()
		fixes[-1] += avant
		forme += _tel_quel(avant)
		if m.get_string() == "%%":
			fixes[-1] += "%"
			forme += "%"
			continue
		fixes.append("")
		match m.get_string()[-1]:
			"d":
				forme += "([+-]?\\d+)"
			"f":
				forme += "([+-]?\\d+(?:[.,]\\d+)?)"
			_:
				forme += "(.*?)"
	fixes[-1] += source.substr(place)
	forme += _tel_quel(source.substr(place))
	var morceaux: Array = []
	var rang: int = 0
	place = 0
	for m: RegExMatch in trou.search_all(cible):
		morceaux.append(cible.substr(place, m.get_start() - place))
		place = m.get_end()
		if m.get_string() == "%%":
			morceaux.append("%")
		elif m.get_string(1) != "":
			morceaux.append(m.get_string(1).to_int())
		else:
			rang += 1
			morceaux.append(rang)
	morceaux.append(cible.substr(place))
	return {"debut": fixes[0], "fin": fixes[-1], "poids": "".join(fixes).length(), "morceaux": morceaux,
		"forme": RegEx.create_from_string("(?s)^" + forme + "$")}


static func _tel_quel(texte: String) -> String:
	var sortie: String = ""
	for lettre: String in texte:
		sortie += "\\" + lettre if lettre in "\\^$.|?*+()[]{}" else lettre
	return sortie
