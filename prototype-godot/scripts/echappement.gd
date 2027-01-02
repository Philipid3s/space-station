class_name Echappement
extends RefCounted
## La vapeur que le circuit de refroidissement du réacteur rejette par sa grille à volets, sans affichage : quand elle
## sort, combien de temps et avec quelle force. Plus la pression monte, plus les jets sont forts et rapprochés. Expliqué
## dans tests/simulation.md, chiffré dans « echappement » du réacteur, data/simulation.json.

## Crasse du grillage, derrière les volets.
var grillage: Usure
## Force du jet en cours, de 0 à 1. 0 : rien ne sort.
var jet: float = 0.0

var _regles: Dictionary
var _refroidissement: Usure
var _hasard: RandomNumberGenerator
## Secondes avant le prochain jet, puis avant la fin de celui-ci.
var _attente: float = 0.0
var _reste: float = 0.0


func _init(regles: Dictionary, simulation: Simulation, refroidissement: Usure, hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_refroidissement = refroidissement
	grillage = Usure.new(regles["usure"], simulation, "Grille de vapeur", refroidissement.piece)
	_hasard = hasard
	_attente = _tirer()


## Pression du circuit, de 0 à 1 : celle du cadran, sur le réacteur.
func pression() -> float:
	return _refroidissement.part * (1.0 - _refroidissement.nettoyage)


## Part des mailles bouchées qui gêne la vapeur, de 0 à 1. Jusqu'au seuil du nettoyage, elle passe encore bien.
func obstruction() -> float:
	var seuil: float = _regles["usure"]["seuil"]
	return clampf((grillage.part - seuil) / (1.0 - seuil), 0.0, 1.0)


## De combien la pression monte plus vite, la vapeur sortant mal. 1 : comme d'habitude.
func surcroit() -> float:
	return 1.0 + float(_regles["surcroit"]) * obstruction()


## Fait passer le temps, en secondes réelles. « marche » : le réacteur tourne. Arrêté, plus rien ne sort.
func avancer(delta: float, marche: bool) -> void:
	if not marche:
		jet = 0.0
		_reste = 0.0
		return
	if _reste > 0.0:
		_reste -= delta
		if _reste <= 0.0:
			jet = 0.0
			_attente = _tirer()
		return
	# Un jet ne se fait pas attendre plus longtemps que ne le veut la pression de maintenant.
	_attente = minf(_attente, _entre("attente_calme", "attente_forte").y) - delta
	if _attente <= 0.0:
		souffler()


## Un jet part maintenant.
func souffler() -> void:
	_reste = lerpf(_regles["duree"][0], _regles["duree"][1], pression())
	jet = lerpf(_regles["force"][0], _regles["force"][1], pression()) * (1.0 - float(_regles["etouffe"]) * obstruction())


func _tirer() -> float:
	var bornes: Vector2 = _entre("attente_calme", "attente_forte")
	return _hasard.randf_range(bornes.x, bornes.y)


func _entre(calme: String, forte: String) -> Vector2:
	return Vector2(lerpf(_regles[calme][0], _regles[forte][0], pression()), lerpf(_regles[calme][1], _regles[forte][1], pression()))
