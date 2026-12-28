extends SceneTree
## Lance tous les tests. Code de sortie : 0 si tout passe, 1 sinon.

const DOSSIER: String = "res://tests"


## Retient les erreurs du moteur, pour qu'un test qui plante en route ne passe pas pour bon.
class Journal extends Logger:
	var erreurs: PackedStringArray = []

	func _log_error(_fonction: String, _fichier: String, _ligne: int, code: String, raison: String,
			_editeur: bool, type: int, _piles: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			erreurs.append(raison if raison != "" else code)


func _initialize() -> void:
	var total: int = 0
	var rates: int = 0
	var journal: Journal = Journal.new()
	OS.add_logger(journal)
	for fichier: String in DirAccess.get_files_at(DOSSIER):
		if not (fichier.begins_with("test_") and fichier.ends_with(".gd")):
			continue
		var script: GDScript = load(DOSSIER.path_join(fichier)) as GDScript
		if script == null or not script.can_instantiate():
			print("ECHEC  %s : le script ne se charge pas" % fichier)
			total += 1
			rates += 1
			continue
		for methode: Dictionary in script.get_script_method_list():
			var nom: String = methode["name"]
			if not nom.begins_with("test_"):
				continue
			total += 1
			var cas: CasTest = script.new()
			journal.erreurs.clear()
			cas.call(nom)
			cas.echecs.append_array(journal.erreurs)
			if cas.verifications == 0:
				cas.echecs.append("aucune vérification faite")
			if cas.echecs.is_empty():
				print("OK     %s.%s" % [fichier, nom])
			else:
				rates += 1
				print("ECHEC  %s.%s : %s" % [fichier, nom, " ; ".join(cas.echecs)])
	OS.remove_logger(journal)
	print("%d tests, %d échecs" % [total, rates])
	quit(1 if rates > 0 or total == 0 else 0)
