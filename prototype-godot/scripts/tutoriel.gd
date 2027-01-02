class_name Tutoriel
extends CanvasLayer
## Montre les leçons de data/lecons.json : une fiche en haut à droite, dans le style des écrans de la station, et un
## repère posé sur l'objet à trouver. Les règles sont dans Lecons, les dessins dans ImageLecon et Repere.
##
## Il dit aussi ce que valent les états et où sont les repères que nomment les leçons.

const VERRE: String = "res://shaders/crt_interface.gdshader"
## Choix gardés d'une partie à l'autre : 0 si le joueur n'en veut pas, et une ligne par leçon vue.
const CHOIX: String = "conseils"
const VUE: String = "lecon_%s"
## Secondes entre deux regards sur l'état de la station.
const PERIODE: float = 0.2
## Place de la fiche depuis le coin en haut à droite : sous les messages de la station.
const MARGE: Vector2 = Vector2(40, 170)
## Assis devant un écran, elle monte pour ne pas le couvrir.
const HAUT_ASSIS: float = 14.0
## Une pièce moins propre que cela fait venir la leçon de nettoyage, et ce qu'il faut laver pour la finir.
const SALE: float = 0.55
const LAVE: float = 0.06
const PAS: float = 3.0
## À cette distance de l'alarme incendie, en mètres, sa leçon vient.
const PRES: float = 1.5
const BLESSE: float = 0.5

var lecons: Lecons

var _station: Station
var _joueur: Joueur
var _etats: Dictionary[String, Callable] = {}
var _reperes: Dictionary[String, Callable] = {}
var _trouves: Dictionary[String, Array] = {}
var _attente: float = 0.0
## Mémoire de la leçon : la pièce en cause, la machine à nettoyer, d'où le joueur est parti, la propreté du départ.
var _lieu: String = ""
var _sale: Usure = null
var _marche: float = 0.0
var _avant: Vector3
var _proprete: float = 0.0
var _lavee: String = ""
var _juges: int = 0
var _image: ImageLecon = ImageLecon.new()
var _fiche: TextureRect = TextureRect.new()
## Rappel des touches de l'outil tenu, sous la leçon en cours. La touche « masquer » le cache et le montre.
var _conseil: ImageLecon = ImageLecon.new()
var _fiche_conseil: TextureRect = TextureRect.new()
var _conseil_masque: bool = false
var _repere: Repere = Repere.new()


func _init(station: Station, joueur: Joueur) -> void:
	name = "Tutoriel"
	layer = 2
	_station = station
	_joueur = joueur
	lecons = Lecons.new(Reglages.charger("res://data/lecons.json"))
	lecons.vrai = func(etat: String) -> bool: return _etats[etat].call()
	lecons.commencee.connect(_retenir)
	lecons.vue.connect(func(id: String) -> void: Reglages.garder_choix(VUE % id, 1.0))
	_decrire_les_etats()
	_decrire_les_reperes()


func _ready() -> void:
	add_child(_repere)
	_encadrer(_fiche, _image, "Fiche")
	_encadrer(_fiche_conseil, _conseil, "Conseil")
	_avant = _joueur.global_position


func _encadrer(fiche: TextureRect, image: ImageLecon, nom: String) -> void:
	var vue: SubViewport = SubViewport.new()
	vue.size = Vector2i(ImageLecon.TAILLE)
	vue.disable_3d = true
	vue.transparent_bg = true
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vue)
	vue.add_child(image)
	var matiere: ShaderMaterial = ShaderMaterial.new()
	matiere.shader = load(VERRE)
	matiere.set_shader_parameter("balayage", roundf(ImageLecon.TAILLE.y / 3.0))
	matiere.set_shader_parameter("opacite", 0.9)
	fiche.name = nom
	fiche.texture = vue.get_texture()
	fiche.material = matiere
	fiche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fiche.visible = false
	add_child(fiche)


## Au début d'une vraie partie : les leçons viennent seules, sauf si le joueur n'en veut pas.
func activer() -> void:
	lecons.actif = Reglages.choix(CHOIX, 1.0) > 0.0
	lecons.vues.assign(lecons.liste().map(func(l: Dictionary) -> String: return l["id"]).filter(
		func(id: String) -> bool: return Reglages.choix(VUE % id, 0.0) > 0.0))


## Choisi dans les options. Les redemander les fait toutes revenir.
static func choisir(oui: bool, tutoriel: Tutoriel) -> void:
	Reglages.garder_choix(CHOIX, 1.0 if oui else 0.0)
	for lecon: Dictionary in tutoriel.lecons.liste():
		if oui:
			Reglages.garder_choix(VUE % lecon["id"], 0.0)
	tutoriel.activer()
	if not oui:
		tutoriel.lecons.arreter()


