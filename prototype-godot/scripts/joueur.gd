class_name Joueur
extends CharacterBody3D
## Joueur à la première personne : marche, regard, interaction et échelle.

const GRAVITE: float = 9.8
const REGARD_MAX: float = 1.5
## Près d'un bout de l'échelle, à moins de cette distance, la touche d'interaction la fait quitter.
const SORTIE_ECHELLE: float = 0.9
## En descendant, on pose le pied à terre dès cette hauteur, même si la touche est relâchée.
const PIED_A_TERRE: float = 0.3

## Vitesse de la souris choisie dans le menu, 1 par défaut.
var sensibilite: float = 1.0
var echelle: Echelle = null
var cible: Interactif = null
## Terminal où le joueur est assis : ses touches y vont, et il ne marche plus.
var terminal: PosteVue = null
## La discussion en cours avec un client : la vue et les touches sont à elle.
var discussion: Discussion = null
## Banc où il s'est assis pour regarder dehors, voir BancVue.
var siege: Node3D = null
var _avant_le_siege: Vector3
var _yeux_debout: float
## Ce que le joueur porte, dans son sac et en main.
var mains: Mains = Mains.new()
## Vrai quand le joueur a perdu connaissance, faute d'air.
var evanoui: bool = false
## Manque d'oxygène, de 0 à 1 : le joueur ralentit, sa tête tourne et sa vue se trouble.
var vertige: float = 0.0
var corps: CorpsJoueur
## Son sac à dos et sa barre rapide, à l'écran.
var inventaire: Inventaire
## Ce que dit le viseur quand il n'y a rien devant : comment se servir de ce qu'on porte.
var aide: String = ""
## Avancement, de 0 à 1, du geste que décrit « aide ».
var aide_avancement: float = 0.0
## Deux jauges sous le viseur, de 0 à 1, et leurs noms : la surface qu'on lave et sa pièce. Négatif : rien.
var progres: float = -1.0
var progres_nom: String = ""
## Petite fiche sur le côté, comme une leçon : son titre et son texte. Vide : rien.
var conseil: Array = []
## Où pointe l'outil par rapport au regard, en radians : lacet, tangage.
var pointage: Vector2 = Vector2.ZERO
var _repos: Transform3D
## Dit si le joueur marche sur un caillebotis ; donné par Station, qui connaît le plan.
var sur_caillebotis: Callable = func() -> bool: return false
## Pas entendus depuis le début, pour les tests.
var nombre_de_pas: int = 0
## De 0 à 1, choisi dans les options : certains joueurs n'aiment pas s'entendre marcher.
var volume_des_pas: float = 1.0
var _foulee: Foulee
var _bruit_de_pas: AudioStreamPlayer = AudioStreamPlayer.new()

var _reglages: Dictionary
var _hauteur_echelle: float = 0.0
var _a_grimpe: bool = false
## Vrai tant que la touche « avancer » tenue au moment de prendre ou de quitter l'échelle n'est pas
## relâchée. Sans cela, le joueur retomberait dans le puits en arrivant en haut.
var _attendre_relache: bool = false
var _dernier_sol: Vector3
## Place des yeux avant de s'asseoir, et mouvement en cours pour s'asseoir ou se lever.
var _debout: Transform3D
var _mouvement: Tween = null
## Vrai du réveil jusqu'à ce qu'il soit debout.
var couche: bool = false

@onready var _camera: Camera3D = $Camera
@onready var _visee: RayCast3D = $Camera/Visee
## Un enfant par objet qu'on peut porter, à son nom.
@onready var _main: Node3D = $Camera/Main
@onready var _viseur: Viseur = $Interface/Viseur
@onready var _voile: Voile = $Interface/Voile
@onready var _flou: ColorRect = $Interface/Flou


