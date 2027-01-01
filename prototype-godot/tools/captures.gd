extends SceneTree
## Photographie la station sous plusieurs angles, pour contrôler le rendu.
## Usage : godot --path . --script res://tools/captures.gd -- <dossier> [modules]
## « modules » : seulement les modules à vendre, posés pour la photo.
## « essais » : le panneau de test et ce que montrent ses scénarios.
## « intrus » : la salle d'armes, puis le blob, petit, grand et sous le feu.

## Nom -> [pièce, position de l'œil, point regardé], dans le repère de la pièce.
const VUES: Dictionary[String, Array] = {
	"1-depart": ["colonne", Vector3(0, 10.62, -3.0), Vector3(0, 10.7, -9)],
	"2-ascenseur": ["colonne", Vector3(0.7, 1.62, -4.7), Vector3(-0.1, 1.4, 0)],
	"3-echelle": ["colonne", Vector3(-0.1, 10.62, 4.7), Vector3(0.1, 10.4, 0)],
	"3b-tableau": ["colonne", Vector3(2.8, 10.62, 0.3), Vector3(1.55, 10.55, 0)],
	"3c-vanne": ["colonne", Vector3(-3.1, 10.62, 1.5), Vector3(-1.6, 10.25, 1.3)],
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
	"6a-pupitre": ["technique", Vector3(-0.9, 1.55, -2.7), Vector3(-3.0, 1.4, -1.7)],
	"6f-controle": ["controle", Vector3(0.9, 1.62, -0.6), Vector3(1.0, 1.3, -5)],
	"6g-visiteurs": ["controle", Vector3(-0.6, 1.62, -7.2), Vector3(0.6, 1.4, -3)],
	"6h-niveau2": ["colonne", Vector3(-3.0, 19.62, -3.6), Vector3(1.5, 19.4, -2.6)],
	"6i-bureau": ["bureau", Vector3(0.3, 1.7, -1.4), Vector3(-0.1, 1.3, -6)],
	"6j-ecrans": ["bureau", Vector3(0, 1.62, -4.3), Vector3(-0.6, 1.4, -6)],
	"6l-armurerie": ["armurerie", Vector3(0, 1.62, -0.5), Vector3(-0.3, 1.3, -5)],
	"6k-chambre": ["chambre", Vector3(0.4, 1.62, -0.4), Vector3(-0.6, 0.9, -5)],
	"7-bras": ["bras_a", Vector3(0, 1.62, -0.6), Vector3(0, 1.4, -12)],
	"8-baie": ["baie_a1", Vector3(-1.8, 1.62, -0.6), Vector3(0.6, 1.2, -7)],
}


## Module à vendre -> [position de l'œil, point regardé] de chaque photo.
const A_VENDRE: Dictionary[String, Array] = {
	"energie": [[Vector3(0.6, 1.62, -0.6), Vector3(-0.8, 1.2, -5)]],
	"reserve": [[Vector3(0.6, 1.62, -0.6), Vector3(-0.8, 1.2, -5)]],
	"traitement": [[Vector3(1.0, 1.62, -0.6), Vector3(-1.4, 1.1, -5)], [Vector3(-1.0, 1.62, -1.2), Vector3(2.4, 1.2, -4.6)]],
	"raffinerie": [[Vector3(1.0, 1.62, -0.8), Vector3(-1.6, 1.1, -4.5)], [Vector3(-1.0, 1.62, -1.2), Vector3(2.4, 1.2, -4.6)]],
	"soute": [[Vector3(0.6, 1.62, -0.6), Vector3(-0.8, 1.2, -5)]],
	"observatoire": [[Vector3(0.9, 1.62, -0.8), Vector3(-0.3, 1.3, -6)], [Vector3(2.6, 1.5, -5.6), Vector3(-2, 0.9, -2.0)]],
	"quai": [[Vector3(-0.4, 1.62, -1.2), Vector3(0.8, 1.1, -6.5)], [Vector3(1.9, 1.62, -4.6), Vector3(2.2, 0.9, -6.8)]],
}


## Par les yeux du joueur.
func _photographier_l_intrus(station: Station, dossier: String) -> void:
	var joueur: Joueur = station.get_node("Joueur")
	var intrus: Intrus = station.defense.intrus
	var voir: Callable = func(piece: String, oeil: Vector3, vers: Vector3) -> void:
		joueur.global_position = station.plan.poses[piece] * oeil
		var ecart: Vector3 = station.plan.poses[piece] * vers - joueur.camera().global_position
		joueur.rotation.y = atan2(-ecart.x, -ecart.z)
		joueur.camera().rotation.x = atan2(ecart.y, Vector2(ecart.x, ecart.z).length())
	await create_timer(0.5).timeout
	for vue: Array in [["a-salle", Vector3(0, 0.05, -0.3), Vector3(0, 1.3, -5)], ["b-armes", Vector3(0.4, 0.05, -2.8), Vector3(-2.8, 1.4, -2.6)],
			["c-outils", Vector3(-0.4, 0.05, -2.8), Vector3(2.8, 1.4, -2.6)]]:
		voir.call("armurerie", vue[1], vue[2])
		await _photographier(dossier.path_join(vue[0] + ".png"), 40)
	joueur.mains.prendre(Mains.LANCE_FLAMMES)
	intrus.declencher("bras_a")
	voir.call("bras_a", Vector3(0, 0.05, -0.5), Vector3(0, 0.9, -8))
	await create_timer(2.0).timeout
	await _photographier(dossier.path_join("d-petit.png"), 20)
	for i: int in 200:
		intrus.avancer(5.0)
	await create_timer(1.0).timeout
	await _photographier(dossier.path_join("e-grand.png"), 20)
	voir.call("bras_a", Vector3(0, 0.05, 1.6), Vector3(-0.5, 0.9, -4))
	Input.action_press("tirer")
	await create_timer(0.8).timeout
	await _photographier(dossier.path_join("f-feu.png"), 3)
	Input.action_release("tirer")
	joueur.mains.vider()
	station.defense.isolement._fermees.append("hangar")
	voir.call("colonne", Vector3(2.6, 0.05, -1.5), station.plan.poses["colonne"].affine_inverse() * station.plan.poses["hangar"] * Vector3(0, 1.3, 0))
	await create_timer(2.0).timeout
	await _photographier(dossier.path_join("g-sas.png"), 20)


