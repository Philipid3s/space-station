class_name Terminal
extends Poste
## Contenu d'un terminal, sans affichage : ses pages, la ligne choisie et ce que chaque ligne fait. Celui
## du bureau a toutes les pages, ceux des étages n'en ont que deux. Expliqué dans tests/simulation.md.
## L'image est dans EcranOs, le clavier dans PosteVue.

enum Page { MESSAGES, ARRIMAGE, COMMANDES, AMELIORATIONS, ADMINISTRATION, MODULES }

const TITRES: Array[String] = ["MESSAGES", "ARRIMAGE", "COMMANDES", "AMÉLIORATIONS", "ADMINISTRATION", "MODULES"]
## Pages des terminaux d'étage.
const PAGES_ETAGE: Array[Page] = [Page.MESSAGES, Page.ARRIMAGE]
## Alerte (voir Annonces) -> ce qu'affichent les écrans.
const ALERTES: Dictionary[String, String] = {
	"reacteur": "Réacteur arrêté", "secours": "Générateur de secours", "air": "Air irrespirable",
	"taux": "Taux d'oxygène bas",
	"oxygene": "Oxygène bas", "eau": "Eau basse"}
## États d'un module sans courant.
const PANNES: Array[String] = ["COUPÉ", "ÉTEINT"]

var page: Page = Page.MESSAGES
## Pages de ce terminal, dans l'ordre de la barre.
var pages: Array[Page] = [Page.MESSAGES, Page.ARRIMAGE, Page.COMMANDES, Page.AMELIORATIONS, Page.ADMINISTRATION, Page.MODULES]
## Vrai pendant qu'on règle un tarif ou qu'on se déplace dans le plan : les touches de déplacement
## servent à cela, et Échap en sort.
var en_reglage: bool = false
var journal: Journal
var carte: CarteStation
## Pièce choisie dans le plan.
var module: String = PlanStation.COLONNE
## Article à améliorer -> son dessin.
var schemas: Dictionary[String, Schema] = {}

var _simulation: Simulation
var _commandes: Commandes
var _ameliorations: Commandes
var _plan: PlanStation
var _arrimage: Arrimage
var _fuites: Fuites
var _noms: Dictionary[String, String] = {}
## Pièce du terminal. Il ne peut pas couper son propre courant : rien ne permettrait de le rétablir.
var _piece: String


func _init(simulation: Simulation, commandes: Commandes, ameliorations: Commandes, arrimage: Arrimage,
		fuites: Fuites, notes: Journal, plan: PlanStation, piece: String, choisies: Array[Page] = []) -> void:
	_simulation = simulation
	_commandes = commandes
	_ameliorations = ameliorations
	_arrimage = arrimage
	_fuites = fuites
	journal = notes
	_plan = plan
	carte = CarteStation.new(plan)
	for nom: String in ameliorations.articles():
		schemas[nom] = Schema.new(ameliorations.fiche(nom)["schema"])
	for id: String in plan.pieces:
		_noms[id] = plan.pieces[id]["nom"]
	_piece = piece
	if not choisies.is_empty():
		pages = choisies
		page = pages[0]


func systeme() -> PackedStringArray:
	return ["KM-OS 2.1", "%d cr  %s" % [credits(), journal.date()]]


func titre() -> String:
	return TITRES[page]


func gestes() -> Dictionary[String, String]:
	if en_reglage and page == Page.MODULES:
		return {"cotes": "gauche, droite", "lignes": "haut, bas", "valider": "couper, rétablir", "echap": "sortir"}
	if en_reglage:
		return {"cotes": "baisser, monter", "lignes": "", "valider": "enregistrer", "echap": ""}
	return {"cotes": "programme", "lignes": "ligne", "valider": "valider", "echap": "quitter"}


func reglable() -> bool:
	return en_reglage


## Lignes de la page : « titre », « valeur », et « action », vide si la ligne ne fait qu'informer.
func lignes() -> Array[Dictionary]:
	match page:
		Page.ARRIMAGE:
			return _quai()
		Page.COMMANDES:
			return _articles(_commandes, "Livraison en cours", "commander:")
		Page.AMELIORATIONS:
			return _articles(_ameliorations, "Installation", "ameliorer:")
		Page.ADMINISTRATION:
			return _reglages()
		Page.MODULES:
			return _modules()
	return _messages()


## Passe à la page suivante (1) ou précédente (-1). Pendant un réglage, monte ou baisse la valeur ; dans
## le plan, va à la pièce de droite ou de gauche.
func changer(sens: int) -> void:
	if en_reglage:
		_ajuster(Vector2(sens, 0))
		return
	page = pages[posmod(pages.find(page) + sens, pages.size())]
	_choix = ""
	message = ""


