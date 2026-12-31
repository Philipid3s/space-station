extends SceneTree
## Joue des semaines de partie en accéléré, avec les vraies règles et les vrais clients, pour juger l'équilibre.
## Seul le joueur est imité : ses trajets, ses gestes et ses décisions prennent du temps, les autres attendent.
##
## Usage : godot --headless --path . --script res://tools/equilibre.gd -- cle=valeur ...
##   jours=28 graine=1 taxe=10 pate=4 jus=5 minutes=15   réglages de la partie
##   stock=8       plats de chaque sorte gardés d'avance dans l'armoire
##   lenteur=1     secondes d'hésitation avant chaque tâche
##   achats=1      achète les améliorations et les modules dès qu'il le peut
##   drone=1       envoie les drones (mode autonome)
##   air=1         relance l'électrolyseur
##   soude=1       répare les fuites
##   sans=-1       rang d'un achat à sauter dans ACHATS, pour voir à quoi il sert
##   blob=1        chasse le blob dès qu'il apparaît
##   lavage=1      lave au jet les pièces où passent les clients quand elles deviennent sales
##   entretien=1   nettoie les machines, répare les pannes et éteint les incendies
##   actif=1       0 : ne fait rien du tout
##   detail=1      une ligne par jour

## Étape en secondes quand des clients marchent, et quand il n'y a personne.
const PAS_FIN: float = 1.0 / 15.0
const PAS_LARGE: float = 0.2
const PIECES: Dictionary[String, int] = {"controle": 0, "hangar": 0, "palier_0": 0, "cuisine": 1, "culture": 1,
	"technique": 1, "palier_1": 1, "bureau": 2, "palier_2": 2, "baie": 0, "quai": 0, "armurerie": 2, "bras": 0,
	"sanitaire": 1, "chambre": 2}
## Ce que le joueur achète, dans l'ordre : il économise pour le suivant. Une majuscule : un module.
const ACHATS: Array[String] = ["drone", "pompe", "Raffinerie", "Energie", "reacteur", "Soute", "drone", "raffinerie",
	"Traitement", "Quai", "Culture", "reacteur", "raffinerie", "recycleur", "recycleur", "Reserve", "ecran_air", "ecran_plan", "ecran_drones"]

var _o: Dictionary[String, float] = {"jours": 28.0, "graine": 1.0, "taxe": 10.0, "pate": 4.0, "jus": 5.0, "minutes": 15.0,
	"stock": 8.0, "lenteur": 1.0, "achats": 1.0, "drone": 1.0, "air": 1.0, "soude": 1.0, "actif": 1.0, "detail": 0.0,
	"sans": -1.0, "blob": 1.0, "entretien": 1.0, "lavage": 1.0}
var _st: Station
var _s: Simulation
var _arr: Arrimage
var _f: Clientele
var _portail: Portail
var _asc: Ascenseur
var _machine: MachinePate
var _bacs: Array[BacAlgues] = []
var _auto: Array = []
## Rang du prochain achat dans ACHATS.
var _prochain: int = 0
var _electro: Electrolyseur

# Le joueur : où il est, ce qu'il fait, et ce qu'il fera ensuite : [pièce, durée, action, travail].
var _ici: String = "bureau"
var _reste: float = 0.0
var _suite: Array[Array] = []
var _action: Callable = Callable()
var _genre: String = ""

var _temps_par: Dictionary[String, float] = {}
var _n: Dictionary[String, float] = {}
var _achats: Array[String] = []
var _brulant: bool = false


func _initialize() -> void:
	for mot: String in OS.get_cmdline_user_args():
		_o[mot.get_slice("=", 0)] = float(mot.get_slice("=", 1))
	Reglages.fichier_choix = "user://choix-essai-%d.cfg" % OS.get_process_id()
	seed(int(_o["graine"]))
	_st = (load("res://scenes/station.tscn") as PackedScene).instantiate()
	root.add_child(_st)
	for i: int in 4:
		await physics_frame
	_preparer()
	_jouer()
	quit()


