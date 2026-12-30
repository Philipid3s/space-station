class_name Chantier
extends RefCounted
## Règles de l'achat de modules, sans affichage. Expliquées dans tests/simulation.md, chiffrées dans
## data/simulation.json (« extensions »). Un seul chantier à la fois.

## Le module est arrivé et branché : cette pièce est nouvelle.
signal pose(id: String)

## Pièce en chantier, comme dans data/station.json, ou vide.
var piece: Dictionary = {}
## Heures de la station avant la pose.
var attente: float = 0.0
## Heures de la station entre l'achat et la pose.
var delai: float

var _regles: Dictionary
var _simulation: Simulation
var _plan: PlanStation
## Niveau -> emplacements libres, gardés jusqu'au prochain changement.
var _libres: Dictionary[String, Array] = {}


func _init(regles: Dictionary, simulation: Simulation, plan: PlanStation) -> void:
	_regles = regles
	_simulation = simulation
	_plan = plan
	delai = regles["delai"]


## Types de modules à vendre.
func articles() -> Array:
	return _regles["articles"].keys()


func nom(type: String) -> String:
	return _plan.definitions[type]["nom"]


func prix(type: String) -> float:
	return _regles["articles"][type]["prix"]


## Ce que le module apporte et ce qu'il coûte en courant : « titre » et « valeur ».
func apports(type: String) -> Array[Dictionary]:
	var fiche: Dictionary = _simulation.fiche_module(type)
	var liste: Array[Dictionary] = []
	if fiche.has("production"):
		liste.append({"titre": "Produit", "valeur": "+%d kW" % int(fiche["production"])})
	for ressource: String in fiche.get("cuves", {}):
		var reserve: Dictionary = _simulation.description(ressource)
		liste.append({"titre": reserve["nom"], "valeur": "+%d %s" % [int(fiche["cuves"][ressource]), reserve["unite"]]})
	if _regles["articles"].has(type) and _regles["articles"][type].has("contenu"):
		liste.append({"titre": "Contient", "valeur": _regles["articles"][type]["contenu"]})
	return liste


## Raccords libres d'un niveau où au moins un module tient : « sur » et « raccord », en tournant dans le
## sens des aiguilles d'une montre, vu de dessus.
func emplacements(niveau: String) -> Array:
	if not _libres.has(niveau):
		var liste: Array = []
		for hote: String in _plan.pieces:
			var raccords: Dictionary[String, Transform3D] = PlanStation.raccords(_plan.pieces[hote])
			for raccord: String in raccords:
				var ici: String = raccord.get_slice("_", 0) if hote == PlanStation.COLONNE else _plan.niveaux[hote]
				var place: Dictionary = {"sur": hote, "raccord": raccord}
				if ici == niveau and not _en_travaux(place) and articles().any(func(type: String) -> bool: return tient(type, place)):
					var ou: Vector3 = _plan.poses[hote] * raccords[raccord].origin
					place["angle"] = fposmod(atan2(ou.x, -ou.z) + 0.01, TAU)
					place["distance"] = Vector2(ou.x, ou.z).length()
					liste.append(place)
		liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a["angle"] < b["angle"] if absf(a["angle"] - b["angle"]) > 0.01 else a["distance"] < b["distance"])
		_libres[niveau] = liste
	return _libres[niveau]


func tient(type: String, place: Dictionary) -> bool:
	return _plan.essayer(_piece(type, place))["probleme"] == ""


## Place que prendrait ce module, vue de dessus.
func contour(type: String, place: Dictionary) -> PackedVector2Array:
	return _plan.essayer(_piece(type, place)).get("contour", PackedVector2Array())


## Le premier module à vendre qui tient là.
func plus_simple(place: Dictionary) -> String:
	for type: String in articles():
		if tient(type, place):
			return type
	return articles()[0]


## Ce qui empêche d'acheter : « chantier », « unique » pour un module qu'on n'a qu'une fois, « place »,
## « argent », ou texte vide si c'est possible.
func manque(type: String, place: Dictionary) -> String:
	if not piece.is_empty():
		return "chantier"
	if _regles["articles"][type].get("unique", false) and _simulation.possede(type):
		return "unique"
	if place.is_empty() or not tient(type, place):
		return "place"
	return "argent" if _simulation.reserves["argent"] < prix(type) else ""


## Paie et lance le chantier. Renvoie faux si ce n'est pas possible.
func acheter(type: String, place: Dictionary) -> bool:
	if manque(type, place) != "":
		return false
	_simulation.prelever("argent", prix(type))
	piece = _piece(type, place)
	attente = delai
	_libres.clear()
	return true


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	if piece.is_empty():
		return
	attente -= _simulation.heures(delta)
	if attente > 0.0:
		return
	var posee: Dictionary = piece
	piece = {}
	attente = 0.0
	_libres.clear()
	var probleme: String = _plan.brancher(posee)
	if probleme != "":
		push_error("Chantier : " + probleme)
		return
	_simulation.ajouter_module(posee["id"], posee["module"], _plan.niveaux[posee["id"]])
	pose.emit(posee["id"])


## Pose tout de suite le module en chantier, s'il y en a un. Pour les essais.
func finir() -> void:
	attente = 0.0
	avancer(0.0)


func _en_travaux(place: Dictionary) -> bool:
	return not piece.is_empty() and piece["sur"] == place["sur"] and piece["raccord"] == place["raccord"]


## Le deuxième module d'une sorte s'appelle « Culture 2 ».
func _piece(type: String, place: Dictionary) -> Dictionary:
	var rang: int = _plan.types.values().count(type) + 1
	return {"id": "%s_%d" % [type, rang], "module": type, "sur": place["sur"], "raccord": place["raccord"],
		"orientation": "entree", "nom": nom(type) if rang == 1 else "%s %d" % [nom(type), rang],
		"numero": _plan.prochain_numero()}
