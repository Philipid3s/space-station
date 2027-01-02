class_name Defense
extends Node3D
## Tout ce qui menace la station et le joueur : le blob, l'incendie, les pannes électriques, les outils, l'isolement
## des modules et les blessures. Relie les règles (Intrus, Pannes, LanceFlammes, Isolement) à la station.

## Modules où passent les clients : envahis ou fermés, plus aucun vaisseau n'est reçu.
const CHEMIN_CLIENTS: Array[String] = ["baie", "bras", "controle", "cuisine"]

var intrus: Intrus
## L'incendie suit les mêmes règles que le blob, avec ses propres réglages.
var incendie: Intrus
var alarme: AlarmeIncendie
var pannes: Pannes
var isolement: Isolement
var arme: LanceFlammes

var _station: Station
var _joueur: Joueur
var _regles: Dictionary
var _vue: IntrusVue
var _feu: FeuVue
## Un extincteur par râtelier, avec sa charge.
var _extincteurs: Dictionary[RatelierVue, Extincteur] = {}
var _alarmes: Array[Interactif] = []
var _sas: Dictionary[String, SasModule] = {}
var _rateliers: Array[RatelierVue] = []
var _releve: bool = false
## Avancement du soin en cours, de 0 à 1.
var _soin: float = 0.0


func _init(station: Station, joueur: Joueur) -> void:
	name = "Defense"
	_station = station
	_joueur = joueur
	_regles = Reglages.charger("res://data/simulation.json")
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.randomize()
	intrus = Intrus.new(_regles["intrus"], station.simulation, hasard)
	incendie = Intrus.new(_regles["incendie"], station.simulation, hasard)
	alarme = AlarmeIncendie.new(_regles["alarme"], station.simulation)
	pannes = Pannes.new(_regles["pannes"], station.simulation, hasard)
	isolement = Isolement.new(_regles["isolement"], station.simulation)
	isolement.occupation = _occupation
	joueur.mains.charge = _charge
	arme = LanceFlammes.new(_regles["lance_flammes"], station.simulation)
	# Pour essayer sans attendre des jours : lancer le jeu avec « -- blob », « -- incendie » ou « -- panne ».
	if OS.is_debug_build() and "blob" in OS.get_cmdline_user_args():
		intrus.attente = station.simulation.heures(30.0)
	if OS.is_debug_build() and "incendie" in OS.get_cmdline_user_args():
		incendie.attente = station.simulation.heures(30.0)
	if OS.is_debug_build() and "panne" in OS.get_cmdline_user_args():
		pannes.attente = station.simulation.heures(30.0)


func _ready() -> void:
	_vue = IntrusVue.new(intrus)
	add_child(_vue)
	_feu = FeuVue.new(incendie)
	add_child(_feu)
	for id: String in _station.plan.pieces:
		equiper(id)
	var noms: Dictionary[String, String] = _station.plan.noms
	intrus.apparu.connect(func(piece: String) -> void:
		_station.journal.ajouter("Menace biologique : %s, niveau %d" % [noms[piece], _station.plan.numero_niveau(piece)]))
	intrus.fini.connect(func(piece: String) -> void:
		_station.journal.ajouter("Menace biologique écartée : %s" % noms[piece])
		_station.voix().annoncer("intrus_fini", "Fin de l'alerte. %s : menace écartée." % noms[piece]))
	incendie.apparu.connect(func(piece: String) -> void:
		_prevenir("Incendie : %s, niveau %d. Il y a un extincteur dans la colonne." % [noms[piece], _station.plan.numero_niveau(piece)]))
	incendie.fini.connect(func(piece: String) -> void: _prevenir("%s : incendie éteint." % noms[piece]))
	alarme.changee.connect(func(active: bool) -> void:
		if not active:
			_prevenir("Alarme incendie arrêtée.")
		elif incendie.piece == "":
			_prevenir("Alarme incendie déclenchée. Aucun feu détecté.")
		else:
			_prevenir("Alarme incendie : feu détecté, %s, niveau %d." % [noms[incendie.piece], _station.plan.numero_niveau(incendie.piece)]))
	pannes.apparue.connect(func(piece: String) -> void:
		_prevenir("Panne électrique : %s, niveau %d. La trousse est à la salle d'armes." % [noms[piece], _station.plan.numero_niveau(piece)]))
	pannes.reparee.connect(func(piece: String) -> void:
		_prevenir("%s : boîtier réparé. Remettez le courant." % noms[piece]))
	isolement.isole.connect(func(id: String) -> void:
		_station.journal.ajouter("%s : sas fermés, oxygène coupé" % noms[id])
		_station.voix().annoncer("isolement", "%s : isolement en cours. Sas fermés, arrivée d'oxygène coupée." % noms[id]))
	isolement.rouvert.connect(func(id: String) -> void:
		_station.voix().annoncer("isolement_fini", "%s : fin de l'isolement. Sas ouverts." % noms[id]))


