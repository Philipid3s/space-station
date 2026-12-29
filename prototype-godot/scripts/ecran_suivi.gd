class_name EcranSuivi
extends Node3D
## Écran du bureau ou du local technique : affiche un sujet de la station, en lecture seule.
##
## Enfants attendus : Titres et Valeurs (Label3D). La gestion au clavier arrive à l'étape 4.

const PERIODE: float = 0.5
## Un écran des cultures suit une rangée : les cuves 1 à 3 pour l'écran 1, 4 à 6 pour l'écran 2.
const CUVES_PAR_ECRAN: int = 3
## Alerte (voir Annonces) -> ce qu'affiche l'écran.
const ALERTES: Dictionary[String, String] = {
	"reacteur": "Réacteur arrêté", "secours": "Générateur de secours", "air": "Air irrespirable", "oxygene": "Oxygène bas", "eau": "Eau basse"}

## ressources, reacteur, electricite, eau, modules, alertes, arrimage, commandes, cultures ou camera.
@export var sujet: String = "ressources"
@export var numero: int = 1
## Vrai si l'écran reste allumé quand sa pièce n'a plus de courant.
@export var sur_pile: bool = false

## Cuves suivies par l'écran des cultures.
var bacs: Array[BacVue] = []

var _simulation: Simulation
var _fuites: Fuites
var _commandes: Commandes
var _arrimage: Arrimage
var _noms: Dictionary[String, String] = {}
var _attente: float = 0.0

@onready var _titres: Label3D = $Titres
@onready var _valeurs: Label3D = $Valeurs


## « noms » : identifiant de pièce -> nom affiché.
func relier(simulation: Simulation, noms: Dictionary[String, String], fuites: Fuites,
		commandes: Commandes, arrimage: Arrimage) -> void:
	_arrimage = arrimage
	_commandes = commandes
	_simulation = simulation
	_fuites = fuites
	_noms = noms
	_afficher()


func _process(delta: float) -> void:
	_attente -= delta
	if _simulation != null and _attente <= 0.0:
		_attente = PERIODE
		_afficher()


func _afficher() -> void:
	var titres: PackedStringArray = [sujet.to_upper()]
	var valeurs: PackedStringArray = [""]
	match sujet:
		"ressources":
			for nom: String in _simulation.reserves:
				titres.append(_simulation.description(nom)["nom"])
				valeurs.append("%.1f %s" % [_simulation.reserves[nom], _simulation.description(nom)["unite"]])
		"reacteur":
			titres = ["RÉACTEUR", "État", "Produit", "Demande", "Secours"]
			valeurs.append_array(["marche" if _simulation.reacteur_actif else "ARRÊT",
				"%.1f kW" % _simulation.production, "%.1f kW" % _simulation.demande(),
				"MARCHE" if _simulation.secours_actif else "veille"])
		"electricite":
			var pieces: Array[String] = _simulation.pieces()
			var eteintes: int = pieces.filter(func(id: String) -> bool: return not _simulation.est_alimente(id)).size()
			titres = ["ÉLECTRICITÉ", "Réacteur", "Produit", "Demande", "Disponible", "Secours", "Pièces éteintes"]
			valeurs.append_array(["marche" if _simulation.reacteur_actif else "ARRÊT",
				"%.1f kW" % _simulation.production, "%.1f kW" % _simulation.demande(),
				"%.1f kW" % maxf(0.0, _simulation.production - _simulation.demande()),
				"MARCHE" if _simulation.secours_actif else "veille", "%d sur %d" % [eteintes, pieces.size()]])
		"eau":
			titres = ["EAU ET OXYGÈNE", "Eau propre", "Eau usée", "Recyclage", "Fuite", "Livraison", "Oxygène", "Air restant"]
			valeurs.append_array([_niveau("eau_propre", "%d / %d %s"), _niveau("eau_usee", "%d / %d %s"),
				"%d %%" % roundi(_simulation.niveau_machine("filtration")["rendement"] * 100.0),
				"aucune" if _fuites.piece == "" else _noms[_fuites.piece], _livraison(),
				_niveau("oxygene", "%.1f / %.1f %s"), "%d h" % floori(_simulation.heures_d_air())])
		"modules":
			for id: String in _simulation.pieces():
				titres.append(_noms[id])
				valeurs.append("ok" if _simulation.est_alimente(id) else "ÉTEINT")
		"alertes":
			titres.append_array(_alertes())
		"arrimage":
			titres.append_array(["Taxe", "Vaisseau", "Clients", "Ventes", "Attente" if _arrimage.etat == Arrimage.Etat.APPEL else "Départ"])
			valeurs.append("%d cr" % int(_arrimage.taxe))
			if _arrimage.etat == Arrimage.Etat.LIBRE:
				titres[-1] = ""
				valeurs.append_array(["aucun", "-", "%d cr" % int(_arrimage.ventes)])
				titres[4] = "Dernières ventes"
			else:
				titres.insert(3, "Taxe due")
				valeurs.append_array([_arrimage.vaisseau, "%d cr" % int(_arrimage.taxe_due), "%d" % _arrimage.clients, "%d cr" % int(_arrimage.ventes),
					"%d h" % ceili(_arrimage.attente)])
		"commandes":
			var eau: Dictionary = _commandes.fiche("eau")
			titres = [_commandes.fournisseur().to_upper(), "Crédits",
				"%s, %d L" % [eau["nom"], int(eau["quantite"])], "Recycleur", "Livraison"]
			valeurs.append_array(["%d cr" % floori(_simulation.reserves["argent"]), "%d cr" % int(eau["prix"]),
				"au maximum", _livraison()])
			var suivant: Dictionary = _simulation.niveau_machine("filtration", 1)
			if not suivant.is_empty():
				titres[3] = "Recycleur %d %%" % roundi(suivant["rendement"] * 100.0)
				valeurs[3] = "%d cr" % int(suivant["prix"])
		"cultures":
			titres = ["CUVES %d À %d" % [(numero - 1) * CUVES_PAR_ECRAN + 1, numero * CUVES_PAR_ECRAN]]
			for bac: BacVue in bacs:
				titres.append("Cuve %d" % (bac.numero + 1))
				valeurs.append(_pousse(bac.logique))
		"camera":
			titres = ["CAMÉRA %d" % numero, "Signal absent"]
	_titres.text = "\n".join(titres)
	_valeurs.text = "\n".join(valeurs)


## Quantité en réserve, capacité et unité.
func _niveau(ressource: String, format: String) -> String:
	return format % [_simulation.reserves[ressource], _simulation.capacite(ressource),
		_simulation.description(ressource)["unite"]]


func _pousse(bac: BacAlgues) -> String:
	var part: String = "%d %%" % floori(bac.pousse * 100.0)
	match bac.etat():
		BacAlgues.Etat.MUR:
			return "MÛRE"
		BacAlgues.Etat.SANS_EAU:
			return part + ", sans eau"
		BacAlgues.Etat.SANS_COURANT:
			return part + ", sans courant"
	return part


func _livraison() -> String:
	if _commandes.article == "":
		return "aucune"
	return "dans %d h" % ceili(_commandes.attente) if _commandes.attente > 0.0 else "à quai"


func _alertes() -> PackedStringArray:
	var liste: PackedStringArray = []
	if _fuites.piece != "":
		liste.append_array(["Fuite d'eau :", _noms[_fuites.piece]])
	for alerte: String in Annonces.alertes(_simulation):
		liste.append(ALERTES[alerte])
	if liste.is_empty():
		liste.append("Aucune")
	return liste
