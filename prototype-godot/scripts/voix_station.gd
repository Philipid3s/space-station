class_name VoixStation
extends CanvasLayer
## Voix de la station, entendue partout. Ce qu'elle dit est décidé par Annonces.
##
## Elle emprunte la voix française de Windows. S'il n'y en a pas, l'annonce s'affiche à la place.
## Enfant attendu : Bandeau (Label).

## Dernière annonce.
var dite: String = ""

var _regles: Dictionary
var _annonces: Annonces
var _simulation: Simulation
var _fuites: Fuites
var _plan: PlanStation
var _voix: String = ""
var _affichage: float = 0.0

@onready var _bandeau: Label = $Bandeau


func relier(simulation: Simulation, fuites: Fuites, plan: PlanStation) -> void:
	_simulation = simulation
	_fuites = fuites
	_plan = plan
	_regles = Reglages.charger("res://data/annonces.json")
	_annonces = Annonces.new(_regles)
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var francaises: PackedStringArray = DisplayServer.tts_get_voices_for_language("fr")
		if not francaises.is_empty():
			_voix = francaises[0]


func parle() -> bool:
	return _voix != "" and DisplayServer.tts_is_speaking()


func _physics_process(delta: float) -> void:
	if _annonces == null:
		return
	_affichage -= delta
	_bandeau.visible = _affichage > 0.0
	var en_cours: Array[String] = Annonces.alertes(_simulation)
	if _fuites.coule():
		en_cours.append("fuite_%d" % _plan.numero_niveau(_fuites.piece))
	var alerte: String = _annonces.avancer(delta, en_cours)
	if alerte == "":
		return
	dite = _annonces.texte(alerte, _simulation.reserves["eau_propre"] / _simulation.capacite("eau_propre"))
	if _voix == "":
		_bandeau.text = dite
		_affichage = _regles["affichage"]
	else:
		var ton: Dictionary = _regles["voix"]
		DisplayServer.tts_speak(dite, _voix, ton["volume"], ton["hauteur"], ton["debit"])


## Quitter le jeu ne laisse pas la voix finir toute seule.
func _exit_tree() -> void:
	if _voix != "":
		DisplayServer.tts_stop()
