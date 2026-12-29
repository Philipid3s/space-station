class_name Moniteur
extends RefCounted
## Contenu des écrans de surveillance du local technique, sans affichage : l'essentiel, en quelques lignes.
## L'image est dans EcranMoniteur.

const ELECTRICITE: String = "ÉLECTRICITÉ"
const EAU: String = "EAU ET OXYGÈNE"

var titre: String

var _simulation: Simulation
var _fuites: Fuites
var _noms: Dictionary[String, String]


## « noms » : identifiant de pièce -> nom affiché.
func _init(sujet: String, simulation: Simulation, fuites: Fuites, noms: Dictionary[String, String]) -> void:
	titre = sujet
	_simulation = simulation
	_fuites = fuites
	_noms = noms


## Du plus important au moins important : « titre », « valeur », « part » de 0 à 1 pour une barre, ou -1,
## et « grave » si c'est inquiétant.
func lignes() -> Array[Dictionary]:
	return _electricite() if titre == ELECTRICITE else _eau()


func _electricite() -> Array[Dictionary]:
	var demande: float = _simulation.demande()
	var produit: float = _simulation.production
	var eteintes: int = _simulation.pieces().filter(func(id: String) -> bool: return not _simulation.est_alimente(id)).size()
	return [
		_ligne("Réacteur", "en marche" if _simulation.reacteur_actif else "À L'ARRÊT", not _simulation.reacteur_actif),
		_ligne("Demandé / produit", "%.0f / %.0f kW" % [demande, produit], demande > produit + Simulation.ARRONDI,
			clampf(demande / maxf(produit, 1.0), 0.0, 1.0)),
		_ligne("Générateur de secours", "EN MARCHE" if _simulation.secours_actif else "en veille", _simulation.secours_actif),
		_ligne("Pièces sans courant", "%d" % eteintes if eteintes > 0 else "aucune", eteintes > 0)]


func _eau() -> Array[Dictionary]:
	var eau: float = _simulation.reserves["eau_propre"] / _simulation.capacite("eau_propre")
	var stock: float = _simulation.reserves["oxygene"] / _simulation.capacite("oxygene")
	return [
		_ligne("Eau propre", "%d / %d L" % [floori(_simulation.reserves["eau_propre"]), int(_simulation.capacite("eau_propre"))],
			eau < Annonces.RESERVE_BASSE, eau),
		_ligne("Oxygène stocké", "%d / %d h" % [floori(_simulation.heures_d_air()), floori(_simulation.heures_d_air_au_plus())],
			stock < Annonces.RESERVE_BASSE, stock),
		_ligne("Taux d'oxygène", "%.1f %%" % _simulation.taux_oxygene, _simulation.taux_oxygene < _simulation.taux_alerte()),
		_ligne("Fuite", "aucune" if _fuites.piece == "" else _noms[_fuites.piece], _fuites.piece != "")]


static func _ligne(nom: String, valeur: String, grave: bool, part: float = -1.0) -> Dictionary:
	return {"titre": nom, "valeur": valeur, "grave": grave, "part": part}
