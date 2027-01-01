class_name Clientele
extends RefCounted
## Fait vivre les clients d'un vaisseau, sans affichage : ils sortent du sas, attendent au portail, montent
## ensemble au réfectoire, se servent, mangent à table et repartent ensemble. Règles dans tests/simulation.md.

signal descendu(client: Client)
signal remonte(client: Client)
## Le premier client est au guichet.
signal au_portail
## Un client prend ce plat dans l'armoire.
signal servi(client: Client, plat: String)

var clients: Array[Client] = []
var trajet: Trajet
## Place du joueur et son niveau, pour s'écarter de lui.
var joueur: Vector2 = Vector2.INF
var niveau_joueur: int = -1

## La machine à pâte du réfectoire, ou rien : les clients la lancent quand l'armoire est vide.
var machine: MachinePate = null
## Celui à qui le joueur parle : il ne bouge plus.
var interlocuteur: Client = null

var _regles: Dictionary
var _arrimage: Arrimage
var _portail: Portail
var _ascenseur: Ascenseur
var _hasard: RandomNumberGenerator = RandomNumberGenerator.new()
var _annonce: bool = false
var _tours: int = 0
## Celui pour qui le portail est ouvert.
var _passe: Client = null


func _init(regles: Dictionary, lieux: Trajet, arrimage: Arrimage, portail: Portail, ascenseur: Ascenseur, graine: int = 0) -> void:
	_regles = regles
	trajet = lieux
	_arrimage = arrimage
	_portail = portail
	_ascenseur = ascenseur
	_hasard.seed = graine if graine != 0 else randi()
	_arrimage.autonome = false
	_arrimage.amarre.connect(_debarquer)


func _debarquer() -> void:
	_annonce = false
	var attente: float = 0.0
	for visiteur: Visiteur in _arrimage.visiteurs:
		visiteur.present = false
		var client: Client = Client.new(visiteur)
		client.position = trajet.vaisseau
		client.hauteur = trajet.hauteurs[0]
		client.vitesse = _hasard.randf_range(_regles["vitesse"][0], _regles["vitesse"][1])
		client.temps = -attente
		attente += _hasard.randf_range(_regles["ecart_arrivee"][0], _regles["ecart_arrivee"][1])
		clients.append(client)
	_arrimage.dehors = clients.size()


## Tout le monde disparaît, où qu'il soit. Pour les essais.
func vider() -> void:
	for client: Client in clients.duplicate():
		remonte.emit(client)
	clients.clear()
	_passe = null
	if machine != null:
		machine.pour_client = false


## Place l'équipage qui vient d'arriver à cette étape de son trajet, les uns derrière les autres. Au-delà du
## portail, tout le monde est admis ; à table et au départ, tout le monde est servi. Pour les essais.
func placer_a(etape: Client.Etat) -> void:
	for rang: int in clients.size():
		var c: Client = clients[rang]
		descendu.emit(c)
		if etape >= Client.Etat.PORTAIL:
			_arrimage.laisser_entrer()
		while etape in [Client.Etat.VERS_TABLE, Client.Etat.DESCEND] and _arrimage.servir(c.visiteur) != "":
			if etape == Client.Etat.VERS_TABLE:
				c.plats.assign(["pate", "jus"])
		c.fini = etape == Client.Etat.DESCEND
		_tours += 1
		c.tour = _tours
		c.niveau = Trajet.ARRIMAGE if etape <= Client.Etat.MONTE else Trajet.REFECTOIRE
		c.hauteur = trajet.hauteurs[c.niveau]
		var arrivee: Vector2 = trajet.palier
		var depuis: Vector2 = trajet.portail + trajet.entree
		match etape:
			Client.Etat.ARRIVE:
				arrivee = trajet.guichet
				depuis = trajet.sas
			Client.Etat.SE_SERT, Client.Etat.VERS_TABLE:
				arrivee = trajet.armoire
				depuis = trajet.palier
			Client.Etat.A_LA_MACHINE:
				arrivee = trajet.machine
				depuis = trajet.palier
			Client.Etat.DESCEND:
				depuis = trajet.armoire
		c.position = _en_chemin(c.niveau, arrivee, depuis, 1.4 + 1.1 * rang)
		c.face = (arrivee - c.position).normalized()
		c.passer_a(etape)


