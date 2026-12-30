class_name Combustible
extends RefCounted
## L'uranium que le réacteur brûle et les déchets qu'il laisse, sans affichage. Expliqué dans
## tests/simulation.md, chiffré dans data/simulation.json (« reacteur »).

var _regles: Dictionary
var _simulation: Simulation


func _init(regles: Dictionary, simulation: Simulation) -> void:
	_regles = regles
	_simulation = simulation


## Fait passer le temps, en secondes réelles. Sans uranium, ou si ses déchets débordent, le réacteur tourne
## au ralenti : il ne brûle plus rien et ne donne qu'un peu de courant.
func avancer(delta: float) -> void:
	if not _simulation.ralenti:
		var courant: float = minf(_simulation.production, _simulation.demande_totale())
		var barres: float = courant * _simulation.heures(delta) / float(_regles["kwh_par_barre"])
		_simulation.ajouter("dechets", _simulation.prelever("uranium", barres))
	# Il repart quand il a un peu de marge, pour ne pas s'arrêter à chaque instant.
	var marge: float = float(_regles["reprise"]) if _simulation.ralenti else Simulation.ARRONDI
	var place: float = _simulation.capacite("dechets") - _simulation.reserves["dechets"]
	_simulation.ralenti = _simulation.reserves["uranium"] <= marge or place <= marge
