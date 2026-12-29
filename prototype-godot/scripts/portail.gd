class_name Portail
extends RefCounted
## Règles du portail de sécurité, sans affichage.
##
## - Il est verrouillé tant que le joueur n'a autorisé personne.
## - Une autorisation laisse passer une seule personne, puis il se verrouille.
## - Si personne ne passe, il se verrouille après un délai. Il ne se ferme jamais sur quelqu'un.
## - Sans courant, il refuse les autorisations et se verrouille.

var ouvert: bool = false
var alimente: bool = true
## Nombre de personnes passées depuis le début.
var passages: int = 0

var _duree: float
var _reste: float = 0.0
var _occupe: bool = false
## Secondes avant que le visiteur autorisé soit passé, ou 0 si le portail attend qu'on s'y présente.
var _passage: float = 0.0


func _init(duree_ouverture: float) -> void:
	_duree = duree_ouverture


## Renvoie vrai si l'autorisation est prise en compte. « passage » : durée du passage d'un visiteur, tant
## que les visiteurs n'ont pas de corps que la porte puisse détecter.
func autoriser(passage: float = 0.0) -> bool:
	if not alimente or ouvert:
		return false
	ouvert = true
	_reste = _duree
	_passage = passage
	_occupe = false
	return true


## « occupe » : quelqu'un se trouve dans le passage.
func avancer(delta: float, occupe: bool) -> void:
	if not ouvert:
		return
	if occupe:
		_occupe = true
		return
	if _passage > 0.0 and alimente:
		_passage -= delta
		_occupe = _passage <= 0.0
	if _occupe:
		passages += 1
		ouvert = false
		return
	_reste -= delta
	if _reste <= 0.0 or not alimente:
		ouvert = false
