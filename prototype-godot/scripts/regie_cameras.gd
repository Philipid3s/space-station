class_name RegieCameras
extends Poste
## Contenu du petit écran qui choisit quelle caméra suit chaque écran de surveillance, sans affichage.
## Expliqué dans tests/simulation.md.

## Cet écran de surveillance, compté à partir de 0, doit montrer une autre caméra.
signal change(ecran: int)

## Écran de surveillance -> rang de sa caméra.
var choix: Array[int] = []

var _cameras: PackedStringArray


## « cameras » : nom de chaque caméra. Au départ, chaque écran prend la suivante.
func _init(cameras: PackedStringArray, ecrans: int) -> void:
	_cameras = cameras
	for i: int in ecrans:
		choix.append(i % maxi(1, cameras.size()))


## Une caméra de plus dans la liste.
func ajouter(nom: String) -> void:
	_cameras.append(nom)


func nombre() -> int:
	return _cameras.size()


func nom_camera(rang_camera: int) -> String:
	return _cameras[rang_camera]


func systeme() -> PackedStringArray:
	return ["KM-CAM", "%d caméras" % _cameras.size()]


func titre() -> String:
	return "CAMÉRAS"


func gestes() -> Dictionary[String, String]:
	return {"cotes": "caméra", "lignes": "écran", "valider": "", "echap": "quitter"}


func reglable() -> bool:
	return true


func lignes() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for i: int in choix.size():
		liste.append(_ligne("Écran %d" % (i + 1), _cameras[choix[i]], "ecran:%d" % i))
	return liste


func changer(sens: int) -> void:
	var ecran: int = rang()
	choix[ecran] = posmod(choix[ecran] + sens, _cameras.size())
	change.emit(ecran)


## Valider passe aussi à la caméra suivante.
func valider() -> bool:
	changer(1)
	return true
