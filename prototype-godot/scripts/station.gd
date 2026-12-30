class_name Station
extends Node3D
## Assemble la station au lancement, à partir de data/station.json, puis fait vivre sa simulation.

var plan: PlanStation
var simulation: Simulation
var combustible: Combustible
var fuites: Fuites
var commandes: Commandes
## Machines à améliorer : mêmes règles que les commandes, mais à part.
var ameliorations: Commandes
var hangar: Hangar
## Modules achetés, posés en cours de partie.
var chantier: Chantier
var journal: Journal = Journal.new()
var arrimage: Arrimage
## Le quai des cargos, ou rien tant qu'il n'est pas acheté.
var quai: QuaiCargo = null
## Ce que passent tous les écrans de Canal K-M.
var chaine: Chaine
## Les clients qu'on voit marcher. Prête après la première étape de physique.
var clientele: ClienteleVue
## Écran du portail : la fiche de chaque visiteur.
var visiteurs: PupitreVisiteurs
## Le blob, l'arme, les sas et la vie du joueur.
var defense: Defense

## Le panneau de test ouvert par F1, ou rien dans une version finie du jeu.
var essais: PanneauEssais = null

var _eclairages: Dictionary[String, Eclairage] = {}
var _ajustements: Ajustements = Ajustements.new()
## Portail de sécurité -> la pièce où il se trouve.
var _portails: Dictionary[PortailVue, String] = {}
var _noms: Dictionary[String, String]
## « pièce/raccord » -> le panneau qui le ferme.
var _bouchons: Dictionary[String, Node3D] = {}
var _regie: RegieCameras
## Caméras de la station et leur pièce, dans l'ordre de la régie.
var _cameras: Array[CameraSecurite] = []
var _filmees: Array[String] = []
var _reglages: Dictionary
## Secondes avant de répéter l'alarme.
var _avant_alarme: float = 0.0

@onready var _joueur: Joueur = $Joueur
@onready var _alarme: AudioStreamPlayer = $Alarme
@onready var _appel: AudioStreamPlayer = $Appel
@onready var _voix: VoixStation = $Voix
@onready var _reglages_alarme: Dictionary = Reglages.charger("res://data/prototype.json")["alarme"]
@onready var _environnement: Environment = ($Environnement as WorldEnvironment).environment


func _ready() -> void:
	plan = PlanStation.depuis_fichiers()
	for erreur: String in plan.erreurs:
		push_error("Station : " + erreur)
	_reglages = Reglages.charger("res://data/prototype.json")["eclairage"]
	_noms = plan.noms
	for id: String in plan.pieces:
		_batir(id)
	simulation = Simulation.new(Reglages.charger("res://data/simulation.json"), plan.types, plan.niveaux)
	combustible = Combustible.new(Reglages.charger("res://data/simulation.json")["reacteur"], simulation)
	($Menu as Menu).relier(simulation)
	_relier_fuites()
	commandes = Commandes.new(Reglages.charger("res://data/simulation.json")["commandes"], simulation)
	ameliorations = Commandes.new(Reglages.charger("res://data/simulation.json")["ameliorations"], simulation)
	_ouvrir_les_chantiers()
	journal.ajouter("%s : bienvenue à bord." % commandes.fournisseur())
	_relier_hangar()
	_relier_arrimage()
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.randomize()
	chaine = Chaine.new(Reglages.charger("res://data/programmes.json"), simulation, arrimage, fuites, journal, hasard)
	for id: String in plan.pieces:
		_relier_piece(id)
	clientele = ClienteleVue.new(self, _joueur)
	add_child(clientele)
	defense = Defense.new(self, _joueur)
	add_child(defense)
	for poste: Node in find_children("Terminal", "PosteVue", true, false):
		((poste as PosteVue).logique as Terminal).isolement = defense.isolement
		((poste as PosteVue).logique as Terminal).intrus = defense.intrus
	if OS.is_debug_build():
		essais = PanneauEssais.new(self, _joueur, $Menu, _ajustements)
		add_child(essais)


