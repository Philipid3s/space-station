class_name Simulation
extends RefCounted
## Ressources de la station : réserves, courant et air, sans affichage.
## Les règles sont expliquées dans tests/simulation.md et chiffrées dans data/simulation.json.

const ARRONDI: float = 0.0001

## Nom de la ressource -> quantité en réserve.
var reserves: Dictionary[String, float] = {}
var reacteur_actif: bool = true
## Vrai quand le réacteur manque d'uranium, ou de place pour ses déchets : voir Combustible.
var ralenti: bool = false
## Vrai quand c'est l'uranium qui manque : le réacteur s'éteint petit à petit. « elan » : ce qui lui reste de sa
## puissance, de 1 à 0.
var a_sec: bool = false
var elan: float = 1.0
## Courant produit en ce moment, en kilowatts.
var production: float = 0.0
## Vrai quand le groupe électrogène tourne : il n'alimente que les lampes de secours et le terminal du bureau.
var secours_actif: bool = false
## Oxygène dans l'air de la station, en pour cent. Le réservoir, lui, est la réserve « oxygene ».
var taux_oxygene: float = 0.0
## 1 : le joueur respire normalement, 0 : il perd connaissance.
var souffle: float = 1.0
## Vie du joueur, de 0 à 1. Elle revient avec le temps, plus vite quand il se repose dans sa chambre.
var sante: float = 1.0
var repos: bool = false
## Niveau de la station où se trouve un intrus, ou -1.
var intrusion: int = -1
## Pièce qui brûle, et pièce dont le boîtier électrique a grillé, ou texte vide.
var incendie: String = ""
## Vrai quand le joueur a déclenché l'alarme incendie à la main, voir AlarmeIncendie.
var alarme: bool = false
var panne: String = ""
## Pièce où il reste de la gelée du blob à laver, ou texte vide.
var souillee: String = ""
## Encrassement de chaque machine qui s'use. Elles s'y inscrivent toutes seules.
var usures: Array[Usure] = []
## Vrai après l'arrêt d'urgence, tant que le refroidissement du réacteur est bouché.
var surchauffe: bool = false

## Machine -> rang de son niveau, 0 pour la première. Les niveaux sont dans les réglages de la machine.
var niveaux_machines: Dictionary[String, int] = {"reacteur": 0, "filtration": 0, "drone": 0, "raffinerie": 0, "pompe": 0,
	"ecran_air": 0, "ecran_plan": 0, "ecran_drones": 0}

## Minutes réelles pour une journée de 24 heures dans la station.
var minutes_par_journee: float = 0.0

var _reglages: Dictionary
var _sans_reacteur: float = 0.0
## Identifiant de pièce -> {type, puissance, machines, priorite, coupe, alimente}. « machines » : ce que
## demande en plus chaque machine en marche. « souple » : ce que prendrait une machine qui se contente du
## courant restant, et « servi » : ce qu'elle en reçoit.
var _modules: Dictionary[String, Dictionary] = {}
## Ressource -> place ajoutée par les cuves des modules achetés.
var _cuves: Dictionary[String, float] = {}
## Identifiants, du premier servi au dernier.
var _ordre: Array[String] = []
## Identifiant de pièce -> niveau. Une pièce absente, comme la colonne, ne dépend d'aucun étage.
var _niveaux: Dictionary = {}
## Niveaux dont le disjoncteur général est coupé.
var _etages_coupes: Array[String] = []
## Niveaux dont la vanne d'eau est fermée.
var _vannes_fermees: Array[String] = []


## « modules » associe chaque pièce posée à son type de module, « niveaux » à son étage.
func _init(reglages: Dictionary, modules: Dictionary, niveaux: Dictionary = {}) -> void:
	_reglages = reglages
	minutes_par_journee = reglages["temps"]["minutes_par_journee"]
	taux_oxygene = taux_normal()
	_niveaux = niveaux
	for nom: String in reglages["reserves"]:
		reserves[nom] = reglages["reserves"][nom]["depart"]
	for id: String in modules:
		_inscrire(id, modules[id])
	_classer()
	production = _puissance_reacteur()
	_distribuer()