## À cette distance de l'arrivée, sur le chemin qui y mène.
func _en_chemin(niveau: int, arrivee: Vector2, depuis: Vector2, distance: float) -> Vector2:
	var ici: Vector2 = arrivee
	for etape: Vector2 in trajet.chemins[niveau].chemin(arrivee, depuis):
		if ici.distance_to(etape) >= distance:
			return ici.move_toward(etape, distance)
		distance -= ici.distance_to(etape)
		ici = etape
	return ici


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	_ascenseur.attend_equipage = false
	for client: Client in clients.duplicate():
		if client == interlocuteur:
			_ecouter(client, delta)
			continue
		client.temps += delta
		var avant: Vector2 = client.position
		_vivre(client, delta)
		client.allure = avant.distance_to(client.position) / maxf(delta, 0.0001)
		if client.geste == Client.Geste.MARCHE and client.allure < 0.15:
			client.geste = Client.Geste.DEBOUT
	_ecarter(delta)
	_arrimage.dehors = clients.size()


## Celui à qui le joueur parle reste où il est : debout, il se tourne vers lui.
func _ecouter(c: Client, delta: float) -> void:
	c.allure = 0.0
	if c.geste == Client.Geste.MARCHE:
		c.geste = Client.Geste.DEBOUT
	if not c.est_assis() and joueur != Vector2.INF:
		_regarder(c, joueur, delta)


## Vrai si le joueur peut lui parler : ni au portail, ni en ascenseur ou devant ses portes, ni les mains dans l'armoire.
func abordable(c: Client) -> bool:
	if c == _passe or c.dans_cabine or c.geste in [Client.Geste.S_ASSOIT, Client.Geste.SE_LEVE, Client.Geste.SE_SERT, Client.Geste.APPUIE]:
		return false
	if c.etat in [Client.Etat.DEHORS, Client.Etat.ARRIVE, Client.Etat.GUICHET, Client.Etat.PORTAIL, Client.Etat.EMBARQUE, Client.Etat.PARTI]:
		return false
	return c.est_assis() or c.position.distance_to(trajet.palier) > 1.6


func _vivre(c: Client, delta: float) -> void:
	match c.etat:
		Client.Etat.DEHORS:
			if c.temps >= 0.0:
				c.passer_a(Client.Etat.ARRIVE)
				descendu.emit(c)
		Client.Etat.ARRIVE:
			if _juge(c):
				return
			if _arrimage.visiteurs[0] == c.visiteur:
				c.passer_a(Client.Etat.GUICHET)
			elif _aller(c, _devant_siege(c, trajet.bancs), delta):
				c.passer_a(Client.Etat.BANC)
		Client.Etat.BANC:
			if c.visiteur == (null if _arrimage.visiteurs.is_empty() else _arrimage.visiteurs[0]) or not c.visiteur in _arrimage.visiteurs:
				if _se_lever(c, delta):
					if not _juge(c):
						c.passer_a(Client.Etat.GUICHET)
			else:
				_s_asseoir(c, delta)
		Client.Etat.GUICHET:
			if _juge(c):
				return
			if _aller(c, trajet.guichet, delta):
				_regarder(c, trajet.portail, delta)
				c.visiteur.present = true
				if not _annonce:
					_annonce = true
					au_portail.emit()
		Client.Etat.PORTAIL:
			if _franchir(c, trajet.entree, delta):
				c.passer_a(Client.Etat.MONTE)
		Client.Etat.MONTE:
			if _prendre_ascenseur(c, Trajet.REFECTOIRE, delta):
				_tours += 1
				c.tour = _tours
				c.passer_a(Client.Etat.SE_SERT)
			elif c.temps > float(_regles["patience"]) and not c.dans_cabine and not _ascenseur.en_service:
				_renoncer(c)
		Client.Etat.SE_SERT:
			_se_servir(c, delta)
		Client.Etat.A_LA_MACHINE:
			_cuisiner(c, delta)
		Client.Etat.VERS_TABLE:
			if _aller(c, _devant_siege(c, trajet.places), delta):
				c.passer_a(Client.Etat.MANGE)
		Client.Etat.MANGE:
			_manger(c, delta)
		Client.Etat.AU_BAR:
			_patienter_au_bar(c, delta)
		Client.Etat.DESCEND:
			if _prendre_ascenseur(c, Trajet.ARRIMAGE, delta):
				c.passer_a(Client.Etat.SORT)
		Client.Etat.SORT:
			if _franchir(c, -trajet.entree, delta):
				c.passer_a(Client.Etat.EMBARQUE)
		Client.Etat.EMBARQUE:
			if _aller(c, trajet.vaisseau, delta):
				c.passer_a(Client.Etat.PARTI)
				clients.erase(c)
				remonte.emit(c)


