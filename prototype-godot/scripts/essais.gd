class_name Essais
extends RefCounted
## Met la station dans une situation précise, pour l'essayer sans attendre. La liste est dans data/essais.json,
## le panneau qui la montre dans PanneauEssais. Chaque nouvelle boucle de jeu, alerte ou événement a le sien.

var groupes: Array

var _station: Station
var _joueur: Joueur
var _simulation: Simulation


func _init(station: Station, joueur: Joueur) -> void:
	_station = station
	_joueur = joueur
	_simulation = station.simulation
	groupes = Reglages.charger("res://data/essais.json")["groupes"]


func scenarios() -> Array:
	return groupes.reduce(func(liste: Array, groupe: Dictionary) -> Array: return liste + groupe["scenarios"], [])


## Repart d'une station en ordre, place le joueur, puis déclenche le scénario. Renvoie faux s'il n'existe pas.
func lancer(id: String) -> bool:
	var trouves: Array = scenarios().filter(func(s: Dictionary) -> bool: return s["id"] == id)
	if trouves.is_empty() or not has_method("_" + id):
		return false
	_remettre_en_ordre()
	call("_" + id)
	_placer(trouves[0])
	_station.voix().montrer(trouves[0]["detail"])
	return true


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
	_station.defense.isolement.rouvrir_tout()
	_simulation.tout_retablir()
	_station.voix().taire()
	_joueur.evanoui = false
	_joueur.mains.objet = ""
	# Il en reste assez pour qu'aucune autre alerte ne se mêle au scénario.
	for ressource: String in ["eau_propre", "oxygene", "uranium"]:
		_au_moins(ressource, _simulation.capacite(ressource) * 0.4)
	_simulation.reserves["dechets"] = minf(_simulation.reserves["dechets"], _simulation.capacite("dechets") * 0.5)


func _au_moins(ressource: String, quantite: float) -> void:
	_simulation.reserves[ressource] = maxf(_simulation.reserves[ressource], quantite)


func _ordre() -> void:
	pass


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


func _blob_bureau() -> void:
	_station.defense.intrus.declencher(_station.plan.types.find_key("hangar"))


func _blesse() -> void:
	_simulation.sante = 0.2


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
