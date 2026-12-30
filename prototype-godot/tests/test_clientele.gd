extends CasTest
## Le trajet des clients, du sas à la table et retour. Les règles sont expliquées dans simulation.md.

const PAS: float = 1.0 / 30.0

var _s: Simulation = Simulation.new(Reglages.charger("res://data/simulation.json"), {})
var _hasard: RandomNumberGenerator = RandomNumberGenerator.new()
var _arrimage: Arrimage
var _portail: Portail = Portail.new(12.0)
var _ascenseur: Ascenseur = Ascenseur.new([0.0, 9.0], Reglages.charger("res://data/prototype.json")["ascenseur"])
var _c: Clientele
var _proches: float = INF
var _dehors_du_sol: bool = false
var _coince: bool = false


## Un niveau d'arrimage tout en longueur, un réfectoire avec une table au milieu.
func _init() -> void:
	_hasard.seed = 5
	_arrimage = Arrimage.new(Reglages.charger("res://data/simulation.json")["arrimage"], _s, _hasard)
	var t: Trajet = Trajet.new()
	var bas: Chemins = Chemins.new(Rect2(-3, -31, 6, 31))
	var haut: Chemins = Chemins.new(Rect2(-6, -13, 12, 13))
	for plan: Chemins in [bas, haut]:
		for x: int in plan.cases().size.x:
			for y: int in plan.cases().size.y:
				var case: Vector2i = plan.cases().position + Vector2i(x, y)
				var ici: Vector2 = Chemins.centre(case)
				var plein: bool = plan == bas and absf(ici.y + 8.6) < 0.35 and absf(ici.x) > 0.4
				plein = plein or (plan == haut and Rect2(-1.6, -7, 3.2, 2).has_point(ici)) or absf(ici.x) > (2.7 if plan == bas else 5.7)
				plan.liberer(case, not plein)
		plan.terminer()
	t.chemins = [bas, haut]
	t.vaisseau = Vector2(0, -30)
	t.sas = Vector2(0, -28)
	t.portail = Vector2(0, -8.6)
	t.entree = Vector2(0, 1)
	t.guichet = Vector2(0, -9.95)
	t.palier = Vector2(0, -3.0)
	t.cabine = [Vector2(-0.8, -0.9), Vector2(0.8, -0.9), Vector2(0, -1.1)]
	t.armoire = Vector2(3.5, -11.5)
	t.rayon = Vector2(3.5, -12.6)
	t.machine = Vector2(-4.5, -3.0)
	t.appareil = Vector2(-5.7, -3.0)
	for x: float in [-2.3, 2.3]:
		t.bancs.append(Transform3D(Basis(), Vector3(x, 0.45, -12)))
	for z: float in [-6.5, -5.5]:
		for x: float in [-2.0, 2.0]:
			t.places.append(Transform3D(Basis(Vector3.UP, PI / 2.0 * signf(x)), Vector3(x, 0.5, z)))
	t.bar.assign([Transform3D(Basis(), Vector3(-4.0, 0.78, -9.0)), Transform3D(Basis(), Vector3(-2.7, 0.78, -9.0))])
	t.ecran = Vector3(-4, 2, -11)
	_c = Clientele.new(Reglages.charger("res://data/clients.json"), t, _arrimage, _portail, _ascenseur, 3)
	_s.reserves["pate"] = 10.0
	_s.reserves["jus"] = 10.0


func _debarquer(combien: int) -> void:
	_arrimage.attente = 0.0
	_arrimage.avancer(PAS)
	_arrimage.clients = combien
	_arrimage.accepter()


func _avancer() -> void:
	var occupe: bool = _c.clients.any(func(c: Client) -> bool:
		return c.niveau == 0 and absf(c.position.y - _c.trajet.portail.y) < 0.4 and absf(c.position.x) < 0.6)
	_portail.avancer(PAS, occupe)
	_ascenseur.obstacle = _c.clients.any(func(c: Client) -> bool:
		return c.niveau == _ascenseur.niveau and absf(c.position.y + 2.25) < 0.35 and absf(c.position.x) < 1.1)
	_ascenseur.avancer(PAS)
	_c.avancer(PAS)
	_arrimage.avancer(PAS)
	_coince = _coince or (_ascenseur.portes < 0.9 and _c.clients.any(func(c: Client) -> bool:
		return c.niveau == _ascenseur.niveau and absf(c.position.y + 2.25) < 0.3 and absf(c.position.x) < 1.1))
	for a: Client in _c.clients:
		if a.etat != Client.Etat.DEHORS and not a.est_assis() and not a.dans_cabine and absf(a.position.y - _c.trajet.portail.y) > 1.0:
			_dehors_du_sol = _dehors_du_sol or not _c.trajet.chemins[a.niveau].libre(_c.trajet.chemins[a.niveau].proche(a.position, 0.4))