func _preparer() -> void:
	_s = _st.simulation
	_arr = _st.arrimage
	_f = _st.clientele.logique
	for lien: Dictionary in _f.descendu.get_connections() + _f.remonte.get_connections() + _f.au_portail.get_connections() \
			+ _arr.appel.get_connections():
		(lien["signal"] as Signal).disconnect(lien["callable"])
	_portail = (_st.find_children("Portail", "PortailVue", true, false)[0] as PortailVue).logique
	_asc = (_st.get_node("colonne/Ascenseur_clients") as AscenseurVue).logique
	_machine = (_st.find_children("*", "MachineVue", true, false)[0] as MachineVue).logique
	_electro = (_st.find_children("*", "ElectrolyseurVue", true, false)[0] as ElectrolyseurVue).logique
	_auto = [_electro]
	for classe: String in ["FiltrationVue", "FondoirVue", "DiffuseurVue"]:
		_auto.append(_st.find_children("*", classe, true, false)[0].get("logique"))
	_recenser_les_bacs()
	_st.chantier.pose.connect(_poser)
	_arr.ravitaillement.decroche.connect(func(_livre: float, recette: float) -> void: _compter("recette_plein", recette))
	_st.ameliorations.livree.connect(func(article: String) -> void: _achats.append("%s j%.1f" % [article, _jour()]))
	_s.minutes_par_journee = _o["minutes"]
	for hasard: RandomNumberGenerator in [_arr._hasard, _f._hasard, _st.fuites._hasard, _st.defense.intrus._hasard,
			_st.defense.incendie._hasard, _st.defense.pannes._hasard]:
		hasard.seed = int(_o["graine"]) * 7919
	_st.fuites.attente = _st.fuites._hasard.randf_range(24.0, 72.0)
	_st.defense.intrus.attente = _st.defense.intrus._hasard.randf_range(96.0, 168.0)
	_st.defense.incendie.attente = _st.defense.incendie._hasard.randf_range(120.0, 216.0)
	_st.defense.pannes.attente = _st.defense.pannes._hasard.randf_range(60.0, 120.0)
	_st.defense.incendie.apparu.connect(func(_piece: String) -> void: _compter("incendies"))
	_st.defense.pannes.apparue.connect(func(_piece: String) -> void: _compter("pannes"))
	_st.defense.intrus.apparu.connect(func(_piece: String) -> void: _compter("blobs"))
	while _arr.taxe != _o["taxe"] and _arr.peut_changer_taxe(signf(_o["taxe"] - _arr.taxe)):
		_arr.changer_taxe(signf(_o["taxe"] - _arr.taxe))
	_arr.prix["pate"] = _o["pate"]
	_arr.prix["jus"] = _o["jus"]
	_arr.vendu.connect(func(plat: String, a_la_machine: bool) -> void: _compter("machine", 1.0 if a_la_machine else 0.0); _compter("vendus"); _compter("recette_plats", _arr.prix_dus[plat]))
	_arr.amarre.connect(func() -> void:
		_compter("accostes")
		_compter("clients", _arr.clients)
		_compter("recette_taxe", _arr.taxe_due)
		for v: Visiteur in _arr.visiteurs:
			_compter("voulus", v.envies.size()))
	_arr.appel.connect(func() -> void: _compter("appels"))
	_arr.accueil = _st.lavage.accueil
	for crasse: Crasse in _st.lavage.crasses.values():
		for pan: int in crasse.pans.size():
			crasse.relever(pan, func(_point: Vector3, _normale: Vector3) -> bool: return true)
	_arr.parti.connect(func(_accepte: bool) -> void:
		if _arr.satisfaction() >= 0.0:
			_compter("avis", _arr.satisfaction())
			_compter("visites"))
	_st.defense.intrus.apparu.connect(func(piece: String) -> void:
		if _o["detail"] > 0.0:
			print("  j%.2f blob en %s, arrimage %s" % [_jour(), piece, Arrimage.Etat.keys()[_arr.etat]]))


func _poser(id: String) -> void:
	_achats.append("%s j%.1f" % [id, _jour()])
	_recenser_les_bacs()
	for classe: String in ["TraitementVue", "RaffinerieVue"]:
		for vue: Node in _st.get_node(id).find_children("*", classe, true, false):
			_auto.append(vue.get("logique"))
	if id.begins_with("quai"):
		_st.quai.pompe.decroche.connect(func(_livre: float, recette: float) -> void: _compter("recette_cargo", recette))
		_st.quai.arrive.connect(func() -> void: _compter("cargos"))


