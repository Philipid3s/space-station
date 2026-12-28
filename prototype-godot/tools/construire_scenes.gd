extends SceneTree
## Construit les scènes du projet. Relançable à volonté : chaque scène est réécrite en entier.


func _initialize() -> void:
	var erreur: Error = _enregistrer(_scene_principale(), "res://scenes/main.tscn")
	quit(0 if erreur == OK else 1)


func _enregistrer(racine: Node, chemin: String) -> Error:
	for noeud: Node in racine.find_children("*", "", true, false):
		noeud.owner = racine
	var scene: PackedScene = PackedScene.new()
	var erreur: Error = scene.pack(racine)
	if erreur == OK:
		erreur = ResourceSaver.save(scene, chemin)
	print("%s : %s" % [chemin, error_string(erreur)])
	racine.free()
	return erreur


## Décor provisoire : un sol, une lampe et du brouillard, pour vérifier le rendu.
## L'étape 1 le remplace par la station.
func _scene_principale() -> Node3D:
	var racine: Node3D = Node3D.new()
	racine.name = "Main"

	var environnement: Environment = Environment.new()
	environnement.background_mode = Environment.BG_COLOR
	environnement.background_color = Color.BLACK
	environnement.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environnement.volumetric_fog_enabled = true
	environnement.volumetric_fog_density = 0.04
	var monde: WorldEnvironment = WorldEnvironment.new()
	monde.name = "Environnement"
	monde.environment = environnement
	racine.add_child(monde)

	var metal: StandardMaterial3D = StandardMaterial3D.new()
	metal.albedo_color = Color(0.32, 0.34, 0.32)
	metal.metallic = 0.6
	metal.roughness = 0.45
	racine.add_child(_boite("Sol", Vector3(8, 0.2, 8), Vector3(0, -0.1, 0), metal))
	racine.add_child(_boite("Mur", Vector3(8, 3, 0.2), Vector3(0, 1.5, -4), metal))
	racine.add_child(_boite("Caisse", Vector3.ONE, Vector3(1.2, 0.5, -1.5), metal))

	var lampe: SpotLight3D = SpotLight3D.new()
	lampe.name = "Lampe"
	lampe.position = Vector3(0, 2.9, -1.5)
	lampe.rotation_degrees = Vector3(-90, 0, 0)
	lampe.light_color = Color(1.0, 0.78, 0.45)
	lampe.light_energy = 12.0
	lampe.spot_range = 6.0
	lampe.spot_angle = 50.0
	lampe.shadow_enabled = true
	racine.add_child(lampe)

	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.position = Vector3(0, 1.7, 3.5)
	camera.rotation_degrees = Vector3(-8, 0, 0)
	racine.add_child(camera)
	return racine


func _boite(nom: String, taille: Vector3, position: Vector3, matiere: Material) -> MeshInstance3D:
	var forme: BoxMesh = BoxMesh.new()
	forme.size = taille
	forme.material = matiere
	var boite: MeshInstance3D = MeshInstance3D.new()
	boite.name = nom
	boite.mesh = forme
	boite.position = position
	return boite
