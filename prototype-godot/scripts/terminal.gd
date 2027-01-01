class_name Terminal
extends Poste
## Contenu d'un terminal, sans affichage : ses pages, la ligne choisie et ce que chaque ligne fait. Celui
## du bureau a toutes les pages, ceux des étages n'en ont que deux. Expliqué dans tests/simulation.md.
## L'image est dans EcranOs, le clavier dans PosteVue.

enum Page { MESSAGES, ARRIMAGE, RESSOURCES, COMMANDES, ADMINISTRATION, STATION }

const TITRES: Array[String] = ["MESSAGES", "ARRIMAGE", "RESSOURCES", "COMMANDES", "ADMINISTRATION", "STATION"]
## Pages des terminaux d'étage.
const PAGES_ETAGE: Array[Page] = [Page.MESSAGES, Page.ARRIMAGE]
## Alerte (voir Annonces) -> ce qu'affichent les écrans.
const ALERTES: Dictionary[String, String] = {
	"intrus_0": "Intrus au niveau 0", "intrus_1": "Intrus au niveau 1", "intrus_2": "Intrus au niveau 2",
	"sante": "Vous êtes blessé",
	"reacteur": "Réacteur arrêté", "ralenti": "Réacteur au ralenti", "secours": "Générateur de secours", "air": "Air irrespirable",
	"taux": "Taux d'oxygène bas",
	"oxygene": "Oxygène bas", "eau": "Eau basse",
	"uranium": "Uranium bas", "dechets": "Trop de déchets"}
## Ce qui peut manquer à une pièce, voir defauts().
const SAS: String = "sas"
const AIR: String = "air"
const COURANT: String = "courant"
## Troisième sous-menu d'un module, avec COURANT et AIR.
const AMELIORATIONS: String = "ameliorations"
## Valeurs écrites en rouge.
const PANNES: Array[String] = ["COUPÉ", "ÉTEINT", "À SOUDER", "TROP GRAND", "FERMÉS", "DÉTECTÉ"]

var page: Page = Page.MESSAGES
## Pages de ce terminal, dans l'ordre de la barre.
var pages: Array[Page] = [Page.MESSAGES, Page.ARRIMAGE, Page.RESSOURCES, Page.COMMANDES, Page.ADMINISTRATION, Page.STATION]
## Vrai pendant qu'on règle un tarif : les touches de déplacement servent à cela, et Échap en sort.
var en_reglage: bool = false
## Dans Station : 0 devant la page, 1 quand on se déplace dans l'étage, 2 quand on a ouvert un module ou une
## place libre, 3 dans un sous-menu du module. Échap remonte d'un cran.
var profondeur: int = 0
var journal: Journal
var carte: CarteStation
## Pièce choisie dans l'étage, ou texte vide si c'est une place libre.
var module: String = PlanStation.COLONNE
## Sous-menu ouvert : COURANT, AIR ou AMELIORATIONS.
var sous_menu: String = ""
## Niveau de la colonne montré par la page Station.
var etage: String
## Article à améliorer -> son dessin.
var schemas: Dictionary[String, Schema] = {}
## Les sas et l'air de chaque module, et le blob : reliés par la station, absents des essais.
var isolement: Isolement = null
var intrus: Intrus = null

var _simulation: Simulation
var _commandes: Commandes
var _ameliorations: Commandes
var _chantier: Chantier
var _plan: PlanStation
var _arrimage: Arrimage
var _fuites: Fuites
var _noms: Dictionary[String, String]
## Pièce du terminal. Il ne peut pas couper son propre courant : rien ne permettrait de le rétablir.
var _piece: String
## Rang de l'emplacement choisi à cet étage.
var _place: int = 0