func _unhandled_input(evenement: InputEvent) -> void:
	if evenement.is_action_pressed("masquer") and _fiche.visible:
		lecons.masquer()
	elif evenement.is_action_pressed("masquer") and not _joueur.conseil.is_empty():
		_conseil_masque = not _conseil_masque


func _physics_process(delta: float) -> void:
	var pas: float = Vector2(_joueur.global_position.x - _avant.x, _joueur.global_position.z - _avant.z).length()
	# Plus d'un mètre d'un coup : on l'a déplacé, il n'a pas marché.
	if pas < 1.0:
		_marche += pas
	_avant = _joueur.global_position
	_attente -= delta
	if _attente <= 0.0 and _joueur_present() and not _station.visite_libre:
		_attente += PERIODE
		lecons.avancer(PERIODE)
	_attente = maxf(_attente, 0.0)


## Faux à l'écran-titre, pendant le réveil et quand il a perdu connaissance.
func _joueur_present() -> bool:
	return _joueur.process_mode != Node.PROCESS_MODE_DISABLED and not _joueur.couche and not _joueur.evanoui


func _process(_delta: float) -> void:
	var consigne: Dictionary = lecons.consigne()
	_fiche.visible = not lecons.courante.is_empty() and _joueur_present() and not _joueur.inventaire.ouvert
	_fiche.position = Vector2(get_viewport().get_visible_rect().size.x - ImageLecon.TAILLE.x - MARGE.x,
		MARGE.y if _joueur.terminal == null else HAUT_ASSIS)
	if _fiche.visible:
		_image.montrer(tr(lecons.courante["nom"]), "" if consigne.is_empty() else texte(consigne["texte"]),
			lecons.etape + 1, (lecons.courante["etapes"] as Array).size())
	# La leçon du nettoyage dit déjà la même chose.
	_fiche_conseil.visible = not _joueur.conseil.is_empty() and not _conseil_masque and _joueur_present() and not _joueur.inventaire.ouvert \
		and lecons.courante.get("id", "") != "lavage"
	if _fiche_conseil.visible:
		_fiche_conseil.position = _fiche.position + Vector2(0, ImageLecon.TAILLE.y + 8.0 if _fiche.visible else 0.0)
		_conseil.montrer(tr(_joueur.conseil[0]), texte(_joueur.conseil[1]), 1, 1)
	var point: Vector3 = Vector3.INF
	if _fiche.visible and _joueur.terminal == null and consigne.has("repere"):
		point = _reperes[consigne["repere"]].call()
	_repere.montrer(point, _joueur, _station)


## La consigne traduite, avec les touches du joueur et l'étage concerné.
func texte(modele: String) -> String:
	var phrase: String = tr(modele)
	for action: String in ["avancer", "gauche", "reculer", "droite", "courir", "interagir", "tirer", "reperer", "sac"]:
		phrase = phrase.replace("{%s}" % action, tr(Joueur.touche(action)))
	if _lieu != "":
		phrase = phrase.replace("{niveau}", str(_station.plan.numero_niveau(_lieu)))
	return phrase


## Ce que la leçon qui commence doit garder en mémoire.
func _retenir(id: String) -> void:
	_trouves.clear()
	_marche = 0.0
	_sale = _machine_sale()
	_juges = _station.arrimage.admis + _station.arrimage.refuses
	match id:
		"fuite":
			_lieu = _station.fuites.piece
		"panne":
			_lieu = _station.defense.pannes.piece
		_:
			_lieu = ""


# --- États ---

