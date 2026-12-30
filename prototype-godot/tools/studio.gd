extends SceneTree
## Photographie des personnages dans la station, pour contrôler les visages, les tenues et les animations.
## Usage : godot --path . --script res://tools/studio.gd -- <dossier> [visages|corps|poses|gros|cols|trajet] [graines]

const PAR_PLANCHE: int = 12

var _station: Station
var _camera: Camera3D = Camera3D.new()
var _identites: Dictionary = Reglages.charger("res://data/visiteurs.json")


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var genre: String = options[1] if options.size() > 1 else "visages"
	var graine: int = int(options[2]) if options.size() > 2 else 0
	_station = (load("res://scenes/station.tscn") as PackedScene).instantiate()
	root.add_child(_station)
	await process_frame
	_station.fuites.attente = INF
	_station.defense.intrus.attente = INF
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(_station.get_node("Joueur/Interface") as CanvasLayer).visible = false
	# Hors de l'écran, la fenêtre perd la main : le menu de pause s'ouvrirait.
	_station.get_node("Menu").free()
	paused = false
	_camera.fov = 30.0
	_station.add_child(_camera)
	_camera.make_current()
	match genre:
		"visages":
			await _planche(options[0], graine, false)
		"corps":
			await _planche(options[0], graine, true)
		"poses":
			await _poses(options[0], graine)
		"gros":
			for rang: int in range(2, options.size()):
				await _gros_plan(options[0], int(options[rang]))
		"cols":
			await _cols(options[0])
		"trajet":
			await _trajet(options[0], graine, options[3] if options.size() > 3 else "tout")
	quit()


func _personne(graine: int) -> Personnage:
	return Personnage.new(Visiteur.au_hasard(_identites, graine).apparence)


## Le comptoir du réfectoire, sous ses néons.
func _planche(dossier: String, graine: int, en_pied: bool) -> void:
	var salle: Transform3D = _station.plan.poses["cuisine"]
	var taille: Vector2i = Vector2i(320, 640) if en_pied else Vector2i(400, 460)
	var planche: Image = Image.create_empty(taille.x * 6, taille.y * 2, false, Image.FORMAT_RGB8)
	root.size = taille
	for k: int in PAR_PLANCHE:
		var qui: Personnage = _personne(graine + k)
		_station.add_child(qui)
		qui.global_position = salle * Vector3(0.4, 0, -4.2)
		qui.rotation.y = salle.basis.get_euler().y + PI + 0.35
		var haut: float = 1.62 * qui.scale.y if not en_pied else 0.93
		var recul: float = 1.05 if not en_pied else 3.9
		_camera.fov = 26.0 if not en_pied else 30.0
		_camera.global_position = salle * Vector3(0.4, haut + (0.03 if not en_pied else 0.35), -4.2 + recul)
		_camera.look_at(salle * Vector3(0.4, haut + 0.02, -4.2))
		for i: int in 24:
			await process_frame
		var image: Image = root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		planche.blit_rect(image, Rect2i(Vector2i.ZERO, taille), Vector2i(k % 6 * taille.x, k / 6 * taille.y))
		qui.free()
	planche.save_png(dossier.path_join("%s-%d.png" % ["corps" if en_pied else "visages", graine]))


## Chaque animation d'une personne, de profil et de face.
func _poses(dossier: String, graine: int) -> void:
	var salle: Transform3D = _station.plan.poses["cuisine"]
	var taille: Vector2i = Vector2i(320, 480)
	var qui: Personnage = _personne(graine)
	_station.add_child(qui)
	qui.global_position = salle * Vector3(0.4, 0, -4.2)
	root.size = taille
	var noms: PackedStringArray = ["attente", "marche", "marche", "asseoir", "assis", "boire", "boire_assis", "servir", "lever", "regarder"]
	var moments: Array[float] = [0.2, 0.0, 0.5, 0.5, 0.3, 0.35, 0.35, 0.4, 0.5, 0.5]
	var planche: Image = Image.create_empty(taille.x * noms.size(), taille.y, false, Image.FORMAT_RGB8)
	for k: int in noms.size():
		qui.jouer("attente")
		qui.jouer(noms[k])
		var joue: AnimationPlayer = qui.find_children("*", "AnimationPlayer", true, false)[0]
		joue.seek(joue.current_animation_length * moments[k], true)
		joue.speed_scale = 0.0
		_camera.fov = 34.0
		_camera.global_position = salle * Vector3(2.4, 1.2, -2.0)
		_camera.look_at(salle * Vector3(0.4, 0.9, -4.2))
		for i: int in 24:
			await process_frame
		var image: Image = root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		planche.blit_rect(image, Rect2i(Vector2i.ZERO, taille), Vector2i(k * taille.x, 0))
	planche.save_png(dossier.path_join("poses-%d.png" % graine))