func _init(simulation: Simulation, commandes: Commandes, ameliorations: Commandes, chantier: Chantier, arrimage: Arrimage,
		fuites: Fuites, notes: Journal, plan: PlanStation, piece: String, choisies: Array[Page] = []) -> void:
	_simulation = simulation
	_commandes = commandes
	_ameliorations = ameliorations
	_chantier = chantier
	_arrimage = arrimage
	_fuites = fuites
	journal = notes
	_plan = plan
	_refaire_la_carte("")
	chantier.pose.connect(_refaire_la_carte)
	etage = plan.niveaux.get(piece, (plan.pieces[PlanStation.COLONNE]["niveaux"] as Dictionary).keys()[0])
	for nom: String in ameliorations.articles():
		schemas[nom] = Schema.new(ameliorations.fiche(nom)["schema"])
	_noms = plan.noms
	_piece = piece
	if not choisies.is_empty():
		pages = choisies
		page = pages[0]


func _refaire_la_carte(_nouvelle: String) -> void:
	carte = CarteStation.new(_plan)
	_recaler()


## Revient à la première place libre, ou à la colonne s'il n'y en a plus à cet étage.
func _recaler() -> void:
	_place = 0
	if module == "" and _chantier.emplacements(etage).is_empty():
		module = PlanStation.COLONNE


func systeme() -> PackedStringArray:
	return ["KM-OS 2.1", "%d cr  %s" % [credits(), journal.date()]]


func titre() -> String:
	return TITRES[page]


func gestes() -> Dictionary[String, String]:
	if profondeur == 3:
		return {"cotes": "", "lignes": "ligne", "valider": "valider", "echap": "retour au module"}
	if profondeur == 2:
		return {"cotes": "", "lignes": "ligne", "valider": "valider", "echap": "retour au plan"}
	if profondeur == 1:
		return {"cotes": "module", "lignes": "niveau", "valider": "ouvrir", "echap": "sortir"}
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
		Page.RESSOURCES:
			return _reserves()
		Page.COMMANDES:
			return _articles()
		Page.STATION:
			return _station()
		Page.ADMINISTRATION:
			return _reglages()
	return _messages()


## Passe à la page suivante (1) ou précédente (-1). Pendant un réglage, monte ou baisse la valeur ; dans
## un plan, va à la pièce ou à l'emplacement d'à côté.
func changer(sens: int) -> void:
	if en_reglage:
		_ajuster(sens)
		return
	if profondeur > 0:
		if profondeur == 1:
			_naviguer(Vector2(sens, 0))
		return
	page = pages[posmod(pages.find(page) + sens, pages.size())]
	_choix = ""
	message = ""


## Passe à la ligne suivante (1) ou précédente (-1). Pendant un réglage, vers le haut monte la valeur ;
## dans un plan, va à la pièce ou à l'étage du dessous ou du dessus.
func choisir(sens: int) -> void:
	if en_reglage:
		_ajuster(-sens)
	elif profondeur == 1:
		_naviguer(Vector2(0, sens))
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
		"sas":
			return _isoler(cible, isolement.basculer_sas(cible))
		"air":
			return _isoler(cible, isolement.basculer_air(cible))
		"accepter":
			var taxe: int = int(_arrimage.taxe_due)
			return _repondre(_arrimage.accepter(), "%s autorisé, %d crédits reçus" % [_arrimage.vaisseau, taxe])
		"refuser":
			return _repondre(_arrimage.refuser(), "%s refusé" % _arrimage.vaisseau)
		"plan":
			profondeur = 1
			return _repondre(true, "Choisissez un module ou une place libre")
		"ouvrir":
			profondeur = 2
			return _repondre(true, "")
		"menu":
			profondeur = 3
			sous_menu = cible
			return _repondre(true, "")
		"batir":
			return _batir(cible)
		"regler":
			en_reglage = not en_reglage
			return _repondre(true, "Changez la valeur, puis validez" if en_reglage
				else "Enregistré, pour les prochains vaisseaux")
		"commander":
			return _acheter(_commandes, cible)
		"ameliorer":
			return _acheter(_ameliorations, cible)
	return false


## Échap finit d'abord le réglage, ou remonte d'un cran dans le plan.
func revenir() -> bool:
	if en_reglage:
		valider()
		return true
	if profondeur == 0:
		return false
	profondeur -= 1
	message = ""
	if profondeur == 2:
		_choix = "menu:" + sous_menu
	return true