## Deux personnes debout ne se rentrent jamais dedans : au pire, elles s'écartent d'un pas.
func _ecarter(delta: float) -> void:
	var place: float = float(_regles["distance"]) * 0.6
	for i: int in clients.size():
		for j: int in range(i + 1, clients.size()):
			var a: Client = clients[i]
			var b: Client = clients[j]
			if a.niveau != b.niveau or a.dans_cabine or b.dans_cabine or a.est_assis() or b.est_assis() \
					or a.etat in [Client.Etat.DEHORS, Client.Etat.PARTI] or b.etat in [Client.Etat.DEHORS, Client.Etat.PARTI]:
				continue
			var ecart: Vector2 = b.position - a.position
			if ecart.length() >= place:
				continue
			var pas: Vector2 = (ecart.normalized() if ecart.length() > 0.01 else a.face.rotated(PI / 2.0)) * delta * 0.5
			if trajet.chemins[a.niveau].libre(a.position - pas):
				a.position -= pas
			if trajet.chemins[b.niveau].libre(b.position + pas):
				b.position += pas


## Le joueur a décidé, ou le vaisseau n'attend plus.
func _juge(c: Client) -> bool:
	if c.visiteur in _arrimage.visiteurs:
		return false
	c.siege = -1
	c.passer_a(Client.Etat.PORTAIL if c.visiteur.admis else Client.Etat.EMBARQUE)
	return true


# --- Marcher ---

func _regarder(c: Client, point: Vector2, delta: float) -> void:
	_tourner(c, point - c.position, delta)


func _tourner(c: Client, vers: Vector2, delta: float) -> void:
	if vers.length() < 0.01:
		return
	var ecart: float = c.face.angle_to(vers)
	var tour: float = deg_to_rad(_regles["demi_tour"]) * delta
	c.face = c.face.rotated(clampf(ecart * minf(1.0, delta * 9.0), -tour, tour))


## Ceux qui gênent au même niveau. Les gens assis ou dans la cabine n'en font pas partie.
func _voisins(c: Client) -> Array[Vector2]:
	var gens: Array[Vector2] = []
	for autre: Client in clients:
		if autre != c and autre.niveau == c.niveau and autre.etat != Client.Etat.DEHORS and not autre.est_assis() and not autre.dans_cabine:
			gens.append(autre.position)
	if niveau_joueur == c.niveau and joueur.is_finite():
		gens.append(joueur)
	return gens


## Ceux qui marchent devant lui dans le même sens.
func _devant(c: Client, vers: Vector2) -> Array[Vector2]:
	var gens: Array[Vector2] = []
	for autre: Client in clients:
		if autre == c or autre.niveau != c.niveau or autre.etat == Client.Etat.DEHORS or autre.est_assis() or autre.dans_cabine:
			continue
		var ecart: Vector2 = autre.position - c.position
		if autre.allure > 0.3 and autre.face.dot(vers) > 0.6 and ecart.length() < float(_regles["file"]) and ecart.normalized().dot(vers) > 0.5:
			gens.append(autre.position)
	return gens


## Un pas vers ce point, en contournant meubles et gens. Vrai une fois arrivé.
func _aller(c: Client, point: Vector2, delta: float) -> bool:
	c.geste = Client.Geste.MARCHE
	var plan: Chemins = trajet.chemins[c.niveau]
	if c.but != point:
		c.but = point
		c.bloque = 0.0
		c.route = plan.chemin(c.position, point)
	while not c.route.is_empty() and c.position.distance_to(c.route[0]) < (0.12 if c.route.size() == 1 else 0.3):
		c.route.pop_front()
	if c.route.is_empty():
		c.geste = Client.Geste.DEBOUT
		return c.position.distance_to(point) < 0.6
	c.elan = maxf(0.0, c.elan - delta)
	var vers: Vector2 = (c.route[0] - c.position).normalized()
	var envie: Vector2 = vers
	var distance: float = _regles["distance"]
	var frein: float = 1.0
	var devant: Array[Vector2] = _devant(c, vers)
	for autre: Vector2 in devant:
		# En file : on règle son pas sur celui de devant, sans le doubler.
		var file: float = _regles["file"]
		frein = minf(frein, clampf((c.position.distance_to(autre) - file * 0.6) / (file * 0.4), 0.0, 1.0))
	for autre: Vector2 in _voisins(c):
		if autre in devant:
			continue
		var ecart: Vector2 = c.position - autre
		var loin: float = ecart.length()
		if loin > distance * 1.8 or loin < 0.001:
			continue
		var force: float = 1.0 - loin / (distance * 1.8)
		if vers.dot(-ecart / loin) > 0.2:
			# Quelqu'un devant : on se croise par la droite, et on ralentit.
			envie += vers.rotated(PI / 2.0) * force * 1.6
			if loin < distance and c.elan == 0.0:
				frein = minf(frein, maxf(0.0, (loin - distance * 0.6) / (distance * 0.4)))
		if loin < distance:
			envie += ecart / loin * force
	var reste: float = c.position.distance_to(c.route[0]) if c.route.size() == 1 else 1.0
	var pas: float = c.vitesse * delta * frein * clampf(reste / 0.4, 0.35, 1.0)
	var suite: Vector2 = c.position + envie.normalized() * pas
	if not plan.libre(suite) and plan.libre(c.position):
		suite = c.position + vers * pas
	if pas < c.vitesse * delta * 0.2:
		c.bloque += delta
		if c.bloque > 1.2:
			c.bloque = 0.0
			c.elan = 1.0
			var detour: Array[Vector2] = plan.chemin(c.position, point, _voisins(c))
			if not detour.is_empty():
				c.route = detour
				c.position += _ecart_possible(c, plan) * delta
				return false
	else:
		c.bloque = maxf(0.0, c.bloque - delta)
	c.position = suite
	_tourner(c, vers if frein < 0.3 else envie, delta)
	return false