func _recenser_les_bacs() -> void:
	_bacs.clear()
	for vue: Node in _st.find_children("*", "BacVue", true, false):
		_bacs.append((vue as BacVue).logique)


func _compter(quoi: String, combien: float = 1.0) -> void:
	_n[quoi] = _n.get(quoi, 0.0) + combien


var _t: float = 0.0
var _pas: float = PAS_FIN


func _jour() -> float:
	return _t / (_o["minutes"] * 60.0)


func _jouer() -> void:
	var dernier: int = 0
	var semaines: Array[int] = []
	var depart: float = 0.0
	var avant: Dictionary = {}
	var mort: float = -1.0
	var seches: float = 0.0
	var noir: float = 0.0
	var fermee: float = 0.0
	var fermee_electro: float = 0.0
	var h2_plein: float = -1.0
	var eau_mini: float = INF
	var air_mini: float = INF
	while _jour() < _o["jours"]:
		_pas = PAS_LARGE if _f.clients.is_empty() else PAS_FIN
		_t += _pas
		_monde()
		if _o["actif"] > 0.0:
			_joueur(_pas)
		eau_mini = minf(eau_mini, _s.reserves["eau_propre"])
		air_mini = minf(air_mini, _s.taux_oxygene)
		seches += _pas if _s.reserves["eau_propre"] <= 0.01 else 0.0
		noir += _pas if _s.pieces().any(func(id: String) -> bool: return not _s.est_alimente(id)) else 0.0
		fermee += _pas if not _s.est_alimente("cuisine") else 0.0
		fermee_electro += _pas if not _s.est_alimente("cuisine") and _electro.etat() == Electrolyseur.Etat.EN_MARCHE else 0.0
		if h2_plein < 0.0 and _s.reserves["hydrogene"] >= _s.capacite("hydrogene") - 0.01:
			h2_plein = _jour()
		if _s.souffle <= 0.0:
			mort = _jour()
			break
		if int(_jour()) > dernier:
			dernier = int(_jour())
			if dernier % 7 == 0:
				var gagne: float = _recette()
				semaines.append(roundi((gagne - depart) / 7.0))
				depart = gagne
			if _o["detail"] > 0.0:
				print("J%02d argent %d eau %d usée %d glace %d O2 %.2f H2 %.2f algues %d pâte %d jus %d | vendus %d/%d vaisseaux %d/%d" % [
					dernier, _s.reserves["argent"], _s.reserves["eau_propre"], _s.reserves["eau_usee"], _s.reserves["glace"],
					_s.reserves["oxygene"], _s.reserves["hydrogene"], _s.reserves["algues"], _s.reserves["pate"], _s.reserves["jus"],
					_n.get("vendus", 0.0) - avant.get("vendus", 0.0), _n.get("voulus", 0.0) - avant.get("voulus", 0.0),
					_n.get("accostes", 0.0) - avant.get("accostes", 0.0), _n.get("appels", 0.0) - avant.get("appels", 0.0)])
				print("     arrimage %s, attente %.1f h, clients %s" % [Arrimage.Etat.keys()[_arr.etat], _arr.attente, " / ".join(_f.clients.map(
					func(c: Client) -> String: return "%s %s niveau %d %s" % [Client.Etat.keys()[c.etat], Client.Geste.keys()[c.geste], c.niveau, c.position]))])
			avant = _n.duplicate()
	var jours: float = _jour()
	var recette: float = _recette()
	var emploi: String = ""
	for genre: String in _temps_par:
		emploi += "%s %d%% " % [genre, roundi(100.0 * _temps_par[genre] / _t)]
	print("# %s | jours %.1f%s | recette/j %.0f (taxe %.0f, plats %.0f, pleins %.0f, cargos %.0f sur %d) | par semaine %s | uranium %.1f, dépensé %d+%d, carburant acheté %d | argent fin %d | vaisseaux/j %.2f sur %.2f | clients/j %.1f | vendus %d%% de %d, dont %d à la machine | eau mini %d, à sec %.1f h | air mini %.1f | pièces éteintes %.1f h, réfectoire %.1f h (électrolyseur %.1f h) | H2 %.1f kg, plein j%.0f | eau achetée %d | fuites %d, blobs %d, incendies %d, pannes %d, nettoyages %d, surchauffes %d, trajets d'ascenseur %d, lavages %d (%d L), clients contents à %d %%, quarantaine %.0f h | temps : %s| achats : %s" % [
		" ".join(OS.get_cmdline_user_args()), jours, " MORT" if mort >= 0.0 else "", recette / jours, _n.get("recette_taxe", 0.0) / jours,
		_n.get("recette_plats", 0.0) / jours, _n.get("recette_plein", 0.0) / jours, _n.get("recette_cargo", 0.0) / jours, _n.get("cargos", 0.0),
		semaines, _s.reserves["uranium"], _n.get("depense_uranium", 0.0), _n.get("depense_dechets", 0.0), _n.get("depense_carburant", 0.0), _s.reserves["argent"], _n.get("accostes", 0.0) / jours, _n.get("appels", 0.0) / jours,
		_n.get("clients", 0.0) / jours, roundi(100.0 * _n.get("vendus", 0.0) / maxf(1.0, _n.get("voulus", 0.0))), _n.get("voulus", 0.0), _n.get("machine", 0.0), eau_mini, _s.heures(seches),
		air_mini, _s.heures(noir), _s.heures(fermee), _s.heures(fermee_electro), _s.reserves["hydrogene"], h2_plein, _n.get("eau_achetee", 0.0), _n.get("fuites", 0.0), _n.get("blobs", 0.0), _n.get("incendies", 0.0), _n.get("pannes", 0.0), _n.get("nettoyages", 0.0), _n.get("surchauffes", 0.0), _n.get("trajets", 0.0), _n.get("lavages", 0.0), _n.get("eau_lavage", 0.0), roundi(100.0 * _n.get("avis", 0.0) / maxf(1.0, _n.get("visites", 0.0))), _n.get("quarantaine", 0.0), emploi, ", ".join(_achats)])


