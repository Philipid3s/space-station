class_name PosteVue
extends Node3D
## Écran devant lequel le joueur s'assoit : ses touches pilotent l'écran au lieu de le faire marcher.
## Ce que l'écran propose est décidé par un Poste.
##
## Enfants attendus : Image (MeshInstance3D), Vue (SubViewport) avec Ecran (EcranPoste), Commande
## (Interactif), Assise (Marker3D, la place des yeux) et Son (AudioStreamPlayer3D).

## Ce que dit la commande, comme « S'asseoir au terminal ».
@export var invitation: String = "S'asseoir"
## Vrai si l'écran marche encore quand sa pièce n'a plus de courant.
@export var sur_pile: bool = false
## Vrai si l'écran passe sur le groupe électrogène quand le réacteur s'éteint ou manque d'uranium.
@export var secouru: bool = false

var logique: Poste

var _simulation: Simulation
var _piece: String
var _joueur: Joueur = null
var _attente: float = 0.0

@onready var assise: Marker3D = $Assise
@onready var _commande: Interactif = $Commande
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _vue: SubViewport = $Vue
@onready var _ecran: EcranPoste = $Vue/Ecran
@onready var _verre: ShaderMaterial = ($Image as MeshInstance3D).material_override


func _ready() -> void:
	_verre.set_shader_parameter("image", _vue.get_texture())


func relier(poste: Poste, simulation: Simulation, piece: String) -> void:
	logique = poste
	_ecran.logique = poste
	_simulation = simulation
	_piece = piece
	_commande.utilise.connect(_asseoir)
	_afficher()


## Attire l'attention du joueur par un son.
func prevenir() -> void:
	_jouer(Sons.pret())


func _asseoir(joueur: Joueur) -> void:
	_joueur = joueur
	joueur.s_asseoir(self)
	_jouer(Sons.bip())
	_afficher()


## Fait quitter l'écran au joueur, s'il y est.
func quitter() -> void:
	if _joueur != null:
		_lever()


func _lever() -> void:
	_joueur.se_lever()
	_joueur = null
	logique.quitter()
	_afficher()


## Reçoit les touches du joueur assis.
func recevoir(evenement: InputEvent) -> void:
	if evenement.is_action_pressed("ui_cancel"):
		if logique.revenir():
			_afficher()
			_attente = minf(_attente, _ecran.periode())
		else:
			_lever()
		return
	if evenement.is_action_pressed("avancer"):
		logique.choisir(-1)
	elif evenement.is_action_pressed("reculer"):
		logique.choisir(1)
	elif evenement.is_action_pressed("gauche"):
		logique.changer(-1)
	elif evenement.is_action_pressed("droite"):
		logique.changer(1)
	elif evenement.is_action_pressed("interagir") or evenement.is_action_pressed("ui_accept"):
		if logique.rang() >= 0:
			_jouer(Sons.pret() if logique.valider() else Sons.arret())
	else:
		return
	_afficher()
	_attente = minf(_attente, _ecran.periode())


func _process(delta: float) -> void:
	_attente -= delta
	if logique == null or _attente > 0.0 or not is_visible_in_tree():
		return
	_attente = _ecran.periode()
	# Sans courant ou sans connaissance, le joueur quitte l'écran.
	if _joueur != null and (not _allume() or _joueur.evanoui):
		_lever()
	_afficher()


func _allume() -> bool:
	return sur_pile or _simulation.est_alimente(_piece) or (secouru and (_simulation.a_sec or _simulation.secours_actif))


func _afficher() -> void:
	var allume: bool = _allume()
	if allume:
		_commande.proposer(invitation)
	else:
		_commande.informer("Écran : pas de courant")
	_verre.set_shader_parameter("allume", 1.0 if allume else 0.0)
	var terminal: Terminal = logique as Terminal
	if _joueur != null and terminal != null and terminal.page == Terminal.Page.MESSAGES:
		terminal.journal.lire()
	_ecran.assis = _joueur != null
	_ecran.aide = _aide()
	if Veille.reveille(self):
		_ecran.queue_redraw()
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE


func _aide() -> String:
	var gestes: Dictionary[String, String] = logique.gestes()
	var touches: Dictionary[String, String] = {
		"cotes": "%s %s" % [Joueur.touche("gauche"), Joueur.touche("droite")],
		"lignes": "%s %s" % [Joueur.touche("avancer"), Joueur.touche("reculer")],
		"valider": Joueur.touche("interagir"), "echap": "Échap"}
	var liste: PackedStringArray = []
	for geste: String in gestes:
		if gestes[geste] != "":
			liste.append("%s %s" % [touches[geste], gestes[geste]])
	return "   ".join(liste)


func _jouer(son: AudioStreamWAV) -> void:
	_son.stream = son
	_son.play()