func _ready() -> void:
	_reglages = Reglages.charger("res://data/prototype.json")["joueur"]
	_camera.fov = _reglages["champ_de_vision"]
	_visee.target_position = Vector3.FORWARD * float(_reglages["portee_interaction"])
	_foulee = Foulee.new(_reglages["pas"])
	_bruit_de_pas.name = "Pas"
	_bruit_de_pas.max_polyphony = 3
	add_child(_bruit_de_pas)
	_dernier_sol = global_position
	for nom: String in _reglages["corps"]["prises"]:
		var prise: Dictionary = _reglages["corps"]["prises"][nom]
		porte(nom).position += _vecteur(prise.get("decalage", [0, 0, 0]))
		porte(nom).rotation_degrees += _vecteur(prise.get("tourne", [0, 0, 0]))
		if porte(nom) is LanceFlammesVue:
			arme(nom).ancrer()
	_repos = arme(Mains.NETTOYEUR).transform
	_camera.cull_mask &= ~CorpsJoueur.CACHE
	corps = CorpsJoueur.new(self, _reglages["corps"])
	add_child(corps)
	inventaire = Inventaire.new(mains, _main)
	add_child(inventaire)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Assis, les touches vont au terminal avant tout le reste : Échap le quitte sans ouvrir le menu.
func _input(evenement: InputEvent) -> void:
	if discussion != null and (evenement is InputEventKey or evenement is InputEventAction or evenement is InputEventMouseButton):
		get_viewport().set_input_as_handled()
		discussion.recevoir(evenement)
	elif terminal != null and (evenement is InputEventKey or evenement is InputEventAction):
		get_viewport().set_input_as_handled()
		terminal.recevoir(evenement)
	elif terminal == null and siege == null and not evanoui and inventaire.recevoir(evenement):
		get_viewport().set_input_as_handled()


func _unhandled_input(evenement: InputEvent) -> void:
	if couche and (evenement.is_action_pressed("interagir") or evenement.is_action_pressed("tirer")):
		_mouvement.set_speed_scale(6.0)
	if terminal != null or discussion != null or _en_mouvement():
		return
	if evenement is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mouvement: Vector2 = (evenement as InputEventMouseMotion).screen_relative
		var angle: float = float(_reglages["sensibilite_souris"]) * sensibilite
		orienter(-mouvement.x * angle, -mouvement.y * angle)
	elif evenement is InputEventMouseButton and evenement.is_pressed():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evenement.is_action_pressed("interagir"):
		if evanoui:
			get_tree().reload_current_scene()
		elif echelle != null:
			_quitter_si_proche()
		elif cible != null:
			corps.toucher(_visee.get_collision_point())
			cible.utiliser(self)


func camera() -> Camera3D:
	return _camera


## La souris a bougé. Clic droit tenu avec le nettoyeur, elle guide le jet et la tête reste fixe ; au bord de la vue,
## la tête suit.
func orienter(lacet: float, tangage: float) -> void:
	if not guide_le_jet():
		tourner(lacet, tangage)
		return
	var bords: Vector2 = Vector2(deg_to_rad(_reglages["jet_libre"]["lacet"]), deg_to_rad(_reglages["jet_libre"]["tangage"]))
	var voulu: Vector2 = pointage + Vector2(lacet, tangage)
	pointage = voulu.clamp(-bords, bords)
	tourner(voulu.x - pointage.x, voulu.y - pointage.y)


func guide_le_jet() -> bool:
	return mains.objet == Mains.NETTOYEUR and repere_la_salete()


## Vers où pointe l'outil : -Z.
func visee() -> Basis:
	return _camera.global_basis * Basis.from_euler(Vector3(pointage.y, pointage.x, 0))


## Le nettoyeur pivote autour de la main qui le tient, dans le repère des yeux.
func pivot() -> Transform3D:
	var poignet: Vector3 = _main.transform * _repos * _vecteur(_reglages["corps"]["prises"][Mains.NETTOYEUR]["droite"]["place"])
	var tourne: Basis = Basis.from_euler(Vector3(pointage.y, pointage.x, 0))
	return Transform3D(tourne, poignet - tourne * poignet)