## Fait passer le temps jusqu'à ce que « fini » soit vrai. Renvoie les secondes passées.
func _jusqua(fini: Callable, secondes: float) -> float:
	var t: float = 0.0
	while t < secondes and not fini.call():
		_avancer()
		t += PAS
	return t


func _tous(etat: Client.Etat) -> bool:
	return not _c.clients.is_empty() and _c.clients.all(func(c: Client) -> bool: return c.etat == etat)


func _autoriser() -> void:
	_portail.autoriser()
	_arrimage.laisser_entrer()


func test_on_contourne_les_meubles() -> void:
	var haut: Chemins = _c.trajet.chemins[1]
	var route: Array[Vector2] = haut.chemin(Vector2(0, -4), Vector2(0, -8.5))
	verifier(route.size() >= 2 and route.back().is_equal_approx(Vector2(0, -8.5)), "il fait le tour de la table")
	verifier(haut.chemin(Vector2(-4, -3), Vector2(4, -3)).size() == 1, "tout droit quand rien ne gêne")
	verifier(haut.chemin(Vector2(0, -4), Vector2(0, -40)).is_empty(), "nulle part où aller")


func test_un_client_va_du_sas_a_la_table_et_repart() -> void:
	_debarquer(1)
	verifier(not _arrimage.visiteurs[0].present, "pas encore au portail")
	_jusqua(func() -> bool: return _arrimage.visiteurs[0].present, 40.0)
	verifier(_c.clients[0].etat == Client.Etat.GUICHET, "il se présente")
	_jusqua(func() -> bool: return false, 5.0)
	verifier(_c.clients[0].etat == Client.Etat.GUICHET and not _portail.ouvert, "et attend qu'on l'autorise")
	_autoriser()
	var argent: float = _s.reserves["argent"]
	_jusqua(func() -> bool: return _c.clients[0].etat == Client.Etat.MANGE and _c.clients[0].est_assis(), 60.0)
	verifier(_c.clients[0].est_assis() and _c.clients[0].niveau == 1, "il mange à table")
	verifier(_s.reserves["argent"] > argent and not _c.clients[0].plats.is_empty(), "il a payé ce qu'il a pris")
	verifier_egal(_portail.passages, 1, "il a passé le portail")
	_jusqua(func() -> bool: return _c.clients.is_empty(), 150.0)
	verifier(_c.clients.is_empty() and not _dehors_du_sol, "il est reparti, sans traverser un mur")
	_avancer()
	verifier_egal(_arrimage.etat, Arrimage.Etat.LIBRE, "et le vaisseau avec lui")


func test_l_equipage_monte_ensemble() -> void:
	_debarquer(3)
	_jusqua(func() -> bool: return _arrimage.visiteurs[0].present, 40.0)
	_autoriser()
	var premier: Client = _c.clients[0]
	_jusqua(func() -> bool: return premier.dans_cabine, 30.0)
	_jusqua(func() -> bool: return false, 4.0)
	verifier(premier.dans_cabine and _ascenseur.niveau == 0, "le premier attend dans la cabine")
	verifier(_ascenseur.attend_equipage, "et l'ascenseur le dit")
	for k: int in 2:
		_jusqua(func() -> bool: return _arrimage.visiteurs[0].present and not _portail.ouvert, 30.0)
		_autoriser()
	_jusqua(func() -> bool: return _ascenseur.etat == Ascenseur.Etat.TRAJET, 40.0)
	verifier(_c.clients.all(func(c: Client) -> bool: return c.dans_cabine), "ils montent tous les trois")
	_jusqua(func() -> bool: return _tous(Client.Etat.DESCEND), 150.0)
	verifier(_tous(Client.Etat.DESCEND), "ils quittent la table ensemble")
	_jusqua(func() -> bool: return _ascenseur.etat == Ascenseur.Etat.TRAJET, 40.0)
	verifier(_c.clients.all(func(c: Client) -> bool: return c.dans_cabine), "et redescendent ensemble")
	_jusqua(func() -> bool: return _c.clients.is_empty(), 120.0)
	verifier(_c.clients.is_empty(), "tous remontés à bord")
	verifier(not _coince, "les portes ne se ferment sur personne")


