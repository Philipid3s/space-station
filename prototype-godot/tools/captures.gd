extends SceneTree
## Photographie la station sous plusieurs angles, pour contrôler le rendu.
## Usage : godot --path . --script res://tools/captures.gd -- <dossier>

## Nom -> [pièce, position de l'œil, point regardé], dans le repère de la pièce.
const VUES: Dictionary[String, Array] = {
	"1-depart": ["colonne", Vector3(0, 10.62, -1.9), Vector3(0, 10.7, -8)],
	"2-ascenseur": ["colonne", Vector3(0.6, 10.62, -3.6), Vector3(-0.2, 10.3, 0)],
	"3-echelle": ["colonne", Vector3(1.5, 10.62, 3.4), Vector3(1.0, 9.6, -1)],
	"3b-tableau": ["colonne", Vector3(3.0, 10.62, 0.3), Vector3(1.8, 10.55, 0)],
	"3c-vanne": ["colonne", Vector3(-0.5, 10.62, 2.5), Vector3(-0.65, 10.25, 1.2)],
	"4-cuisine": ["cuisine", Vector3(0.6, 1.62, -0.6), Vector3(-0.8, 0.9, -8)],
	"4a-machine": ["cuisine", Vector3(0.3, 1.62, -2.6), Vector3(-2.8, 1.25, -1.3)],
	"4d-armoire": ["cuisine", Vector3(2.6, 1.62, -9.0), Vector3(3.9, 1.3, -11.4)],
	"4c-fond": ["cuisine", Vector3(-1.2, 1.62, -5.6), Vector3(-2.2, 1.5, -10.6)],
	"4b-bar": ["cuisine", Vector3(3.9, 1.62, -9.4), Vector3(-2.5, 0.9, -5)],
	"5-culture": ["culture", Vector3(0, 1.62, -0.5), Vector3(0, 1.2, -8)],
	"5b-bacs": ["culture", Vector3(0, 1.62, -2.2), Vector3(-2.8, 1.3, -3.6)],
	"6-technique": ["technique", Vector3(0.8, 1.62, -0.6), Vector3(-0.8, 1.2, -8)],
	"6b-sanitaire": ["sanitaire", Vector3(0, 1.62, -0.3), Vector3(0, 1.3, -5)],
	"6c-lavabo": ["sanitaire", Vector3(0.5, 1.62, -3.3), Vector3(0, 1.35, -4.8)],
	"6d-douche": ["sanitaire", Vector3(-1.0, 1.62, -2.6), Vector3(-3.4, 1.2, -3.6)],
	"6e-toilettes": ["sanitaire", Vector3(2.08, 1.8, -2.95), Vector3(3.35, 0.5, -3.5)],
	"6a-pupitre": ["technique", Vector3(-0.7, 1.55, -4.7), Vector3(-1.95, 1.3, -4.9)],
	"6f-controle": ["controle", Vector3(0.9, 1.62, -0.6), Vector3(1.0, 1.3, -5)],
	"6g-visiteurs": ["controle", Vector3(-0.6, 1.62, -7.2), Vector3(0.6, 1.4, -3)],
	"6h-niveau2": ["colonne", Vector3(-2.6, 19.62, -2.4), Vector3(1.5, 19.4, -3.2)],
	"6i-bureau": ["bureau", Vector3(0.3, 1.7, -1.4), Vector3(-0.1, 1.3, -6)],
	"6j-ecrans": ["bureau", Vector3(0, 1.62, -4.3), Vector3(-0.6, 1.4, -6)],
	"6k-chambre": ["chambre", Vector3(0.4, 1.62, -0.4), Vector3(-0.6, 0.9, -5)],
	"7-bras": ["bras_a", Vector3(0, 1.62, -0.6), Vector3(0, 1.4, -12)],
	"8-baie": ["baie_a1", Vector3(-1.8, 1.62, -0.6), Vector3(0.6, 1.2, -7)],
}


func _initialize() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0]
	var station: Station = (load("res://scenes/station.tscn") as PackedScene).instantiate()
	root.add_child(station)
	await process_frame
	station.fuites.attente = INF
	# Vue du joueur devant le bouton de coupure, pour contrôler l'indicateur.
	var joueur: Joueur = station.get_node("Joueur")
	joueur.global_position = Vector3(0.85, 9.0, -2.6)
	joueur.rotation.y = PI
	joueur.tourner(0.0, -0.3)
	await _photographier(dossier.path_join("0-joueur.png"), 40)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(joueur.get_node("Interface") as CanvasLayer).visible = false

	var camera: Camera3D = Camera3D.new()
	camera.fov = 75.0
	station.add_child(camera)
	for nom: String in VUES:
		var pose: Transform3D = station.plan.poses[VUES[nom][0]]
		camera.global_position = pose * (VUES[nom][1] as Vector3)
		camera.look_at(pose * (VUES[nom][2] as Vector3))
		camera.make_current()
		await _photographier(dossier.path_join(nom + ".png"), 40)
	# La même station, réacteur coupé.
	station.simulation.couper_reacteur()
	joueur.global_position = station.plan.poses["technique"] * Vector3(0, 0.05, -4)
	await create_timer(12.0).timeout
	for nom: String in ["1-depart", "4-cuisine", "5-culture", "6-technique", "6b-sanitaire", "6g-visiteurs", "7-bras"]:
		var pose: Transform3D = station.plan.poses[VUES[nom][0]]
		camera.global_position = pose * (VUES[nom][1] as Vector3)
		camera.look_at(pose * (VUES[nom][2] as Vector3))
		await _photographier(dossier.path_join("secours-%s.png" % nom), 40)
	_planche(dossier, ["secours-1-depart", "secours-4-cuisine", "secours-5-culture", "secours-6-technique",
		"secours-6b-sanitaire", "secours-6g-visiteurs", "secours-7-bras"], "planche-secours.png")
	station.simulation.relancer_reacteur()
	await create_timer(12.0).timeout
	print("Images par seconde : %d" % Engine.get_frames_per_second())
	# Vue d'ensemble : plafonds retirés, éclairage uniforme.
	for plafond: Node in station.find_children("Plafond*", "", true, false):
		(plafond as Node3D).visible = false
	var env: Environment = (station.get_node("Environnement") as WorldEnvironment).environment
	env.volumetric_fog_enabled = false
	# La station règle cette lumière en continu : on l'arrête pour la photo.
	station.set_physics_process(false)
	env.ambient_light_energy = 1.6
	camera.fov = 45.0
	camera.global_position = Vector3(21, 40, 19)
	camera.look_at(Vector3(0, 9, -5))
	await _photographier(dossier.path_join("9-ensemble.png"), 30)
	_planche(dossier, VUES.keys())
	quit()


func _photographier(chemin: String, images: int) -> void:
	for i: int in images:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(chemin)


## Réunit les vues sur une seule image, deux par ligne.
func _planche(dossier: String, noms: Array, fichier: String = "planche.png") -> void:
	var taille: Vector2i = Vector2i(800, 450)
	var planche: Image = Image.create_empty(taille.x * 2, taille.y * ceili(noms.size() / 2.0), false, Image.FORMAT_RGB8)
	for i: int in noms.size():
		var vue: Image = Image.load_from_file(dossier.path_join(noms[i] + ".png"))
		vue.convert(Image.FORMAT_RGB8)
		vue.resize(taille.x, taille.y)
		planche.blit_rect(vue, Rect2i(Vector2i.ZERO, taille), Vector2i(i % 2 * taille.x, floori(i / 2.0) * taille.y))
	planche.save_png(dossier.path_join(fichier))