## Un message à l'écran, que la voix ne sait pas encore dire. Le journal, lui, note déjà les alertes.
func _prevenir(message: String) -> void:
	_station.voix().montrer(message)


## Un sas à chaque raccord occupé d'une pièce, et ses râteliers.
func equiper(id: String) -> void:
	var plan: PlanStation = _station.plan
	for raccord: String in PlanStation.raccords(plan.pieces[id]):
		var voisin: String = plan.branchements.get("%s/%s" % [id, raccord], "")
		if voisin == "" or _sas.has(_cle(id, voisin)):
			continue
		var sas: SasModule = (load("res://scenes/modules/sas_module.tscn") as PackedScene).instantiate()
		sas.transform = plan.poses[id] * PlanStation.raccords(plan.pieces[id])[raccord]
		add_child(sas)
		_sas[_cle(id, voisin)] = sas
	for ratelier: Node in _station.get_node(id).find_children("*", "RatelierVue", true, false):
		(ratelier as RatelierVue).relier(_joueur.mains)
		_rateliers.append(ratelier)
		if (ratelier as RatelierVue).objet == Mains.EXTINCTEUR:
			_extincteurs[ratelier as RatelierVue] = Extincteur.new(_regles["extincteur"], _station.simulation)
	for boite: Node in _station.get_node(id).find_children("Alarme_feu", "Interactif", true, false):
		_alarmes.append(boite as Interactif)
		(boite as Interactif).utilise.connect(func(_qui: Joueur) -> void:
			var son: AudioStreamPlayer3D = boite.get_node("Son")
			son.stream = Sons.relais()
			son.play()
			alarme.basculer())
	for boitier: Node in _station.get_node(id).find_children("*", "BoitierVue", true, false):
		(boitier as BoitierVue).relier(pannes, _station.simulation, id, plan.numero_niveau(id), _joueur.mains)


func sas_entre(a: String, b: String) -> SasModule:
	return _sas.get(_cle(a, b))


static func _cle(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if a < b else [b, a])


func _du_chemin(id: String) -> bool:
	return _station.plan.types[id] in CHEMIN_CLIENTS


## On n'enferme personne.
func _occupation(id: String) -> String:
	if _station.plan.piece_au_point(_joueur.global_position + Vector3.UP * 0.5) == id:
		return "Vous êtes dans ce module"
	if _du_chemin(id) and _station.arrimage.etat != Arrimage.Etat.LIBRE:
		return "Des clients peuvent y passer : attendez leur départ"
	return ""


## Les règles seules, sans le joueur ni l'affichage.
func avancer(delta: float) -> void:
	var simulation: Simulation = _station.simulation
	if not _releve:
		_releve = true
		for id: String in _station.plan.pieces:
			if _station.plan.types[id] in _regles["intrus"]["modules"]:
				_vue.relever(id, _station.plan, _regles["intrus"]["pas"], _regles["lance_flammes"]["portee"])
			if _station.plan.types[id] in _regles["incendie"]["modules"]:
				_feu.relever(id, _station.plan, _regles["incendie"]["pas"], _regles["extincteur"]["portee"])
	var recus: bool = _station.arrimage.etat != Arrimage.Etat.LIBRE
	intrus.evitees.clear()
	for id: String in _station.plan.pieces:
		if isolement.fermee(id) or (recus and _du_chemin(id)):
			intrus.evitees.append(id)
	incendie.evitees = intrus.evitees
	pannes.evitees = intrus.evitees
	isolement.avancer(delta)
	alarme.avancer(delta)
	if not _station.visite_libre:
		intrus.avancer(delta, intrus.piece != "" and isolement.sans_air(intrus.piece))
		_bruler(delta)
	else:
		simulation.incendie = incendie.piece
	simulation.intrusion = -1 if intrus.piece == "" else _station.plan.numero_niveau(intrus.piece)
	_station.arrimage.quarantaine = alarme.active or _station.plan.pieces.keys().any(func(id: String) -> bool:
		return _du_chemin(id) and (id in [intrus.piece, incendie.piece] or isolement.fermee(id)))
	for hangar: Hangar in _station.hangars:
		hangar.bloque = hangar.piece() in [intrus.piece, incendie.piece] or isolement.fermee(hangar.piece())
	if _joueur.mains.trouver(Mains.LANCE_FLAMMES) == null and simulation.est_alimente(_armurerie()):
		arme.recharger(delta)
	for ratelier: RatelierVue in _extincteurs:
		if not ratelier.parti():
			_extincteurs[ratelier].recharger(delta)


