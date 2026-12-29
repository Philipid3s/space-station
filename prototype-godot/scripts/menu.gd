class_name Menu
extends CanvasLayer
## Menu ouvert par Échap. Il arrête le temps et laisse régler la durée des journées.
##
## Enfants attendus, dans Centre/Liste : Journee (Label), Duree (HSlider), Reprendre et Quitter (Button).

const CHOIX: String = "minutes_par_journee"

var _simulation: Simulation

@onready var _journee: Label = $Centre/Liste/Journee
@onready var _duree: HSlider = $Centre/Liste/Duree


func relier(simulation: Simulation) -> void:
	_simulation = simulation
	var temps: Dictionary = Reglages.charger("res://data/simulation.json")["temps"]
	_duree.min_value = temps["minimum"]
	_duree.max_value = temps["maximum"]
	_duree.step = temps["pas"]
	_duree.value = Reglages.choix(CHOIX, simulation.minutes_par_journee)
	_appliquer()
	_duree.value_changed.connect(func(valeur: float) -> void:
		_appliquer()
		Reglages.garder_choix(CHOIX, valeur))
	($Centre/Liste/Reprendre as Button).pressed.connect(ouvrir.bind(false))
	($Centre/Liste/Quitter as Button).pressed.connect(func() -> void: get_tree().quit())


func _appliquer() -> void:
	_simulation.minutes_par_journee = _duree.value
	_journee.text = "Durée d'une journée : %d minutes" % roundi(_duree.value)


func ouvrir(ouvert: bool) -> void:
	visible = ouvert
	get_tree().paused = ouvert
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ouvert else Input.MOUSE_MODE_CAPTURED
	if ouvert:
		_duree.grab_focus()


func _input(evenement: InputEvent) -> void:
	if evenement.is_action_pressed("ui_cancel"):
		ouvrir(not visible)
		get_viewport().set_input_as_handled()
