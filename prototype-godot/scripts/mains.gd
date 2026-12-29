class_name Mains
extends RefCounted
## Ce que le joueur porte. Il ne porte qu'un seul objet à la fois.

const ALGUES: String = "algues"
## Les plats portent le nom de leur recette et de leur réserve.
const PATE: String = "pate"
const JUS: String = "jus"

## Vide quand les mains sont libres.
var objet: String = ""


func libres() -> bool:
	return objet == ""


## Renvoie faux si les mains sont déjà prises.
func prendre(nouveau: String) -> bool:
	if not libres():
		return false
	objet = nouveau
	return true


## Lâche l'objet attendu. Renvoie faux si le joueur ne le porte pas.
func deposer(attendu: String) -> bool:
	if objet != attendu:
		return false
	objet = ""
	return true