## Un équipage de trois, du sas au réfectoire et retour, photographié à chaque étape. À lancer avec --fixed-fps 30.
## « moment » : service, table, machine (armoire vide) ou tout.
func _trajet(dossier: String, graine: int, moment: String) -> void:
	var taille: Vector2i = Vector2i(480, 360)
	root.size = taille
	seed(graine)
	for i: int in 5:
		await physics_frame
	var foule: Clientele = _station.clientele.logique
	_station.arrimage.preparer_visite(3, graine)
	_station.simulation.reserves["pate"] = 0.0 if moment == "machine" else 8.0
	_station.simulation.reserves["jus"] = 0.0 if moment == "machine" else 8.0
	_station.simulation.reserves["algues"] = 10.0
	var images: Array[Image] = []
	var depuis: Dictionary[String, int] = {}
	var montre: Client = null
	for image: int in 30 * 260:
		await process_frame
		if not _station.arrimage.visiteurs.is_empty() and _station.arrimage.visiteurs[0].present and image % 45 == 0:
			_station.arrimage.laisser_entrer()
		if foule.clients.is_empty() or images.size() >= 24:
			if image > 60:
				break
			continue
		for client: Client in foule.clients:
			var cle: String = "%d %d" % [client.etat, client.geste]
			if client == montre or montre == null or montre not in foule.clients:
				montre = client
				depuis[cle] = depuis.get(cle, 0) + 1
				var a_prendre: Array = [12, 60] if moment == "tout" else []
				if moment == "service" and client.geste == Client.Geste.SE_SERT:
					a_prendre = range(6, 400, 9)
				elif moment == "table" and client.etat == Client.Etat.MANGE:
					a_prendre = [4, 14, 24, 34, 44, 54, 64, 74, 84, 94, 104, 114, 124, 134, 144, 154, 164, 174, 184, 200, 230, 260, 290]
				elif moment == "machine" and client.etat == Client.Etat.A_LA_MACHINE:
					a_prendre = range(3, 60, 8) if client.geste == Client.Geste.APPUIE else (range(6, 120, 12) if client.geste == Client.Geste.SE_SERT else [40, 200])
				if depuis[cle] in a_prendre:
					var vue: Node3D = _station.clientele.vue_de(client)
					if vue != null:
						images.append(await _photographier(vue, client, moment))
	var planche: Image = Image.create_empty(taille.x * 6, taille.y * ceili(images.size() / 6.0), false, Image.FORMAT_RGB8)
	for k: int in images.size():
		planche.blit_rect(images[k], Rect2i(Vector2i.ZERO, taille), Vector2i(k % 6 * taille.x, k / 6 * taille.y))
	planche.save_png(dossier.path_join("trajet-%s-%d.png" % [moment, graine]))