## Monte une pièce du plan à sa place, avec ses lumières et ses raccords.
func _batir(id: String) -> void:
	var scene: PackedScene = load("res://scenes/modules/%s.tscn" % plan.types[id])
	var module: Node3D = scene.instantiate()
	module.name = id
	module.transform = plan.poses[id]
	add_child(module)
	plan.meubles[id] = Maquette.aretes(module)
	var eclairage: Eclairage = Eclairage.new(module, _reglages)
	_eclairages[id] = eclairage
	eclairage.ajuster(_ajustements.de(plan.types[id]))
	module.add_child(eclairage)
	for portail: Node in module.find_children("*", "PortailVue", true, false):
		_portails[portail as PortailVue] = id
	for camera: Node in module.find_children("*", "CameraSecurite", true, false):
		_cameras.append(camera as CameraSecurite)
		_filmees.append(id)
	for raccord: String in PlanStation.raccords(plan.pieces[id]):
		_equiper_raccord(id, raccord)


## Donne à chaque appareil d'une pièce de quoi fonctionner.
func _relier_piece(id: String) -> void:
	var bacs: Array[Node] = []
	var cultures: Array[EcranMoniteur] = []
	for noeud: Node in get_node(id).find_children("*", "Node3D", true, false):
		if noeud is EcranSuivi:
			(noeud as EcranSuivi).relier(simulation, _noms, arrimage)
		elif noeud is EcranMoniteur:
			(noeud as EcranMoniteur).relier(simulation, fuites, _noms, arrimage, id)
			if (noeud as EcranMoniteur).sujet == Moniteur.CULTURES:
				cultures.append(noeud)
		elif noeud is EcranSalle:
			(noeud as EcranSalle).relier(chaine, simulation, id)
		elif noeud is TableauElectrique:
			(noeud as TableauElectrique).relier(simulation, _noms)
		elif noeud is VanneEau:
			(noeud as VanneEau).relier(simulation, fuites, plan)
		elif noeud is PompeVue:
			_relier_pompe(noeud as PompeVue, id)
		elif noeud is PosteVue:
			_relier_poste(noeud as PosteVue, id)
		elif noeud is BacVue or noeud is MachineVue or noeud is PassePlat or noeud is FiltrationVue \
				or noeud is FondoirVue or noeud is ElectrolyseurVue or noeud is DiffuseurVue \
				or noeud is ReservoirGaz or noeud is EcranAir or noeud is TraitementVue or noeud is RaffinerieVue:
			noeud.call("relier", simulation, id, _joueur.mains)
			if noeud is BacVue:
				bacs.append(noeud)
	_relier_poste_technique(id)
	for ecran: EcranMoniteur in cultures:
		ecran.suivre(bacs)


## Une pompe dans chaque baie : celle des vaisseaux de passage, ou celle des cargos automatiques.
func _relier_pompe(vue: PompeVue, id: String) -> void:
	if plan.types[id] == "quai":
		_ouvrir_le_quai(id)
		vue.relier(quai.pompe, simulation, _joueur.mains)
	else:
		vue.relier(arrimage.ravitaillement, simulation, _joueur.mains)
	vue.logique.decroche.connect(func(livre: float, recette: float) -> void:
		var client: String = quai.cargo if plan.types[id] == "quai" else arrimage.vaisseau
		var texte: String = "%s : %d kg de carburant, %d crédits" % [client, roundi(livre), roundi(recette)]
		journal.ajouter(texte)
		_voix.montrer(texte + "."))


