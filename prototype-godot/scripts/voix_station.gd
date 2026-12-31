class_name VoixStation
extends AudioStreamPlayer
## Voix de la station, entendue partout. Ce qu'elle dit est décidé par Annonces ; les fichiers son,
## livrés avec le jeu, viennent de tools/voix.py. Le texte s'affiche en même temps.
##
## Enfant attendu : Bandeau (CanvasLayer) avec Texte (Label).

const DOSSIER: String = "res://assets/voix/%s.wav"
## Les mêmes phrases dans les autres langues.
const DOSSIER_LANGUE: String = "res://assets/voix/%s/%s.wav"
const SORTIE: String = "Haut-parleurs"

## Vraie, la voix ne dit plus rien ; les messages écrits s'affichent encore. Pour la visite libre.
var muette: bool = false
## Dernière annonce, en toutes lettres.
var dite: String = ""

var _regles: Dictionary
var _annonces: Annonces
var _simulation: Simulation
var _fuites: Fuites
var _plan: PlanStation
## Fichiers qui restent à lire pour finir l'annonce.
var _suite: Array[String] = []
var _affichage: float = 0.0
## Événement -> texte à afficher à la place de ce que dit la voix.
var _messages: Dictionary[String, String] = {}
var _fuite_connue: bool = false

@onready var _texte: Label = $Bandeau/Texte


func _ready() -> void:
	# Un peu d'écho : la voix sort des haut-parleurs d'une station métallique.
	if AudioServer.get_bus_index(SORTIE) < 0:
		var rang: int = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(rang, SORTIE)
		var echo: AudioEffectReverb = AudioEffectReverb.new()
		echo.room_size = 0.55
		echo.damping = 0.4
		echo.wet = 0.16
		echo.hipass = 0.2
		AudioServer.add_bus_effect(rang, echo)
	bus = SORTIE
	finished.connect(_enchainer)


func relier(simulation: Simulation, fuites: Fuites, plan: PlanStation) -> void:
	_simulation = simulation
	_fuites = fuites
	_plan = plan
	_regles = Reglages.charger("res://data/annonces.json")
	_annonces = Annonces.new(_regles)


func _physics_process(delta: float) -> void:
	if _annonces == null:
		return
	_affichage -= delta
	_texte.visible = _affichage > 0.0
	if muette:
		return
	var en_cours: Array[String] = Annonces.alertes(_simulation)
	if _fuites.coule():
		en_cours.append("fuite_%d" % _plan.numero_niveau(_fuites.piece))
	# Une réparation pas encore annoncée ne se dit plus si une autre fuite commence.
	if _fuites.piece != "":
		_annonces.annuler("reparee")
	elif _fuite_connue:
		_annonces.signaler("reparee")
	_fuite_connue = _fuites.piece != ""
	var alerte: String = _annonces.avancer(delta, en_cours)
	if alerte == "":
		return
	var part: float = _simulation.reserves["eau_propre"] / _simulation.capacite("eau_propre")
	_suite = _annonces.phrases(alerte, part)
	dite = " ".join(_suite.map(_annonces.texte))
	# Traduite phrase par phrase : l'ensemble n'est pas au catalogue.
	_texte.text = _messages.get(alerte, " ".join(_suite.map(func(phrase: String) -> String: return tr(_annonces.texte(phrase)))))
	_affichage = _regles["affichage"]
	_enchainer()


## Affiche un message sans le dire. Une annonce le remplace.
func montrer(message: String) -> void:
	_texte.text = message
	_affichage = _regles["affichage"]


## Fait dire un événement dès que la voix est libre, avec un texte plus précis à l'écran.
func annoncer(evenement: String, message: String) -> void:
	if muette:
		return
	_messages[evenement] = message
	_annonces.signaler(evenement)


func annuler(evenement: String) -> void:
	_annonces.annuler(evenement)


## Se tait et oublie tout ce qui attendait d'être dit. Pour les essais.
func taire() -> void:
	stop()
	_suite.clear()
	_messages.clear()
	_annonces = Annonces.new(_regles)
	_fuite_connue = false
	dite = ""
	_affichage = 0.0


func _enchainer() -> void:
	if not _suite.is_empty():
		var phrase: String = _suite.pop_front()
		var traduite: String = DOSSIER_LANGUE % [Langue.courante(), phrase]
		stream = load(traduite if ResourceLoader.exists(traduite) else DOSSIER % phrase)
		play()