## Petit pas de côté quand quelqu'un barre le passage.
func _ecart_possible(c: Client, plan: Chemins) -> Vector2:
	for angle: float in [PI / 2.0, -PI / 2.0, PI]:
		var sens: Vector2 = c.face.rotated(angle)
		if plan.libre(c.position + sens * 0.3):
			return sens * 0.4
	return Vector2.ZERO


# --- S'asseoir ---

## Choisit un siège libre et renvoie l'endroit où se tenir avant de s'y asseoir.
func _devant_siege(c: Client, sieges: Array[Transform3D]) -> Vector2:
	if c.siege < 0:
		var pris: Array[int] = []
		for autre: Client in clients:
			if autre != c and autre.siege >= 0 and autre.niveau == c.niveau and autre.siege < sieges.size() \
					and sieges[autre.siege].origin.is_equal_approx(autre.assise.origin):
				pris.append(autre.siege)
		var libres: Array[int] = []
		for k: int in sieges.size():
			var siege: Vector2 = Vector2(sieges[k].origin.x, sieges[k].origin.z)
			if not k in pris and not (niveau_joueur == c.niveau and joueur.distance_to(siege) < 0.8):
				libres.append(k)
		if libres.is_empty():
			return c.position
		# À côté des siens s'il y en a déjà à table, sinon la table la plus proche.
		var repere: Vector2 = c.position if sieges != trajet.bar else Vector2(trajet.ecran.x, trajet.ecran.z)
		if not pris.is_empty():
			repere = Vector2(sieges[pris[0]].origin.x, sieges[pris[0]].origin.z)
		libres.sort_custom(func(a: int, b: int) -> bool:
			return Vector2(sieges[a].origin.x, sieges[a].origin.z).distance_to(repere) < Vector2(sieges[b].origin.x, sieges[b].origin.z).distance_to(repere))
		c.siege = libres[0]
		c.assise = sieges[c.siege]
		c.cote = 0.0
		if sieges == trajet.bar:
			c.cote = 1.0 if (c.assise.affine_inverse() * Vector3(c.position.x, 0, c.position.y)).x > 0.0 else -1.0
			if not trajet.chemins[c.niveau].libre(_devant_l_assise(c)):
				c.cote = -c.cote
	if c.cote != 0.0:
		return trajet.chemins[c.niveau].proche(_devant_l_assise(c))
	return trajet.chemins[c.niveau].proche(Vector2(c.assise.origin.x, c.assise.origin.z))


## Glisse de sa place debout jusqu'au siège. Vrai une fois assis.
func _s_asseoir(c: Client, delta: float) -> bool:
	if c.siege < 0:
		c.geste = Client.Geste.DEBOUT
		return false
	if not c.est_assis():
		var devant: Vector3 = -c.assise.basis.z
		# Il se glisse entre le siège et la table, puis s'assoit sur place.
		var debout: Vector2 = _devant_l_assise(c)
		if c.position.distance_to(debout) > 0.03:
			c.geste = Client.Geste.MARCHE
			c.position = c.position.move_toward(debout, c.vitesse * 0.6 * delta)
			_tourner(c, Vector2(devant.x, devant.z), delta * 0.6)
			return false
		# On se tourne avant de s'asseoir.
		_tourner(c, Vector2(devant.x, devant.z), delta)
		c.geste = Client.Geste.DEBOUT
		if absf(c.face.angle_to(Vector2(devant.x, devant.z))) > 0.12:
			return false
		c.geste = Client.Geste.S_ASSOIT
		c.temps = 0.0
		c.route.assign([c.position])
	if c.geste == Client.Geste.S_ASSOIT:
		var part: float = clampf(c.temps / float(_regles["assise"]), 0.0, 1.0)
		c.position = c.route[0].lerp(Vector2(c.assise.origin.x, c.assise.origin.z), smoothstep(0.1, 0.8, part))
		if part >= 1.0:
			c.geste = Client.Geste.ASSIS
			c.temps = 0.0
	return c.geste != Client.Geste.S_ASSOIT


