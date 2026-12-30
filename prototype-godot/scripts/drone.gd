class_name Drone
extends RefCounted
## Règles d'un drone qui rapporte la glace des anneaux, sans affichage. Expliquées dans
## tests/simulation.md, chiffrées dans data/simulation.json. Le Hangar lui fait passer le sas.

## Le drone est revenu à sa place, avec tant de kilogrammes de glace.
signal rentre(glace: float)
## Batterie pleine et soute vide : il peut repartir.
signal pret

enum Etat { PRET, EN_CHARGE, SOUTE_PLEINE, SANS_COURANT, AU_DEPART, EN_VOL, AU_RETOUR }
enum Lieu { RACK, DEPART, VOL, RETOUR }

var lieu: Lieu = Lieu.RACK
## Autonome, il repart tout seul dès qu'il est prêt.
var autonome: bool = false
## Heures de la station avant son retour, 0 s'il n'est pas en vol.
var attente: float = 0.0
## Batterie, de 0 à 1.
var charge: float = 1.0
## Glace encore dans la soute, en kilogrammes.
var soute: float = 0.0
## Hauteur dans le rack : 1 à sa place, 0 au niveau du sas.
var hauteur: float = 1.0
## Chemin vers l'extérieur : 0 dans le rack, 1 dans le sas, 2 dehors.
var place: float = 0.0

var _regles: Dictionary
var _simulation: Simulation
## Pièce où il se range et se recharge.
var _piece: String


func _init(regles: Dictionary, simulation: Simulation, piece: String) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece


func etat() -> Etat:
	match lieu:
		Lieu.DEPART:
			return Etat.AU_DEPART
		Lieu.VOL:
			return Etat.EN_VOL
		Lieu.RETOUR:
			return Etat.AU_RETOUR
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


## Il a passé la porte extérieure : le voyage commence.
func s_envoler() -> void:
	lieu = Lieu.VOL
	attente = duree_vol()


## Il a retrouvé sa place dans le rack.
func se_ranger() -> void:
	lieu = Lieu.RACK
	soute = cargaison()
	rentre.emit(soute)


## Fait passer le temps, en secondes réelles. La glace qui ne tient pas dans la réserve reste en soute.
func avancer(delta: float) -> void:
	var heures: float = _simulation.heures(delta)
	if lieu == Lieu.VOL:
		attente = maxf(0.0, attente - heures)
		charge = 1.0 - _consommation() * (1.0 - attente / duree_vol())
		if attente == 0.0:
			lieu = Lieu.RETOUR
	if lieu != Lieu.RACK:
		return
	var avant: Etat = etat()
	soute -= _simulation.ajouter("glace", soute)
	if _simulation.est_alimente(_piece):
		charge = minf(1.0, charge + _consommation() * heures / float(_regles["duree_charge"]))
	if avant != Etat.PRET and etat() == Etat.PRET:
		pret.emit()


## Part de la batterie qu'un voyage consomme.
func _consommation() -> float:
	return 1.0 - float(_regles["charge_au_retour"])