func tourner(lacet: float, tangage: float) -> void:
	rotate_y(lacet)
	_camera.rotation.x = clampf(_camera.rotation.x + tangage, -REGARD_MAX, REGARD_MAX)


func s_asseoir(nouveau: PosteVue) -> void:
	terminal = nouveau
	inventaire.ouvrir(false)
	cible = null
	velocity = Vector3.ZERO
	_debout = _camera.transform
	_glisser(global_transform.affine_inverse() * terminal.assise.global_transform)


## S'assoit à cette place, au sol, -Z vers la vue. Le corps s'y glisse, et la tête reste libre.
func se_poser(place: Node3D) -> void:
	if siege != null or _en_mouvement():
		return
	siege = place
	inventaire.ouvrir(false)
	cible = null
	velocity = Vector3.ZERO
	_avant_le_siege = global_position
	_yeux_debout = _camera.position.y
	_debout = _camera.transform
	_changer_de_place(place.global_position, _reglages["hauteur_assise"], place.global_rotation.y)


func quitter_le_siege() -> void:
	siege = null
	_changer_de_place(_avant_le_siege, _yeux_debout, rotation.y)


func _changer_de_place(arrivee: Vector3, yeux: float, cap: float) -> void:
	var depart: Vector3 = global_position
	var haut: float = _camera.position.y
	var sens: float = rotation.y
	_mouvement = create_tween()
	_mouvement.tween_method(func(part: float) -> void:
		global_position = depart.lerp(arrivee, part)
		_camera.position.y = lerpf(haut, yeux, part)
		rotation.y = lerp_angle(sens, cap, part),
		0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)


func se_lever() -> void:
	terminal = null
	_glisser(_debout)


func _glisser(arrivee: Transform3D) -> void:
	if _en_mouvement():
		_mouvement.kill()
	var depart: Transform3D = _camera.transform
	_mouvement = create_tween()
	_mouvement.tween_method(func(part: float) -> void: _camera.transform = depart.interpolate_with(arrivee, part),
		0.0, 1.0, _reglages["duree_assise"])


func _en_mouvement() -> bool:
	return _mouvement != null and _mouvement.is_running()


## Reçoit l'état de l'air. Sans souffle, le joueur perd connaissance et la partie recommence.
func respirer(souffle: float, respirable: bool, manque: float) -> void:
	vertige = manque
	_flou.visible = vertige > 0.0
	(_flou.material as ShaderMaterial).set_shader_parameter("force", vertige)
	evanoui = evanoui or souffle <= 0.0
	if evanoui:
		inventaire.ouvrir(false)
	var message: String = "" if respirable else "AIR IRRESPIRABLE"
	if evanoui:
		message = "VOUS AVEZ PERDU CONNAISSANCE   %s recommencer" % touche("interagir")
	_voile.afficher(0.0 if evanoui else souffle, message)


## Reçoit la vie du joueur, de 0 à 1, et s'il est blessé en ce moment.
func souffrir(sante: float, touche_en_ce_moment: bool) -> void:
	_voile.blesser(sante, touche_en_ce_moment)


## Il rouvre les yeux ailleurs.
func se_reveiller(endroit: Vector3) -> void:
	placer(endroit)
	_voile.rouvrir_les_yeux()


## Début de partie : il ouvre les yeux dans son lit, regarde autour de lui, s'assoit au bord, puis se lève.
## « lit » : repère du mur du lit, voir « reveil » dans data/prototype.json. Interagir ou cliquer accélère.
func sortir_du_lit(lit: Transform3D) -> void:
	var regles: Dictionary = _reglages["reveil"]
	placer(lit * _vecteur(regles["debout"]))
	_camera.rotation = Vector3.ZERO
	regarder(lit * _vecteur(regles["vers"]))
	_debout = _camera.transform
	couche = true
	corps.visible = false
	_mouvement = create_tween()
	for vue: Dictionary in regles["vues"]:
		var yeux: Vector3 = lit * _vecteur(vue["yeux"])
		var pose: Transform3D = global_transform.affine_inverse() * Transform3D(
			Basis.looking_at(lit * _vecteur(vue["regard"]) - yeux, lit.basis * _vecteur(vue["haut"])), yeux)
		if vue["duree"] == 0.0:
			_camera.transform = pose
		else:
			_enchainer(pose, vue["duree"])
		_mouvement.tween_interval(vue["attente"])
	_enchainer(_debout, regles["se_lever"])
	_mouvement.tween_callback(_fin_du_reveil)
	_voile.ouvrir_les_paupieres(regles["paupieres"])


