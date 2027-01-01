class_name Arrimage
extends RefCounted
## Règles des vaisseaux et de leurs clients, sans affichage. Expliquées dans tests/simulation.md,
## chiffrées dans data/simulation.json. Un seul vaisseau à la fois.

## Un vaisseau demande à s'arrimer.
signal appel
## Le vaisseau est à quai, ses clients se présentent au portail.
signal amarre
## Un client s'est servi, et a payé : dans l'armoire, ou à la machine qu'il a lancée lui-même.
signal vendu(plat: String, a_la_machine: bool)
## Le vaisseau s'en va : accepté ou non, avec ce que ses clients ont dépensé au réfectoire.
signal parti(accepte: bool)

enum Etat { LIBRE, APPEL, A_QUAI }

var etat: Etat = Etat.LIBRE
## Crédits demandés aux prochains vaisseaux.
var taxe: float = 0.0
## Taxe du vaisseau présent : celle affichée quand il a appelé. Elle ne change plus ensuite.
var taxe_due: float = 0.0
## Prix de vente choisis par le joueur, pour les prochains vaisseaux.
var prix: Dictionary[String, float] = {}
## Prix que paient les clients du vaisseau présent : ceux du moment où il a appelé.
var prix_dus: Dictionary[String, float] = {}
var vaisseau: String = ""
var clients: int = 0
## Clients qui attendent au portail, dans l'ordre. Le joueur les autorise ou les refuse un par un.
var visiteurs: Array[Visiteur] = []
## Dernière personne admise dans la station, et nombre de personnes admises et refusées depuis le début.
var dernier_admis: Visiteur = null
var admis: int = 0
var refuses: int = 0
## Heures de la station avant la suite : prochain appel, fin de l'attente ou départ.
var attente: float = 0.0
## Plats que les clients entrés dans la station n'ont pas encore pris.
var envies: Array[String] = []
## Crédits dépensés au réfectoire par le vaisseau présent, ou le dernier venu.
var ventes: float = 0.0
## Vrai tant que le passage des clients est envahi ou fermé : plus aucun vaisseau n'appelle.
var quarantaine: bool = false
## Une note de 0 à 1 par plat voulu à bord du vaisseau présent, ou du dernier venu.
var notes: Array[float] = []
## Faux quand les clients ne peuvent pas atteindre l'armoire : ils patientent en bas.
var acces: bool = true
## Vrai sans décor, comme dans les tests : les clients admis se servent tout seuls, à intervalle régulier.
## Dans la station, Clientele les fait marcher jusqu'à l'armoire et appelle servir().
var autonome: bool = true
## Personnes descendues du vaisseau et pas encore remontées : il ne part pas sans elles.
var dehors: int = 0
## La pompe à carburant de la baie, ou rien.
var ravitaillement: Ravitaillement = null

var _regles: Dictionary
var _simulation: Simulation
var _hasard: RandomNumberGenerator
var _identites: Dictionary
var _avant_service: float = 0.0
## Heures passées depuis le dernier appel.
var _depuis_appel: float = 0.0
## Ce qui a déplu aux clients de ce vaisseau, en toutes lettres.
var reproches: Array[String] = []
## Part du contentement qui reste, selon l'état de la station : voir Lavage.accueil.
var accueil: Callable = func() -> float: return 1.0


func _init(regles: Dictionary, simulation: Simulation, hasard: RandomNumberGenerator,
		identites: Dictionary = Reglages.charger("res://data/visiteurs.json")) -> void:
	_regles = regles
	_identites = identites
	_simulation = simulation
	_hasard = hasard
	taxe = _regles["taxe"]["depart"]
	attente = _regles["premier_appel"]
	for plat: String in _regles["prix"]:
		prix[plat] = _regles["prix"][plat]
	prix_dus = prix.duplicate()


## Vaisseaux par jour avec cette taxe : plus elle est haute, moins il en vient.
func frequence() -> float:
	return maxf(0.0, float(_regles["vaisseaux_par_jour"]) - taxe * float(_regles["vaisseaux_perdus_par_credit"]))


func peut_changer_taxe(sens: float) -> bool:
	var voulue: float = taxe + sens * float(_regles["taxe"]["pas"])
	return voulue >= float(_regles["taxe"]["minimum"]) and voulue <= float(_regles["taxe"]["maximum"])


