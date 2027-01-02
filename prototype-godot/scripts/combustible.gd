class_name Combustible
extends RefCounted
## L'uranium que le réacteur brûle et les déchets qu'il laisse, sans affichage. Expliqué dans
## tests/simulation.md, chiffré dans data/simulation.json (« reacteur »).

## Encrassement du circuit de refroidissement du réacteur.
var refroidissement: Usure
## La vapeur de ce circuit, et la grille par où elle sort.
var echappement: Echappement

var _regles: Dictionary
var _simulation: Simulation


func _init(regles: Dictionary, simulation: Simulation) -> void:
	_regles = regles
	_simulation = simulation
	refroidissement = Usure.new(regles.get("usure", {}), simulation, "Réacteur", "technique")
	echappement = Echappement.new(regles["echappement"], simulation, refroidissement, RandomNumberGenerator.new())


## Fait passer le temps, en secondes réelles. Si ses déchets débordent, le réacteur tourne au ralenti. Sans
## uranium, il continue sur sa lancée, de moins en moins fort, jusqu'à l'arrêt complet. Dans les deux cas, il ne
## brûle plus rien. Refroidissement bouché, c'est l'arrêt d'urgence, jusqu'à la purge. Une grille de vapeur sale fait
## monter la pression plus vite.
func avancer(delta: float) -> void:
	var travail: float = minf(_simulation.production, _simulation.demande_totale()) * _simulation.heures(delta)
	refroidissement.user(travail * echappement.surcroit())
	echappement.grillage.user(travail)
	_simulation.surchauffe = refroidissement.bouchee()
	if _simulation.surchauffe:
		_simulation.couper_reacteur()
	if not _simulation.ralenti:
		var courant: float = minf(_simulation.production, _simulation.demande_totale())
		var barres: float = courant * _simulation.heures(delta) / float(_regles["kwh_par_barre"])
		_simulation.ajouter("dechets", _simulation.prelever("uranium", barres))
	# Il repart quand il a un peu de marge, pour ne pas s'arrêter à chaque instant.
	var marge: float = float(_regles["reprise"]) if _simulation.ralenti else Simulation.ARRONDI
	var place: float = _simulation.capacite("dechets") - _simulation.reserves["dechets"]
	_simulation.a_sec = _simulation.reserves["uranium"] <= (float(_regles["reprise"]) if _simulation.a_sec else Simulation.ARRONDI)
	_simulation.ralenti = _simulation.a_sec or place <= marge
	_simulation.elan = maxf(0.0, _simulation.elan - _simulation.heures(delta) / float(_regles["heures_extinction"])) \
		if _simulation.a_sec else 1.0