## Où il se tient debout : juste devant son siège, ou à côté d'un tabouret de bar.
func _devant_l_assise(c: Client) -> Vector2:
	if c.cote != 0.0:
		var pied: Vector3 = c.assise * Vector3(0.5 * c.cote, 0.0, 0.1)
		return Vector2(pied.x, pied.z)
	var devant: Vector3 = c.assise.origin - c.assise.basis.z.normalized() * 0.12
	return Vector2(devant.x, devant.z)


## Vrai une fois debout devant le siège.
func _se_lever(c: Client, _delta: float) -> bool:
	if not c.est_assis():
		return true
	if c.geste != Client.Geste.SE_LEVE:
		c.geste = Client.Geste.SE_LEVE
		c.temps = 0.0
		c.route.assign([_devant_l_assise(c)])
	var part: float = clampf(c.temps / float(_regles["assise"]), 0.0, 1.0)
	c.position = Vector2(c.assise.origin.x, c.assise.origin.z).lerp(c.route[0], smoothstep(0.2, 0.9, part))
	if part < 1.0:
		return false
	c.geste = Client.Geste.DEBOUT
	c.siege = -1
	return true


# --- Portail et ascenseur ---

## Passe le portail dans ce sens. Il ne s'ouvre qu'à une personne à la fois, autorisée au pupitre, ou qui sort.
func _franchir(c: Client, sens: Vector2, delta: float) -> bool:
	var cote: float = (c.position - trajet.portail).dot(sens)
	if cote > 0.75:
		if _passe == c:
			_passe = null
		return true
	if cote > -1.0 and _passe == c:
		# Dans l'ouverture : tout droit.
		c.geste = Client.Geste.MARCHE
		var au_milieu: Vector2 = trajet.portail + sens * maxf(cote, -1.0)
		c.position = c.position.move_toward(au_milieu + sens * 0.4, c.vitesse * delta)
		_tourner(c, sens, delta)
		return false
	if _passe != null and not _passe in clients:
		_passe = null
	if not _aller(c, trajet.portail - sens * (0.8 if _passe == null or _passe == c else 1.5), delta) and cote < -1.0:
		return false
	_tourner(c, sens, delta)
	if _passe == null and (_portail.ouvert or _portail.autoriser()):
		_passe = c
	elif _passe == c and not _portail.ouvert:
		_portail.autoriser()
	return false


## Vrai si l'équipage attend encore quelqu'un avant de fermer les portes.
func _attend_du_monde(c: Client) -> bool:
	var depuis: float = c.temps
	for autre: Client in clients:
		if autre != c and autre.dans_cabine and autre.etat == c.etat:
			depuis = minf(depuis, autre.temps)
			# Il passe encore la porte.
			if autre.position.distance_to(_sa_place(autre)) > 0.15:
				return true
	# Plus de place : on part, les autres prendront le voyage suivant.
	if clients.filter(func(autre: Client) -> bool: return autre.dans_cabine).size() >= trajet.cabine.size():
		return false
	var au_portail_aussi: bool = niveau_joueur == Trajet.ARRIMAGE and joueur.distance_to(trajet.portail) < 4.0
	var patience: float = _regles["attente_au_portail"] if au_portail_aussi else _regles["attente_groupe"]
	for autre: Client in clients:
		if autre == c or autre.dans_cabine:
			continue
		if c.etat == Client.Etat.MONTE:
			if autre.etat == Client.Etat.PORTAIL or autre.etat == Client.Etat.MONTE:
				return true
			# Pas encore contrôlé : on lui laisse sa chance, un moment.
			if autre.etat < Client.Etat.PORTAIL and depuis < patience:
				return true
		elif autre.etat == Client.Etat.DESCEND and autre.niveau == c.niveau:
			return true
	return false