func _decrire_les_etats() -> void:
	var s: Simulation = _station.simulation
	var a: Arrimage = _station.arrimage
	var m: Mains = _joueur.mains
	var d: Defense = _station.defense
	var f: Fuites = _station.fuites
	_etats = {
		"toujours": func() -> bool: return true,
		"client_au_repos": func() -> bool: return _client_au_repos() != null,
		"a_discute": func() -> bool: return _station.discussion.menees > 0,
		"a_marche": func() -> bool: return _marche > PAS,
		"au_terminal": func() -> bool: return _joueur.terminal != null and _joueur.terminal.name == "Terminal",
		"debout": func() -> bool: return _joueur.terminal == null,
		"incendie": func() -> bool: return d.incendie.piece != "",
		"a_l_observatoire": func() -> bool: return _piece_du_joueur() == "observatoire",
		"sur_un_banc": func() -> bool: return _joueur.siege != null,
		"leve": func() -> bool: return _joueur.siege == null,
		"pres_alarme": _pres_de_l_alarme,
		"alarme_active": func() -> bool: return d.alarme.active,
		"alarme_arretee": func() -> bool: return not d.alarme.active,
		"extincteur_en_main": func() -> bool: return m.objet == Mains.EXTINCTEUR,
		"feu_eteint": func() -> bool: return d.incendie.piece == "",
		"blob": func() -> bool: return d.intrus.piece != "",
		"lance_flammes_en_main": func() -> bool: return m.objet == Mains.LANCE_FLAMMES,
		"blob_mort": func() -> bool: return d.intrus.piece == "",
		"fuite": func() -> bool: return f.piece != "",
		"eau_coupee": func() -> bool: return not f.coule(),
		"fuite_reparee": func() -> bool: return f.piece == "",
		"eau_ouverte": func() -> bool: return s.vanne_ouverte(_station.plan.niveaux[_lieu]),
		"panne": func() -> bool: return d.pannes.piece != "",
		"trousse_en_main": func() -> bool: return m.objet == Mains.TROUSSE,
		"boitier_hors_tension": func() -> bool: return not d.pannes.sous_tension(),
		"boitier_repare": func() -> bool: return d.pannes.piece == "",
		"courant_remis": func() -> bool: return not s.hors_tension(_lieu),
		"surchauffe": func() -> bool: return s.surchauffe,
		"circuit_purge": func() -> bool: return not _station.combustible.refroidissement.a_nettoyer(),
		"grille_bouchee": func() -> bool: return _lieu == "technique" and _grillage().a_nettoyer(),
		"grille_propre": func() -> bool: return not _grillage().a_nettoyer(),
		"reacteur_arrete": func() -> bool: return s.reacteur_eteint() and not s.surchauffe and s.reserves["uranium"] > 0.0,
		"reacteur_en_marche": func() -> bool: return s.reacteur_actif,
		"blesse": func() -> bool: return s.sante < BLESSE,
		"kit_en_main": func() -> bool: return m.objet == Mains.KIT,
		"soigne": func() -> bool: return s.sante >= BLESSE,
		"appel": func() -> bool: return a.etat == Arrimage.Etat.APPEL,
		"vaisseau_repondu": func() -> bool: return a.etat != Arrimage.Etat.APPEL,
		"visiteur": func() -> bool: return not a.visiteurs.is_empty(),
		"au_portail": func() -> bool: return _joueur.terminal != null and _joueur.terminal.name == "Pupitre_portail",
		"visiteur_juge": func() -> bool: return a.admis + a.refuses > _juges,
		"plein_demande": func() -> bool: return a.ravitaillement != null and a.ravitaillement.etat() == Ravitaillement.Etat.DEMANDE,
		"plein_en_cours": func() -> bool: return a.ravitaillement != null and a.ravitaillement.voulu > 0.0,
		"tuyau_branche": func() -> bool: return a.ravitaillement.branche,
		"machine_vide": func() -> bool: return _type_du_lieu() in ["culture", "cuisine"] and s.reserves["algues"] < 1.0 \
			and _machine().logique.etat() == MachinePate.Etat.LIBRE and not _porte_un_plat(),
		"algues_en_main": func() -> bool: return m.objet == Mains.ALGUES or s.reserves["algues"] >= 1.0,
		"algues_versees": func() -> bool: return s.reserves["algues"] >= 1.0,
		"machine_lancee": func() -> bool: return _machine().logique.recette != "" or _porte_un_plat(),
		"plat_en_main": _porte_un_plat,
		"plat_range": func() -> bool: return not _porte_un_plat(),
		"machine_sale": func() -> bool: return _machine_sale() != null,
		"machine_propre": func() -> bool: return _sale == null or not _sale.a_nettoyer(),
		"eau_basse": func() -> bool: return "eau" in Annonces.alertes(s),
		"drone_parti": func() -> bool: return _station.flotte.any(func(x: Drone) -> bool: return x.lieu != Drone.Lieu.RACK),
		"oxygene_bas": func() -> bool: return "oxygene" in Annonces.alertes(s) or "taux" in Annonces.alertes(s),
		"electrolyse": func() -> bool: return _noeuds("ElectrolyseurVue").any(func(x: Node) -> bool: return (x as ElectrolyseurVue).logique.actif),
		"uranium_bas": func() -> bool: return "uranium" in Annonces.alertes(s),
		"uranium_commande": func() -> bool: return _station.commandes.article == "uranium" or "uranium" not in Annonces.alertes(s),
		"piece_sale": func() -> bool: return _proprete_ici() < SALE,
		"nettoyeur_en_main": func() -> bool:
			_lavee = ""
			return m.objet == Mains.NETTOYEUR,
		"a_lave": _a_lave,
		"objet_porte": func() -> bool: return not m.sac.is_empty(),
	}