## Monte (1) ou baisse (-1) la taxe d'un cran. Elle s'applique aux prochains appels, pas au
## vaisseau qui a déjà fait sa demande.
func changer_taxe(sens: float) -> void:
	if peut_changer_taxe(sens):
		var avant: float = frequence()
		taxe += sens * float(_regles["taxe"]["pas"])
		# Le prochain vaisseau est déjà en route : il arrive plus tôt ou plus tard, en proportion.
		if etat == Etat.LIBRE:
			attente *= avant / frequence()


## Monte (1) ou baisse (-1) le prix d'un plat d'un cran, pour les prochains vaisseaux. Faux si c'est
## déjà la limite.
func changer_prix(plat: String, sens: float) -> bool:
	var bornes: Dictionary = _regles["prix_reglage"]
	var voulu: float = prix[plat] + sens * float(bornes["pas"])
	if voulu < float(bornes["minimum"]) or voulu > float(bornes["maximum"]):
		return false
	prix[plat] = voulu
	return true


## Part des clients, de 0 à 1, qui achètent ce plat avec ces prix : tous au prix normal, puis de moins
## en moins.
func preneurs(tarif: Dictionary[String, float], plat: String) -> float:
	var surcout: float = maxf(0.0, tarif[plat] - float(_regles["prix"][plat]))
	return clampf(1.0 - surcout * float(_regles["prix_reglage"]["refus_par_credit"]), 0.0, 1.0)


## Autorise le vaisseau : il paie la taxe et ses clients se présentent au portail.
func accepter() -> bool:
	if etat != Etat.APPEL:
		return false
	_simulation.ajouter("argent", taxe_due)
	etat = Etat.A_QUAI
	attente = _regles["duree_visite"]
	_avant_service = _regles["delai_service"]
	envies.clear()
	visiteurs.clear()
	for i: int in clients:
		var visiteur: Visiteur = Visiteur.au_hasard(_identites, _hasard.randi())
		for plat: String in prix_dus:
			if _hasard.randf() <= preneurs(prix_dus, plat):
				visiteur.envies.append(plat)
		visiteurs.append(visiteur)
	if ravitaillement != null:
		ravitaillement.a_quai = true
	amarre.emit()
	return true


## Laisse entrer la première personne au portail : elle ira se servir. Le vaisseau lui laisse le temps
## d'une visite entière.
func laisser_entrer() -> bool:
	if visiteurs.is_empty():
		return false
	dernier_admis = visiteurs.pop_front()
	dernier_admis.admis = true
	admis += 1
	envies.append_array(dernier_admis.envies)
	attente = _regles["duree_visite"]
	return true


## Renvoie la première personne au vaisseau : elle n'achètera rien.
func refouler() -> bool:
	if visiteurs.is_empty():
		return false
	visiteurs.pop_front()
	refuses += 1
	return true


## Un vaisseau refusé ne paie rien et repart.
func refuser() -> bool:
	if etat != Etat.APPEL:
		return false
	_partir(false)
	return true


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	var heures: float = _simulation.heures(delta)
	if quarantaine and etat == Etat.LIBRE:
		return
	attente -= heures
	_depuis_appel += heures
	if etat == Etat.A_QUAI and autonome:
		_avant_service -= heures
		if _avant_service <= 0.0:
			_avant_service = _regles["delai_service"]
			_servir()
	if etat == Etat.A_QUAI and (attente <= 0.0 or (envies.is_empty() and visiteurs.is_empty() and not _attend_son_plein())):
		# L'heure passée, ceux qui attendaient au portail remontent, et on n'attend plus que les autres.
		if attente <= 0.0:
			visiteurs.clear()
		if dehors == 0 and not (_attend_son_plein() and ravitaillement.branche):
			_partir(true)
	elif etat == Etat.APPEL and attente <= 0.0:
		_partir(false)
	elif etat == Etat.LIBRE and attente <= 0.0:
		_appeler()


## Il laisse au joueur le temps de brancher la pompe, et ne part pas pendant le plein.
func _attend_son_plein() -> bool:
	return ravitaillement != null and ravitaillement.attend()


## Un client prend dans l'armoire le premier plat qu'il y trouve, et le paie.
func _servir() -> void:
	if not acces:
		return
	for plat: String in envies:
		if _simulation.reserves[plat] >= 1.0:
			_vendre(plat)
			return


func _vendre(plat: String) -> void:
	_simulation.prelever(plat, 1.0)
	_encaisser(plat, "armoire")