func _ouvrir_le_quai(id: String) -> void:
	var regles: Dictionary = Reglages.charger("res://data/simulation.json")
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.randomize()
	quai = QuaiCargo.new(regles["quai_cargo"], simulation, id, regles["ravitaillement"], hasard)
	var texte: Label3D = get_node(id).find_child("Texte_cargo", true, false)
	var vide: String = texte.text
	quai.arrive.connect(func() -> void:
		texte.text = "%s\nÀ QUAI" % quai.cargo.to_upper()
		journal.ajouter("Cargo %s à quai, veut %d kg de carburant" % [quai.cargo, int(quai.pompe.voulu)])
		_voix.annoncer("cargo", "Cargo %s à quai : il attend %d kg de carburant, niveau %d." % [
			quai.cargo, int(quai.pompe.voulu), plan.numero_niveau(id)]))
	quai.parti.connect(func(livre: float) -> void:
		texte.text = vide
		_voix.annuler("cargo")
		if livre <= 0.0:
			journal.ajouter("Cargo %s reparti sans carburant" % quai.cargo))


## Les modules achetés au terminal se posent pendant que la partie continue.
func _ouvrir_les_chantiers() -> void:
	chantier = Chantier.new(Reglages.charger("res://data/simulation.json")["extensions"], simulation, plan)
	# Pour essayer sans attendre ni gagner d'argent : lancer le jeu avec « -- chantier ».
	if OS.is_debug_build() and "chantier" in OS.get_cmdline_user_args():
		simulation.ajouter("argent", 2000.0)
		chantier.delai = simulation.heures(30.0)
	chantier.pose.connect(_agrandir)


func _agrandir(id: String) -> void:
	var hote: String = plan.branchements["%s/entree" % id]
	for raccord: String in PlanStation.raccords(plan.pieces[hote]):
		if plan.branchements.get("%s/%s" % [hote, raccord], "") == id:
			_bouchons["%s/%s" % [hote, raccord]].queue_free()
			_bouchons.erase("%s/%s" % [hote, raccord])
			_equiper_raccord(hote, raccord)
	_batir(id)
	_relier_piece(id)
	defense.equiper(id)
	_suivre_les_fuites(id)
	while _cameras.size() > _regie.nombre():
		_regie.ajouter(_noms[_filmees[_regie.nombre()]])
	journal.ajouter("Module posé : %s, niveau %d" % [_noms[id], plan.numero_niveau(id)])
	# Assis devant un écran, le texte le recouvrirait : le message du terminal suffit.
	if _joueur.terminal == null:
		_voix.montrer("Nouveau module branché : %s, niveau %d." % [_noms[id], plan.numero_niveau(id)])


## Le poste de commande du local technique agit sur les machines de sa pièce, déjà reliées.
func _relier_poste_technique(piece: String) -> void:
	var salle: Node = get_node(piece)
	for poste: Node in salle.find_children("Poste_commande", "PosteVue", true, false):
		(poste as PosteVue).relier(PupitreTechnique.new(simulation, fuites, plan,
			(salle.find_child("Electrolyse", true, false) as ElectrolyseurVue).logique,
			(salle.find_child("Diffusion", true, false) as DiffuseurVue).logique,
			(salle.find_child("Fonte", true, false) as FondoirVue).logique,
			(salle.find_child("Recyclage", true, false) as FiltrationVue).logique), simulation, piece)


## Chaque écran où l'on s'assoit reçoit son contenu, selon son nom dans la scène.
func _relier_poste(poste: PosteVue, piece: String) -> void:
	match String(poste.name):
		"Terminal":
			_relier_terminal(poste, piece)
		"Terminal_etage":
			poste.relier(Terminal.new(simulation, commandes, ameliorations, chantier, arrimage, fuites, journal, plan, piece,
				Terminal.PAGES_ETAGE), simulation, piece)
		"Pupitre_drone":
			poste.relier(PupitreDrone.new(hangar, simulation), simulation, piece)
		"Regie":
			_relier_cameras(poste, piece)
		"Pupitre_portail":
			_relier_visiteurs(poste, piece)


## Les clients d'un vaisseau se présentent un par un à l'écran du portail.
func _relier_visiteurs(poste: PosteVue, piece: String) -> void:
	var portail: PortailVue = _portails.find_key(piece)
	visiteurs = PupitreVisiteurs.new(arrimage, portail.logique, Reglages.charger("res://data/visiteurs.json")["verdict"])
	poste.relier(visiteurs, simulation, piece)
	arrimage.amarre.connect(func() -> void:
		var pluriel: String = "s" if arrimage.clients > 1 else ""
		_voix.montrer("%s est à quai. %d visiteur%s en route vers le portail." % [arrimage.vaisseau, arrimage.clients, pluriel])
		journal.ajouter("%s à quai, %d visiteur%s à contrôler" % [arrimage.vaisseau, arrimage.clients, pluriel]))