func test_on_n_attend_pas_eternellement_le_dernier() -> void:
	_debarquer(2)
	_jusqua(func() -> bool: return _arrimage.visiteurs[0].present, 40.0)
	_autoriser()
	_jusqua(func() -> bool: return _c.clients[0].niveau == 1, 90.0)
	verifier(_c.clients[0].niveau == 1 and _c.clients[1].niveau == 0, "le premier est monté sans lui")


func test_ascenseur_plein_part_et_revient() -> void:
	# La cabine de l'essai a trois places, l'équipage compte quatre personnes.
	_debarquer(4)
	for k: int in 3:
		_jusqua(func() -> bool: return _arrimage.visiteurs[0].present and not _portail.ouvert, 40.0)
		_autoriser()
	_jusqua(func() -> bool: return _ascenseur.etat == Ascenseur.Etat.TRAJET, 40.0)
	verifier_egal(_c.clients.filter(func(c: Client) -> bool: return c.dans_cabine).size(), 3, "plein, il monte avec trois personnes")
	var reste: Client = _c.clients.filter(func(c: Client) -> bool: return not c.dans_cabine)[0]
	_autoriser()
	_jusqua(func() -> bool: return reste.position.distance_to(_c.trajet.palier) < 1.6, 40.0)
	verifier(reste.niveau == 0 and not reste.dans_cabine and reste.position.distance_to(_c.trajet.palier) < 1.6, "le dernier attend en bas, devant les portes")
	_jusqua(func() -> bool: return reste.niveau == 1 and not reste.dans_cabine, 60.0)
	verifier(reste.niveau == 1 and not reste.dans_cabine, "et prend le voyage suivant")
	_jusqua(func() -> bool: return _c.clients.is_empty(), 400.0)
	verifier(_c.clients.is_empty() and not _coince, "tous repartent, en deux voyages")


func test_les_poches_fermees_ne_comptent_pas() -> void:
	var plan: Chemins = Chemins.new(Rect2(0, 0, 6, 6))
	for x: int in range(2, 38):
		for y: int in range(2, 38):
			# Un comptoir coupe la pièce en deux.
			plan.liberer(Vector2i(x, y), absi(y - 28) > 1)
	plan.terminer()
	var derriere: Vector2 = Vector2(3, 5)
	verifier(plan.libre(derriere), "il y a de la place derrière le comptoir")
	plan.garder_relie(Vector2(3, 1))
	verifier(not plan.libre(derriere), "mais on ne peut pas y aller à pied")
	verifier(not plan.chemin(plan.proche(derriere, 3.0), Vector2(3, 1)).is_empty(), "et le point le plus proche a une issue")


func test_celui_qui_a_fini_attend_au_bar() -> void:
	_debarquer(2)
	for k: int in 2:
		_jusqua(func() -> bool: return _arrimage.visiteurs[0].present and not _portail.ouvert, 40.0)
		_autoriser()
	_jusqua(func() -> bool: return _tous(Client.Etat.MANGE), 120.0)
	verifier(_tous(Client.Etat.MANGE), "les deux sont à table")
	var lent: Client = _c.clients[1]
	_jusqua(func() -> bool: return lent.geste in [Client.Geste.MANGE, Client.Geste.BOIT], 20.0)
	lent.temps = -60.0
	_jusqua(func() -> bool: return _c.clients[0].etat == Client.Etat.AU_BAR and _c.clients[0].geste == Client.Geste.ASSIS, 80.0)
	verifier(_c.clients[0].etat == Client.Etat.AU_BAR and _c.clients[0].est_assis(), "le premier s'assoit au bar")
	verifier(_c.clients[0].regarde == _c.trajet.ecran, "et regarde la télévision")
	_jusqua(func() -> bool: return lent.fini, 80.0)
	_jusqua(func() -> bool: return _ascenseur.etat == Ascenseur.Etat.TRAJET, 40.0)
	verifier(_c.clients.all(func(c: Client) -> bool: return c.dans_cabine), "ils redescendent ensemble")


