class_name Filtration
extends RefCounted
## Règles de la machine qui recycle l'eau usée, sans affichage. Expliquées dans tests/simulation.md,
## chiffrées dans data/simulation.json.

enum Etat { ATTENTE, EN_MARCHE, CUVE_PLEINE, SANS_COURANT, ARRETE }

## Faux si le joueur l'a arrêtée.
var actif: bool = true
## Encrassement de ses filtres : elle rend moins d'eau.
var usure: Usure

var _regles: Dictionary
var _simulation: Simulation
var _piece: String
var _lancee: bool = false


func _init(regles: Dictionary, simulation: Simulation, piece: String) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece
	usure = Usure.new(regles.get("usure", {}), simulation, "Recyclage de l'eau", piece)


## Part de l'eau usée qui redevient propre, selon le niveau de la machine et l'état de ses filtres.
func rendement() -> float:
	return _simulation.niveau_machine("filtration")["rendement"] * usure.rendement()


func etat() -> Etat:
	if not _simulation.est_alimente(_piece):
		return Etat.SANS_COURANT
	if not actif:
		return Etat.ARRETE
	if not _lancee:
		return Etat.ATTENTE
	return Etat.EN_MARCHE if _place() > Simulation.ARRONDI else Etat.CUVE_PLEINE


## Le joueur l'arrête ou la remet en service, au poste de commande.
func basculer() -> void:
	actif = not actif


## Fait passer le temps, en secondes réelles. La machine attend d'avoir assez d'eau usée pour démarrer,
## puis tourne jusqu'à la dernière goutte : elle ne s'allume pas et ne s'éteint pas sans arrêt.
func avancer(delta: float) -> void:
	_filtrer(delta)
	_simulation.regler_machine(_piece, "filtration",
		float(_simulation.niveau_machine("filtration")["puissance"]) if etat() == Etat.EN_MARCHE else 0.0)


func _filtrer(delta: float) -> void:
	if etat() == Etat.SANS_COURANT or not actif:
		return
	var usee: float = _simulation.reserves["eau_usee"]
	_lancee = usee > Simulation.ARRONDI if _lancee else usee >= float(_regles["litres_pour_demarrer"])
	if not _lancee:
		return
	var voulu: float = minf(_simulation.heures(delta) * float(_regles["litres_par_heure"]), _place() / rendement())
	var filtree: float = _simulation.prelever("eau_usee", voulu)
	_simulation.ajouter("eau_propre", filtree * rendement())
	usure.user(filtree)


## Litres qui tiennent encore dans la cuve d'eau propre.
func _place() -> float:
	return _simulation.capacite("eau_propre") - _simulation.reserves["eau_propre"]
