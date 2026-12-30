class_name Isolement
extends RefCounted
## Les sas des modules et leur arrivée d'oxygène, commandés du bureau, sans affichage. Fermer les sas d'un module
## puis lui couper l'oxygène étouffe ce qui s'y trouve. Expliqué dans tests/simulation.md.

signal isole(id: String)
signal rouvert(id: String)

## Dit pourquoi on ne peut pas fermer les sas d'une pièce, ou un texte vide.
var occupation: Callable = func(_id: String) -> String: return ""

var _regles: Dictionary
var _simulation: Simulation
## Pièces dont les sas sont fermés.
var _fermees: Array[String] = []
## Pièces dont l'arrivée d'oxygène est coupée.
var _coupees: Array[String] = []
## Pièce fermée -> son propre taux d'oxygène, en pour cent.
var _taux: Dictionary[String, float] = {}


func _init(regles: Dictionary, simulation: Simulation) -> void:
	_regles = regles
	_simulation = simulation


func fermee(id: String) -> bool:
	return id in _fermees


func air_coupe(id: String) -> bool:
	return id in _coupees


## Taux d'oxygène d'une pièce : le sien si ses sas sont fermés, sinon celui de la station.
func taux(id: String) -> float:
	return _taux.get(id, _simulation.taux_oxygene)


func sans_air(id: String) -> bool:
	return taux(id) < float(_regles["taux_mortel"])


## Ferme ou ouvre les sas d'une pièce. Renvoie la raison du refus, ou un texte vide.
func basculer_sas(id: String) -> String:
	if not fermee(id):
		if id == PlanStation.COLONNE:
			return "La colonne ne se ferme pas"
		var raison: String = occupation.call(id)
		if raison == "":
			_fermees.append(id)
			_taux[id] = _simulation.taux_oxygene
		return raison
	if air_coupe(id):
		return "Rétablissez d'abord l'oxygène"
	if taux(id) < _simulation.taux_alerte() and taux(id) < _simulation.taux_oxygene - 0.1:
		return ("Attendez que l'air revienne : %.1f %%" % taux(id)).replace(".", ",")
	_fermees.erase(id)
	_taux.erase(id)
	rouvert.emit(id)
	return ""


## Coupe ou rétablit l'arrivée d'oxygène. Renvoie la raison du refus, ou un texte vide.
func basculer_air(id: String) -> String:
	if not fermee(id):
		return "Fermez d'abord les sas"
	if air_coupe(id):
		_coupees.erase(id)
	else:
		_coupees.append(id)
		isole.emit(id)
	return ""


## Tous les sas ouverts et l'air revenu, sans attendre. Pour les essais.
func rouvrir_tout() -> void:
	_fermees.clear()
	_coupees.clear()
	_taux.clear()


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	var pas: float = _simulation.taux_normal() * _simulation.heures(delta) / float(_regles["heures_vidange"])
	for id: String in _taux:
		var avant: float = _taux[id]
		_taux[id] = move_toward(avant, 0.0 if air_coupe(id) else _simulation.taux_oxygene, pas)
		# Remplir la pièce prend dans la réserve. Vide, l'air revient quand même : celui des autres pièces.
		_simulation.prelever("oxygene", maxf(0.0, _taux[id] - avant) / _simulation.taux_normal() * float(_regles["oxygene_par_piece"]))
