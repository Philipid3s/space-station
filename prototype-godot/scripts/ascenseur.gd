class_name Ascenseur
extends RefCounted
## Règles de l'ascenseur, sans affichage.
##
## - Au repos, la cabine attend portes ouvertes au dernier niveau desservi.
## - Un appel ferme les portes, déplace la cabine, puis rouvre.
## - Un obstacle dans la porte la rouvre, et la cabine réessaie après un délai.
## - Coupé, il refuse les appels. Une cabine déjà en route finit son trajet à la vitesse
##   de secours, puis s'ouvre : personne ne reste enfermé.

enum Etat { OUVERT, FERMETURE, TRAJET, OUVERTURE }

var etat: Etat = Etat.OUVERT
var niveau: int = 0
var destination: int = 0
var hauteur: float = 0.0
## 0 : portes fermées, 1 : portes ouvertes.
var portes: float = 1.0
var en_service: bool = true
var obstacle: bool = false
## Des clients sont dans la cabine et attendent leurs collègues.
var attend_equipage: bool = false

var _niveaux: PackedFloat32Array
var _reglages: Dictionary
var _attente: float = 0.0


func _init(niveaux: PackedFloat32Array, reglages: Dictionary, depart: int = 0) -> void:
	_niveaux = niveaux
	_reglages = reglages
	niveau = depart
	destination = depart
	hauteur = niveaux[depart]


## Renvoie vrai si l'appel est pris en compte.
func appeler(vers: int) -> bool:
	if not en_service or etat == Etat.TRAJET or vers < 0 or vers >= _niveaux.size():
		return false
	if vers == niveau:
		if etat != Etat.FERMETURE:
			return false
		destination = niveau
		etat = Etat.OUVERTURE
		return true
	destination = vers
	if etat == Etat.OUVERT:
		_attente = 0.0
	return true


## Vrai de l'appel jusqu'à l'arrivée de la cabine à ce niveau.
func arrive_a(n: int) -> bool:
	return destination == n and niveau != n


func couper() -> void:
	en_service = false
	if etat != Etat.TRAJET:
		destination = niveau
		if etat == Etat.FERMETURE:
			etat = Etat.OUVERTURE


func retablir() -> void:
	en_service = true


func avancer(delta: float) -> void:
	var pas_portes: float = delta / float(_reglages["duree_portes"])
	match etat:
		Etat.OUVERT:
			_attente = maxf(0.0, _attente - delta)
			if destination != niveau and _attente == 0.0 and not obstacle:
				etat = Etat.FERMETURE
		Etat.FERMETURE:
			if obstacle:
				etat = Etat.OUVERTURE
				_attente = _reglages["attente_obstacle"]
				return
			portes = maxf(0.0, portes - pas_portes)
			if portes == 0.0:
				etat = Etat.TRAJET
		Etat.TRAJET:
			var vitesse: float = _reglages["vitesse"] if en_service else _reglages["vitesse_secours"]
			hauteur = move_toward(hauteur, _niveaux[destination], vitesse * delta)
			if is_equal_approx(hauteur, _niveaux[destination]):
				hauteur = _niveaux[destination]
				niveau = destination
				etat = Etat.OUVERTURE
		Etat.OUVERTURE:
			portes = minf(1.0, portes + pas_portes)
			if portes == 1.0:
				etat = Etat.OUVERT
