class_name Arrimage
extends RefCounted
## Règles des vaisseaux et de leurs clients, sans affichage. Expliquées dans tests/simulation.md,
## chiffrées dans data/simulation.json. Un seul vaisseau à la fois.

## Un vaisseau demande à s'arrimer.
signal appel
## Un client s'est servi, et a payé.
signal vendu(plat: String)
## Le vaisseau s'en va : accepté ou non, avec ce que ses clients ont dépensé au réfectoire.
signal parti(accepte: bool)

enum Etat { LIBRE, APPEL, A_QUAI }

var etat: Etat = Etat.LIBRE
## Crédits demandés aux prochains vaisseaux.
var taxe: float = 0.0
## Taxe du vaisseau présent : celle affichée quand il a appelé. Elle ne change plus ensuite.
var taxe_due: float = 0.0
var vaisseau: String = ""
var clients: int = 0
## Heures de la station avant la suite : prochain appel, fin de l'attente ou départ.
var attente: float = 0.0
## Plats que les clients à quai n'ont pas encore pris.
var envies: Array[String] = []
## Crédits dépensés au réfectoire par le vaisseau présent, ou le dernier venu.
var ventes: float = 0.0
## Faux quand les clients ne peuvent pas atteindre l'armoire : ils patientent en bas.
var acces: bool = true

var _regles: Dictionary
var _simulation: Simulation
var _hasard: RandomNumberGenerator
var _avant_service: float = 0.0
## Heures passées depuis le dernier appel.
var _depuis_appel: float = 0.0


func _init(regles: Dictionary, simulation: Simulation, hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_simulation = simulation
	_hasard = hasard
	taxe = _regles["taxe"]["depart"]
	attente = _regles["premier_appel"]


## Vaisseaux par jour avec cette taxe : plus elle est haute, moins il en vient.
func frequence() -> float:
	return maxf(0.0, float(_regles["vaisseaux_par_jour"]) - taxe * float(_regles["vaisseaux_perdus_par_credit"]))


## Crédits d'un cran de taxe.
func pas_de_taxe() -> float:
	return _regles["taxe"]["pas"]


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


## Autorise le vaisseau : il paie la taxe et ses clients montent.
func accepter() -> bool:
	if etat != Etat.APPEL:
		return false
	_simulation.ajouter("argent", taxe_due)
	etat = Etat.A_QUAI
	attente = _regles["duree_visite"]
	_avant_service = _regles["delai_service"]
	envies.clear()
	for i: int in clients:
		envies.append_array(_regles["prix"].keys())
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
	attente -= heures
	_depuis_appel += heures
	if etat == Etat.A_QUAI:
		_avant_service -= heures
		if _avant_service <= 0.0:
			_avant_service = _regles["delai_service"]
			_servir()
	if etat == Etat.A_QUAI and (attente <= 0.0 or envies.is_empty()):
		_partir(true)
	elif etat == Etat.APPEL and attente <= 0.0:
		_partir(false)
	elif etat == Etat.LIBRE and attente <= 0.0:
		_appeler()


## Un client prend dans l'armoire le premier plat qu'il y trouve, et le paie.
func _servir() -> void:
	if not acces:
		return
	for plat: String in envies:
		if _simulation.reserves[plat] >= 1.0:
			_simulation.prelever(plat, 1.0)
			_simulation.ajouter("argent", _regles["prix"][plat])
			ventes += float(_regles["prix"][plat])
			envies.erase(plat)
			vendu.emit(plat)
			return


func _appeler() -> void:
	etat = Etat.APPEL
	taxe_due = taxe
	attente = _regles["attente_reponse"]
	_depuis_appel = 0.0
	ventes = 0.0
	clients = _hasard.randi_range(_regles["clients_min"], _regles["clients_max"])
	var noms: Array = _regles["noms"].filter(func(nom: String) -> bool: return nom != vaisseau)
	vaisseau = noms[_hasard.randi_range(0, noms.size() - 1)]
	appel.emit()


func _partir(accepte: bool) -> void:
	etat = Etat.LIBRE
	# Compté d'un appel à l'autre, pour que la durée des visites ne change pas leur nombre.
	attente = maxf(1.0, 24.0 / frequence() * _hasard.randf_range(0.7, 1.3) - _depuis_appel)
	parti.emit(accepte)
	envies.clear()