## L'incendie et les pannes électriques. Un seul malheur à la fois : ils attendent la fin des autres.
func _bruler(delta: float) -> void:
	var simulation: Simulation = _station.simulation
	var calme: bool = [intrus.piece, incendie.piece, pannes.piece, _station.fuites.piece].all(func(id: String) -> bool: return id == "")
	if incendie.piece != "" or calme:
		incendie.avancer(delta, incendie.piece != "" and isolement.sans_air(incendie.piece))
	if calme and incendie.piece == "":
		pannes.avancer(delta)
	simulation.incendie = incendie.piece
	if incendie.piece == "":
		return
	simulation.bruler_l_air(simulation.heures(delta) * float(_regles["incendie"]["oxygene_par_foyer"]) * incendie.amas.size())
	# Négligé, il finit par griller le boîtier électrique du module.
	if incendie.amas.size() >= incendie.amas_au_plus() and pannes.piece == "" and pannes.a_un_boitier(incendie.piece):
		pannes.declencher(incendie.piece)


## Lance-flammes et extincteurs pleins, d'un coup. Pour les essais : un scénario relancé ne donne pas un outil vidé avant.
func remplir_les_outils() -> void:
	arme.remplir()
	for extincteur: Extincteur in _extincteurs.values():
		extincteur.remplir()


## Ce qu'il reste dans un outil porté.
func _charge(paquet: Mains.Paquet) -> float:
	if paquet.objet == Mains.LANCE_FLAMMES:
		return arme.part()
	if paquet.objet == Mains.EXTINCTEUR and paquet.origine != null:
		return _extincteurs[paquet.origine as RatelierVue].part()
	return -1.0


func _armurerie() -> String:
	return _station.plan.types.find_key("armurerie")


## Ce que le joueur fait et subit.
func vivre(delta: float) -> void:
	var simulation: Simulation = _station.simulation
	for cle: String in _sas:
		_sas[cle].regler(isolement.fermee(cle.get_slice("|", 0)) or isolement.fermee(cle.get_slice("|", 1)))
	for ratelier: RatelierVue in _rateliers:
		if ratelier.objet == Mains.LANCE_FLAMMES:
			ratelier.detail = " : " + LanceFlammes.niveau(arme.part())
			LanceFlammesVue.regler_cadran(ratelier.get_node("Objet"), arme.part())
		elif _extincteurs.has(ratelier):
			ratelier.detail = " : " + LanceFlammes.niveau(_extincteurs[ratelier].part())
	for boite: Interactif in _alarmes:
		boite.proposer("Arrêter l'alarme incendie" if alarme.active else "Déclencher l'alarme incendie")
	_tirer(delta)
	_arroser(delta)
	_se_soigner(delta)
	var blesse: bool = false
	for menace: Array in [[intrus, "sante"], [incendie, "incendie"]]:
		if (menace[0] as Intrus).touche(_joueur.global_position):
			blesse = true
			simulation.blesser(delta / float(_regles[menace[1]]["secondes_au_contact"]))
	simulation.repos = _station.plan.types.get(_station.plan.piece_au_point(_joueur.global_position + Vector3.UP * 0.5), "") == "chambre"
	_joueur.souffrir(simulation.sante, blesse)
	if simulation.sante <= 0.0:
		soigner()


func _tirer(delta: float) -> void:
	var vue: LanceFlammesVue = _joueur.arme()
	_joueur.aide = ""
	_joueur.aide_avancement = 0.0
	vue.tire = false
	LanceFlammesVue.regler_cadran(vue, arme.part())
	if _joueur.mains.objet != Mains.LANCE_FLAMMES:
		return
	var camera: Transform3D = _joueur.camera().global_transform
	var devant: Vector3 = -camera.basis.z
	# Sécurité : il ne s'allume pas vers quelqu'un.
	var quelqu_un: bool = _station.clientele.logique != null and _station.clientele.logique.clients.any(func(c: Client) -> bool:
		return arme.atteint(camera.origin, devant, Vector3(c.position.x, c.hauteur + 1.1, c.position.y), 0.6))
	_joueur.aide = "Sécurité : quelqu'un est devant" if quelqu_un else ("Réservoir vide : rapportez-le au râtelier" if arme.charge <= 0.0
		else "Clic gauche   tirer")
	if quelqu_un or not _joueur.appuie_sur_la_detente() or not arme.tirer(delta):
		return
	vue.tire = true
	_projeter(vue, camera.origin, devant, float(_regles["lance_flammes"]["portee"]))
	var touches: Array[int] = _touches(intrus, arme, camera.origin, devant)
	_vue.chauffer(touches)
	intrus.bruler(touches, delta)