## Le mouvement suivant part de là où le précédent s'est arrêté.
func _enchainer(arrivee: Transform3D, duree: float) -> void:
	var depart: Array[Transform3D] = [Transform3D.IDENTITY]
	_mouvement.tween_callback(func() -> void: depart[0] = _camera.transform)
	_mouvement.tween_method(func(part: float) -> void: _camera.transform = depart[0].interpolate_with(arrivee, smoothstep(0.0, 1.0, part)),
		0.0, 1.0, duree)


func _fin_du_reveil() -> void:
	couche = false
	corps.visible = true
	_voile.ouvrir_les_paupieres([])


static func _vecteur(valeurs: Array) -> Vector3:
	return Vector3(valeurs[0], valeurs[1], valeurs[2])


## Pendant un geste montré en entier, il glisse vers cet endroit et tourne les yeux vers ce qu'il fait. À appeler à
## chaque instant ; les murs l'arrêtent toujours.
func accompagner(endroit: Vector3, regard: Vector3, delta: float) -> void:
	move_and_collide(((endroit - global_position) * Vector3(1, 0, 1)).limit_length(1.5 * delta))
	var vers: Vector3 = regard - _camera.global_position
	var part: float = 1.0 - exp(-4.0 * delta)
	tourner(wrapf(atan2(-vers.x, -vers.z) - rotation.y, -PI, PI) * part,
		(atan2(vers.y, Vector2(vers.x, vers.z).length()) - _camera.rotation.x) * part)


## Le met debout à cet endroit, où qu'il soit : assis, sur l'échelle ou en marche.
func placer(endroit: Vector3) -> void:
	inventaire.ouvrir(false)
	if terminal != null:
		terminal.quitter()
	if siege != null:
		siege = null
		_camera.transform = _debout
	if _en_mouvement():
		_mouvement.kill()
		_camera.transform = _debout
	if couche:
		_fin_du_reveil()
	echelle = null
	global_position = endroit
	_dernier_sol = endroit
	velocity = Vector3.ZERO


func regarder(point: Vector3) -> void:
	var ecart: Vector3 = point - _camera.global_position
	rotation.y = atan2(-ecart.x, -ecart.z)
	_camera.rotation.x = clampf(atan2(ecart.y, Vector2(ecart.x, ecart.z).length()), -REGARD_MAX, REGARD_MAX)


## Le modèle de cet objet, devant ses yeux.
func porte(nom: String) -> Node3D:
	return _main.get_node(nom)


## Le lance-flammes ou l'extincteur, dans ses mains.
func arme(nom: String = Mains.LANCE_FLAMMES) -> LanceFlammesVue:
	return _main.get_node(nom)


func appuie_sur_la_detente() -> bool:
	return Input.is_action_pressed("tirer") and _mains_libres()


## Le nettoyeur en main, il cherche ce qui reste à laver.
func repere_la_salete() -> bool:
	return Input.is_action_pressed("reperer") and _mains_libres()


func _mains_libres() -> bool:
	return terminal == null and discussion == null and siege == null and echelle == null and not evanoui and not inventaire.ouvert and not _en_mouvement()


func prendre_echelle(nouvelle: Echelle) -> void:
	echelle = nouvelle
	velocity = Vector3.ZERO
	_hauteur_echelle = clampf(echelle.to_local(global_position).y, 0.0, echelle.hauteur)
	_a_grimpe = _hauteur_echelle > PIED_A_TERRE
	_attendre_relache = true


