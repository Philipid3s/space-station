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


func _init(duree_ouverture: float) -> void:
	_duree = duree_ouverture


## Renvoie vrai si l'autorisation est prise en compte.
func autoriser() -> bool:
	if not alimente or ouvert:
		return false
	ouvert = true
	_reste = _duree
	_occupe = false
	return true


## « occupe » : quelqu'un se trouve dans le passage.
func avancer(delta: float, occupe: bool) -> void:
	if not ouvert:
		return
	if occupe:
		_occupe = true
		return
	if _occupe:
		passages += 1
		ouvert = false
		return
	_reste -= delta
	if _reste <= 0.0 or not alimente:
		ouvert = false
