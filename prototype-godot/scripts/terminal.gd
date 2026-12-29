class_name Terminal
extends RefCounted
## Contenu du terminal du bureau, sans affichage : ses pages, la ligne choisie et ce que chaque ligne
## fait. Expliqué dans tests/simulation.md. L'écran et le clavier sont dans TerminalVue.

enum Page { STATION, MODULES, ARRIMAGE, COMMANDES }

const TITRES: Array[String] = ["STATION", "MODULES", "ARRIMAGE", "COMMANDES"]
## Alerte (voir Annonces) -> ce qu'affichent les écrans.
const ALERTES: Dictionary[String, String] = {
	"reacteur": "Réacteur arrêté", "secours": "Générateur de secours", "air": "Air irrespirable",
	"oxygene": "Oxygène bas", "eau": "Eau basse"}

var page: Page = Page.STATION
## Réponse de la station à la dernière action.
var message: String = ""

var _simulation: Simulation
var _commandes: Commandes
var _arrimage: Arrimage
var _fuites: Fuites
var _noms: Dictionary[String, String]
## Pièce du terminal. Il ne peut pas couper son propre courant : rien ne permettrait de le rétablir.
var _piece: String
## Action de la ligne choisie. Elle suit la ligne quand la liste change.
var _choix: String = ""


func _init(simulation: Simulation, commandes: Commandes, arrimage: Arrimage, fuites: Fuites,
		noms: Dictionary[String, String], piece: String) -> void:
	_simulation = simulation
	_commandes = commandes
	_arrimage = arrimage
	_fuites = fuites
	_noms = noms
	_piece = piece


## Lignes de la page : « titre », « valeur », et « action », vide si la ligne ne fait qu'informer.
## Une valeur n'est jamais vide : Label3D avale les lignes blanches, et les suivantes se décaleraient.
func lignes() -> Array[Dictionary]:
	match page:
		Page.MODULES:
			return _modules()
		Page.ARRIMAGE:
			return _quai()
		Page.COMMANDES:
			return _articles()
	return _resume()


## Rang de la ligne choisie, ou -1 si la page ne propose rien.
func rang() -> int:
	var liste: Array[Dictionary] = lignes()
	var premier: int = -1
	for i: int in liste.size():
		if liste[i]["action"] == "":
			continue
		if liste[i]["action"] == _choix:
			return i
		if premier < 0:
			premier = i
	if premier >= 0:
		_choix = liste[premier]["action"]
	return premier


## Passe à la page suivante (1) ou précédente (-1).
func changer_page(sens: int) -> void:
	page = posmod(page + sens, TITRES.size()) as Page
	_choix = ""
	message = ""


## Passe à l'action suivante (1) ou précédente (-1).
func choisir(sens: int) -> void:
	var actuel: int = rang()
	if actuel < 0:
		return
	var liste: Array[Dictionary] = lignes()
	for pas: int in liste.size():
		actuel = posmod(actuel + sens, liste.size())
		if liste[actuel]["action"] != "":
			_choix = liste[actuel]["action"]
			message = ""
			return


## Fait ce que dit la ligne choisie. Renvoie faux si ce n'est pas possible ; « message » dit pourquoi.
func valider() -> bool:
	if rang() < 0:
		return false
	var cible: String = _choix.get_slice(":", 1)
	match _choix.get_slice(":", 0):
		"module":
			return _basculer(cible)
		"accepter":
			var taxe: int = int(_arrimage.taxe_due)
			return _repondre(_arrimage.accepter(), "%s autorisé, %d crédits reçus" % [_arrimage.vaisseau, taxe])
		"refuser":
			return _repondre(_arrimage.refuser(), "%s refusé" % _arrimage.vaisseau)
		"monter", "baisser":
			var sens: float = 1.0 if _choix == "monter" else -1.0
			var possible: bool = _arrimage.peut_changer_taxe(sens)
			_arrimage.changer_taxe(sens)
			return _repondre(possible, "Taxe des prochains vaisseaux : %d crédits" % int(_arrimage.taxe),
				"La taxe ne peut pas aller plus loin")
		"commander":
			var prix: int = int(_commandes.prix(cible))
			var refus: String = _refus(cible)
			return _repondre(_commandes.passer(cible), "Commande payée, %d crédits" % prix, refus)
	return false


func _repondre(fait: bool, reussite: String, refus: String = "") -> bool:
	message = reussite if fait else refus
	return fait


func _basculer(id: String) -> bool:
	if id == _piece:
		return _repondre(false, "", "Ce terminal s'éteindrait : coupez au tableau de l'étage")
	if _simulation.module_coupe(id):
		_simulation.retablir_module(id)
		return _repondre(true, ("%s : courant rétabli" if _simulation.est_alimente(id)
			else "%s : rétabli, mais le courant manque") % _noms[id])
	_simulation.couper_module(id)
	return _repondre(true, "%s : courant coupé" % _noms[id])