## Le joueur quitte l'écran : la valeur en cours de réglage est gardée.
func quitter() -> void:
	super()
	en_reglage = false
	profondeur = 0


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


## Ce qui ne va pas dans une pièce : sas fermés, oxygène coupé ou trop bas, plus de courant.
func defauts(id: String) -> Array[String]:
	var liste: Array[String] = []
	if isolement != null and isolement.fermee(id):
		liste.append(SAS)
	if (isolement != null and isolement.air_coupe(id)) or _taux(id) < _simulation.taux_alerte():
		liste.append(AIR)
	if not module_allume(id):
		liste.append(COURANT)
	return liste


## Vrai si la pièce fuit, brûle, est en panne ou si le blob y est.
func en_danger(id: String) -> bool:
	return id in [piece_qui_fuit(), piece_envahie(), _simulation.incendie, _simulation.panne]


func _taux(id: String) -> float:
	return isolement.taux(id) if isolement != null else _simulation.taux_oxygene


func piece_qui_fuit() -> String:
	return _fuites.piece


func piece_envahie() -> String:
	return intrus.piece if intrus != null else ""


## Numéro peint sur une pièce, ou texte vide.
func numero(id: String) -> String:
	return _plan.pieces[id].get("numero", "")


## Ce qui ne va pas dans la station, en toutes lettres.
static func alertes_en_cours(simulation: Simulation, fuites: Fuites, noms: Dictionary[String, String]) -> PackedStringArray:
	var liste: PackedStringArray = []
	if simulation.incendie != "":
		liste.append("Incendie : " + noms[simulation.incendie])
	if simulation.alarme:
		liste.append("Alarme incendie déclenchée à la main")
	if simulation.panne != "":
		liste.append("Panne électrique : " + noms[simulation.panne])
	if fuites.piece != "":
		liste.append("Fuite : " + noms[fuites.piece])
	for alerte: String in Annonces.alertes(simulation):
		liste.append(ALERTES[alerte])
	for usure: Usure in simulation.usures:
		if usure.bouchee():
			liste.append(usure.alerte())
	return liste


## Machine choisie dans un module ouvert, ou texte vide.
func article_choisi() -> String:
	return _choix.get_slice(":", 1) if page == Page.STATION and rang() >= 0 and _choix.begins_with("ameliorer:") else ""


## Ce que l'amélioration choisie change, voir Commandes.gains.
func gains() -> Array[Dictionary]:
	return _ameliorations.gains(article_choisi())


## Arêtes des meubles d'une pièce, voir Maquette.
func meubles(id: String) -> PackedVector3Array:
	return _plan.meubles.get(id, PackedVector3Array())


## Pièces de l'étage montré par la page Station, colonne comprise -> leur contour vu de dessus.
func pieces_de_l_etage() -> Dictionary[String, PackedVector2Array]:
	var liste: Dictionary[String, PackedVector2Array] = {}
	for id: String in _plan.pieces:
		if _plan.niveaux.get(id, etage) == etage:
			liste[id] = _plan.contour_pose(id)
	return liste


## Contour de chaque emplacement libre de cet étage, vu de dessus.
func places() -> Array[PackedVector2Array]:
	var liste: Array[PackedVector2Array] = []
	for place: Dictionary in _chantier.emplacements(etage):
		liste.append(_chantier.contour(_chantier.plus_simple(place), place))
	return liste


## Rang de l'emplacement choisi, ou -1 si c'est un module qui est choisi.
func place_choisie() -> int:
	return -1 if module != "" else mini(_place, _chantier.emplacements(etage).size() - 1)


## Module ouvert, ou texte vide.
func module_ouvert() -> String:
	return module if page == Page.STATION and profondeur >= 2 else ""


