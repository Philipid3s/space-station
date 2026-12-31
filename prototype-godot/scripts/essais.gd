class_name Essais
extends RefCounted
## Met la station dans une situation précise, pour l'essayer sans attendre. La liste est dans data/essais.json,
## le panneau qui la montre dans PanneauEssais. Chaque nouvelle boucle de jeu, alerte ou événement a le sien.

var groupes: Array
## Les leçons du tutoriel, chacune avec la situation qui permet de la suivre.
var lecons: Array

var _station: Station
var _joueur: Joueur
var _simulation: Simulation


func _init(station: Station, joueur: Joueur) -> void:
	_station = station
	_joueur = joueur
	_simulation = station.simulation
	groupes = Reglages.charger("res://data/essais.json")["groupes"]
	lecons = station.tutoriel.lecons.liste().map(_fiche)


func scenarios() -> Array:
	return groupes.reduce(func(liste: Array, groupe: Dictionary) -> Array: return liste + groupe["scenarios"], [])


## Une leçon du tutoriel : l'effet et la place d'un scénario, qu'elle peut changer.
func _fiche(lecon: Dictionary) -> Dictionary:
	var essai: Dictionary = lecon["essai"]
	var modele: Array = scenarios().filter(func(s: Dictionary) -> bool: return s["id"] == essai["effet"])
	var fiche: Dictionary = {} if modele.is_empty() else (modele[0] as Dictionary).duplicate()
	fiche.merge(essai, true)
	fiche.merge({"id": "lecon_" + String(lecon["id"]), "nom": lecon["nom"], "lecon": lecon["id"]}, true)
	return fiche


## Repart d'une station en ordre, place le joueur, puis déclenche le scénario. Renvoie faux s'il n'existe pas.
func lancer(id: String) -> bool:
	var trouves: Array = (scenarios() + lecons).filter(func(s: Dictionary) -> bool: return s["id"] == id)
	if trouves.is_empty():
		return false
	var effet: String = "_" + String(trouves[0].get("effet", id))
	if not has_method(effet):
		return false
	_station.tutoriel.lecons.arreter()
	_visiter(false)
	_remettre_en_ordre()
	call(effet)
	_placer(trouves[0])
	if trouves[0].has("lecon"):
		# Trouver le bon outil fait partie de la leçon.
		if not trouves[0].get("garder", false):
			_joueur.mains.vider()
		_station.tutoriel.lecons.commencer(trouves[0]["lecon"])
	else:
		_station.voix().montrer(trouves[0]["detail"])
	return true


## Visite libre : la station est remise en ordre, puis plus rien n'arrive, ni panne, ni fuite, ni blob, ni feu, ni
## vaisseau, et la voix se tait. Arrêtée, tout reprend où c'en était. Lancer un scénario l'arrête aussi.
func visiter(libre: bool) -> void:
	if libre:
		_remettre_en_ordre()
	_visiter(libre)
	_station.voix().montrer("Visite libre : ni événement ni alerte. F1 pour l'arrêter." if libre
		else "Fin de la visite libre : la station reprend sa vie.")


func _visiter(libre: bool) -> void:
	_station.visite_libre = libre
	_station.voix().muette = libre


## Pendant la visite libre, les réserves ne descendent jamais jusqu'à une alerte.
func entretenir() -> void:
	_remplir_le_minimum()


## Le quai n'existe qu'une fois posé : à appeler après l'effet du scénario.
func _placer(scenario: Dictionary) -> void:
	if not scenario.has("place"):
		return
	var pose: Transform3D = _station.plan.poses[_station.plan.types.find_key(scenario["module"])]
	var place: Array = scenario["place"]
	var vers: Array = scenario["vers"]
	_joueur.placer(pose * Vector3(place[0], place[1], place[2]))
	_joueur.regarder(pose * Vector3(vers[0], vers[1], vers[2]))


func _remettre_en_ordre() -> void:
	_station.clientele.logique.vider()
	_station.arrimage.renvoyer()
	_station.fuites.arreter()
	_station.defense.intrus.retirer()
	for crasse: Crasse in _station.lavage.crasses.values():
		crasse.essuyer()
	_station.defense.isolement.rouvrir_tout()
	_simulation.tout_retablir()
	_station.voix().taire()
	_joueur.evanoui = false
	_joueur.mains.vider()
	_station.defense.pannes.arreter()
	_station.defense.incendie.retirer()
	_remplir_le_minimum()


