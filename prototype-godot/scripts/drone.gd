class_name Drone
extends RefCounted
## Règles du drone qui rapporte la glace des anneaux, sans affichage. Expliquées dans
## tests/simulation.md, chiffrées dans data/simulation.json.

## Le drone est revenu, avec tant de kilogrammes de glace.
signal rentre(glace: float)
## Batterie pleine et soute vide : il peut repartir.
signal pret

enum Etat { PRET, EN_VOL, EN_CHARGE, SOUTE_PLEINE, SANS_COURANT }

## Heures de la station avant son retour, 0 s'il est à quai.
var attente: float = 0.0
## Batterie, de 0 à 1.
var charge: float = 1.0
## Glace encore dans la soute, en kilogrammes.
var soute: float = 0.0

var _regles: Dictionary
var _simulation: Simulation
## Pièce où il se pose et se recharge.
var _piece: String


func _init(regles: Dictionary, simulation: Simulation, piece: String) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece


func etat() -> Etat:
	if attente > 0.0:
		return Etat.EN_VOL
	if not _simulation.est_alimente(_piece):
		return Etat.SANS_COURANT
	if soute > Simulation.ARRONDI:
		return Etat.SOUTE_PLEINE
	return Etat.PRET if charge >= 1.0 else Etat.EN_CHARGE


## Glace rapportée par voyage, en kilogrammes.
func cargaison() -> float:
	return _regles["glace"]


func duree_vol() -> float:
	return _regles["duree_vol"]


## Part de la batterie qu'un voyage consomme.
func _consommation() -> float:
	return 1.0 - float(_regles["charge_au_retour"])


## Lance le drone vers les anneaux. Renvoie faux s'il n'est pas prêt.
func envoyer() -> bool:
	if etat() != Etat.PRET:
		return false
	attente = duree_vol()
	return true


## Fait passer le temps, en secondes réelles. La glace qui ne tient pas dans la réserve reste en soute.
func avancer(delta: float) -> void:
	var heures: float = _simulation.heures(delta)
	if attente > 0.0:
		attente = maxf(0.0, attente - heures)
		charge = 1.0 - _consommation() * (1.0 - attente / duree_vol())
		if attente > 0.0:
			return
		soute = cargaison()
		rentre.emit(soute)
	var avant: Etat = etat()
	soute -= _simulation.ajouter("glace", soute)
	if _simulation.est_alimente(_piece):
		charge = minf(1.0, charge + _consommation() * heures / float(_regles["duree_charge"]))
	if avant != Etat.PRET and etat() == Etat.PRET:
		pret.emit()