func test_refuse_il_retourne_au_vaisseau() -> void:
	_debarquer(1)
	_jusqua(func() -> bool: return _arrimage.visiteurs[0].present, 40.0)
	_arrimage.refouler()
	_jusqua(func() -> bool: return _c.clients.is_empty(), 40.0)
	verifier(_c.clients.is_empty() and _portail.passages == 0, "sans passer le portail")


func test_armoire_vide_il_attend_puis_renonce() -> void:
	_s.reserves["pate"] = 0.0
	_s.reserves["jus"] = 0.0
	_debarquer(1)
	_jusqua(func() -> bool: return _arrimage.visiteurs[0].present, 40.0)
	_autoriser()
	_jusqua(func() -> bool: return _c.clients[0].etat == Client.Etat.SE_SERT, 60.0)
	_jusqua(func() -> bool: return false, 20.0)
	verifier(_c.clients[0].etat == Client.Etat.SE_SERT, "il patiente")
	_jusqua(func() -> bool: return _c.clients[0].etat == Client.Etat.DESCEND, 90.0)
	verifier(_c.clients[0].plats.is_empty() and _arrimage.envies.is_empty(), "puis repart sans rien")


## Branche une machine, armoire vide, et fait monter ces clients.
func _monter_a_la_machine(combien: int) -> void:
	_s = Simulation.new(Reglages.charger("res://data/simulation.json"), {"cuisine": "cuisine"})
	_arrimage._simulation = _s
	_c.machine = MachinePate.new(Reglages.charger("res://data/simulation.json")["machine_a_pate"], _s, "cuisine")
	_debarquer(combien)
	for visiteur: Visiteur in _arrimage.visiteurs:
		visiteur.envies.assign(["pate", "jus"])
	for k: int in combien:
		_jusqua(func() -> bool: return _arrimage.visiteurs[0].present and not _portail.ouvert, 40.0)
		_autoriser()


func test_armoire_vide_ils_lancent_la_machine() -> void:
	_monter_a_la_machine(2)
	_s.reserves["algues"] = 10.0
	var argent: float = _s.reserves["argent"]
	var ensemble: Array[int] = [0]
	var t: float = 0.0
	while t < 200.0 and not _tous(Client.Etat.MANGE):
		_avancer()
		_c.machine.avancer(PAS)
		t += PAS
		var devant: int = _c.clients.filter(func(c: Client) -> bool: return c.niveau == 1 and c.commande != "").size()
		ensemble[0] = maxi(ensemble[0], devant)
	verifier(_tous(Client.Etat.MANGE), "ils se sont tous servis")
	verifier_egal(ensemble[0], 1, "un seul à la fois devant la machine")
	verifier(_c.clients.all(func(c: Client) -> bool: return c.plats.size() == 2), "une pâte et un jus chacun")
	verifier_egal(_s.reserves["argent"], argent + 2.0 * (_arrimage.prix_dus["pate"] + _arrimage.prix_dus["jus"]), "au même prix")
	verifier_egal(_s.reserves["algues"], 7.0, "avec les algues de la station")
	verifier(is_equal_approx(_arrimage.satisfaction(), 0.6), "moins contents que servis à l'armoire")
	verifier_egal(_c.machine.etat(), MachinePate.Etat.LIBRE, "la machine est rendue au joueur")


func test_machine_vide_ils_attendent_puis_l_armoire_passe_devant() -> void:
	_monter_a_la_machine(1)
	_s.reserves["algues"] = 0.0
	_jusqua(func() -> bool: return _c.clients[0].etat == Client.Etat.SE_SERT, 60.0)
	_jusqua(func() -> bool: return false, 20.0)
	verifier(_c.clients[0].etat == Client.Etat.SE_SERT, "sans algues, il attend à l'armoire")
	_s.reserves["algues"] = 5.0
	_avancer()
	verifier(_c.clients[0].etat == Client.Etat.A_LA_MACHINE, "des algues arrivent : il va à la machine")
	_s.reserves["pate"] = 1.0
	_s.reserves["jus"] = 1.0
	_jusqua(func() -> bool: return _c.clients[0].etat == Client.Etat.MANGE, 60.0)
	verifier(_c.clients[0].plats.size() == 2 and _s.reserves["algues"] == 5.0, "l'armoire remplie, il y revient")
	verifier(is_equal_approx(_arrimage.satisfaction(), 0.8), "et il est plus content")