static func _ligne(titre: String, valeur: String, action: String = "") -> Dictionary:
	return {"titre": titre, "valeur": valeur, "action": action}


func _resume() -> Array[Dictionary]:
	var pieces: Array[String] = _simulation.pieces()
	var eteintes: int = pieces.filter(func(id: String) -> bool: return not _simulation.est_alimente(id)).size()
	var liste: Array[Dictionary] = [
		_ligne("Crédits", "%d" % floori(_simulation.reserves["argent"])),
		_ligne("Courant", "%.0f / %.0f kW" % [_simulation.demande(), _simulation.production]),
		_ligne("Modules éteints", "%d sur %d" % [eteintes, pieces.size()]),
		_ligne("Eau propre", "%d L" % floori(_simulation.reserves["eau_propre"])),
		_ligne("Air restant", "%d h" % floori(_simulation.heures_d_air())),
		_ligne("Vaisseau", _etat_quai()),
		_ligne("Livraison", _livraison())]
	var alertes: PackedStringArray = alertes_en_cours(_simulation, _fuites, _noms)
	for alerte: String in alertes:
		liste.append(_ligne("ALERTE", alerte))
	if alertes.is_empty():
		liste.append(_ligne("Alertes", "aucune"))
	return liste


## Ce qui ne va pas dans la station, en toutes lettres.
static func alertes_en_cours(simulation: Simulation, fuites: Fuites, noms: Dictionary[String, String]) -> PackedStringArray:
	var liste: PackedStringArray = []
	if fuites.piece != "":
		liste.append("Fuite : " + noms[fuites.piece])
	for alerte: String in Annonces.alertes(simulation):
		liste.append(ALERTES[alerte])
	return liste


func _modules() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for id: String in _simulation.pieces():
		var etat: String = "ok" if _simulation.est_alimente(id) else "ÉTEINT"
		if _simulation.module_coupe(id):
			etat = "COUPÉ"
		liste.append(_ligne(_noms[id], etat, "module:" + id))
	return liste


func _etat_quai() -> String:
	match _arrimage.etat:
		Arrimage.Etat.APPEL:
			return "%s appelle" % _arrimage.vaisseau
		Arrimage.Etat.A_QUAI:
			return "%s à quai" % _arrimage.vaisseau
	return "aucun"


func _quai() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [_ligne("Vaisseau", _etat_quai())]
	if _arrimage.etat == Arrimage.Etat.APPEL:
		liste.append(_ligne("Clients", "%d" % _arrimage.clients))
		liste.append(_ligne("Repart sans réponse", "dans %d h" % ceili(_arrimage.attente)))
		liste.append(_ligne("Autoriser", "taxe %d cr" % int(_arrimage.taxe_due), "accepter"))
		liste.append(_ligne("Refuser", "sans taxe", "refuser"))
	else:
		if _arrimage.etat == Arrimage.Etat.A_QUAI:
			liste.append(_ligne("Clients", "%d" % _arrimage.clients))
			liste.append(_ligne("Départ", "dans %d h" % ceili(_arrimage.attente)))
		liste.append(_ligne("Ventes", "%d cr" % int(_arrimage.ventes)))
	liste.append(_ligne("Taxe des prochains", "%d cr" % int(_arrimage.taxe)))
	liste.append(_ligne("Monter la taxe", "+ %d cr" % int(_arrimage.pas_de_taxe()), "monter"))
	liste.append(_ligne("Baisser la taxe", "- %d cr" % int(_arrimage.pas_de_taxe()), "baisser"))
	return liste


func _livraison() -> String:
	if _commandes.article == "":
		return "aucune"
	return "dans %d h" % ceili(_commandes.attente) if _commandes.attente > 0.0 else "à quai"


func _articles() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [
		_ligne("Fournisseur", _commandes.fournisseur()),
		_ligne("Crédits", "%d" % floori(_simulation.reserves["argent"])),
		_ligne("Livraison", _livraison())]
	for nom: String in _commandes.articles():
		var prix: String = "au maximum" if _commandes.manque(nom) == "maximum" else "%d cr" % int(_commandes.prix(nom))
		liste.append(_ligne(_commandes.designation(nom), prix, "commander:" + nom))
	return liste


func _refus(article: String) -> String:
	match _commandes.manque(article):
		"maximum":
			return "Vous avez déjà le meilleur"
		"livraison":
			return "Une livraison est déjà en cours"
		"argent":
			return "Pas assez de crédits, il en faut %d" % int(_commandes.prix(article))
	return ""
