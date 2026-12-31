class_name ElectrolyseurVue
extends AppareilVue
## Affiche et commande l'électrolyseur. Les règles sont dans Electrolyseur, l'image de son écran dans
## ImageElectrolyseur. L'écran reste allumé sans courant, pour dire ce qui manque.
##
## Enfants attendus, en plus de ceux d'AppareilVue : Image (MeshInstance3D) et Vue (SubViewport) avec
## Ecran (ImageElectrolyseur).

const TEXTES: Dictionary[Electrolyseur.Etat, String] = {
	Electrolyseur.Etat.ARRETE: "ARRÊTÉ",
	Electrolyseur.Etat.EN_MARCHE: "EN MARCHE",
	Electrolyseur.Etat.SANS_EAU: "PAS D'EAU",
	Electrolyseur.Etat.SANS_COURANT: "PAS DE COURANT",
}

## Secondes entre deux images : les bulles montent par petits sauts.
const PERIODE: float = 0.12

var logique: Electrolyseur

var _simulation: Simulation
var _attente: float = 0.0

@onready var _vue: SubViewport = $Vue
@onready var _image: ImageElectrolyseur = $Vue/Ecran


func _ready() -> void:
	super()
	(($Image as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("image", _vue.get_texture())


func relier(simulation: Simulation, piece: String, _mains: Mains) -> void:
	logique = Electrolyseur.new(Reglages.charger("res://data/simulation.json")["electrolyseur"], simulation, piece)
	_simulation = simulation
	_commande.utilise.connect(func(_joueur: Joueur) -> void:
		if not logique.basculer():
			_jouer(Sons.arret()))


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	var etat: Electrolyseur.Etat = logique.etat()
	var panne: bool = etat in [Electrolyseur.Etat.SANS_COURANT, Electrolyseur.Etat.SANS_EAU]
	_signaler(etat == Electrolyseur.Etat.EN_MARCHE, panne)
	_attente -= delta
	if _attente <= 0.0 and Veille.reveille(self):
		_attente = PERIODE
		_dessiner(etat, panne)
	if etat == Electrolyseur.Etat.SANS_COURANT:
		_commande.informer("Électrolyseur : pas de courant")
	elif logique.actif:
		_commande.proposer("Arrêter l'électrolyseur")
	else:
		_commande.proposer("Démarrer l'électrolyseur, %d kW%s" % [roundi(logique.puissance()),
			" : des modules vont s'éteindre" if logique.manque_de_courant() else ""])


func _dessiner(etat: Electrolyseur.Etat, panne: bool) -> void:
	_image.etat = TEXTES[etat]
	_image.tourne = etat == Electrolyseur.Etat.EN_MARCHE
	_image.panne = panne
	_image.eau = _simulation.reserves["eau_propre"]
	_image.eau_au_plus = _simulation.capacite("eau_propre")
	_image.jours = floori(_simulation.jours_d_air_dans_l_eau())
	_image.hydrogene = _simulation.reserves["hydrogene"] / _simulation.capacite("hydrogene")
	_image.queue_redraw()
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