func _recette() -> float:
	return _n.get("recette_plats", 0.0) + _n.get("recette_taxe", 0.0) + _n.get("recette_plein", 0.0) + _n.get("recette_cargo", 0.0)


## Une étape de la station, dans l'ordre du jeu.
func _monde() -> void:
	_s.avancer(_pas)
	_st.combustible.avancer(_pas)
	_st.fuites.avancer(_pas)
	_st.commandes.avancer(_pas)
	_st.ameliorations.avancer(_pas)
	_st.chantier.avancer(_pas)
	_st.hangar.avancer(_pas)
	_arr.acces = _s.est_alimente("cuisine")
	_f.avancer(_pas)
	_portail.alimente = _s.est_alimente("controle")
	_portail.avancer(_pas, _f.clients.any(func(c: Client) -> bool:
		return c.niveau == 0 and c.position.distance_to(_f.trajet.portail) < 0.6))
	_asc.obstacle = _f.clients.any(func(c: Client) -> bool:
		return c.niveau == _asc.niveau and absf(c.position.y + 2.25) < 0.35 and absf(c.position.x) < 1.1)
	var asc_avant: Ascenseur.Etat = _asc.etat
	_asc.avancer(_pas)
	var treuil: Usure = (_st.get_node("colonne/Ascenseur_clients") as AscenseurVue).usure
	if _asc.etat == Ascenseur.Etat.TRAJET and asc_avant != Ascenseur.Etat.TRAJET:
		treuil.user(1.0)
		_compter("trajets")
	if treuil.bouchee() == _asc.en_service:
		if treuil.bouchee():
			_asc.couper()
		else:
			_asc.retablir()
	_arr.ravitaillement.avancer(_pas)
	_st.defense.avancer(_pas)
	for crasse: Crasse in _st.lavage.crasses.values():
		crasse.avancer(_s.heures(_pas))
	if _s.surchauffe and not _brulant:
		_compter("surchauffes")
	_brulant = _s.surchauffe
	_compter("quarantaine", _s.heures(_pas) if _arr.quarantaine else 0.0)
	_arr.avancer(_pas)
	if _st.quai != null:
		_st.quai.avancer(_pas, _arr.ravitaillement.prix)
	for machine: RefCounted in _auto:
		machine.call("avancer", _pas)
	for bac: BacAlgues in _bacs:
		bac.avancer(_pas)
	_machine.avancer(_pas)


# --- Le joueur ---