## Le jet part là où le joueur regarde, et s'écrase sur ce qui l'arrête.
func _projeter(vue: LanceFlammesVue, yeux: Vector3, devant: Vector3, portee: float) -> void:
	var bout: Vector3 = yeux + devant * portee
	var choc: Dictionary = _joueur.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(yeux, bout, 1, [_joueur.get_rid()]))
	vue.projeter(choc.get("position", bout), choc.get("normal", Vector3.UP), not choc.is_empty())


## L'extincteur en main : le sien, avec sa charge.
func _arroser(delta: float) -> void:
	var vue: LanceFlammesVue = _joueur.arme(Mains.EXTINCTEUR)
	vue.tire = false
	if _joueur.mains.objet != Mains.EXTINCTEUR or _joueur.mains.tenu.origine == null:
		return
	var extincteur: Extincteur = _extincteurs[_joueur.mains.tenu.origine as RatelierVue]
	_joueur.aide = "Extincteur vide : raccrochez-le" if extincteur.charge <= 0.0 \
		else "Clic gauche   éteindre"
	if not _joueur.appuie_sur_la_detente() or not extincteur.tirer(delta):
		return
	vue.tire = true
	# Rien au milieu de l'écran pendant qu'on vise les flammes.
	_joueur.aide = ""
	var camera: Transform3D = _joueur.camera().global_transform
	_projeter(vue, camera.origin, -camera.basis.z, float(_regles["extincteur"]["portee"]))
	var touches: Array[int] = _touches(incendie, extincteur, camera.origin, -camera.basis.z)
	_feu.chauffer(touches)
	incendie.bruler(touches, delta)


## Un kit médical en main : maintenir le clic rend de la vie, et le kit est utilisé.
func _se_soigner(delta: float) -> void:
	var simulation: Simulation = _station.simulation
	if _joueur.mains.objet != Mains.KIT:
		_soin = 0.0
		return
	if simulation.sante >= 0.995:
		_joueur.aide = "Vous n'êtes pas blessé"
		return
	_joueur.aide = "Clic gauche   se soigner (maintenir)"
	_joueur.aide_avancement = _soin
	if not _joueur.appuie_sur_la_detente():
		_soin = 0.0
		return
	_soin += delta / float(_regles["sante"]["kit"]["duree"])
	if _soin >= 1.0:
		_soin = 0.0
		_joueur.mains.deposer(Mains.KIT)
		simulation.sante = minf(1.0, simulation.sante + float(_regles["sante"]["kit"]["vie"]))


## Les amas que ce jet atteint, sans mur entre les deux.
func _touches(cible: Intrus, jet: LanceFlammes, bouche: Vector3, devant: Vector3) -> Array[int]:
	var espace: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var liste: Array[int] = []
	for rang: int in cible.amas:
		var point: Vector3 = cible.position(rang)
		if jet.atteint(bouche, devant, point, cible.rayon(rang)):
			var choc: Dictionary = espace.intersect_ray(PhysicsRayQueryParameters3D.create(bouche, point, 1, [_joueur.get_rid()]))
			if choc.is_empty() or (choc["position"] as Vector3).distance_to(point) < 0.4:
				liste.append(rang)
	return liste


## Trop blessé, le joueur se réveille dans sa chambre, à moitié remis. Son sac est vide : les outils sont revenus à leur place.
func soigner() -> void:
	_station.simulation.sante = _regles["sante"]["au_reveil"]
	while _joueur.mains.trouver(Mains.KIT) != null:
		_joueur.mains.rendre(_joueur.mains.trouver(Mains.KIT))
		_station.simulation.ajouter(Mains.KIT, 1.0)
	_joueur.mains.vider()
	var chambre: String = _station.plan.types.find_key("chambre")
	_joueur.se_reveiller(_station.plan.poses[chambre] * Vector3(0, 0.05, -2.0))
	_station.journal.ajouter("Perte de connaissance : protocole médical activé")
	_station.voix().annoncer("soins", "Vous avez perdu connaissance. Le protocole médical vous a ramené dans votre chambre.")
