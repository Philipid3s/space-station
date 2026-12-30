class_name Traitement
extends RefCounted
## Règles de la machine qui retraite les déchets du réacteur et enrichit le minerai d'uranium, sans
## affichage. Expliquées dans tests/simulation.md, chiffrées dans data/simulation.json (« traitement »).

enum Etat { ATTENTE, EN_MARCHE, RESERVE_PLEINE, SANS_COURANT, ARRETE }

## Faux si le joueur l'a arrêtée.
var actif: bool = true

var _regles: Dictionary
var _simulation: Simulation
var _piece: String
var _lancee: bool = false


func _init(regles: Dictionary, simulation: Simulation, piece: String) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece


func etat() -> Etat:
	if not _simulation.est_alimente(_piece):
		return Etat.SANS_COURANT
	if not actif:
		return Etat.ARRETE
	if not _lancee:
		return Etat.ATTENTE
	return Etat.EN_MARCHE if _place() > Simulation.ARRONDI else Etat.RESERVE_PLEINE


## Vrai s'il y a du minerai à enrichir ; sinon, elle retraite des déchets.
func enrichit() -> bool:
	return _simulation.reserves["minerai"] > Simulation.ARRONDI


func basculer() -> void:
	actif = not actif


## Fait passer le temps, en secondes réelles. Les déchets et le minerai passent ensemble. La machine attend
## d'en avoir assez pour démarrer, puis va jusqu'au bout.
func avancer(delta: float) -> void:
	if _simulation.est_alimente(_piece) and actif:
		var assez: bool = _simulation.reserves["dechets"] >= float(_regles["barres_pour_demarrer"]) or enrichit()
		_lancee = assez or (_lancee and _simulation.reserves["dechets"] > Simulation.ARRONDI)
		if _lancee:
			_traiter("minerai", "minerai_par_heure", "barres_par_kilo", delta)
			_traiter("dechets", "dechets_par_heure", "rendu", delta)
	_simulation.regler_machine(_piece, "traitement", float(_regles["puissance"]) if etat() == Etat.EN_MARCHE else 0.0)


func _traiter(source: String, debit: String, rendement: String, delta: float) -> void:
	var rendu: float = _regles[rendement]
	var voulu: float = minf(_simulation.heures(delta) * float(_regles[debit]), _place() / rendu)
	_simulation.ajouter("uranium", _simulation.prelever(source, voulu) * rendu)


## Barres qui tiennent encore dans la réserve.
func _place() -> float:
	return _simulation.capacite("uranium") - _simulation.reserves["uranium"]