func _quitter_echelle(point: Vector3) -> void:
	global_position = echelle.to_global(point)
	velocity = Vector3.ZERO
	echelle = null
	_attendre_relache = true


func _quitter_si_proche() -> void:
	if _hauteur_echelle < SORTIE_ECHELLE:
		_quitter_en_bas()
	elif _hauteur_echelle > echelle.hauteur - SORTIE_ECHELLE:
		_quitter_echelle(echelle.palier_haut)


func _quitter_en_bas() -> void:
	_quitter_echelle(echelle.palier_bas if echelle.palier_bas != Vector3.ZERO else Vector3.UP * _hauteur_echelle)


func _process(delta: float) -> void:
	_tituber()
	if not guide_le_jet():
		pointage = pointage.lerp(Vector2.ZERO, 1.0 - exp(-float(_reglages["jet_libre"]["retour"]) * delta))
	arme(Mains.NETTOYEUR).transform = _main.transform.affine_inverse() * pivot() * _main.transform * _repos
	_main.visible = terminal == null and discussion == null and siege == null and not couche
	inventaire.montrer_la_barre(terminal == null and discussion == null and siege == null and not evanoui and not couche)
	for objet: Node3D in _main.get_children():
		objet.visible = objet.name == mains.objet


## La tête se balance et le champ de vision respire. Le viseur reste au même endroit : on peut encore agir.
func _tituber() -> void:
	var regles: Dictionary = _reglages["vertige"]
	var phase: float = TAU * Time.get_ticks_msec() / 1000.0 / float(regles["periode"])
	_camera.fov = float(_reglages["champ_de_vision"]) + float(regles["champ"]) * vertige * sin(phase * 0.6)
	if terminal == null and not _en_mouvement():
		_camera.rotation.z = deg_to_rad(regles["roulis"]) * vertige * (0.7 * sin(phase) + 0.3 * sin(phase * 2.3))


## Vitesse selon le réglage, réduite quand l'oxygène manque.
func _vitesse(nom: String) -> float:
	return float(_reglages[nom]) * (1.0 - float(_reglages["vertige"]["lenteur"]) * vertige)


func _physics_process(delta: float) -> void:
	if evanoui or inventaire.ouvert:
		_viseur.afficher("", false)
		return
	if terminal != null or discussion != null or _en_mouvement():
		_viseur.afficher("", false)
		return
	if siege != null:
		_viseur.afficher("", false)
		if ["avancer", "reculer", "gauche", "droite"].any(func(t: String) -> bool: return Input.is_action_pressed(t)):
			quitter_le_siege()
		return
	if not Input.is_action_pressed("avancer"):
		_attendre_relache = false
	if echelle != null:
		_grimper(delta)
	else:
		_marcher(delta)
	_viser()
	if cible != null and Input.is_action_pressed("interagir"):
		cible.maintenir(delta)


func _marcher(delta: float) -> void:
	var entree: Vector2 = Input.get_vector("gauche", "droite", "avancer", "reculer")
	if _attendre_relache:
		entree.y = maxf(0.0, entree.y)
	var direction: Vector3 = global_basis * Vector3(entree.x, 0, entree.y)
	var vitesse: float = _vitesse("vitesse_course" if Input.is_action_pressed("courir") else "vitesse_marche")
	var plat: Vector3 = Vector3(velocity.x, 0, velocity.z).move_toward(
		direction * vitesse, float(_reglages["acceleration"]) * delta)
	velocity = Vector3(plat.x, velocity.y, plat.z)
	if is_on_floor():
		_dernier_sol = global_position
	else:
		velocity.y -= GRAVITE * delta
	var avant: Vector3 = global_position
	move_and_slide()
	_poser_les_pieds(Vector2(global_position.x - avant.x, global_position.z - avant.z).length(), delta)
	# Filet de sécurité : si le joueur sort du décor, il revient au dernier sol touché.
	if global_position.y < _dernier_sol.y - 20.0:
		global_position = _dernier_sol
		velocity = Vector3.ZERO