## Secondes pour aller d'une pièce à l'autre : 8 m de la pièce à l'ascenseur, à 3,2 m/s, et 9 m par étage à 2 m/s.
func _trajet(vers: String) -> float:
	if vers == _ici:
		return 1.5
	var etages: int = absi(PIECES[vers] - PIECES[_ici])
	var marche: float = 5.0 if not (vers.begins_with("palier") or _ici.begins_with("palier")) else 2.5
	return marche + (4.0 + 4.5 * etages if etages > 0 else 0.0)


func _faire(genre: String, etapes: Array[Array]) -> void:
	_genre = genre
	_suite = etapes
	_reste += _o["lenteur"]
	_action = Callable()


func _joueur(delta: float) -> void:
	# Le joueur garde le portail : ils ne montent pas sans leurs collègues tant qu'il y est.
	_f.niveau_joueur = 0 if _ici == "controle" else -1
	_f.joueur = Vector2(2.66, -7.3) if _ici == "controle" else Vector2.INF
	_temps_par[_genre if _genre != "" else "libre"] = _temps_par.get(_genre if _genre != "" else "libre", 0.0) + delta
	_reste -= delta
	if _reste > 0.0:
		return
	if _action.is_valid():
		_action.call()
		_action = Callable()
	if _suite.is_empty():
		_genre = ""
		_choisir()
		return
	var etape: Array = _suite.pop_front()
	_reste += _trajet(etape[0]) + float(etape[1])
	_ici = etape[0]
	_action = etape[2]


func _palier() -> String:
	return "palier_%d" % PIECES[_ici]


func _choisir() -> void:
	var fuites: Fuites = _st.fuites
	if fuites.piece != "" and _o["soude"] > 0.0:
		var niveau: String = _st.plan.niveaux[fuites.piece]
		var etage: String = "palier_%d" % _st.plan.numero_niveau(fuites.piece)
		_compter("fuites")
		# Fermer la vanne, trouver la fuite, souder, rouvrir.
		_faire("fuite", [[etage, 2.0, func() -> void: _s.fermer_vanne(niveau)],
			[etage, 15.0, func() -> void:
				while fuites.piece != "" and fuites.souder(1.0):
					pass],
			[etage, 6.0, func() -> void: _s.ouvrir_vanne(niveau)]])
		return
	if _st.defense.intrus.piece != "" and _o["blob"] > 0.0:
		# Prendre l'arme, brûler, la rapporter.
		_faire("blob", [["armurerie", 2.0, Callable()], [_st.plan.types[_st.defense.intrus.piece], 10.0, func() -> void:
			while _st.defense.intrus.piece != "" and _st.defense.arme.tirer(0.2):
				_st.defense.intrus.bruler(_st.defense.intrus.amas.keys().slice(0, 4), 0.2)],
			["armurerie", 2.0, Callable()]])
		return
	if _o["entretien"] > 0.0 and _depanner():
		return
	if _arr.etat == Arrimage.Etat.APPEL:
		_faire("vaisseau", [[_palier(), 4.0, _arr.accepter]])
		return
	if _arr.etat == Arrimage.Etat.A_QUAI and not _arr.visiteurs.is_empty():
		if _ici != "controle":
			_faire("portail", [["controle", 1.0, Callable()]])
		elif _arr.visiteurs[0].present and not _portail.ouvert:
			# Lire la fiche et décider.
			_faire("portail", [["controle", 3.0, func() -> void:
				if _portail.autoriser():
					_arr.laisser_entrer()]])
		else:
			_genre = "portail"
			_reste = 0.5
		return
	for pompe: Array in [["baie", _arr.ravitaillement], ["quai", _st.quai.pompe if _st.quai != null else null]]:
		if pompe[1] != null and (pompe[1] as Ravitaillement).etat() == Ravitaillement.Etat.DEMANDE \
				and _s.reserves["carburant"] >= minf(20.0, (pompe[1] as Ravitaillement).reste()):
			_faire("pompe", [[pompe[0], 4.5, func() -> void: (pompe[1] as Ravitaillement).brancher(10.0)]])
			return
	if _o["air"] > 0.0 and not _electro.actif and _s.heures_d_air() < 0.35 * _s.heures_d_air_au_plus() and _s.reserves["eau_propre"] > 5.0:
		_faire("machines", [["technique", 2.0, _electro.basculer]])
		return
	if _o["drone"] > 0.0 and _st.hangar.drones.any(func(d: Drone) -> bool: return not d.autonome):
		_faire("machines", [["hangar", 4.0, func() -> void:
			for drone: Drone in _st.hangar.drones: drone.autonome = true]])
		return
	if _o["drone"] > 0.0 and _regler_les_drones():
		return
	if _acheter():
		return
	if _o["entretien"] > 0.0 and _nettoyer():
		return
	if _cuisiner():
		return
	if _o["lavage"] > 0.0 and _laver():
		return
	_genre = ""
	_reste = 0.5