## Vrai une fois sorti de la cabine au bon niveau.
func _prendre_ascenseur(c: Client, vers: int, delta: float) -> bool:
	var ouvert: bool = _ascenseur.etat == Ascenseur.Etat.OUVERT and _ascenseur.portes >= 1.0
	if c.dans_cabine:
		c.hauteur = _ascenseur.hauteur
		c.niveau = _ascenseur.niveau if _ascenseur.etat != Ascenseur.Etat.TRAJET else c.niveau
		if ouvert and _ascenseur.niveau == vers:
			# On sort un par un, le plus près des portes d'abord.
			if not _sortie_libre(c):
				c.geste = Client.Geste.DEBOUT
				return false
			c.geste = Client.Geste.MARCHE
			c.position = c.position.move_toward(trajet.palier, c.vitesse * delta)
			_tourner(c, trajet.palier - c.position, delta)
			if c.position.distance_to(trajet.palier) < 0.35:
				c.dans_cabine = false
				c.hauteur = trajet.hauteurs[vers]
				c.siege = -1
				return true
			return false
		# Chacun va à sa place, puis se retourne vers les portes.
		var place: Vector2 = _sa_place(c)
		if c.position.distance_to(place) > 0.05:
			c.geste = Client.Geste.MARCHE
			_tourner(c, place - c.position, delta)
			c.position = c.position.move_toward(place, c.vitesse * delta)
		else:
			c.geste = Client.Geste.DEBOUT
			_regarder(c, trajet.palier, delta)
			if ouvert and _attend_du_monde(c):
				_ascenseur.attend_equipage = true
			elif ouvert:
				_ascenseur.appeler(vers)
			elif _ascenseur.etat == Ascenseur.Etat.FERMETURE and _attend_du_monde(c):
				# Un collègue arrive au dernier moment : on lui rouvre.
				_ascenseur.appeler(c.niveau)
		return false
	if c.niveau == vers and not c.dans_cabine:
		return true
	var place_libre: int = _place_en_cabine(c)
	if place_libre >= 0 and ouvert and _ascenseur.niveau == c.niveau and _ascenseur.destination == c.niveau and not _on_en_sort(c.niveau):
		# Celui d'avant passe la porte : on lui laisse le temps.
		if c.position.distance_to(trajet.palier) < 1.2 and clients.any(func(autre: Client) -> bool:
				return autre.dans_cabine and autre.position.distance_to(c.position) < float(_regles["distance"])):
			c.geste = Client.Geste.DEBOUT
			_regarder(c, trajet.palier + trajet.entree, delta)
			return false
		# Dès qu'il est devant les portes, il entre, même si un autre est à côté.
		if _aller(c, trajet.palier, delta) or c.position.distance_to(trajet.palier) < 0.85:
			c.siege = place_libre
			c.dans_cabine = true
		return false
	# Il attend un peu sur le côté, pour laisser sortir.
	var rang: int = 0
	for autre: Client in clients:
		if autre == c:
			break
		if autre.etat == c.etat and autre.niveau == c.niveau and not autre.dans_cabine:
			rang += 1
	var cote: float = 0.9 if rang % 2 == 0 else -0.9
	var devant: Vector2 = trajet.palier - trajet.entree * (0.5 + 0.8 * floorf(rang / 2.0)) + Vector2(cote, 0)
	if _aller(c, trajet.chemins[c.niveau].proche(devant), delta):
		_regarder(c, trajet.palier, delta)
		# Il n'appelle qu'une cabine vide : ceux du voyage d'avant ont le temps d'en sortir.
		if not clients.any(func(autre: Client) -> bool: return autre.dans_cabine) and not _on_y_monte(c.niveau):
			_ascenseur.appeler(c.niveau)
	return false


## Vrai si, à l'autre niveau, des gens s'apprêtent à entrer dans la cabine : elle les prend d'abord. Sans cela,
## chaque niveau la rappellerait dès que ses portes se ferment, et elle ne partirait jamais.
func _on_y_monte(niveau: int) -> bool:
	var ici: int = _ascenseur.niveau
	if ici == niveau or _ascenseur.etat == Ascenseur.Etat.TRAJET:
		return false
	var voulu: Client.Etat = Client.Etat.MONTE if ici == Trajet.ARRIMAGE else Client.Etat.DESCEND
	return clients.any(func(autre: Client) -> bool:
		return autre.niveau == ici and autre.etat == voulu and not autre.dans_cabine and autre.position.distance_to(trajet.palier) < 3.0)


## Vrai si personne ne le précède de trop près vers la sortie de la cabine.
func _sortie_libre(c: Client) -> bool:
	var ici: float = c.position.distance_to(trajet.palier)
	for autre: Client in clients:
		if autre == c or autre.niveau != c.niveau or autre.etat == Client.Etat.DEHORS or autre.est_assis():
			continue
		var la: float = autre.position.distance_to(trajet.palier)
		if autre.dans_cabine:
			if la < ici or (la == ici and clients.find(autre) < clients.find(c)):
				if autre.position.distance_to(c.position) < 1.0:
					return false
		elif la < float(_regles["distance"]) and autre.position.distance_to(c.position) < 1.3 and autre.allure > 0.05:
			return false
	return true


func _sa_place(c: Client) -> Vector2:
	return trajet.cabine[clampi(c.siege, 0, trajet.cabine.size() - 1)]


func _on_en_sort(niveau: int) -> bool:
	for autre: Client in clients:
		if autre.dans_cabine and (Trajet.REFECTOIRE if autre.etat == Client.Etat.MONTE else Trajet.ARRIMAGE) == niveau:
			return true
	return false


func _place_en_cabine(c: Client) -> int:
	for k: int in trajet.cabine.size():
		if not clients.any(func(autre: Client) -> bool: return autre != c and autre.dans_cabine and autre.siege == k):
			return k
	return -1


