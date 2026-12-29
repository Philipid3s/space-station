class_name TerminalVue
extends Node3D
## Terminal du bureau, le seul écran sur lequel on agit : le joueur s'y assoit, et ses touches pilotent
## l'écran au lieu de le faire marcher. Ce que l'écran propose est décidé par Terminal.
##
## Enfants attendus : Image (MeshInstance3D), Vue (SubViewport) avec Os (EcranOs), Commande (Interactif),
## Assise (Marker3D, la place des yeux) et Son (AudioStreamPlayer3D).

const PERIODE: float = 0.25

var logique: Terminal

var _simulation: Simulation
var _piece: String
var _joueur: Joueur = null
var _attente: float = 0.0

@onready var assise: Marker3D = $Assise
@onready var _commande: Interactif = $Commande
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _vue: SubViewport = $Vue
@onready var _os: EcranOs = $Vue/Os
@onready var _verre: ShaderMaterial = ($Image as MeshInstance3D).material_override


func _ready() -> void:
	_verre.set_shader_parameter("image", _vue.get_texture())


func relier(terminal: Terminal, simulation: Simulation, piece: String) -> void:
	logique = terminal
	_os.logique = terminal
	_simulation = simulation
	_piece = piece
	_commande.utilise.connect(_asseoir)
	_afficher()


## Signale une livraison par un son.
func prevenir() -> void:
	_jouer(Sons.pret())


func _asseoir(joueur: Joueur) -> void:
	_joueur = joueur
	joueur.s_asseoir(self)
	_jouer(Sons.bip())
	_afficher()


func _lever() -> void:
	_joueur.se_lever()
	_joueur = null
	logique.quitter()
	_afficher()


## Reçoit les touches du joueur assis.
func recevoir(evenement: InputEvent) -> void:
	if evenement.is_action_pressed("ui_cancel"):
		# Pendant un réglage, Échap ne quitte que le réglage.
		if logique.en_reglage:
			logique.valider()
			_afficher()
		else:
			_lever()
		return
	if evenement.is_action_pressed("avancer"):
		logique.choisir(-1)
	elif evenement.is_action_pressed("reculer"):
		logique.choisir(1)
	elif evenement.is_action_pressed("gauche"):
		logique.changer_page(-1)
	elif evenement.is_action_pressed("droite"):
		logique.changer_page(1)
	elif evenement.is_action_pressed("interagir") or evenement.is_action_pressed("ui_accept"):
		if logique.rang() >= 0:
			_jouer(Sons.pret() if logique.valider() else Sons.arret())
	else:
		return
	_afficher()


func _process(delta: float) -> void:
	_attente -= delta
	if logique == null or _attente > 0.0:
		return
	_attente = PERIODE
	# Sans courant ou sans connaissance, le joueur quitte l'écran.
	if _joueur != null and (not _simulation.est_alimente(_piece) or _joueur.evanoui):
		_lever()
	_afficher()


func _afficher() -> void:
	var allume: bool = _simulation.est_alimente(_piece)
	if allume:
		_commande.proposer("S'asseoir au terminal")
	else:
		_commande.informer("Terminal : pas de courant")
	_verre.set_shader_parameter("allume", 1.0 if allume else 0.0)
	if _joueur != null and logique.page == Terminal.Page.MESSAGES:
		logique.journal.lire()
	_os.assis = _joueur != null
	_os.aide = _aide()
	_os.queue_redraw()
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE


func _aide() -> String:
	var cotes: String = "%s %s" % [Joueur.touche("gauche"), Joueur.touche("droite")]
	if logique.en_reglage:
		return "%s baisser, monter   %s enregistrer" % [cotes, Joueur.touche("interagir")]
	return "%s programme   %s %s ligne   %s valider   Échap quitter" % [cotes,
		Joueur.touche("avancer"), Joueur.touche("reculer"), Joueur.touche("interagir")]


func _jouer(son: AudioStreamWAV) -> void:
	_son.stream = son
	_son.play()