## Ce qu'on peut choisir à cet étage : la colonne, puis en tournant autour d'elle les modules et les places
## libres. « module » est vide pour une place, « place » vaut -1 pour un module.
func cibles() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for id: String in pieces_de_l_etage():
		var milieu: Vector2 = Vector2.ZERO
		var contour: PackedVector2Array = _plan.contour_pose(id)
		for point: Vector2 in contour:
			milieu += point / contour.size()
		liste.append({"module": id, "place": -1, "distance": milieu.length(),
			"angle": -1.0 if id == PlanStation.COLONNE else fposmod(atan2(milieu.x, -milieu.y) + 0.01, TAU)})
	var libres: Array = _chantier.emplacements(etage)
	for i: int in libres.size():
		liste.append({"module": "", "place": i, "distance": libres[i]["distance"], "angle": libres[i]["angle"]})
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["angle"] < b["angle"] if absf(a["angle"] - b["angle"]) > 0.01 else a["distance"] < b["distance"])
	return liste


## Module proposé pour l'emplacement ouvert, ou texte vide.
func module_propose() -> String:
	return _choix.get_slice(":", 1) if page == Page.STATION and place_choisie() >= 0 and rang() >= 0 and _choix.begins_with("batir:") else ""


## Place que prendrait le module proposé, et s'il tient.
func contour_propose() -> PackedVector2Array:
	return _chantier.contour(module_propose(), _emplacement())


func propose_tient() -> bool:
	return _chantier.tient(module_propose(), _emplacement())


## Place du module en chantier, s'il est à cet étage.
func contour_en_travaux() -> PackedVector2Array:
	if _chantier.piece.is_empty() or _etage_du_chantier() != etage:
		return []
	return _plan.essayer(_chantier.piece)["contour"]


func _etage_du_chantier() -> String:
	var hote: String = _chantier.piece["sur"]
	return String(_chantier.piece["raccord"]).get_slice("_", 0) if hote == PlanStation.COLONNE else _plan.niveaux[hote]


func _emplacement() -> Dictionary:
	return {} if place_choisie() < 0 else _chantier.emplacements(etage)[place_choisie()]


func _acheter(vendeur: Commandes, article: String) -> bool:
	var prix: int = int(vendeur.prix(article))
	var refus: String = _refus(vendeur.manque(article), prix, "installation" if vendeur == _ameliorations else "livraison")
	if vendeur.manque(article) == "module":
		refus = "Il faut d'abord poser : %s" % _chantier.nom(vendeur.fiche(article)["exige"])
	var accord: String = "Livré à crédit, %d crédits à rendre" if vendeur.a_credit(article) else "Payé, %d crédits"
	return _repondre(vendeur.passer(article), accord % prix, refus)


func _batir(type: String) -> bool:
	var refus: String = _refus(_chantier.manque(type, _emplacement()), int(_chantier.prix(type)), "")
	if not _chantier.acheter(type, _emplacement()):
		return _repondre(false, "", refus)
	profondeur = 1
	_recaler()
	return _repondre(true, "%s : payé, posé dans %d h" % [_chantier.piece["nom"], ceili(_chantier.attente)])


## Dans un étage : gauche et droite vont d'un module ou d'une place à l'autre, haut et bas changent d'étage.
func _naviguer(direction: Vector2) -> void:
	message = ""
	if direction.x != 0.0:
		var liste: Array[Dictionary] = cibles()
		var ici: int = 0
		for i: int in liste.size():
			if liste[i]["module"] == module and liste[i]["place"] == place_choisie():
				ici = i
		var suivante: Dictionary = liste[posmod(ici + int(direction.x), liste.size())]
		module = suivante["module"]
		_place = maxi(0, suivante["place"])
		return
	var etages: Array = (_plan.pieces[PlanStation.COLONNE]["niveaux"] as Dictionary).keys()
	var suivant: int = etages.find(etage) - int(direction.y)
	if suivant in range(etages.size()):
		etage = etages[suivant]
		module = PlanStation.COLONNE
		_place = 0