# --- Au réfectoire ---

func _se_servir(c: Client, delta: float) -> void:
	if _rappeles() and c.plats.is_empty():
		_renoncer(c)
		return
	# Rien pour lui dans l'armoire : il se fait son plat à la machine, si elle peut.
	if c.choix == "" and not c.visiteur.envies.is_empty() and _arrimage.plat_pour(c.visiteur) == "" and _peut_cuisiner(c):
		c.passer_a(Client.Etat.A_LA_MACHINE)
		return
	# Un seul devant l'armoire, les autres font la queue derrière lui.
	var rang: int = 0
	for autre: Client in clients:
		if autre.etat == Client.Etat.SE_SERT and autre.tour < c.tour:
			rang += 1
	var file: Vector2 = (trajet.armoire - trajet.rayon).normalized()
	if not _aller(c, trajet.chemins[c.niveau].proche(trajet.armoire + file * 0.95 * rang), delta) or rang > 0:
		if rang > 0:
			c.temps = 0.0
			if c.geste == Client.Geste.DEBOUT:
				_regarder(c, trajet.rayon, delta)
		elif c.geste == Client.Geste.MARCHE:
			c.temps = 0.0
		return
	_regarder(c, trajet.rayon, delta)
	if c.choix == "":
		c.choix = _arrimage.plat_pour(c.visiteur)
		if c.choix != "":
			c.temps = 0.0
	if c.choix != "":
		_prendre(c)
	elif c.visiteur.envies.is_empty() or not c.plats.is_empty() or c.temps > float(_regles["patience"]):
		_passer_a_table(c)
	else:
		c.geste = Client.Geste.DEBOUT


## Il ouvre, tend la main, prend le plat à mi-geste, puis le ramène contre lui.
func _prendre(c: Client) -> void:
	c.geste = Client.Geste.SE_SERT
	if not c.choix in c.plats and c.part_du_service(_regles) >= float(_regles["prise"]):
		# Le joueur a pu vider l'armoire entre-temps.
		if _arrimage.plat_pour(c.visiteur) != c.choix:
			c.choix = ""
			return
		c.plats.append(_arrimage.servir(c.visiteur))
		servi.emit(c, c.choix)
	if c.temps >= float(_regles["service"]):
		c.temps = 0.0
		c.choix = ""


## Avec ce qu'il a pu avoir, ou rien.
func _passer_a_table(c: Client) -> void:
	_arrimage.oublier(c.visiteur)
	if c.plats.is_empty():
		_renoncer(c)
	else:
		c.passer_a(Client.Etat.VERS_TABLE)


# --- À la machine à pâte ---

func _peut_cuisiner(c: Client) -> bool:
	return machine != null and machine.etat() != MachinePate.Etat.SANS_COURANT and c.visiteur.envies.any(
		func(plat: String) -> bool: return machine.manque(plat) == "")


## Il lance sa recette, attend, prend son plat et paie. Un seul à la fois, les autres derrière lui.
func _cuisiner(c: Client, delta: float) -> void:
	if _rappeles() and not c.choix in c.plats:
		_laisser_la_machine(c)
		_passer_a_table(c)
		return
	if c.commande == "" and _arrimage.plat_pour(c.visiteur) != "":
		# Le joueur vient de remplir l'armoire.
		c.passer_a(Client.Etat.SE_SERT)
		return
	var rang: int = 0
	for autre: Client in clients:
		if autre != c and autre.etat == Client.Etat.A_LA_MACHINE and _passe_avant(autre, c):
			rang += 1
	var file: Vector2 = (trajet.machine - trajet.appareil).normalized()
	var place: Vector2 = trajet.chemins[c.niveau].proche(trajet.machine + file * 0.95 * rang)
	# Gêné par quelqu'un à deux pas, il tend le bras au lieu d'attendre.
	var a_portee: bool = c.commande != "" or (c.position.distance_to(place) < 0.7 and c.allure < 0.1)
	if (not a_portee and not _aller(c, place, delta)) or rang > 0:
		c.temps = 0.0
		if c.geste == Client.Geste.DEBOUT:
			_regarder(c, trajet.appareil, delta)
		return
	_regarder(c, trajet.appareil, delta)
	c.geste = Client.Geste.DEBOUT
	if c.lancee:
		_attendre_son_plat(c)
	elif c.visiteur.envies.is_empty():
		_passer_a_table(c)
	else:
		_commander(c)


## Celui qui a commencé d'abord, puis le plus près : personne ne barre la route à celui de devant.
func _passe_avant(a: Client, b: Client) -> bool:
	if (a.commande != "") != (b.commande != ""):
		return a.commande != ""
	var ecart: float = a.position.distance_to(trajet.machine) - b.position.distance_to(trajet.machine)
	return a.tour < b.tour if absf(ecart) < 0.05 else ecart < 0.0


