class_name Ajustements
extends RefCounted
## Lumière de chaque type de module, réglée dans le panneau de test et gardée dans data/eclairages.json.

const NEUTRE: Dictionary = {"force": 1.0, "teinte": 0.0, "ambiante": 1.0, "remarque": ""}

## Les essais écrivent ailleurs.
static var fichier: String = "res://data/eclairages.json"

var _contenu: Dictionary


func _init() -> void:
	_contenu = Reglages.charger(fichier)
	if not _contenu.has("modules"):
		_contenu["modules"] = {}


## Une copie des réglages de ce module, complète.
func de(module: String) -> Dictionary:
	return (_contenu["modules"].get(module, {}) as Dictionary).merged(NEUTRE)


## Un module revenu à sa lumière d'origine, sans remarque, n'est plus dans le fichier.
func regler(module: String, valeurs: Dictionary) -> void:
	if valeurs == NEUTRE:
		_contenu["modules"].erase(module)
	else:
		_contenu["modules"][module] = valeurs.duplicate()


## Renvoie faux si le fichier ne peut pas être écrit.
func enregistrer() -> bool:
	var sortie: FileAccess = FileAccess.open(fichier, FileAccess.WRITE)
	if sortie == null:
		return false
	return sortie.store_string(JSON.stringify(_contenu, "\t", false) + "\n")