func _ajuster(sens: float) -> void:
	var cible: String = _choix.get_slice(":", 1)
	var fait: bool = _arrimage.peut_changer_taxe(sens)
	if cible == "taxe":
		_arrimage.changer_taxe(sens)
	elif cible == "carburant":
		fait = _arrimage.ravitaillement.changer_prix(sens)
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


## Dit ce qui vient de changer dans les sas ou l'air d'un module, ou pourquoi c'est refusé.
func _isoler(id: String, refus: String) -> bool:
	var etat: String = "sas ouverts"
	if isolement.fermee(id):
		etat = "oxygène coupé" if isolement.air_coupe(id) else ("sas fermés" if _choix.begins_with("sas:") else "l'oxygène revient")
	return _repondre(refus == "", "%s : %s" % [_noms[id], etat], refus)


## Les sas et l'oxygène du module ouvert.
func _lignes_isolement() -> Array[Dictionary]:
	var ferme: bool = isolement.fermee(module)
	var liste: Array[Dictionary] = [_ligne("Intrus", "DÉTECTÉ" if piece_envahie() == module else "aucun"),
		_ligne("Oxygène", _taux_affiche()),
		_ligne("Ouvrir les sas" if ferme else "Fermer les sas", "FERMÉS" if ferme else "ouverts", "sas:" + module)]
	if ferme:
		liste.append(_ligne("Rétablir l'oxygène" if isolement.air_coupe(module) else "Couper l'oxygène", "", "air:" + module))
	return liste


## Tout ce que la station a en réserve, avec en plus « part » et « grave », voir Suivi.
func _reserves() -> Array[Dictionary]:
	var liste: Array[Dictionary] = Suivi.new("ressources", _simulation).lignes()
	for ligne: Dictionary in liste:
		ligne["action"] = ""
	return liste


func _messages() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for note: Dictionary in journal.messages:
		liste.append(_ligne(note["texte"], note["date"]))
	if liste.is_empty():
		liste.append(_ligne("Aucun message", "-"))
	return liste


## Page de la station : l'étage, le module ou la place choisie, puis ce qu'on peut y faire.
func _station() -> Array[Dictionary]:
	match profondeur:
		0:
			return _etage()
		1:
			return _survol()
		2:
			return _fiche_module() if module != "" else _offres()
	return _sous_menu()


func _etage() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [_ligne("Niveau", "%d" % _rang_de_l_etage()),
		_ligne("Modules", "%d" % (pieces_de_l_etage().size() - 1)),
		_ligne("Places libres", "%d" % _chantier.emplacements(etage).size())]
	liste.append_array(_travaux())
	liste.append(_ligne("Naviguer", ">", "plan"))
	return liste


func _rang_de_l_etage() -> int:
	return (_plan.pieces[PlanStation.COLONNE]["niveaux"] as Dictionary).keys().find(etage)


func _travaux() -> Array[Dictionary]:
	if _chantier.piece.is_empty():
		return [_ligne("Chantier", "aucun")]
	return [_ligne("Chantier", "dans %d h" % ceili(_chantier.attente)), _ligne("En route", _chantier.piece["nom"])]


## Ce qu'on survole dans l'étage.
func _survol() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [_ligne("Niveau", "%d" % _rang_de_l_etage())]
	if module == "":
		liste.append(_ligne("Place libre", "%d sur %d" % [place_choisie() + 1, _chantier.emplacements(etage).size()]))
		liste.append(_ligne("Derrière", _noms[_emplacement()["sur"]]))
		liste.append_array(_travaux())
		liste.append(_ligne("Agrandir", ">", "ouvrir"))
		return liste
	liste.append_array(_etat_du_module())
	liste.append(_ligne("Ouvrir", ">", "ouvrir"))
	return liste


func _etat_du_module() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [_ligne("Module", _noms[module]), _ligne("Électricité", _etat_du_courant())]
	if _isolable():
		liste.append(_ligne("Oxygène", _taux_affiche()))
		liste.append(_ligne("Sas", _etat_des_sas()))
	liste.append(_ligne("Fuite", "À SOUDER" if _fuites.piece == module else "aucune"))
	return liste