## Réglages d'un type de module.
func fiche_module(type: String) -> Dictionary:
	return _reglages["modules"][type]


## Ajoute une pièce en cours de partie, sur ce niveau de la colonne.
func ajouter_module(id: String, type: String, niveau: String) -> void:
	_niveaux[id] = niveau
	_inscrire(id, type)
	_classer()
	_distribuer()


func _inscrire(id: String, type: String) -> void:
	var valeurs: Dictionary = fiche_module(type)
	_modules[id] = {"type": type, "puissance": float(valeurs["puissance"]), "priorite": int(valeurs["priorite"]),
		"production": float(valeurs.get("production", 0.0)), "machines": {}, "souple": 0.0, "servi": 0.0, "coupe": false,
		"alimente": false}
	_ordre.append(id)
	for ressource: String in valeurs.get("cuves", {}):
		_cuves[ressource] = _cuves.get(ressource, 0.0) + float(valeurs["cuves"][ressource])


## Vrai si la station a au moins un module de cette sorte.
func possede(type: String) -> bool:
	return _modules.values().any(func(module: Dictionary) -> bool: return module["type"] == type)


## À priorité égale, l'ordre de pose départage.
func _classer() -> void:
	var pose: Array = _modules.keys()
	_ordre.sort_custom(func(a: String, b: String) -> bool:
		var pa: int = _modules[a]["priorite"]
		var pb: int = _modules[b]["priorite"]
		return pa < pb if pa != pb else pose.find(a) < pose.find(b))


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	var reacteur: Dictionary = _reglages["reacteur"]
	var duree: float = reacteur["duree_demarrage"] if reacteur_actif else reacteur["duree_arret"]
	production = move_toward(production, _puissance_reacteur() if reacteur_actif else 0.0,
		_puissance_pleine() * delta / duree)
	_distribuer()
	_surveiller_secours(delta)
	_respirer(delta)
	if sante < 1.0:
		sante = minf(1.0, sante + heures(delta) / float(_reglages["sante"]["heures_de_repos" if repos else "heures_debout"]))


## Fin de toutes les pannes, d'un coup : réacteur, disjoncteurs, vannes, air et vie du joueur. Pour les essais.
func tout_retablir() -> void:
	reacteur_actif = true
	ralenti = false
	a_sec = false
	elan = 1.0
	surchauffe = false
	for usure: Usure in usures:
		usure.remettre_a_neuf()
	secours_actif = false
	_sans_reacteur = 0.0
	_etages_coupes.clear()
	_vannes_fermees.clear()
	for id: String in _modules:
		_modules[id]["coupe"] = false
	taux_oxygene = taux_normal()
	souffle = 1.0
	sante = 1.0
	production = _puissance_reacteur()
	_distribuer()


## Convertit des secondes réelles en heures de la station.
func heures(secondes: float) -> float:
	return secondes * 24.0 / (minutes_par_journee * 60.0)


# --- Réserves ---

## Retire au plus cette quantité, et renvoie ce qui a vraiment été pris.
func prelever(ressource: String, quantite: float) -> float:
	var pris: float = clampf(quantite, 0.0, reserves[ressource])
	reserves[ressource] -= pris
	return pris


## Ajoute au plus cette quantité, et renvoie ce qui a tenu dans la réserve.
func ajouter(ressource: String, quantite: float) -> float:
	var place: float = capacite(ressource) - reserves[ressource]
	var ajoute: float = clampf(quantite, 0.0, maxf(0.0, place))
	reserves[ressource] += ajoute
	return ajoute


## Infinie pour une ressource sans limite, comme l'argent.
func capacite(ressource: String) -> float:
	return float(_reglages["reserves"][ressource].get("capacite", INF)) + _cuves.get(ressource, 0.0)