func _type_du_lieu() -> String:
	return _station.plan.types.get(_station.piece_du_joueur(), "")


func _piece_du_joueur() -> String:
	return _station.plan.types.get(_station.plan.piece_au_point(_joueur.global_position), "")


func _banc() -> Vector3:
	return _plus_proche(_station.find_children("*", "BancVue", true, false).map(func(x: Node) -> Vector3:
		return (x as Node3D).global_position))


func _alarme() -> Vector3:
	return _plus_proche(_station.get_node("colonne").find_children("Alarme_feu", "Interactif", true, false).map(func(x: Node) -> Vector3:
		return (x as Node3D).global_position))


## Il passe juste devant, et rien d'autre ne presse.
func _pres_de_l_alarme() -> bool:
	var ecart: Vector3 = _alarme() - _joueur.global_position
	return Vector2(ecart.x, ecart.z).length() < PRES and absf(ecart.y) < 2.5 and _station.simulation.incendie == ""


func _porte_un_plat() -> bool:
	return _joueur.mains.objet in [Mains.PATE, Mains.JUS]


func _machine() -> MachineVue:
	return _noeuds("MachineVue")[0]


## La plus encrassée de la pièce du joueur, si elle demande un nettoyage. Une cuve mûre se récolte d'abord.
func _machine_sale() -> Usure:
	var ici: String = _station.piece_du_joueur()
	var pire: Usure = null
	for usure: Usure in _station.simulation.usures:
		if usure.piece == ici and usure.a_nettoyer() and (pire == null or usure.part > pire.part) and _place(usure) != Vector3.INF:
			pire = usure
	return pire


func _grillage() -> Usure:
	return _station.combustible.echappement.grillage


## Un client assis, près du joueur, à qui il peut parler.
func _client_au_repos() -> Client:
	var vus: ClienteleVue = _station.clientele
	if vus.logique == null or _piece_du_joueur() != "cuisine":
		return null
	for c: Client in vus.logique.clients:
		if c.est_assis() and c.etat in [Client.Etat.MANGE, Client.Etat.AU_BAR] and (vus.logique.abordable(c) or vus.logique.interlocuteur == c):
			return c
	return null


func _proprete_ici() -> float:
	var crasses: Dictionary[String, Crasse] = _station.lavage.crasses
	var ici: String = _station.piece_du_joueur()
	return crasses[ici].proprete() if crasses.has(ici) else 1.0


## Vrai quand la pièce où il lave est un peu plus propre qu'à son arrivée.
func _a_lave() -> bool:
	var ici: String = _station.piece_du_joueur()
	if ici != _lavee:
		_lavee = ici
		_proprete = _proprete_ici()
	return _proprete_ici() > _proprete + LAVE


# --- Repères ---

func _decrire_les_reperes() -> void:
	var plan: PlanStation = _station.plan
	_reperes = {
		"extincteur": _ratelier.bind(Mains.EXTINCTEUR),
		"client": func() -> Vector3:
			var c: Client = _client_au_repos()
			return Vector3.INF if c == null else Vector3(c.position.x, c.hauteur + 1.35, c.position.y),
		"alarme": _alarme,
		"banc": _banc,
		"lance_flammes": _ratelier.bind(Mains.LANCE_FLAMMES),
		"trousse": _ratelier.bind(Mains.TROUSSE),
		"nettoyeur": _ratelier.bind(Mains.NETTOYEUR),
		"feu": func() -> Vector3: return _amas(_station.defense.incendie),
		"blob": func() -> Vector3: return _amas(_station.defense.intrus),
		"vanne": func() -> Vector3: return _commande("VanneEau", func(x: Node) -> bool: return x.get("niveau") == plan.niveaux[_lieu]),
		"tableau": func() -> Vector3: return _commande("TableauElectrique", func(x: Node) -> bool: return x.get("niveau") == plan.niveaux[_lieu]),
		"raccord": func() -> Vector3: return _commande("PointFuite", func(x: Node) -> bool:
			return _dans(x, _lieu) and (x as PointFuite).numero == _station.fuites.point),
		"boitier": func() -> Vector3: return _commande("BoitierVue", _dans.bind(_lieu)),
		"volant": func() -> Vector3: return _commande("RefroidissementVue"),
		"grille": func() -> Vector3: return _commande("GrilleVue"),
		"poste_technique": _poste.bind("Poste_commande"),
		"portail": _poste.bind("Pupitre_portail"),
		"terminal": _poste.bind("Terminal"),
		"drones": _poste.bind("Pupitre_drone"),
		"bureau": func() -> Vector3: return _commande("PosteVue", func(x: Node) -> bool:
			return x.name == "Terminal" and _dans(x, plan.types.find_key("bureau"))),
		"pharmacie": func() -> Vector3: return Vector3.INF if _station.simulation.reserves[Mains.KIT] < 1.0 \
			else _commande("PassePlat", func(x: Node) -> bool: return (x as PassePlat).plat == Mains.KIT),
		"pompe": func() -> Vector3: return _commande("PompeVue", func(x: Node) -> bool: return (x as PompeVue).logique == _station.arrimage.ravitaillement),
		"electrolyseur": func() -> Vector3: return _commande("ElectrolyseurVue"),
		"cuve": func() -> Vector3:
			var mures: Vector3 = _commande("BacVue", func(x: Node) -> bool: return (x as BacVue).logique.etat() == BacAlgues.Etat.MUR)
			return mures if mures != Vector3.INF else _commande("BacVue"),
		"tremie": func() -> Vector3: return (_machine().get_node("Tremie") as Node3D).global_position,
		"bouton": func() -> Vector3: return (_machine().get_node("Commande_" + Mains.PATE) as Node3D).global_position,
		"plateau": func() -> Vector3: return (_machine().get_node("Sortie") as Node3D).global_position,
		"armoire": func() -> Vector3: return _commande("ArmoireFroide"),
		"machine_sale": func() -> Vector3: return Vector3.INF if _sale == null else _place(_sale),
	}