## Il en reste assez pour qu'aucune autre alerte ne se mêle au scénario.
func _remplir_le_minimum() -> void:
	for ressource: String in ["eau_propre", "oxygene", "uranium"]:
		_au_moins(ressource, _simulation.capacite(ressource) * 0.4)
	_simulation.reserves["dechets"] = minf(_simulation.reserves["dechets"], _simulation.capacite("dechets") * 0.5)


func _au_moins(ressource: String, quantite: float) -> void:
	_simulation.reserves[ressource] = maxf(_simulation.reserves[ressource], quantite)


func _ordre() -> void:
	pass


func _machine_vide() -> void:
	_simulation.reserves["algues"] = 0.0
	var cuve: BacVue = _station.get_node(_station.plan.types.find_key("culture")).get_node("Bac_0")
	cuve.logique.pousse = 1.0


func _eau_basse() -> void:
	_simulation.reserves["eau_propre"] = _simulation.capacite("eau_propre") * 0.1


func _oxygene_bas() -> void:
	_simulation.reserves["oxygene"] = _simulation.capacite("oxygene") * 0.1


func _uranium_bas() -> void:
	_simulation.reserves["uranium"] = _simulation.capacite("uranium") * 0.1
	_au_moins("argent", 200.0)


func _reveil() -> void:
	_station.reveiller()


# --- Alertes ---

func _fuite() -> void:
	var piece: String = _station.plan.types.find_key("cuisine")
	var point: PointFuite = _station.get_node(piece).find_children("*", "PointFuite", true, false)[0]
	_station.fuites.declencher(piece, point.numero)


func _reacteur() -> void:
	_simulation.couper_reacteur()


func _uranium() -> void:
	_simulation.reserves["uranium"] = 0.0
	_simulation.a_sec = true
	_simulation.elan = 0.95


func _uranium_fin() -> void:
	_uranium()
	_simulation.elan = 0.04


func _reserves_basses() -> void:
	for ressource: String in ["eau_propre", "oxygene", "uranium"]:
		_simulation.reserves[ressource] = _simulation.capacite(ressource) * 0.1
	_simulation.reserves["dechets"] = _simulation.capacite("dechets") * 0.92


func _oxygene() -> void:
	_simulation.reserves["oxygene"] = 0.0
	_simulation.taux_oxygene = _simulation.taux_alerte() - 1.0


func _air() -> void:
	_simulation.reserves["oxygene"] = 0.0
	_simulation.taux_oxygene = _simulation.taux_minimum() - 0.5


func _blob_combat() -> void:
	var intrus: Intrus = _station.defense.intrus
	intrus.declencher(_station.plan.types.find_key("bras"))
	while intrus.amas.size() < intrus.amas_au_plus() / 2:
		intrus.avancer(5.0)
	_station.defense.arme.remplir()
	_joueur.mains.prendre(Mains.LANCE_FLAMMES)


func _soleil() -> void:
	_station.ciel.orbite.aller_a(38.0)


func _eclipse() -> void:
	_station.ciel.orbite.aller_a_l_eclipse()


func _blob_restes() -> void:
	_blob_combat()
	var intrus: Intrus = _station.defense.intrus
	while intrus.piece != "":
		intrus.bruler([intrus.amas.keys()[0]] as Array[int], 10.0)
	_joueur.mains.vider()
	_joueur.mains.prendre(Mains.NETTOYEUR)
	_au_moins("eau_propre", 100.0)


func _blob_bureau() -> void:
	_station.defense.intrus.declencher(_station.plan.types.find_key("hangar"))


func _ecrans_poses() -> void:
	for ecran: String in ["ecran_air", "ecran_plan", "ecran_drones"]:
		_simulation.niveaux_machines[ecran] = 1


func _ecrans_bureau() -> void:
	for ecran: String in ["ecran_air", "ecran_plan", "ecran_drones"]:
		_simulation.niveaux_machines[ecran] = 0
	_au_moins("argent", 300.0)
	_station.ameliorations.delai = _simulation.heures(10.0)


func _plan_mural() -> void:
	_simulation.niveaux_machines["ecran_plan"] = 1
	var isolement: Isolement = _station.defense.isolement
	for type: String in ["culture", "hangar"]:
		isolement.basculer_sas(_station.plan.types.find_key(type))
	isolement.basculer_air(_station.plan.types.find_key("culture"))
	_simulation.couper_module(_station.plan.types.find_key("cuisine"))


func _blesse() -> void:
	_simulation.sante = 0.2
	_au_moins(Mains.KIT, 1.0)
	_joueur.mains.prendre(Mains.KIT)


func _ascenseur_grippe() -> void:
	(_station.get_node("colonne/Ascenseur_clients") as AscenseurVue).usure.part = 1.0