## Un bruit à chaque pas vraiment fait : pousser un mur ou être porté par l'ascenseur n'en fait pas.
func _poser_les_pieds(distance: float, delta: float) -> void:
	if not is_on_floor() or distance < 0.4 * delta:
		_foulee.arreter()
		return
	var course: bool = Input.is_action_pressed("courir")
	if not _foulee.avancer(distance, course) or volume_des_pas <= 0.0:
		return
	nombre_de_pas += 1
	_bruit_de_pas.stream = Sons.pas(randi() % 4, sur_caillebotis.call())
	_bruit_de_pas.volume_db = float(_reglages["pas"]["volume_course" if course else "volume_marche"]) + linear_to_db(volume_des_pas) + randf_range(-0.7, 0.7)
	_bruit_de_pas.pitch_scale = randf_range(0.97, 1.03)
	_bruit_de_pas.play()


## Sur l'échelle, avancer monte et reculer descend. On la quitte en arrivant à un bout.
func _grimper(delta: float) -> void:
	var sens: float = Input.get_axis("reculer", "avancer")
	if _attendre_relache:
		sens = minf(0.0, sens)
	_hauteur_echelle = clampf(
		_hauteur_echelle + sens * _vitesse("vitesse_echelle") * delta, 0.0, echelle.hauteur)
	_a_grimpe = _a_grimpe or _hauteur_echelle > PIED_A_TERRE
	var arrivee: Vector3 = echelle.to_global(Vector3.UP * _hauteur_echelle)
	global_position = global_position.move_toward(arrivee, 4.0 * delta)
	if global_position.distance_to(arrivee) > 0.05:
		return
	if sens > 0.0 and _hauteur_echelle >= echelle.hauteur:
		_quitter_echelle(echelle.palier_haut)
	elif (sens < 0.0 and _hauteur_echelle <= 0.0) or (sens <= 0.0 and _a_grimpe and _hauteur_echelle < PIED_A_TERRE):
		_quitter_en_bas()


func _viser() -> void:
	_viseur.mesurer(progres, progres_nom)
	_viseur.pointer(_camera.unproject_position(_camera.global_position - visee().z * 3.0) if guide_le_jet() else Vector2.INF)
	var visee: Interactif = _visee.get_collider() as Interactif
	cible = visee if visee != null and visee.actif and echelle == null else null
	if echelle != null:
		var aide: String = "%s monter   %s descendre" % [touche("avancer"), touche("reculer")]
		if minf(_hauteur_echelle, echelle.hauteur - _hauteur_echelle) < SORTIE_ECHELLE:
			aide += "   %s lâcher" % touche("interagir")
		_viseur.afficher(aide, false)
	elif cible != null:
		_viseur.afficher("%s   %s" % [touche("interagir"), cible.libelle], true, cible.avancement)
	elif visee != null:
		# Le geste du soin passe avant ce que dit l'objet regardé.
		var dit: bool = visee.info != "" and mains.objet != Mains.KIT
		_viseur.afficher(visee.info if dit else aide, false, 0.0 if dit else aide_avancement)
	else:
		_viseur.afficher(aide, false, aide_avancement)


## Lettre de la touche sur le clavier du joueur (Z sur un clavier français, W sur un américain).
static func touche(action: String) -> String:
	if InputMap.action_get_events(action)[0] is InputEventMouseButton:
		return "Clic droit" if (InputMap.action_get_events(action)[0] as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT else "Clic gauche"
	var evenement: InputEventKey = InputMap.action_get_events(action)[0] as InputEventKey
	var touche: Key = evenement.physical_keycode
	if DisplayServer.get_name() != "headless":
		touche = DisplayServer.keyboard_get_keycode_from_physical(touche)
	return OS.get_keycode_string(touche)


## Le bruit des pas n'est ajouté que dans _ready : si le joueur est libéré sans être entré dans l'arbre,
## il resterait orphelin.
func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_PREDELETE:
		for noeud: Node in [_bruit_de_pas]:
			if noeud.get_parent() == null:
				noeud.free()