func _relier_terminal(terminal: PosteVue, piece: String) -> void:
	terminal.relier(Terminal.new(simulation, commandes, ameliorations, chantier, arrimage, fuites, journal, plan, piece),
		simulation, piece)
	for vendeur: Commandes in [commandes, ameliorations]:
		vendeur.livree.connect(func(article: String) -> void:
			terminal.prevenir()
			journal.ajouter("Livré : " + vendeur.designation(article)))
	chantier.pose.connect(func(_id: String) -> void: terminal.prevenir())


## La régie choisit quelle caméra de la station suit chaque écran de surveillance de sa pièce.
func _relier_cameras(poste: PosteVue, piece: String) -> void:
	var noms: PackedStringArray = []
	for filmee: String in _filmees:
		noms.append(_noms[filmee])
	var ecrans: Array[Node] = get_node(piece).find_children("*", "EcranCamera", true, false)
	_regie = RegieCameras.new(noms, ecrans.size())
	var montrer: Callable = func(ecran: int) -> void:
		var rang: int = _regie.choix[ecran]
		for vue: Node in ecrans:
			if (vue as EcranCamera).numero == ecran + 1:
				(vue as EcranCamera).montrer(_cameras[rang], _filmees[rang], _regie.nom_camera(rang))
	_regie.change.connect(montrer)
	for i: int in ecrans.size():
		(ecrans[i] as EcranCamera).relier(simulation, piece, _joueur)
		montrer.call(i)
	poste.relier(_regie, simulation, piece)


## Les drones se rangent dans la pièce où se trouve leur rack.
func _relier_hangar() -> void:
	for vue: Node in find_children("*", "HangarVue", true, false):
		hangar = Hangar.new(Reglages.charger("res://data/simulation.json")["drone"], simulation,
			get_path_to(vue).get_name(0))
		(vue as HangarVue).relier(hangar)
	hangar.rentre.connect(func(numero: int, quantite: float, chargement: String) -> void:
		journal.ajouter("Drone %d rentré : %s, %d kg" % [numero, hangar.chargement(chargement)["nom"].to_lower(), int(quantite)]))
	hangar.pret.connect(func(numero: int) -> void: journal.ajouter("Drone %d rechargé, prêt à repartir" % numero))