func _crasse() -> void:
	_station.lavage.crasses[_station.plan.types.find_key("cuisine")].salir(1.0)
	_simulation.reserves["eau_propre"] = maxf(_simulation.reserves["eau_propre"], 100.0)
	_joueur.mains.prendre(Mains.NETTOYEUR)


func _panne() -> void:
	_station.defense.pannes.declencher(_station.plan.types.find_key("cuisine"))
	_joueur.mains.prendre(Mains.TROUSSE)


func _incendie() -> void:
	var incendie: Intrus = _station.defense.incendie
	incendie.declencher(_station.plan.types.find_key("culture"))
	while incendie.amas.size() < 7:
		incendie.avancer(5.0)
	_decrocher_un_extincteur()


## Celui du niveau 1 : il revient à sa place dans la colonne.
func _decrocher_un_extincteur() -> void:
	_joueur.mains.prendre(Mains.EXTINCTEUR, _station.get_node("colonne").find_child("Mur_extincteur_1", true, false).get_node("Extincteur"))


func _entretien() -> void:
	for usure: Usure in _simulation.usures:
		usure.part = 0.8
	# Mûre, la cuve se récolterait d'abord.
	var cuve: BacVue = _station.get_node(_station.plan.types.find_key("culture")).get_node("Bac_0")
	cuve.logique.pousse = minf(cuve.logique.pousse, 0.5)


func _surchauffe() -> void:
	_station.combustible.refroidissement.part = 1.0


func _sac() -> void:
	for objet: String in [Mains.LANCE_FLAMMES, Mains.POSTE_A_SOUDER, Mains.PATE]:
		_joueur.mains.prendre(objet)
		_joueur.mains.tenir(_joueur.mains.tenu)
	_decrocher_un_extincteur()
	_joueur.mains.tenir(_joueur.mains.tenu)


func _soins() -> void:
	_station.defense.soigner()


# --- Clients ---

func _appel() -> void:
	_station.arrimage.attente = 0.0


func _portail() -> void:
	_equipage(3, Client.Etat.ARRIVE)


func _ascenseur() -> void:
	_equipage(4, Client.Etat.MONTE)


func _armoire() -> void:
	_au_moins("pate", 12.0)
	_au_moins("jus", 12.0)
	_equipage(3, Client.Etat.SE_SERT)


func _machine() -> void:
	_simulation.reserves["pate"] = 0.0
	_simulation.reserves["jus"] = 0.0
	_au_moins("algues", 20.0)
	_equipage(3, Client.Etat.A_LA_MACHINE)


func _table() -> void:
	_au_moins("pate", 12.0)
	_au_moins("jus", 12.0)
	_equipage(5, Client.Etat.VERS_TABLE)


func _depart() -> void:
	_au_moins("pate", 12.0)
	_au_moins("jus", 12.0)
	_equipage(3, Client.Etat.DESCEND)


## Un vaisseau à quai, et tout son équipage déjà rendu à cette étape.
func _equipage(nombre: int, etape: Client.Etat) -> void:
	_station.arrimage.preparer_visite(nombre, randi())
	_station.clientele.logique.placer_a(etape)


# --- Station ---

func _plein() -> void:
	_simulation.niveaux_machines["pompe"] = maxi(1, _simulation.niveaux_machines["pompe"])
	_au_moins("carburant", 80.0)
	_station.arrimage.preparer_visite(1, randi(), 40.0)


func _cargo() -> void:
	if _station.quai == null:
		_poser_le_quai()
	_simulation.niveaux_machines["reacteur"] = maxi(1, _simulation.niveaux_machines["reacteur"])
	_simulation.tout_retablir()
	_au_moins("carburant", 80.0)
	_station.quai.appeler()


## Le chantier en cours, s'il y en a un, est livré d'abord.
func _poser_le_quai() -> void:
	var chantier: Chantier = _station.chantier
	chantier.finir()
	var niveau: String = _station.plan.niveaux[_station.plan.types.find_key("controle")]
	for place: Dictionary in chantier.emplacements(niveau):
		if chantier.tient("quai", place):
			_simulation.ajouter("argent", chantier.prix("quai"))
			chantier.acheter("quai", place)
			chantier.finir()
			return


func _achats() -> void:
	_simulation.ajouter("argent", 2000.0)
	_station.chantier.delai = _simulation.heures(30.0)


func _reserves_pleines() -> void:
	for ressource: String in ["eau_propre", "oxygene", "hydrogene", "algues", "pate", "jus", "uranium", "carburant"]:
		_simulation.reserves[ressource] = _simulation.capacite(ressource)
