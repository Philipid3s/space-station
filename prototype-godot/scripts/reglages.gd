class_name Reglages
extends RefCounted
## Lit les valeurs de réglage dans les fichiers JSON de res://data, et garde les choix du joueur.


## Choix du joueur, gardés d'une partie à l'autre. Les tests écrivent ailleurs.
static var fichier_choix: String = "user://choix.cfg"


static func choix(nom: String, defaut: float) -> float:
	var fichier: ConfigFile = ConfigFile.new()
	fichier.load(fichier_choix)
	return fichier.get_value("jeu", nom, defaut)


static func garder_choix(nom: String, valeur: float) -> void:
	var fichier: ConfigFile = ConfigFile.new()
	fichier.load(fichier_choix)
	fichier.set_value("jeu", nom, valeur)
	fichier.save(fichier_choix)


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
