class_name Suivi
extends RefCounted
## Contenu des écrans de suivi du bureau et de la page Ressources du terminal, sans affichage. L'image est
## dans ImageSuivi et EcranOs, les alertes dans Moniteur.

var sujet: String

var _simulation: Simulation


## « sujet » : ressources, la liste de toutes les réserves, ou une jauge : courant, eau_propre, oxygene.
func _init(a_suivre: String, simulation: Simulation) -> void:
	sujet = a_suivre
	_simulation = simulation


func titre() -> String:
	return String(_simulation.description(sujet)["nom"] if sujet in ["eau_propre", "oxygene"] else sujet).to_upper()


## « titre », « valeur », « part » de 0 à 1 pour une barre, ou -1, et « grave » si c'est inquiétant.
## Une jauge n'a qu'une ligne : son titre est la quantité, sa valeur le pourcentage.
func lignes() -> Array[Dictionary]:
	match sujet:
		"ressources":
			return _ressources()
		"courant":
			var demande: float = _simulation.demande_totale()
			return [_jauge("%.0f sur %.0f kW" % [demande, _simulation.production], demande / maxf(_simulation.production, 1.0),
				demande > _simulation.production + Simulation.ARRONDI)]
	var part: float = _part(sujet)
	var quantite: String = "%d h d'air" % floori(_simulation.heures_d_air())
	if sujet != "oxygene":
		quantite = "%d sur %d %s" % [_simulation.reserves[sujet], _simulation.capacite(sujet), _simulation.description(sujet)["unite"]]
	return [_jauge(quantite, part, part < Annonces.RESERVE_BASSE)]


## L'oxygène se compte en heures d'air, comme partout ailleurs.
func _ressources() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for nom: String in _simulation.reserves:
		var fiche: Dictionary = _simulation.description(nom)
		if fiche.get("discret", false) and _simulation.reserves[nom] <= 0.0:
			continue
		var valeur: String = ("%.1f %s" % [_simulation.reserves[nom], fiche["unite"]]).replace(".", ",")
		if nom == "oxygene":
			valeur = "%d h d'air" % floori(_simulation.heures_d_air())
		elif nom == "argent":
			valeur = "%d %s" % [floori(_simulation.reserves[nom]), fiche["unite"]]
		var part: float = _part(nom) if fiche.has("capacite") else -1.0
		liste.append(_ligne(fiche["nom"], valeur, nom in ["eau_propre", "oxygene"] and part < Annonces.RESERVE_BASSE, part))
	return liste


func _part(ressource: String) -> float:
	return _simulation.reserves[ressource] / _simulation.capacite(ressource)


static func _jauge(quantite: String, part: float, grave: bool) -> Dictionary:
	var remplie: float = clampf(part, 0.0, 1.0)
	return _ligne(quantite, "%d %%" % roundi(remplie * 100.0), grave, remplie)


static func _ligne(nom: String, valeur: String, grave: bool = false, part: float = -1.0) -> Dictionary:
	return {"titre": nom, "valeur": valeur, "grave": grave, "part": part}
