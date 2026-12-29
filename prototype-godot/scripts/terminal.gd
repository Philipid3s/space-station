class_name Terminal
extends RefCounted
## Contenu du terminal du bureau, sans affichage : ses pages, la ligne choisie et ce que chaque ligne
## fait. Expliqué dans tests/simulation.md. L'image est dans EcranOs, le clavier dans TerminalVue.

enum Page { MESSAGES, ARRIMAGE, DRONES, COMMANDES, AMELIORATIONS, ADMINISTRATION, MODULES }

const TITRES: Array[String] = ["MESSAGES", "ARRIMAGE", "DRONES", "COMMANDES", "AMÉLIORATIONS", "ADMINISTRATION",
	"MODULES"]
## Alerte (voir Annonces) -> ce qu'affichent les écrans.
const ALERTES: Dictionary[String, String] = {
	"reacteur": "Réacteur arrêté", "secours": "Générateur de secours", "air": "Air irrespirable",
	"oxygene": "Oxygène bas", "eau": "Eau basse"}
## États d'un module sans courant.
const PANNES: Array[String] = ["COUPÉ", "ÉTEINT"]

var page: Page = Page.MESSAGES
## Réponse de la station à la dernière action.
var message: String = ""
## Vrai pendant qu'on règle la valeur de la ligne choisie : les touches de déplacement la changent.
var en_reglage: bool = false
var journal: Journal

var _simulation: Simulation
var _commandes: Commandes
var _ameliorations: Commandes
var _drone: Drone
var _arrimage: Arrimage
var _fuites: Fuites
var _noms: Dictionary[String, String]
## Pièce du terminal. Il ne peut pas couper son propre courant : rien ne permettrait de le rétablir.
var _piece: String
## Action de la ligne choisie. Elle suit la ligne quand la liste change.
var _choix: String = ""


func _init(simulation: Simulation, commandes: Commandes, ameliorations: Commandes, drone: Drone,
		arrimage: Arrimage, fuites: Fuites, notes: Journal, noms: Dictionary[String, String], piece: String) -> void:
	_simulation = simulation
	_commandes = commandes
	_ameliorations = ameliorations
	_drone = drone
	_arrimage = arrimage
	_fuites = fuites
	journal = notes
	_noms = noms
	_piece = piece


## Lignes de la page : « titre », « valeur », et « action », vide si la ligne ne fait qu'informer.
func lignes() -> Array[Dictionary]:
	match page:
		Page.ARRIMAGE:
			return _quai()
		Page.DRONES:
			return _vols()
		Page.COMMANDES:
			return _articles(_commandes, "Livraison", "commander:")
		Page.AMELIORATIONS:
			return _articles(_ameliorations, "Installation", "ameliorer:")
		Page.ADMINISTRATION:
			return _reglages()
		Page.MODULES:
			return _modules()
	return _messages()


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


## Passe à la page suivante (1) ou précédente (-1). Pendant un réglage, monte ou baisse la valeur.
func changer_page(sens: int) -> void:
	if en_reglage:
		_ajuster(sens)
		return
	page = posmod(page + sens, TITRES.size()) as Page
	_choix = ""
	message = ""


## Passe à l'action suivante (1) ou précédente (-1). Pendant un réglage, vers le haut monte la valeur.
func choisir(sens: int) -> void:
	if en_reglage:
		_ajuster(-sens)
		return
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
		"envoyer":
			return _repondre(_drone.envoyer(), "Drone parti, retour dans %d h" % int(_drone.duree_vol()),
				"Impossible : %s" % DroneVue.texte(_drone))
		"regler":
			en_reglage = not en_reglage
			return _repondre(true, "Changez la valeur, puis validez" if en_reglage
				else "Enregistré, pour les prochains vaisseaux")
		"commander":
			return _acheter(_commandes, cible)
		"ameliorer":
			return _acheter(_ameliorations, cible)
	return false


## Le joueur quitte l'écran : la valeur en cours de réglage est gardée.
func quitter() -> void:
	en_reglage = false
	message = ""


func credits() -> int:
	return floori(_simulation.reserves["argent"])


func alertes() -> PackedStringArray:
	return alertes_en_cours(_simulation, _fuites, _noms)


## Ce qui attend le joueur dans une page : un nombre de messages, « ! », ou texte vide.
func a_signaler(autre: Page) -> String:
	if autre == Page.MESSAGES and journal.non_lus > 0:
		return str(mini(journal.non_lus, 9))
	return "!" if autre == Page.ARRIMAGE and _arrimage.etat == Arrimage.Etat.APPEL else ""


## Ce qui ne va pas dans la station, en toutes lettres.
static func alertes_en_cours(simulation: Simulation, fuites: Fuites, noms: Dictionary[String, String]) -> PackedStringArray:
	var liste: PackedStringArray = []
	if fuites.piece != "":
		liste.append("Fuite : " + noms[fuites.piece])
	for alerte: String in Annonces.alertes(simulation):
		liste.append(ALERTES[alerte])
	return liste