func _relier_arrimage() -> void:
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.randomize()
	arrimage = Arrimage.new(Reglages.charger("res://data/simulation.json")["arrimage"], simulation, hasard)
	for vue: Node in find_children("*", "PompeVue", true, false):
		arrimage.ravitaillement = Ravitaillement.new(Reglages.charger("res://data/simulation.json")["ravitaillement"], simulation,
			get_path_to(vue).get_name(0), hasard)
	arrimage.amarre.connect(func() -> void:
		var pompe: Ravitaillement = arrimage.ravitaillement
		if pompe.voulu > 0.0:
			journal.ajouter("%s veut %d kg de carburant" % [arrimage.vaisseau, int(pompe.voulu)])
			_voix.annoncer("ravitaillement", "%s veut %d kg de carburant : branchez la pompe dans la baie d'arrimage." % [
				arrimage.vaisseau, int(pompe.voulu)]))
	_appel.stream = Sons.appel()
	arrimage.appel.connect(func() -> void:
		_appel.play()
		var message: String = "%s demande à s'arrimer, avec %d client%s. Répondez à un terminal." % [
			arrimage.vaisseau, arrimage.clients, "s" if arrimage.clients > 1 else ""]
		_voix.montrer(message)
		journal.ajouter("%s demande à s'arrimer" % arrimage.vaisseau)
		# La voix parle une fois le carillon fini.
		await get_tree().create_timer(_appel.stream.get_length(), false).timeout
		if arrimage.etat == Arrimage.Etat.APPEL:
			_voix.annoncer("vaisseau", message))
	arrimage.parti.connect(func(accepte: bool) -> void:
		_voix.annuler("vaisseau")
		_voix.annuler("portail")
		_voix.annuler("ravitaillement")
		var avis: String = "" if arrimage.satisfaction() < 0.0 else ", clients contents à %d %%" % roundi(arrimage.satisfaction() * 100.0)
		journal.ajouter(("%s repart, ventes : %d cr%s" % [arrimage.vaisseau, int(arrimage.ventes), avis]) if accepte
			else "%s repart sans s'arrimer" % arrimage.vaisseau)
		if accepte:
			_voix.montrer("%s repart. Ventes au réfectoire : %d crédits." % [arrimage.vaisseau, int(arrimage.ventes)]))
	# La porte extérieure du sas porte le nom du vaisseau à quai.
	for texte: Node in find_children("Texte_exterieur", "Label3D", true, false):
		var vide: String = (texte as Label3D).text
		arrimage.amarre.connect(func() -> void: (texte as Label3D).text = "%s\nÀ QUAI" % arrimage.vaisseau.to_upper())
		arrimage.parti.connect(func(_accepte: bool) -> void: (texte as Label3D).text = vide)
	for armoire: Node in find_children("*", "ArmoireFroide", true, false):
		arrimage.vendu.connect(func(_plat: String, a_la_machine: bool) -> void:
			if not a_la_machine:
				(armoire as ArmoireFroide).encaisser())


## Les murs et les meubles ne se relèvent qu'une fois la physique en route.
func _ouvrir_aux_clients() -> void:
	clientele.demarrer()
	clientele.logique.au_portail.connect(func() -> void:
		(find_children("Pupitre_portail", "PosteVue", true, false)[0] as PosteVue).prevenir()
		_voix.annoncer("portail", "%s : %d visiteur%s au portail de sécurité." % [
			arrimage.vaisseau, arrimage.visiteurs.size(), "s" if arrimage.visiteurs.size() > 1 else ""]))


## Les clients ne se servent dans l'armoire froide que si elle a du courant.
func _refectoire_ouvert() -> bool:
	for id: String in plan.pieces:
		if not get_node(id).find_children("*", "ArmoireFroide", true, false).is_empty():
			return simulation.est_alimente(id)
	return false


func voix() -> VoixStation:
	return _voix


func _relier_fuites() -> void:
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.randomize()
	fuites = Fuites.new(Reglages.charger("res://data/simulation.json")["fuites"], simulation, {}, hasard)
	# Pour essayer sans attendre des jours : lancer le jeu avec « -- fuite ».
	if OS.is_debug_build() and "fuite" in OS.get_cmdline_user_args():
		fuites.attente = simulation.heures(30.0)
	for id: String in plan.pieces:
		_suivre_les_fuites(id)
	_alarme.stream = Sons.alarme()
	_voix.relier(simulation, fuites, plan)


## Les raccords d'une pièce peuvent fuir.
func _suivre_les_fuites(id: String) -> void:
	var points: Array[Node] = get_node(id).find_children("*", "PointFuite", true, false)
	if points.is_empty():
		return
	fuites.ajouter_piece(id, points.size())
	for rang: int in points.size():
		(points[rang] as PointFuite).relier(fuites, id, rang, plan.numero_niveau(id), _joueur.mains)


## L'alarme s'entend dans toute la station, tant que l'eau se perd.
func _sonner(delta: float) -> void:
	if not fuites.coule():
		_avant_alarme = 0.0
		return
	_avant_alarme -= delta
	# L'alarme laisse finir la voix.
	if _avant_alarme <= 0.0 and not _voix.playing:
		_avant_alarme = _reglages_alarme["periode"]
		_alarme.play()