## Le client a lancé la recette lui-même et prend son plat à la machine : même prix, mais il est moins content.
func servir_a_la_machine(visiteur: Visiteur, plat: String) -> void:
	visiteur.envies.erase(plat)
	visiteur.servi[plat] = "machine"
	_encaisser(plat, "machine")


## Contentement moyen des clients du vaisseau, de 0 à 1, ou -1 s'ils ne voulaient rien.
func satisfaction() -> float:
	return -1.0 if notes.is_empty() else notes.reduce(func(total: float, note: float) -> float: return total + note, 0.0) / notes.size()


func prix_normal(plat: String) -> float:
	return _regles["prix"][plat]


func _reprocher(raison: String) -> void:
	if raison not in reproches:
		reproches.append(raison)


func _encaisser(plat: String, moyen: String) -> void:
	# Chaque crédit au-dessus du prix normal déçoit, chaque crédit en dessous fait plaisir.
	var surcout: float = prix_dus[plat] - float(_regles["prix"][plat])
	notes.append(clampf(float(_regles["satisfaction"][moyen]) * float(accueil.call()) - surcout * float(_regles.get("deception_par_credit", 0.0)), 0.0, 1.0))
	if surcout > 0.0:
		_reprocher("des prix trop élevés")
	if moyen == "machine":
		_reprocher("de devoir se servir à la machine")
	_simulation.ajouter("argent", prix_dus[plat])
	ventes += prix_dus[plat]
	envies.erase(plat)
	vendu.emit(plat, moyen == "machine")


## Le premier plat que cette personne veut et que l'armoire contient, ou rien.
func plat_pour(visiteur: Visiteur) -> String:
	for plat: String in visiteur.envies:
		if acces and _simulation.reserves[plat] >= 1.0:
			return plat
	return ""


## Cette personne, devant l'armoire, prend le premier plat qu'elle y trouve et le paie. Rien sinon.
func servir(visiteur: Visiteur) -> String:
	var plat: String = plat_pour(visiteur)
	if plat != "":
		visiteur.envies.erase(plat)
		visiteur.servi[plat] = "armoire"
		_vendre(plat)
	return plat


## Cette personne renonce à ce qu'elle n'a pas trouvé.
func oublier(visiteur: Visiteur) -> void:
	for plat: String in visiteur.envies:
		envies.erase(plat)
		visiteur.servi[plat] = "rien"
		notes.append(_regles["satisfaction"]["rien"])
		_reprocher("de ne pas trouver ce qu'ils voulaient")
	visiteur.envies.clear()


## Fait arriver tout de suite un vaisseau accepté, avec ce nombre de clients qui veulent chacun de tout. Pour les
## photos et les essais. « kilos » : carburant voulu, si la pompe marche ; au hasard sinon.
func preparer_visite(nombre: int, graine: int, kilos: float = -1.0) -> void:
	_hasard.seed = graine
	_appeler()
	clients = nombre
	if kilos >= 0.0:
		ravitaillement.voulu = kilos
	accepter()
	for visiteur: Visiteur in visiteurs:
		visiteur.envies.assign(prix_dus.keys())


## Le vaisseau présent s'en va tout de suite, sans attendre personne. Pour les essais.
func renvoyer() -> void:
	dehors = 0
	if etat != Etat.LIBRE:
		_partir(false)


func _appeler() -> void:
	etat = Etat.APPEL
	taxe_due = taxe
	prix_dus = prix.duplicate()
	attente = _regles["attente_reponse"]
	_depuis_appel = 0.0
	ventes = 0.0
	notes.clear()
	reproches.clear()
	clients = _hasard.randi_range(_regles["clients_min"], _regles["clients_max"])
	var noms: Array = _regles["noms"].filter(func(nom: String) -> bool: return nom != vaisseau)
	vaisseau = noms[_hasard.randi_range(0, noms.size() - 1)]
	if ravitaillement != null:
		ravitaillement.demander(_regles["part_carburant"], _regles["kilos_carburant"])
	appel.emit()


func _partir(accepte: bool) -> void:
	etat = Etat.LIBRE
	# Compté d'un appel à l'autre, pour que la durée des visites ne change pas leur nombre.
	attente = maxf(1.0, 24.0 / frequence() * _hasard.randf_range(0.7, 1.3) - _depuis_appel)
	parti.emit(accepte)
	if ravitaillement != null:
		ravitaillement.finir()
	envies.clear()
	visiteurs.clear()