func _repondre(fait: bool, reussite: String, refus: String = "") -> bool:
	message = reussite if fait else refus
	return fait


func _acheter(vendeur: Commandes, article: String) -> bool:
	var prix: int = int(vendeur.prix(article))
	var refus: String = _refus(vendeur, article)
	return _repondre(vendeur.passer(article), "Payé, %d crédits" % prix, refus)


func _ajuster(sens: int) -> void:
	var cible: String = _choix.get_slice(":", 1)
	var fait: bool = _arrimage.peut_changer_taxe(sens)
	if cible == "taxe":
		_arrimage.changer_taxe(sens)
	else:
		fait = _arrimage.changer_prix(cible, sens)
	_repondre(fait, "Changez la valeur, puis validez", "Pas plus loin")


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


func _messages() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for note: Dictionary in journal.messages:
		liste.append(_ligne(note["texte"], note["date"]))
	if liste.is_empty():
		liste.append(_ligne("Aucun message", "-"))
	return liste


func _modules() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for id: String in _simulation.pieces():
		var etat: String = "ok" if _simulation.est_alimente(id) else "ÉTEINT"
		if _simulation.module_coupe(id):
			etat = "COUPÉ"
		liste.append(_ligne(_noms[id], etat, "module:" + id))
	return liste


## Page d'arrimage : on n'y fait qu'autoriser ou refuser.
func _quai() -> Array[Dictionary]:
	match _arrimage.etat:
		Arrimage.Etat.APPEL:
			return [_ligne("Vaisseau", "%s appelle" % _arrimage.vaisseau),
				_ligne("Clients", "%d" % _arrimage.clients),
				_ligne("Taxe à payer", "%d cr" % int(_arrimage.taxe_due)),
				_ligne("Repart sans réponse", "dans %d h" % ceili(_arrimage.attente)),
				_ligne("Autoriser l'arrimage", "OUI", "accepter"),
				_ligne("Refuser l'arrimage", "NON", "refuser")]
		Arrimage.Etat.A_QUAI:
			return [_ligne("Vaisseau", "%s à quai" % _arrimage.vaisseau),
				_ligne("Clients", "%d" % _arrimage.clients),
				_ligne("Ventes", "%d cr" % int(_arrimage.ventes)),
				_ligne("Départ", "dans %d h" % ceili(_arrimage.attente))]
	return [_ligne("Vaisseau", "aucune demande")]


func _vols() -> Array[Dictionary]:
	return [_ligne("Drone", DroneVue.texte(_drone)),
		_ligne("Glace en réserve", "%d sur %d kg" % [floori(_simulation.reserves["glace"]), int(_simulation.capacite("glace"))]),
		_ligne("Glace par voyage", "%d kg" % int(_drone.cargaison())),
		_ligne("Envoyer vers les anneaux", "aller-retour %d h" % int(_drone.duree_vol()), "envoyer")]


## Ce que la station fait payer : la taxe, et le prix de chaque produit.
func _reglages() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [
		_ligne("Taxe d'arrimage", "%d cr" % int(_arrimage.taxe), "regler:taxe"),
		_ligne("   Vaisseaux attendus", "%s par jour" % ("%.1f" % _arrimage.frequence()).replace(".", ","))]
	for plat: String in _arrimage.prix:
		liste.append(_ligne("Prix : %s" % _simulation.description(plat)["nom"], "%d cr" % int(_arrimage.prix[plat]), "regler:" + plat))
		liste.append(_ligne("   Clients qui en achètent", "%d %%" % roundi(_arrimage.preneurs(_arrimage.prix, plat) * 100.0)))
	return liste


func _articles(vendeur: Commandes, attendue: String, action: String) -> Array[Dictionary]:
	var arrivee: String = "aucune"
	if vendeur.article != "":
		arrivee = "dans %d h" % ceili(vendeur.attente) if vendeur.attente > 0.0 else "à quai"
	var liste: Array[Dictionary] = [
		_ligne("Fournisseur", vendeur.fournisseur()),
		_ligne(attendue + " en cours", arrivee)]
	for nom: String in vendeur.articles():
		var machine: String = vendeur.fiche(nom).get("ameliore", "")
		if machine != "":
			liste.append(_ligne("%s, en place" % vendeur.fiche(nom)["nom"],
				"%d %%" % roundi(_simulation.niveau_machine(machine)["rendement"] * 100.0)))
		var prix: String = "au maximum" if vendeur.manque(nom) == "maximum" else "%d cr" % int(vendeur.prix(nom))
		liste.append(_ligne(vendeur.designation(nom), prix, action + nom))
	return liste


func _refus(vendeur: Commandes, article: String) -> String:
	match vendeur.manque(article):
		"maximum":
			return "Vous avez déjà le meilleur"
		"livraison":
			return "Une livraison est déjà en cours"
		"argent":
			return "Pas assez de crédits, il en faut %d" % int(vendeur.prix(article))
	return ""