func _etat_du_courant() -> String:
	if _simulation.module_coupe(module):
		return "COUPÉ"
	return "ok" if _simulation.est_alimente(module) else "ÉTEINT"


func _etat_des_sas() -> String:
	return "FERMÉS" if isolement.fermee(module) else "ouverts"


func _taux_affiche() -> String:
	return ("%.1f %%" % isolement.taux(module)).replace(".", ",")


## La colonne ne se ferme pas, ni la pièce d'où l'on commande.
func _isolable() -> bool:
	return isolement != null and module != PlanStation.COLONNE and module != _piece


## Machines qui s'améliorent dans le module choisi.
func _machines() -> Array:
	return _ameliorations.articles().filter(func(nom: String) -> bool:
		return _ameliorations.fiche(nom)["module"] == _plan.types[module])


## Le module ouvert : ce qu'il apporte, et ses trois sous-menus.
func _fiche_module() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [_ligne("Module", _noms[module]),
		_ligne("Fuite", "À SOUDER" if _fuites.piece == module else "aucune")]
	for apport: Dictionary in _chantier.apports(_plan.types[module]):
		liste.append(_ligne(apport["titre"], apport["valeur"]))
	liste.append(_ligne("Électricité", _etat_du_courant(), "menu:" + COURANT))
	if _isolable():
		liste.append(_ligne("Oxygène, sas", _etat_des_sas(), "menu:" + AIR))
	else:
		liste.append(_ligne("Sas", "toujours ouverts"))
	if _machines().is_empty():
		liste.append(_ligne("Améliorations", "aucune"))
	else:
		liste.append(_ligne("Améliorations", "%d" % _machines().size(), "menu:" + AMELIORATIONS))
	return liste


func _sous_menu() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [_ligne("Module", _noms[module])]
	match sous_menu:
		COURANT:
			liste.append(_ligne("Électricité", _etat_du_courant()))
			liste.append(_ligne("Demande", "%.0f kW" % _simulation.puissance(module)))
			liste.append(_ligne("Rétablir le courant" if _simulation.module_coupe(module) else "Couper le courant", "", "module:" + module))
		AIR:
			liste.append_array(_lignes_isolement())
		AMELIORATIONS:
			if _ameliorations.article in _machines():
				liste.append(_ligne("Installation", "dans %d h" % ceili(_ameliorations.attente)))
			for nom: String in _machines():
				liste.append(_ligne(_ameliorations.designation(nom), _prix(_ameliorations, nom), "ameliorer:" + nom))
	return liste


## Les modules à vendre pour la place ouverte.
func _offres() -> Array[Dictionary]:
	var offres: Array[Dictionary] = []
	for type: String in _chantier.articles():
		offres.append(_ligne(_chantier.nom(type), "%d cr" % int(_chantier.prix(type)), "batir:" + type))
	var type_choisi: String = _type_choisi(offres)
	for apport: Dictionary in _chantier.apports(type_choisi):
		offres.append(_ligne(apport["titre"], apport["valeur"]))
	offres.append(_ligne("Courant demandé", "%d kW" % int(_simulation.fiche_module(type_choisi)["puissance"])))
	offres.append(_ligne("Courant libre", "%d kW" % floori(maxf(0.0, _simulation.production - _simulation.demande()))))
	offres.append(_ligne("Place", "ok" if _chantier.tient(type_choisi, _emplacement()) else "TROP GRAND"))
	return offres


## Le module de la ligne choisie, ou le premier.
func _type_choisi(offres: Array[Dictionary]) -> String:
	for offre: Dictionary in offres:
		if offre["action"] == _choix:
			return _choix.get_slice(":", 1)
	return String(offres[0]["action"]).get_slice(":", 1)