## Nom affiché et unité d'une ressource.
func description(ressource: String) -> Dictionary:
	return _reglages["reserves"][ressource]


# --- Machines ---

## Réglages du niveau actuel d'une machine, ou d'un niveau plus haut avec « plus ». Vide s'il n'existe pas.
func niveau_machine(machine: String, plus: int = 0) -> Dictionary:
	var liste: Array = _reglages[machine]["niveaux"]
	var rang: int = niveaux_machines[machine] + plus
	return liste[rang] if rang < liste.size() else {}


func ameliorer(machine: String) -> void:
	if not niveau_machine(machine, 1).is_empty():
		niveaux_machines[machine] += 1


# --- Courant ---

func couper_reacteur() -> void:
	reacteur_actif = false


## Renvoie faux si le refroidissement est bouché : il faut d'abord le purger.
func relancer_reacteur() -> bool:
	reacteur_actif = not surchauffe
	return reacteur_actif


## Coupe une pièce à la main : elle ne demande plus de courant.
func couper_module(id: String) -> void:
	_modules[id]["coupe"] = true
	_distribuer()


func retablir_module(id: String) -> void:
	_modules[id]["coupe"] = false
	_distribuer()


## Vrai si cette pièce est coupée seule, sans compter le disjoncteur de son étage.
func module_coupe(id: String) -> bool:
	return _modules[id]["coupe"]


## Son boîtier a grillé : la pièce reste éteinte jusqu'à la réparation.
func griller(id: String) -> void:
	panne = id
	_distribuer()


func degriller(id: String) -> void:
	if panne == id:
		panne = ""
	_distribuer()


## Vrai si le joueur a coupé le courant de cette pièce, seule ou avec son étage, ou si le réacteur ne donne rien.
func hors_tension(id: String) -> bool:
	return _modules[id]["coupe"] or etage_coupe(_niveaux.get(id, "")) or production <= 0.0


## Coupe le disjoncteur général d'un étage : aucune de ses pièces ne demande plus de courant.
func couper_etage(niveau: String) -> void:
	if not etage_coupe(niveau):
		_etages_coupes.append(niveau)
	_distribuer()


## Les pièces coupées une par une le restent.
func retablir_etage(niveau: String) -> void:
	_etages_coupes.erase(niveau)
	_distribuer()


func etage_coupe(niveau: String) -> bool:
	return niveau in _etages_coupes


## Identifiants des pièces d'un étage, de la première servie à la dernière.
func pieces_de_l_etage(niveau: String) -> Array[String]:
	return _ordre.filter(func(id: String) -> bool: return _niveaux.get(id, "") == niveau)


## Identifiants des pièces, de la première servie à la dernière.
func pieces() -> Array[String]:
	return _ordre


func est_alimente(id: String) -> bool:
	return _modules[id]["alimente"]


## Vrai si la pièce n'a plus que ses lampes de secours.
func est_en_secours(id: String) -> bool:
	return secours_actif and not est_alimente(id)


## Courant demandé par toutes les pièces en service, en kilowatts.
func demande() -> float:
	var total: float = 0.0
	for id: String in _ordre:
		if not _est_coupee(id):
			total += _besoin(id)
	return total


## Le groupe électrogène démarre un peu après l'arrêt complet du réacteur, et s'arrête quand le
## réacteur suffit de nouveau à toute la station.
func _surveiller_secours(delta: float) -> void:
	if production <= 0.0:
		_sans_reacteur += delta
		if _sans_reacteur >= float(_reglages["groupe_electrogene"]["delai_demarrage"]):
			secours_actif = true
	else:
		_sans_reacteur = 0.0
		if production + ARRONDI >= demande():
			secours_actif = false


## Vrai si la pièce est coupée à la main, seule ou avec tout son étage, ou si son boîtier a grillé.
func _est_coupee(id: String) -> bool:
	return _modules[id]["coupe"] or etage_coupe(_niveaux.get(id, "")) or panne == id