## Passe à la ligne suivante (1) ou précédente (-1). Pendant un réglage, vers le haut monte la valeur ;
## dans le plan, va à la pièce du dessous ou du dessus.
func choisir(sens: int) -> void:
	if en_reglage:
		_ajuster(Vector2(0, sens))
	else:
		super(sens)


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
		"plan":
			en_reglage = true
			return _repondre(true, "Déplacez-vous de module en module")
		"regler":
			en_reglage = not en_reglage
			return _repondre(true, "Changez la valeur, puis validez" if en_reglage
				else "Enregistré, pour les prochains vaisseaux")
		"commander":
			return _acheter(_commandes, cible)
		"ameliorer":
			return _acheter(_ameliorations, cible)
	return false


## Échap finit d'abord le réglage, ou sort du plan.
func revenir() -> bool:
	if not en_reglage:
		return false
	if page == Page.MODULES:
		en_reglage = false
		message = ""
	else:
		valider()
	return true


## Le joueur quitte l'écran : la valeur en cours de réglage est gardée.
func quitter() -> void:
	super()
	en_reglage = false


func credits() -> int:
	return floori(_simulation.reserves["argent"])


func alertes() -> PackedStringArray:
	return alertes_en_cours(_simulation, _fuites, _noms)


## Ce qui attend le joueur dans une page : un nombre de messages, « ! », ou texte vide.
func a_signaler(autre: Page) -> String:
	if autre == Page.MESSAGES and journal.non_lus > 0:
		return str(mini(journal.non_lus, 9))
	return "!" if autre == Page.ARRIMAGE and _arrimage.etat == Arrimage.Etat.APPEL else ""


func module_allume(id: String) -> bool:
	return _simulation.est_alimente(id)


func piece_qui_fuit() -> String:
	return _fuites.piece


## Numéro peint sur une pièce, ou texte vide.
func numero(id: String) -> String:
	return _plan.pieces[id].get("numero", "")


## Ce qui ne va pas dans la station, en toutes lettres.
static func alertes_en_cours(simulation: Simulation, fuites: Fuites, noms: Dictionary[String, String]) -> PackedStringArray:
	var liste: PackedStringArray = []
	if fuites.piece != "":
		liste.append("Fuite : " + noms[fuites.piece])
	for alerte: String in Annonces.alertes(simulation):
		liste.append(ALERTES[alerte])
	return liste


## Machine choisie dans la page des améliorations, ou texte vide.
func article_choisi() -> String:
	return _choix.get_slice(":", 1) if page == Page.AMELIORATIONS and rang() >= 0 else ""


## Ce que l'amélioration choisie change, voir Commandes.gains.
func gains() -> Array[Dictionary]:
	return _ameliorations.gains(article_choisi())


func _acheter(vendeur: Commandes, article: String) -> bool:
	var prix: int = int(vendeur.prix(article))
	var refus: String = _refus(vendeur, article)
	return _repondre(vendeur.passer(article), "Payé, %d crédits" % prix, refus)


## « direction » : x vers la droite, y vers le bas.
func _ajuster(direction: Vector2) -> void:
	if page == Page.MODULES:
		module = carte.voisin(module, direction)
		message = ""
		return
	var sens: float = direction.x - direction.y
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


func _messages() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for note: Dictionary in journal.messages:
		liste.append(_ligne(note["texte"], note["date"]))
	if liste.is_empty():
		liste.append(_ligne("Aucun message", "-"))
	return liste


## Fiche de la pièce choisie dans le plan.
func _modules() -> Array[Dictionary]:
	var coupee: bool = _simulation.module_coupe(module)
	var etat: String = "ok" if _simulation.est_alimente(module) else "ÉTEINT"
	var etage: String = "tous" if module == PlanStation.COLONNE else "%d" % _plan.numero_niveau(module)
	return [_ligne("Module", _noms[module]), _ligne("Étage", etage),
		_ligne("État", "COUPÉ" if coupee else etat),
		_ligne("Courant", "%.0f kW" % _simulation.puissance(module)),
		_ligne("Naviguer", "plan", "plan") if not en_reglage
			else _ligne("Rétablir" if coupee else "Couper", "courant", "module:" + module)]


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
				_ligne("Attendent au portail", "%d" % _arrimage.visiteurs.size()),
				_ligne("Ventes", "%d cr" % int(_arrimage.ventes)),
				_ligne("Départ", "dans %d h" % ceili(_arrimage.attente))]
	return [_ligne("Vaisseau", "aucune demande")]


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
		_ligne(attendue, arrivee)]
	for nom: String in vendeur.articles():
		var prix: String = "au maximum" if vendeur.manque(nom) == "maximum" else "%d cr" % int(vendeur.prix(nom))
		liste.append(_ligne(vendeur.designation(nom), prix, action + nom))
	return liste


func _refus(vendeur: Commandes, article: String) -> String:
	match vendeur.manque(article):
		"maximum":
			return "Déjà au maximum"
		"livraison":
			return "Une livraison est déjà en cours"
		"argent":
			return "Pas assez de crédits, il en faut %d" % int(vendeur.prix(article))
	return ""