## Scénario -> secondes avant la photo.
const ESSAIS: Dictionary[String, float] = {"fuite": 1.5, "reacteur": 1.0, "blob_combat": 1.0, "blob_bureau": 1.0, "portail": 7.0,
	"ascenseur": 3.0, "armoire": 3.0, "machine": 3.5, "table": 14.0, "depart": 2.0, "plein": 1.0, "cargo": 1.0,
	"panne": 1.0, "incendie": 1.5, "entretien": 1.0, "surchauffe": 1.0, "blesse": 1.0, "sac": 1.0}


func _photographier_les_essais(station: Station, dossier: String) -> void:
	await create_timer(0.5).timeout
	for id: String in ESSAIS:
		station.essais.essais.lancer(id)
		await create_timer(ESSAIS[id]).timeout
		await _photographier(dossier.path_join("e-%s.png" % id), 3)
	_planche(dossier, ESSAIS.keys().map(func(id: String) -> String: return "e-" + id), "planche-essais.png")
	# Le sac ouvert, puis un objet qu'on traîne au-dessus d'une place prise.
	station.essais.essais.lancer("sac")
	var inventaire: Inventaire = (station.get_node("Joueur") as Joueur).inventaire
	inventaire.ouvrir(true)
	await create_timer(0.6).timeout
	await _photographier(dossier.path_join("sac.png"), 5)
	for geste: InputEventMouse in [InputEventMouseButton.new(), InputEventMouseMotion.new()]:
		geste.position = inventaire.coin() + ImageSac.GRILLE + Vector2(120, 60)
		if geste is InputEventMouseButton:
			(geste as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
			(geste as InputEventMouseButton).pressed = true
		else:
			geste.position += Vector2(60, 130)
		inventaire.recevoir(geste)
	await _photographier(dossier.path_join("sac-glisse.png"), 20)
	inventaire.ouvrir(false)
	station.essais.essais.lancer("armoire")
	await create_timer(3.0).timeout
	station.essais.ouvrir(true)
	(station.essais.find_child("armoire", true, false) as Button).grab_focus()
	await _photographier(dossier.path_join("panneau-scenarios.png"), 5)
	(station.essais.find_child("Onglets", true, false) as TabContainer).current_tab = 1
	await _photographier(dossier.path_join("panneau-lumiere.png"), 10)
	# Sans rien écrire dans data/eclairages.json.
	Ajustements.fichier = "user://lumieres-photo.json"
	(station.essais.find_child("force", true, false) as HSlider).value = 1.6
	(station.essais.find_child("teinte", true, false) as HSlider).value = -0.7
	await _photographier(dossier.path_join("panneau-lumiere-reglee.png"), 10)


func _initialize() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0]
	var station: Station = (load("res://scenes/station.tscn") as PackedScene).instantiate()
	root.add_child(station)
	await process_frame
	station.fuites.attente = INF
	station.defense.intrus.attente = INF
	if "intrus" in OS.get_cmdline_user_args():
		await _photographier_l_intrus(station, dossier)
		quit()
		return
	if "essais" in OS.get_cmdline_user_args():
		await _photographier_les_essais(station, dossier)
		quit()
		return
	if "modules" in OS.get_cmdline_user_args():
		await _photographier_les_modules(station, dossier)
		quit()
		return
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


func _photographier_les_modules(station: Station, dossier: String) -> void:
	var s: Simulation = station.simulation
	(station.get_node("Joueur/Interface") as CanvasLayer).visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i: int in 2:
		s.ameliorer("reacteur")
	s.production = 100.0
	s.reserves["dechets"] = 2.0
	(station.get_node("Joueur") as Joueur).corps.visible = false
	var camera: Camera3D = Camera3D.new()
	camera.fov = 75.0
	station.add_child(camera)
	for type: String in A_VENDRE:
		var id: String = ""
		for niveau: String in ["bas", "sommet", "haut"]:
			for place: Dictionary in station.chantier.emplacements(niveau):
				s.reserves["argent"] = 5000.0
				if id == "" and station.chantier.acheter(type, place):
					id = station.chantier.piece["id"]
					station.chantier.attente = 0.0
		await create_timer(1.0).timeout
		(station.get_node("Joueur") as Joueur).global_position = station.plan.poses[id] * Vector3(0, 0.05, -1.0)
		for i: int in A_VENDRE[type].size():
			camera.global_position = station.plan.poses[id] * (A_VENDRE[type][i][0] as Vector3)
			camera.look_at(station.plan.poses[id] * (A_VENDRE[type][i][1] as Vector3))
			camera.make_current()
			await _photographier(dossier.path_join("%s-%d.png" % [type, i + 1]), 40)