## De trois quarts, du côté où rien ne gêne la vue.
func _photographier(vue: Node3D, client: Client, moment: String) -> Image:
	var visee: Vector3 = vue.global_position + Vector3.UP * (1.15 if moment != "table" else 0.95)
	var mieux: float = -1.0
	var espace: PhysicsDirectSpaceState3D = _station.get_world_3d().direct_space_state
	for angle: float in [0.9, -0.9, 1.5, -1.5, 0.4, 2.2, -2.2, 3.1]:
		var vers: Vector3 = (vue.global_basis * Vector3(sin(angle), 0.18, -cos(angle))).normalized()
		var choc: Dictionary = espace.intersect_ray(PhysicsRayQueryParameters3D.create(visee, visee + vers * 2.4, 1, [(vue as ClientVue).get_rid()]))
		var loin: float = 2.4 if choc.is_empty() else visee.distance_to(choc["position"]) - 0.15
		if loin > mieux + 0.3:
			mieux = loin
			_camera.global_position = visee + vers * loin
	_camera.fov = 52.0 if moment == "tout" else 32.0
	_camera.look_at(visee)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	print("photo ", Client.Etat.keys()[client.etat], " ", Client.Geste.keys()[client.geste], " ", client.plats)
	return image


## Une personne de près, sous quatre angles.
func _gros_plan(dossier: String, graine: int) -> void:
	var salle: Transform3D = _station.plan.poses["cuisine"]
	var taille: Vector2i = Vector2i(560, 640)
	var planche: Image = Image.create_empty(taille.x * 4, taille.y, false, Image.FORMAT_RGB8)
	root.size = taille
	var qui: Personnage = _personne(graine)
	_station.add_child(qui)
	qui.global_position = salle * Vector3(0.4, 0, -4.2)
	var a: Apparence = qui.apparence
	print(graine, " ", a.signature(), " ", a.tenue, " suie ", a.suie)
	_camera.fov = 26.0
	_camera.global_position = salle * Vector3(0.4, 1.62 * qui.scale.y, -3.3)
	_camera.look_at(salle * Vector3(0.4, 1.6 * qui.scale.y, -4.2))
	for k: int in 4:
		qui.rotation.y = salle.basis.get_euler().y + PI + [0.0, 0.8, 1.6, PI][k]
		for i: int in 20:
			await process_frame
		var image: Image = root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		planche.blit_rect(image, Rect2i(Vector2i.ZERO, taille), Vector2i(k * taille.x, 0))
	planche.save_png(dossier.path_join("gros-%d.png" % graine))
	qui.free()


## Chaque tenue, avec une tête d'un autre modèle : le cou doit se raccorder partout.
func _cols(dossier: String) -> void:
	var regles: Dictionary = Reglages.charger(Apparence.FICHIER)
	var salle: Transform3D = _station.plan.poses["cuisine"]
	var taille: Vector2i = Vector2i(330, 330)
	var planche: Image = Image.create_empty(taille.x * 7, taille.y * 4, false, Image.FORMAT_RGB8)
	root.size = taille
	var ligne: int = 0
	for sexe: String in ["homme", "femme"]:
		var tenues: Array = regles["sexes"][sexe]["tenues"].keys()
		var visages: Array = regles["sexes"][sexe]["coiffures"].keys()
		for k: int in tenues.size():
			var a: Apparence = Apparence.au_hasard(regles, 100 + k, sexe, 35, 175)
			a.tenue = tenues[k]
			var fiche: Array = regles["sexes"][sexe]["tenues"][tenues[k]]
			a.coiffure = visages[(k + 2) % visages.size()] if fiche.size() < 3 else fiche[2]
			a.calvitie = 0.0
			a.meches = true
			a.barbe_forme = Vector3.ZERO
			var qui: Personnage = Personnage.new(a)
			_station.add_child(qui)
			qui.global_position = salle * Vector3(0.4, 0, -4.2)
			_camera.fov = 24.0
			_camera.global_position = salle * Vector3(0.4, 1.62, -3.0)
			_camera.look_at(salle * Vector3(0.4, 1.47, -4.2))
			for dos: int in 2:
				qui.rotation.y = salle.basis.get_euler().y + PI + (0.3 if dos == 0 else PI)
				for i: int in 16:
					await process_frame
				var image: Image = root.get_texture().get_image()
				image.convert(Image.FORMAT_RGB8)
				planche.blit_rect(image, Rect2i(Vector2i.ZERO, taille), Vector2i(k * taille.x, (ligne + dos) * taille.y))
			qui.free()
		ligne += 2
	planche.save_png(dossier.path_join("cols.png"))
