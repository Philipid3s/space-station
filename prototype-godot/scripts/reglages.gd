class_name Reglages
extends RefCounted
## Lit les valeurs de réglage dans les fichiers JSON de res://data.


## Renvoie le contenu du fichier, ou un dictionnaire vide s'il est absent ou invalide.
static func charger(chemin: String) -> Dictionary:
	if not FileAccess.file_exists(chemin):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(chemin)) != OK:
		return {}
	if json.data is Dictionary:
		return json.data
	return {}