func _besoin(id: String) -> float:
	var total: float = _modules[id]["puissance"]
	for machine: String in _modules[id]["machines"]:
		total += float(_modules[id]["machines"][machine])
	return total


## Courant que prend une pièce en ce moment, machines comprises, en kilowatts.
func puissance(id: String) -> float:
	return _besoin(id) + courant_souple(id) if est_alimente(id) else 0.0


## Courant demandé par une machine d'une pièce, en plus de la pièce elle-même, en kilowatts.
func regler_machine(id: String, machine: String, puissance: float) -> void:
	if _modules[id]["machines"].get(machine, 0.0) != puissance:
		_modules[id]["machines"][machine] = puissance
		_distribuer()


## Courant que prendrait une machine qui passe après toutes les autres, en kilowatts : elle ralentit au lieu
## d'éteindre une pièce.
func regler_souple(id: String, puissance_voulue: float) -> void:
	if _modules[id]["souple"] != puissance_voulue:
		_modules[id]["souple"] = puissance_voulue
		_distribuer()


## Ce que cette machine reçoit en ce moment.
func courant_souple(id: String) -> float:
	return _modules[id]["servi"]


## Courant demandé, avec ce que prennent les machines souples.
func demande_totale() -> float:
	return _ordre.reduce(func(total: float, id: String) -> float: return total + courant_souple(id), demande())


## Au ralenti, il reste de quoi garder l'air et le bureau. Sans uranium, il reste de moins en moins.
func _puissance_reacteur() -> float:
	if a_sec:
		return _puissance_pleine() * elan
	return minf(_puissance_pleine(), _reglages["reacteur"]["ralenti"]) if ralenti else _puissance_pleine()


## Vrai si le réacteur ne donne plus rien, coupé à la main ou faute d'uranium.
func reacteur_eteint() -> bool:
	return not reacteur_actif or (a_sec and elan <= 0.0)


## Le réacteur, et ce qu'ajoutent les modules d'énergie qui ne sont pas coupés à la main.
func _puissance_pleine() -> float:
	var total: float = niveau_machine("reacteur")["production"]
	for id: String in _ordre:
		if not _est_coupee(id):
			total += float(_modules[id]["production"])
	return total


## Jours que tient l'uranium, au courant demandé en ce moment.
func jours_d_uranium() -> float:
	var courant: float = maxf(1.0, minf(demande_totale(), _puissance_reacteur()))
	return reserves["uranium"] * float(_reglages["reacteur"]["kwh_par_barre"]) / courant / 24.0


## Sert les pièces par priorité. Dès que l'une ne peut pas être servie, les suivantes s'éteignent
## aussi : une pièce secondaire ne tourne jamais à la place d'une pièce importante.
func _distribuer() -> void:
	var reste: float = production
	var manque: bool = false
	for id: String in _ordre:
		var module: Dictionary = _modules[id]
		if _est_coupee(id):
			module["alimente"] = false
			continue
		manque = manque or _besoin(id) > reste + ARRONDI
		module["alimente"] = not manque
		if not manque:
			reste -= _besoin(id)
	for id: String in _ordre:
		_modules[id]["servi"] = 0.0 if manque or not est_alimente(id) else minf(_modules[id]["souple"], reste)
		reste -= courant_souple(id)


# --- Eau ---

func fermer_vanne(niveau: String) -> void:
	if vanne_ouverte(niveau):
		_vannes_fermees.append(niveau)


func ouvrir_vanne(niveau: String) -> void:
	_vannes_fermees.erase(niveau)


func vanne_ouverte(niveau: String) -> bool:
	return niveau not in _vannes_fermees


## Vrai si l'eau arrive jusqu'à la pièce : la vanne de son étage est ouverte et il reste de l'eau propre.
func eau_arrive(id: String) -> bool:
	return vanne_ouverte(_niveaux.get(id, "")) and reserves["eau_propre"] > 0.0