## Page d'arrimage : on n'y fait qu'autoriser ou refuser.
func _quai() -> Array[Dictionary]:
	match _arrimage.etat:
		Arrimage.Etat.APPEL:
			return [_ligne("Vaisseau", "%s appelle" % _arrimage.vaisseau),
				_ligne("Clients", "%d" % _arrimage.clients),
				_ligne("Taxe à payer", "%d cr" % int(_arrimage.taxe_due)),
				_ligne("Carburant voulu", _plein()),
				_ligne("Repart sans réponse", "dans %d h" % ceili(_arrimage.attente)),
				_ligne("Autoriser l'arrimage", "OUI", "accepter"),
				_ligne("Refuser l'arrimage", "NON", "refuser")]
		Arrimage.Etat.A_QUAI:
			return [_ligne("Vaisseau", "%s à quai" % _arrimage.vaisseau),
				_ligne("Clients", "%d" % _arrimage.clients),
				_ligne("Attendent au portail", "%d" % _arrimage.visiteurs.size()),
				_ligne("Carburant", _plein()),
				_ligne("Ventes", "%d cr" % int(_arrimage.ventes)),
				_ligne("Départ", "dans %d h" % ceili(_arrimage.attente))]
	if _arrimage.quarantaine:
		return [_ligne("Vaisseau", "aucun : quarantaine"), _ligne("Le passage des clients", "est fermé")]
	return [_ligne("Vaisseau", "aucune demande")]


## Ce que le vaisseau veut de la pompe.
func _plein() -> String:
	var pompe: Ravitaillement = _arrimage.ravitaillement
	if pompe == null or pompe.voulu <= 0.0:
		return "aucun"
	return "%d kg" % int(pompe.voulu) if pompe.livre <= 0.0 else "%d / %d kg" % [floori(pompe.livre), int(pompe.voulu)]


## Ce que la station fait payer : la taxe, et le prix de chaque produit.
func _reglages() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [
		_ligne("Taxe d'arrimage", "%d cr" % int(_arrimage.taxe), "regler:taxe"),
		_ligne("   Vaisseaux attendus", "%s par jour" % ("%.1f" % _arrimage.frequence()).replace(".", ","))]
	for plat: String in _arrimage.prix:
		liste.append(_ligne("Prix : %s" % _simulation.description(plat)["nom"], "%d cr" % int(_arrimage.prix[plat]), "regler:" + plat))
		liste.append(_ligne("   Clients qui en achètent", "%d %%" % roundi(_arrimage.preneurs(_arrimage.prix, plat) * 100.0)))
	var pompe: Ravitaillement = _arrimage.ravitaillement
	if pompe != null and (pompe.en_service() or _simulation.possede("quai")):
		liste.append(_ligne("Prix : Carburant, le kg", ("%.1f cr" % pompe.prix).replace(".", ","), "regler:carburant"))
		liste.append(_ligne("   Vaisseaux qui en achètent", "%d %%" % roundi(pompe.preneurs() * 100.0)))
	return liste


## Les ressources à commander.
func _articles() -> Array[Dictionary]:
	var arrivee: String = "aucune"
	if _commandes.article != "":
		arrivee = "dans %d h" % ceili(_commandes.attente) if _commandes.attente > 0.0 else "à quai"
	var liste: Array[Dictionary] = [
		_ligne("Fournisseur", _commandes.fournisseur()),
		_ligne("Livraison en cours", arrivee)]
	for nom: String in _commandes.articles():
		liste.append(_ligne(_commandes.designation(nom), _prix(_commandes, nom), "commander:" + nom))
	return liste


func _prix(vendeur: Commandes, article: String) -> String:
	return "au maximum" if vendeur.manque(article) == "maximum" else "%d cr" % int(vendeur.prix(article))


func _refus(manque: String, prix: int, attendue: String) -> String:
	match manque:
		"maximum":
			return "Déjà au maximum"
		"unique":
			return "La station en a déjà un"
		"vide":
			return "Pas encore assez de déchets à évacuer"
		"livraison":
			return "Une %s est déjà en cours" % attendue
		"chantier":
			return "Un chantier est déjà en cours"
		"place":
			return "Trop grand pour cet emplacement"
		"argent":
			return "Pas assez de crédits, il en faut %d" % prix
	return ""
