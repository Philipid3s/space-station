class_name Poste
extends RefCounted
## Base du contenu d'un écran devant lequel le joueur s'assoit, sans affichage : des lignes, celle qui est
## choisie, et ce qu'elle fait. L'image est dans EcranPoste, le clavier dans PosteVue.

## Réponse de la station à la dernière action.
var message: String = ""

## Action de la ligne choisie. Elle suit la ligne quand la liste change.
var _choix: String = ""


## Nom du programme, en haut de l'écran, et ce qui s'affiche en face.
func systeme() -> PackedStringArray:
	return ["KM-OS 2.1", ""]


func titre() -> String:
	return ""


## Lignes de la page : « titre », « valeur », et « action », vide si la ligne ne fait qu'informer.
func lignes() -> Array[Dictionary]:
	return []


## Ce que font les touches, pour l'aide en bas de l'écran. Un texte vide cache la touche.
func gestes() -> Dictionary[String, String]:
	return {"cotes": "", "lignes": "ligne", "valider": "valider", "echap": "quitter"}


## Vrai si gauche et droite changent la valeur de la ligne choisie.
func reglable() -> bool:
	return false


## Rang de la ligne choisie, ou -1 si la page ne propose rien.
func rang() -> int:
	var liste: Array[Dictionary] = lignes()
	var premier: int = -1
	for i: int in liste.size():
		if liste[i]["action"] == "":
			continue
		if liste[i]["action"] == _choix:
			return i
		if premier < 0:
			premier = i
	if premier >= 0:
		_choix = liste[premier]["action"]
	return premier


## Passe à l'action suivante (1) ou précédente (-1).
func choisir(sens: int) -> void:
	var actuel: int = rang()
	if actuel < 0:
		return
	var liste: Array[Dictionary] = lignes()
	for pas: int in liste.size():
		actuel = posmod(actuel + sens, liste.size())
		if liste[actuel]["action"] != "":
			_choix = liste[actuel]["action"]
			message = ""
			return


## Gauche (-1) ou droite (1).
func changer(_sens: int) -> void:
	pass


## Fait ce que dit la ligne choisie. Renvoie faux si ce n'est pas possible ; « message » dit pourquoi.
func valider() -> bool:
	return false


## Échap : renvoie vrai si l'écran s'en est servi, faux si le joueur doit se lever.
func revenir() -> bool:
	return false


## Le joueur se lève.
func quitter() -> void:
	message = ""


func _repondre(fait: bool, reussite: String, refus: String = "") -> bool:
	message = reussite if fait else refus
	return fait


static func _ligne(titre_ligne: String, valeur: String, action: String = "") -> Dictionary:
	return {"titre": titre_ligne, "valeur": valeur, "action": action}