## Passe le jet dans la plus sale des pièces ouvertes aux clients, s'il reste assez d'eau.
func _laver() -> bool:
	if _t < _prochain_controle:
		return false
	# Il y pense toutes les deux heures de la station.
	_prochain_controle = _t + 2.0 / _s.heures(1.0)
	var crasses: Dictionary[String, Crasse] = _st.lavage.crasses
	var sales: Array = crasses.keys().filter(func(id: String) -> bool:
		return (_st.plan.types[id] in Defense.CHEMIN_CLIENTS or id == "colonne") and crasses[id].proprete() < 0.6)
	if sales.is_empty() or _s.reserves["eau_propre"] < 0.5 * _s.capacite("eau_propre"):
		return false
	var id: String = sales[0]
	var surface: float = 0.0
	for pan: Crasse.Pan in crasses[id].pans:
		surface += pan.taille.x * pan.taille.y * 0.7
	# Une trace d'un demi-mètre, à 2,5 mètres par seconde.
	var duree: float = surface / 1.25
	_faire("lavage", [["armurerie", 2.0, Callable()], [_st.plan.types[id] if id != "colonne" else "palier_1", duree, func() -> void:
		var eau: float = _s.prelever("eau_propre", duree * float(_st.lavage._buse["debit"]))
		_s.ajouter("eau_usee", eau * float(_st.lavage._regles["eau_rendue"]))
		_compter("lavages")
		_compter("eau_lavage", eau)
		for pan: int in crasses[id].pans.size():
			crasses[id].finir(pan)], ["armurerie", 2.0, Callable()]])
	return true


var _prochain_controle: float = 0.0


## L'incendie, la surchauffe, puis la panne électrique.
func _depanner() -> bool:
	var feu: Intrus = _st.defense.incendie
	var pannes: Pannes = _st.defense.pannes
	if feu.piece != "":
		# Décrocher l'extincteur de l'étage, éteindre, le raccrocher.
		_faire("incendie", [["palier_%d" % _st.plan.numero_niveau(feu.piece), 2.0, Callable()], [_st.plan.types[feu.piece], 9.0, func() -> void:
			var extincteur: Extincteur = Extincteur.new(_st.defense._regles["extincteur"], _s)
			while feu.piece != "" and extincteur.tirer(0.2):
				feu.bruler(feu.amas.keys().slice(0, 2), 0.2)],
			["palier_%d" % _st.plan.numero_niveau(feu.piece), 2.0, Callable()]])
		return true
	if _s.surchauffe:
		_faire("entretien", [["technique", 8.0, func() -> void:
			_st.combustible.refroidissement.remettre_a_neuf()
			_s.relancer_reacteur()]])
		return true
	if pannes.piece == "":
		return false
	var id: String = pannes.piece
	var etage: String = "palier_%d" % _st.plan.numero_niveau(id)
	_faire("panne", [["armurerie", 2.0, Callable()], [etage, 3.0, func() -> void: _s.couper_module(id)],
		[_st.plan.types[id], 6.0, func() -> void: pannes.reparer(5.0, true)], [etage, 3.0, func() -> void: _s.retablir_module(id)],
		["armurerie", 2.0, Callable()]])
	return true


## Nettoie la machine la plus sale, quand rien ne presse.
func _nettoyer() -> bool:
	var sales: Array = _s.usures.filter(func(u: Usure) -> bool: return u.part > 0.6)
	if sales.is_empty():
		return false
	sales.sort_custom(func(a: Usure, b: Usure) -> bool: return a.part > b.part)
	var usure: Usure = sales[0]
	_compter("nettoyages")
	_faire("entretien", [["palier_1" if usure.piece == PlanStation.COLONNE else _st.plan.types.get(usure.piece, usure.piece), float(usure._regles["duree"]) + 1.0, usure.remettre_a_neuf]])
	return true


