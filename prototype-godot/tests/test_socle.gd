extends CasTest


func test_reglages_lisibles() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")
	verifier(reglages.has("station"), "prototype.json contient la section station")


func test_fichier_absent_renvoie_un_dictionnaire_vide() -> void:
	verifier_egal(Reglages.charger("res://data/absent.json"), {}, "fichier absent")


func test_scene_principale_se_charge() -> void:
	var chemin: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene: PackedScene = load(chemin) as PackedScene
	verifier(scene != null, "la scène principale existe")
	if scene == null:
		return
	var racine: Node = scene.instantiate()
	verifier(racine.has_node("Camera"), "la scène principale a une caméra")
	racine.free()