func _physics_process(delta: float) -> void:
	simulation.avancer(delta)
	combustible.avancer(delta)
	fuites.avancer(delta)
	commandes.avancer(delta)
	ameliorations.avancer(delta)
	chantier.avancer(delta)
	hangar.avancer(delta)
	arrimage.acces = _refectoire_ouvert()
	if clientele.logique == null:
		_ouvrir_aux_clients()
	clientele.avancer(delta)
	arrimage.ravitaillement.avancer(delta)
	arrimage.avancer(delta)
	if quai != null:
		quai.avancer(delta, arrimage.ravitaillement.prix)
	visiteurs.avancer(delta)
	defense.avancer(delta)
	defense.vivre(delta)
	journal.avancer(simulation.heures(delta), Terminal.alertes_en_cours(simulation, fuites, _noms))
	chaine.avancer(delta)
	_sonner(delta)
	for id: String in _eclairages:
		_eclairages[id].regler(simulation.est_alimente(id), simulation.est_en_secours(id), simulation.intrusion >= 0)
	for ascenseur: AscenseurVue in [$colonne/Ascenseur_clients, $colonne/Ascenseur_personnel]:
		ascenseur.alimenter(simulation.est_alimente(PlanStation.COLONNE))
	for portail: PortailVue in _portails:
		portail.alimenter(simulation.est_alimente(_portails[portail]))
	_joueur.respirer(simulation.souffle, simulation.air_respirable(), simulation.vertige())
	_regler_ambiante(delta)


## Sans courant dans la pièce du joueur, il ne reste presque aucune lumière ambiante.
func _regler_ambiante(delta: float) -> void:
	var piece: String = piece_du_joueur()
	if piece == "":
		return
	var claire: float = _ambiante(piece)
	var sombre: float = _reglages["ambiante_coupee"]
	_environnement.ambient_light_energy = move_toward(_environnement.ambient_light_energy,
		claire if simulation.est_alimente(piece) else sombre,
		(float(_reglages["ambiante"]) - sombre) * delta / float(_reglages["duree_transition"]))


## Lumière ambiante d'une pièce qui a du courant.
func _ambiante(piece: String) -> float:
	return float(_reglages["ambiante"]) * float(_ajustements.de(plan.types[piece])["ambiante"])


func piece_du_joueur() -> String:
	return plan.piece_au_point(_joueur.global_position + Vector3.UP * 0.5)


## La lumière de ces modules vient d'être réglée : la montrer aussitôt, même si le temps est arrêté.
func eclairer(type: String) -> void:
	for id: String in _eclairages:
		if plan.types[id] == type:
			_eclairages[id].ajuster(_ajustements.de(type))
	var ici: String = piece_du_joueur()
	if ici != "" and plan.types[ici] == type and simulation.est_alimente(ici):
		_environnement.ambient_light_energy = _ambiante(ici)


## Ferme un raccord libre, ou indique au-dessus où il mène.
func _equiper_raccord(id: String, nom: String) -> void:
	var pose: Transform3D = plan.poses[id] * PlanStation.raccords(plan.pieces[id])[nom]
	if plan.est_libre(id, nom):
		var bouchon: Node3D = (load("res://scenes/modules/bouchon.tscn") as PackedScene).instantiate()
		bouchon.transform = pose
		add_child(bouchon)
		_bouchons["%s/%s" % [id, nom]] = bouchon
		return
	var voisin: Dictionary = plan.pieces[plan.branchements["%s/%s" % [id, nom]]]
	var panneau: Label3D = Label3D.new()
	panneau.text = "%s  %s" % [voisin.get("numero", ""), String(voisin["nom"]).to_upper()]
	panneau.font_size = 64
	panneau.pixel_size = 0.0035
	panneau.outline_size = 0
	panneau.modulate = Color(0.95, 0.72, 0.15)
	panneau.shaded = false
	# Face à celui qui est dans la pièce et regarde le passage.
	panneau.transform = pose * Transform3D(Basis.IDENTITY,
		Vector3(0, plan.gabarit["passage_hauteur"] + 0.3, plan.gabarit["mur"] + 0.03))
	add_child(panneau)
	_eclairages[id].ajouter_texte(panneau)