## Les objets de cette sorte dans la station. Gardés le temps d'une leçon : la station peut s'agrandir ensuite.
func _noeuds(sorte: String) -> Array:
	if not _trouves.has(sorte):
		_trouves[sorte] = _station.find_children("*", sorte, true, false)
	return _trouves[sorte]


func _dans(noeud: Node, piece: String) -> bool:
	return piece != "" and _station.get_node(piece).is_ancestor_of(noeud)


## Le plus proche du joueur, parmi ceux qui conviennent.
func _commande(sorte: String, convient: Callable = func(_x: Node) -> bool: return true) -> Vector3:
	var points: Array = _noeuds(sorte).filter(convient).map(func(x: Node) -> Vector3:
		return ((x.get_node("Commande") if x.has_node("Commande") else x) as Node3D).global_position)
	return _plus_proche(points)


func _poste(nom: String) -> Vector3:
	return _commande("PosteVue", func(x: Node) -> bool: return x.name == nom and (x as Node3D).is_visible_in_tree())


func _ratelier(objet: String) -> Vector3:
	return _plus_proche(_noeuds("RatelierVue").filter(func(x: Node) -> bool:
		return (x as RatelierVue).objet == objet and not (x as RatelierVue).parti()).map(func(x: Node) -> Vector3:
			return (x.get_node("Prise") as Node3D).global_position))


func _amas(menace: Intrus) -> Vector3:
	return _plus_proche(menace.amas.keys().map(func(rang: int) -> Vector3: return menace.position(rang)))


func _plus_proche(points: Array) -> Vector3:
	var meilleur: Vector3 = Vector3.INF
	for point: Vector3 in points:
		if meilleur == Vector3.INF or _joueur.global_position.distance_squared_to(point) < _joueur.global_position.distance_squared_to(meilleur):
			meilleur = point
	return meilleur


## Où se nettoie cette machine, ou Vector3.INF si on ne sait pas encore la nettoyer.
func _place(usure: Usure) -> Vector3:
	for bac: BacVue in _noeuds("BacVue"):
		if bac.logique.usure == usure:
			return Vector3.INF if bac.logique.etat() == BacAlgues.Etat.MUR else (bac.get_node("Commande") as Node3D).global_position
	if usure == _machine().logique.usure:
		return (_machine().get_node("Trappe") as Node3D).global_position
	if usure == _station.combustible.refroidissement:
		return _commande("RefroidissementVue")
	if usure == _grillage():
		return _commande("GrilleVue")
	for filtration: FiltrationVue in _noeuds("FiltrationVue"):
		if filtration.logique.usure == usure:
			return (filtration.get_node("Commande") as Node3D).global_position
	for ascenseur: AscenseurVue in _noeuds("AscenseurVue"):
		if ascenseur.usure == usure:
			return _plus_proche(ascenseur.find_children("Treuil_*", "Interactif", false, false).map(func(x: Node) -> Vector3:
				return (x as Node3D).global_position))
	return Vector3.INF