## Prend de l'eau propre, dont une part, de 0 à 1, revient en eau usée. Renvoie ce qui a été pris.
func utiliser_eau(quantite: float, part_rendue: float) -> float:
	var pris: float = prelever("eau_propre", quantite)
	ajouter("eau_usee", pris * part_rendue)
	return pris


# --- Air ---

## Heures d'air dans le réservoir, sans compter ce que rejettent les algues.
func heures_d_air() -> float:
	return reserves["oxygene"] / float(_reglages["respiration"]["oxygene_par_heure"])


## Heures d'air que la réserve peut contenir.
func heures_d_air_au_plus() -> float:
	return capacite("oxygene") / float(_reglages["respiration"]["oxygene_par_heure"])


## Jours d'air que donnerait toute l'eau propre passée à l'électrolyseur.
func jours_d_air_dans_l_eau() -> float:
	var oxygene: float = reserves["eau_propre"] / float(_reglages["electrolyseur"]["eau_par_kilo"])
	return oxygene / float(_reglages["respiration"]["oxygene_par_heure"]) / 24.0


func taux_normal() -> float:
	return _reglages["respiration"]["taux_normal"]


func taux_alerte() -> float:
	return _reglages["respiration"]["taux_alerte"]


func taux_minimum() -> float:
	return _reglages["respiration"]["taux_minimum"]


## Effet du manque d'oxygène sur le joueur : 0 au-dessus du taux d'alerte, 1 au taux minimum et dessous.
func vertige() -> float:
	return clampf((taux_alerte() - taux_oxygene) / (taux_alerte() - taux_minimum()), 0.0, 1.0)


func air_respirable() -> bool:
	return taux_oxygene >= taux_minimum()


## Passe de l'oxygène du réservoir dans l'air, au plus cette quantité, sans dépasser le taux normal.
func diffuser(quantite: float) -> void:
	_enrichir(prelever("oxygene", minf(quantite, _manque())))


## Oxygène rejeté dans la station, par les algues. Au-delà du taux normal, il part dans le réservoir.
func rejeter_oxygene(quantite: float) -> void:
	var dans_l_air: float = minf(quantite, _manque())
	_enrichir(dans_l_air)
	ajouter("oxygene", quantite - dans_l_air)


## Kilogrammes d'oxygène à fournir pour revenir au taux normal.
func _manque() -> float:
	return maxf(0.0, taux_normal() - taux_oxygene) * float(_reglages["respiration"]["kilos_par_point"])


func _enrichir(quantite: float) -> void:
	taux_oxygene += quantite / float(_reglages["respiration"]["kilos_par_point"])


## Le joueur perd cette part de sa vie.
func blesser(part: float) -> void:
	sante = maxf(0.0, sante - part)


## Le feu consomme l'oxygène de l'air, en kilogrammes.
func bruler_l_air(quantite: float) -> void:
	taux_oxygene = maxf(0.0, taux_oxygene - quantite / float(_reglages["respiration"]["kilos_par_point"]))


func _respirer(delta: float) -> void:
	var regles: Dictionary = _reglages["respiration"]
	var avant: float = taux_oxygene
	taux_oxygene = maxf(0.0, avant - float(regles["oxygene_par_heure"]) * heures(delta) / float(regles["kilos_par_point"]))
	# Part du temps écoulé passée sous le taux minimum, pour rester juste même avec un grand pas de temps.
	var sans_air: float = 0.0
	if avant < taux_minimum():
		sans_air = 1.0
	elif taux_oxygene < taux_minimum():
		sans_air = (taux_minimum() - taux_oxygene) / (avant - taux_oxygene)
	if sans_air > 0.0:
		souffle = maxf(0.0, souffle - delta * sans_air / float(regles["duree_asphyxie"]))
	else:
		souffle = minf(1.0, souffle + delta / float(regles["duree_recuperation"]))