## Le deuxième drone va au méthane, le troisième au minerai quand il en manque.
func _regler_les_drones() -> bool:
	var drones: Array = _st.hangar.drones
	for rang: int in range(1, drones.size()):
		var voulu: String = "methane" if "methane" in _st.hangar.chargements() else "glace"
		if rang == 2 and "minerai" in _st.hangar.chargements() and _s.reserves["uranium"] < 4.0 and _s.reserves["minerai"] < 60.0:
			voulu = "minerai"
		if (drones[rang] as Drone).mission != voulu:
			_faire("machines", [["hangar", 4.0, func() -> void: (drones[rang] as Drone).mission = voulu]])
			return true
	return false


func _cuisiner() -> bool:
	if not _s.est_alimente("cuisine"):
		return false
	# Une coupure a pu laisser un plat en route.
	if _machine.etat() == MachinePate.Etat.PLAT_PRET and not _machine.pour_client:
		_faire("cuisine", [["cuisine", 2.0, _ranger]])
		return true
	var plat: String = "pate" if _s.reserves["pate"] <= _s.reserves["jus"] else "jus"
	if _s.reserves[plat] >= _o["stock"]:
		return false
	if _machine.manque(plat) == "algues":
		for bac: BacAlgues in _bacs:
			if bac.etat() == BacAlgues.Etat.MUR:
				_faire("récolte", [["culture", 1.5, func() -> void:
					if bac.recolter(): _genre = "récolte"],
					["cuisine", 1.5, func() -> void: _machine.verser(2.0)]])
				return true
		return false
	if _machine.manque(plat) != "" or _machine.etat() != MachinePate.Etat.LIBRE:
		return false
	var duree: float = 12.0 if plat == "pate" else 6.0
	_faire("cuisine", [["cuisine", 0.5, func() -> void: _machine.lancer(plat)], ["cuisine", duree - 1.0, func() -> void: pass],
		["cuisine", 2.0, _ranger]])
	return true


func _ranger() -> void:
	var pris: String = _machine.retirer()
	if pris != "":
		_s.ajouter(pris, 1.0)


## Ce qui manque en urgence, puis les achats, dans l'ordre de ACHATS.
func _acheter() -> bool:
	var argent: float = _s.reserves["argent"]
	if _s.reserves["eau_propre"] < 40.0 and _s.reserves["glace"] < 1.0 and _st.commandes.manque("eau") == "":
		_faire("bureau", [["bureau", 6.0, func() -> void: _st.commandes.passer("eau"); _compter("eau_achetee")]])
		return true
	for besoin: Array in [["uranium", _s.reserves["uranium"] < 0.6], ["dechets", _s.reserves["dechets"] > 3.2],
			["carburant", _s.reserves["carburant"] < 20.0 and _arr.ravitaillement.en_service() and not _s.possede("raffinerie") and argent > 110.0]]:
		if besoin[1] and _st.commandes.manque(besoin[0]) == "":
			_faire("bureau", [["bureau", 6.0, func() -> void:
				if _st.commandes.passer(besoin[0]): _compter("depense_" + String(besoin[0]), _st.commandes.prix(besoin[0]))]])
			return true
	if _o["achats"] == 0.0:
		return false
	if _prochain == int(_o["sans"]):
		_prochain += 1
	if _prochain >= ACHATS.size():
		return false
	var achat: String = ACHATS[_prochain]
	if achat == achat.to_lower():
		if _st.ameliorations.manque(achat) != "" or argent < _st.ameliorations.prix(achat) + 40.0:
			return false
		_faire("bureau", [["bureau", 8.0, func() -> void: _prochain += 1 if _st.ameliorations.passer(achat) else 0]])
		return true
	var type: String = achat.to_lower()
	if not _st.chantier.piece.is_empty() or argent < _st.chantier.prix(type) + 40.0:
		return false
	for niveau: String in ["haut", "bas", "sommet"] if type != "quai" else ["bas", "haut"]:
		for place: Dictionary in _st.chantier.emplacements(niveau):
			if _st.chantier.manque(type, place) == "":
				_faire("bureau", [["bureau", 12.0, func() -> void: _prochain += 1 if _st.chantier.acheter(type, place) else 0]])
				return true
	return false
