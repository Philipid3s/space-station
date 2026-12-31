class_name BacAlgues
extends RefCounted
## Règles d'un bac d'algues, sans affichage. Expliquées dans tests/simulation.md, chiffrées dans
## data/simulation.json.

enum Etat { POUSSE, MUR, SANS_EAU, SANS_COURANT }

## 0 : vient d'être récolté, 1 : mûr.
var pousse: float = 0.0
## Encrassement de ses parois : les algues poussent moins vite.
var usure: Usure

var _regles: Dictionary
var _simulation: Simulation
var _piece: String


func _init(regles: Dictionary, simulation: Simulation, piece: String, depart: float = 0.0, numero: int = 0) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece
	pousse = depart
	usure = Usure.new(regles.get("usure", {}), simulation, "Cuve %d" % (numero + 1), piece, numero)


func etat() -> Etat:
	if pousse >= 1.0:
		return Etat.MUR
	if not _simulation.est_alimente(_piece):
		return Etat.SANS_COURANT
	return Etat.POUSSE if _simulation.eau_arrive(_piece) else Etat.SANS_EAU


## Fait passer le temps, en secondes réelles. Les algues boivent et rejettent de l'oxygène tant
## qu'elles poussent.
func avancer(delta: float) -> void:
	if etat() != Etat.POUSSE:
		return
	var duree: float = _regles["duree_pousse"]
	var heures: float = minf(_simulation.heures(delta) * usure.rendement(), (1.0 - pousse) * duree)
	var besoin: float = heures * float(_regles["eau_par_heure"])
	var part: float = _simulation.utiliser_eau(besoin, _regles["eau_rendue"]) / besoin
	pousse += part * heures / duree
	usure.user(part * heures)
	# Évite de rester bloqué juste sous 1 à cause des arrondis.
	if pousse > 1.0 - Simulation.ARRONDI:
		pousse = 1.0
	_simulation.rejeter_oxygene(part * heures * float(_regles["oxygene_par_heure"]))


## Vide le bac mûr, qui recommence à pousser. Renvoie faux s'il n'est pas mûr.
func recolter() -> bool:
	if etat() != Etat.MUR:
		return false
	pousse = 0.0
	return true
