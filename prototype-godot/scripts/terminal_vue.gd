class_name TerminalVue
extends Node3D
## Terminal du bureau : le joueur s'y assoit, et ses touches agissent sur l'écran au lieu de le faire
## marcher. Ce que l'écran propose est décidé par Terminal.
##
## Enfants attendus : Pages, Curseur, Titres, Valeurs, Message et Aide (Label3D), Commande (Interactif),
## Assise (Marker3D, la place des yeux) et Son (AudioStreamPlayer3D).

const PERIODE: float = 0.25

var logique: Terminal

var _simulation: Simulation
var _arrimage: Arrimage
var _piece: String
var _joueur: Joueur = null
var _attente: float = 0.0

@onready var assise: Marker3D = $Assise
@onready var _commande: Interactif = $Commande
@onready var _curseur: Label3D = $Curseur
## Hauteur de la première ligne.
@onready var _haut: float = _curseur.position.y
@onready var _son: AudioStreamPlayer3D = $Son


func relier(terminal: Terminal, simulation: Simulation, arrimage: Arrimage, commandes: Commandes, piece: String) -> void:
	logique = terminal
	_simulation = simulation
	_arrimage = arrimage
	_piece = piece
	_commande.utilise.connect(_asseoir)
	commandes.livree.connect(func(_article: String) -> void: _jouer(Sons.pret()))
	_afficher()


func _asseoir(joueur: Joueur) -> void:
	_joueur = joueur
	joueur.s_asseoir(self)
	_jouer(Sons.bip())
	_afficher()


func _lever() -> void:
	_joueur.se_lever()
	_joueur = null
	logique.message = ""
	_afficher()


## Reçoit les touches du joueur assis.
func recevoir(evenement: InputEvent) -> void:
	if evenement.is_action_pressed("ui_cancel"):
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
	if _simulation.est_alimente(_piece):
		_commande.proposer("S'asseoir au terminal")
	else:
		_commande.informer("Terminal : pas de courant")
	var pages: PackedStringArray = []
	for i: int in Terminal.TITRES.size():
		var titre: String = Terminal.TITRES[i]
		if i == Terminal.Page.ARRIMAGE and _arrimage.etat == Arrimage.Etat.APPEL:
			titre += " !"
		pages.append("[%s]" % titre if i == logique.page else titre)
	_ecrire("Pages", "   ".join(pages))
	var titres: PackedStringArray = []
	var valeurs: PackedStringArray = []
	for ligne: Dictionary in logique.lignes():
		titres.append(ligne["titre"])
		valeurs.append(ligne["valeur"])
	_placer_curseur(logique.rang() if _joueur != null else -1)
	_ecrire("Titres", "\n".join(titres))
	_ecrire("Valeurs", "\n".join(valeurs))
	_ecrire("Message", logique.message)
	var aide: String = ""
	if _joueur != null:
		aide = "%s %s page   %s %s ligne   %s valider   Échap quitter" % [Joueur.touche("gauche"),
			Joueur.touche("droite"), Joueur.touche("avancer"), Joueur.touche("reculer"), Joueur.touche("interagir")]
	_ecrire("Aide", aide)


## Met le curseur devant cette ligne, ou le cache avec -1.
func _placer_curseur(rang: int) -> void:
	_curseur.visible = rang >= 0
	var police: Font = ThemeDB.fallback_font
	var ligne: float = (police.get_height(_curseur.font_size) + _curseur.line_spacing) * _curseur.pixel_size
	_curseur.position.y = _haut - maxi(rang, 0) * ligne


func _ecrire(nom: String, contenu: String) -> void:
	(get_node(nom) as Label3D).text = contenu


func _jouer(son: AudioStreamWAV) -> void:
	_son.stream = son
	_son.play()