func test_le_plat_d_un_client_n_est_pas_au_joueur() -> void:
	_monter_a_la_machine(1)
	_s.reserves["algues"] = 5.0
	_jusqua(func() -> bool: return _c.clients[0].lancee, 90.0)
	verifier(_c.machine.pour_client and not _c.machine.lancer("jus"), "la machine est prise")
	_arrimage.attente = 0.0
	_avancer()
	verifier(not _c.machine.pour_client and _c.clients[0].etat == Client.Etat.DESCEND, "rappelé à bord, il laisse son plat")


## Deux personnes arrêtées l'une contre l'autre, chacune sur le chemin de l'autre.
func test_nez_a_nez_ils_se_faufilent() -> void:
	_debarquer(2)
	_jusqua(func() -> bool: return _c.clients.all(func(c: Client) -> bool: return c.etat != Client.Etat.DEHORS), 40.0)
	var a: Client = _c.clients[0]
	var b: Client = _c.clients[1]
	var milieu: Vector2 = _c.trajet.guichet + (_c.trajet.sas - _c.trajet.guichet) * 0.5
	a.position = milieu - Vector2(0.2, 0)
	b.position = milieu + Vector2(0.2, 0)
	var arrives: Array[bool] = [false, false]
	var t: float = 0.0
	while t < 12.0 and arrives != [true, true]:
		arrives[0] = arrives[0] or _c._aller(a, milieu + Vector2(1.0, 0), PAS)
		arrives[1] = arrives[1] or _c._aller(b, milieu - Vector2(1.0, 0), PAS)
		_c._ecarter(PAS)
		t += PAS
	verifier(arrives == [true, true], "ils se croisent en %.1f s, ici %s et %s" % [t, a.position, b.position])


func test_l_un_descend_les_autres_montent_cabine_en_bas() -> void:
	_croiser(0)


func test_l_un_descend_les_autres_montent_cabine_en_haut() -> void:
	_croiser(1)


## Un client attend en haut pour descendre, deux en bas pour monter : aucun niveau ne doit retenir la cabine.
func _croiser(cabine: int) -> void:
	_debarquer(3)
	_jusqua(func() -> bool: return _c.clients.all(func(c: Client) -> bool: return c.etat != Client.Etat.DEHORS), 40.0)
	var gens: Array[Client] = _c.clients.duplicate()
	for c: Client in gens:
		var descend: bool = c == gens[0]
		_arrimage.laisser_entrer()
		c.siege = -1
		c.niveau = 1 if descend else 0
		c.hauteur = _c.trajet.hauteurs[c.niveau]
		c.geste = Client.Geste.DEBOUT
		# Celui du haut est déjà devant les portes, les autres arrivent.
		c.position = _c.trajet.palier - _c.trajet.entree * (0.5 if descend else 3.5) + Vector2(0.9 if descend else 0.0, 0)
		c.passer_a(Client.Etat.DESCEND if descend else Client.Etat.MONTE)
	_ascenseur.niveau = cabine
	_ascenseur.destination = cabine
	_ascenseur.hauteur = _c.trajet.hauteurs[cabine]
	_jusqua(func() -> bool: return gens[0].etat > Client.Etat.DESCEND and gens[1].etat > Client.Etat.MONTE \
		and gens[2].etat > Client.Etat.MONTE, 60.0)
	verifier(gens[0].etat > Client.Etat.DESCEND, "celui du haut finit par descendre")
	verifier(gens[1].etat > Client.Etat.MONTE and gens[2].etat > Client.Etat.MONTE, "ceux du bas finissent par monter")


func test_ascenseur_coupe_le_vaisseau_attend_ses_gens() -> void:
	_debarquer(1)
	_jusqua(func() -> bool: return _arrimage.visiteurs[0].present, 40.0)
	_autoriser()
	_jusqua(func() -> bool: return _c.clients[0].etat == Client.Etat.MANGE, 90.0)
	_ascenseur.couper()
	_arrimage.attente = 0.0
	_jusqua(func() -> bool: return false, 60.0)
	verifier(_c.clients.size() == 1 and _arrimage.etat == Arrimage.Etat.A_QUAI, "on ne laisse personne")
	_ascenseur.retablir()
	_jusqua(func() -> bool: return _c.clients.is_empty(), 90.0)
	verifier(_c.clients.is_empty(), "il rentre dès que l'ascenseur remarche")