## Il appuie sur le bouton de sa recette.
func _commander(c: Client) -> void:
	if c.commande == "":
		var possibles: Array = c.visiteur.envies.filter(func(plat: String) -> bool: return machine.manque(plat) == "")
		if machine.etat() == MachinePate.Etat.LIBRE and not possibles.is_empty():
			c.commande = possibles[0]
			c.temps = 0.0
		elif c.temps > float(_regles["patience"]):
			_passer_a_table(c)
		return
	c.geste = Client.Geste.APPUIE
	if c.temps < float(_regles["appui"]):
		return
	# Le joueur a pu la lancer avant lui.
	c.lancee = machine.lancer(c.commande, true)
	c.commande = c.commande if c.lancee else ""
	c.temps = 0.0


func _attendre_son_plat(c: Client) -> void:
	if c.choix != "":
		c.geste = Client.Geste.SE_SERT
		if not c.choix in c.plats and c.part_du_service(_regles) >= float(_regles["prise"]):
			c.plats.append(machine.retirer())
			_arrimage.servir_a_la_machine(c.visiteur, c.choix)
			servi.emit(c, c.choix)
		if c.temps >= float(_regles["service"]):
			_laisser_la_machine(c)
	elif machine.etat() == MachinePate.Etat.PLAT_PRET:
		c.choix = c.commande
		c.temps = 0.0
	elif c.temps > float(_regles["patience"]):
		_laisser_la_machine(c)
		_passer_a_table(c)


## Le plat qu'il abandonne reste sur le plateau, pour le joueur.
func _laisser_la_machine(c: Client) -> void:
	if c.lancee and not c.choix in c.plats:
		machine.pour_client = false
	c.commande = ""
	c.lancee = false
	c.choix = ""
	c.temps = 0.0


func _manger(c: Client, delta: float) -> void:
	if c.fini:
		# Les autres ont presque fini : il les attend à table. Sinon il va au bar, devant la télévision.
		var attente: float = _reste_a_attendre()
		if c.geste != Client.Geste.SE_LEVE and c.est_assis() and attente > 0.0 and attente < float(_regles["attente_a_table"]) and not _rappeles():
			c.geste = Client.Geste.ASSIS
		elif _se_lever(c, delta):
			c.passer_a(Client.Etat.DESCEND if attente <= 0.0 or _rappeles() else Client.Etat.AU_BAR)
		return
	if not _s_asseoir(c, delta):
		if c.siege < 0:
			c.fini = c.temps > 5.0
		return
	var mange: bool = "pate" in c.plats
	c.geste = Client.Geste.MANGE if mange else Client.Geste.BOIT
	c.fin_du_repas = _duree_repas(c, mange)
	if c.temps > c.fin_du_repas or _rappeles():
		c.plats.clear()
		c.fini = true


## Toujours la même pour une même personne.
func _duree_repas(c: Client, mange: bool) -> float:
	var bornes: Array = _regles["repas" if mange else "boisson"]
	return lerpf(bornes[0], bornes[1], fposmod(c.vitesse * 37.0, 1.0))


## Secondes avant que le dernier de l'équipage ait fini. Zéro si tout le monde a fini.
func _reste_a_attendre() -> float:
	var reste: float = 0.0
	for autre: Client in clients:
		if not autre.est_entre() or autre.etat >= Client.Etat.DESCEND or autre.fini:
			continue
		if autre.etat == Client.Etat.MANGE:
			reste = maxf(reste, _duree_repas(autre, "pate" in autre.plats) - autre.temps)
		else:
			reste = maxf(reste, 100.0)
	return reste


## Il attend ses équipiers sur un tabouret du bar, en regardant la chaîne.
func _patienter_au_bar(c: Client, delta: float) -> void:
	if _reste_a_attendre() <= 0.0 or _rappeles():
		c.regarde = Vector3.INF
		if _se_lever(c, delta):
			c.siege = -1
			c.passer_a(Client.Etat.DESCEND)
		return
	c.regarde = trajet.ecran
	if c.est_assis() or c.but == Vector2.ZERO:
		_s_asseoir(c, delta)
	elif _aller(c, _devant_siege(c, trajet.bar), delta) and c.siege >= 0:
		c.but = Vector2.ZERO


## Le vaisseau va partir : tout le monde rentre.
func _rappeles() -> bool:
	return _arrimage.attente <= 0.0


func _renoncer(c: Client) -> void:
	_arrimage.oublier(c.visiteur)
	c.fini = true
	c.siege = -1
	if c.niveau == Trajet.ARRIMAGE and not c.dans_cabine:
		c.passer_a(Client.Etat.SORT)
	else:
		c.passer_a(Client.Etat.DESCEND)
