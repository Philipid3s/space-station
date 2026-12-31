class_name ReservoirGaz
extends Node3D
## Écran d'une réserve : son niveau et ce qu'elle contient. Pour un gaz comprimé, oxygène ou hydrogène, il
## donne aussi la pression. Il reste allumé sans courant.
##
## Enfants attendus : Image (MeshInstance3D) et Vue (SubViewport) avec Ecran (ImageReservoir).

const PERIODE: float = 0.25

## Réserve suivie : « oxygene », « hydrogene », « uranium », « dechets », « carburant » ou « methane ».
@export var gaz: String = "oxygene"

var _simulation: Simulation
var _pression: float
var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _ecran: ImageReservoir = $Vue/Ecran


func _ready() -> void:
	(($Image as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("image", _vue.get_texture())


func relier(simulation: Simulation, _piece: String, _mains: Mains) -> void:
	_simulation = simulation
	_pression = Reglages.charger("res://data/simulation.json").get("reservoir_" + gaz, {}).get("pression", -1.0)
	_ecran.titre = String(simulation.description(gaz)["nom"]).to_upper()


func _process(delta: float) -> void:
	_attente -= delta
	if _simulation == null or _attente > 0.0 or not Veille.reveille(self):
		return
	_attente = PERIODE
	_ecran.part = _simulation.reserves[gaz] / _simulation.capacite(gaz)
	_ecran.bars = -1 if _pression < 0.0 else roundi(_ecran.part * _pression)
	match gaz:
		"oxygene":
			_montrer_oxygene()
		"uranium":
			_montrer_uranium()
		"dechets":
			_montrer_dechets()
		_:
			_montrer_stock()
	_ecran.queue_redraw()
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE


## Le joueur le respire : il se compte en heures, et en manquer est un danger.
func _montrer_oxygene() -> void:
	_ecran.valeur = "%d h" % floori(_simulation.heures_d_air())
	_ecran.detail = "d'air sur %d h" % floori(_simulation.heures_d_air_au_plus())
	_ecran.danger = _ecran.part < Annonces.RESERVE_BASSE
	_ecran.alerte = _ecran.danger
	_ecran.message = "RÉSERVE BASSE" if _ecran.danger else "Niveau normal"


## Il se compte en jours, au courant demandé en ce moment.
func _montrer_uranium() -> void:
	_ecran.valeur = ("%.1f barres" % _simulation.reserves[gaz]).replace(".", ",")
	_ecran.detail = "%d jours" % floori(_simulation.jours_d_uranium())
	_ecran.danger = _ecran.part < Annonces.RESERVE_BASSE
	_ecran.alerte = _ecran.danger
	_ecran.message = "PLUS D'URANIUM" if _simulation.a_sec else ("RÉSERVE BASSE" if _ecran.danger else "Niveau normal")


## Pleine, cette cuve-là fait ralentir le réacteur.
func _montrer_dechets() -> void:
	_ecran.valeur = "%d %%" % roundi(_ecran.part * 100.0)
	_ecran.detail = "sur %d barres" % roundi(_simulation.capacite(gaz))
	_ecran.danger = _ecran.part > 1.0 - Annonces.DECHETS_BAS
	_ecran.alerte = _ecran.danger
	_ecran.message = "PRESQUE PLEINE" if _ecran.danger else "Niveau normal"


## Une cuve pleine n'est pas un danger : ce qui arrive en plus part dans l'espace.
func _montrer_stock() -> void:
	var precis: String = "%.2f kg" if _simulation.capacite(gaz) < 50.0 else "%.0f kg"
	_ecran.valeur = (precis % _simulation.reserves[gaz]).replace(".", ",")
	_ecran.detail = "sur %d kg" % roundi(_simulation.capacite(gaz))
	_ecran.alerte = _ecran.part >= 1.0
	if _ecran.alerte:
		_ecran.message = "CUVE PLEINE"
	else:
		_ecran.message = "Cuve vide" if _ecran.part <= 0.0 else "En stock"
