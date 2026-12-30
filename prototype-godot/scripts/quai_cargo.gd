class_name QuaiCargo
extends RefCounted
## Règles du quai où s'arriment les cargos automatiques, sans affichage : ils n'ont pas d'équipage et ne
## viennent que pour le carburant. Expliquées dans tests/simulation.md, chiffrées dans
## data/simulation.json (« quai_cargo »).

signal arrive
## Le cargo repart, avec ce qu'il a reçu, en kilogrammes.
signal parti(livre: float)

var pompe: Ravitaillement
## Nom du cargo à quai, ou texte vide.
var cargo: String = ""
## Heures de la station avant le prochain cargo, ou avant le départ de celui-ci.
var attente: float = 0.0

var _regles: Dictionary
var _simulation: Simulation
var _piece: String
var _hasard: RandomNumberGenerator


func _init(regles: Dictionary, simulation: Simulation, piece: String, reglages_pompe: Dictionary,
		hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece
	_hasard = hasard
	pompe = Ravitaillement.new(reglages_pompe, simulation, piece, hasard)
	pompe.a_reparer = false
	attente = _regles["premier"]


## Fait passer le temps, en secondes réelles. Le prix est celui que le joueur a fixé pour tous.
func avancer(delta: float, prix: float) -> void:
	pompe.prix = prix
	pompe.avancer(delta)
	attente -= _simulation.heures(delta)
	if cargo == "":
		if attente <= 0.0:
			_accueillir()
	elif not pompe.branche and (attente <= 0.0 or pompe.reste() <= 0.0):
		var livre: float = pompe.livre
		pompe.finir()
		parti.emit(livre)
		cargo = ""
		attente = _hasard.randf_range(_regles["attente"][0], _regles["attente"][1])


## Un cargo qui veut du carburant se présente tout de suite, à la place de celui qui est là. Pour les essais.
func appeler() -> void:
	if cargo != "":
		parti.emit(pompe.livre)
		cargo = ""
	pompe.finir()
	while pompe.voulu <= 0.0:
		pompe.prix = 0.0
		pompe.demander(1.0, _regles["kilos"])
	_amarrer()


## Sans courant au quai, ou si le prix ne lui convient pas, le cargo passe son chemin.
func _accueillir() -> void:
	pompe.demander(1.0, _regles["kilos"])
	if pompe.voulu <= 0.0 or not _simulation.est_alimente(_piece):
		attente = _hasard.randf_range(_regles["attente"][0], _regles["attente"][1])
		return
	_amarrer()


func _amarrer() -> void:
	pompe.a_quai = true
	cargo = "%s-%d" % [_regles["noms"][_hasard.randi_range(0, _regles["noms"].size() - 1)], _hasard.randi_range(10, 99)]
	attente = _regles["duree_visite"]
	arrive.emit()
