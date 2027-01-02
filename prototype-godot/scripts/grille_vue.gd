class_name GrilleVue
extends Node3D
## La grille d'échappement du réacteur : quatre volets que la vapeur soulève et qui retombent en claquant. Ses règles
## sont dans Echappement ; le grillage qui se bouche est une Usure, celle d'Echappement.
##
## Chaque volet est un petit pendule : la vapeur le pousse, son poids le rabat, et il rebondit sur sa butée.
##
## Enfants attendus : Cadre, Maille et Volet_0 à Volet_3 (MeshInstance3D), Jet et Nuage (CPUParticles3D), Son et
## Claquement (AudioStreamPlayer3D), Commande (Interactif).

## Butée de chaque volet, en degrés : ils ne ferment plus tous pareil.
const BUTEES: Array[float] = [22.0, 26.0, 20.0, 31.0]
## Angle quand le joueur les relève pour atteindre le grillage.
const LEVES: float = 82.0
const OUVERT_AU_PLUS: float = 74.0
## Poids, poussée d'un jet plein et frottement de la charnière, en radians par seconde carrée.
const POIDS: float = 135.0
const POUSSEE: float = 250.0
const FROTTEMENT: float = 4.5
const REBOND: float = 0.27
## En dessous de cette vitesse, un volet se pose sans bruit.
const SILENCE: float = 1.3

var _usure: Usure
var _mains: Mains
var _simulation: Simulation
var _echappement: Echappement
var _angles: PackedFloat32Array = []
var _vitesses: PackedFloat32Array = []
var _souffle: float = 0.0
## Secondes depuis le dernier geste : les volets restent levés tant qu'on frotte.
var _repos: float = 1.0
var _temps: float = 0.0
## Crasse et souffle déjà montrés : on ne touche au dessin que s'ils changent.
var _montree: float = -1.0
var _blanchie: float = 0.0
var _volets: Array[MeshInstance3D] = []

@onready var _maille: MeshInstance3D = $Maille
@onready var _jet: CPUParticles3D = $Jet
@onready var _nuage: CPUParticles3D = $Nuage
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _claquement: AudioStreamPlayer3D = $Claquement
@onready var _commande: Interactif = $Commande


func _ready() -> void:
	for i: int in BUTEES.size():
		_volets.append(get_node("Volet_%d" % i))
		_volets[i].set_instance_shader_parameter("piece", float(i) + 1.0)
		_angles.append(deg_to_rad(BUTEES[i]))
		_vitesses.append(0.0)
	_jet.emitting = false
	_nuage.emitting = false
	_poser()


func relier(combustible: Combustible, simulation: Simulation, mains: Mains) -> void:
	_echappement = combustible.echappement
	_usure = _echappement.grillage
	_simulation = simulation
	_mains = mains
	_commande.maintenu.connect(_decrasser)


## Le joueur relève les volets et frotte : sous ses yeux, les mailles se dégagent.
func _decrasser(delta: float) -> void:
	if not _mains.libres() or not _usure.a_nettoyer():
		return
	_repos = 0.0
	if _usure.nettoyer(delta):
		_jouer(Sons.surface_propre(), -4.0, 1.0)
	elif not _son.playing:
		_jouer(Sons.brosse(), -6.0, randf_range(0.92, 1.08))


func _jouer(son: AudioStreamWAV, volume: float, hauteur: float) -> void:
	_son.stream = son
	_son.volume_db = volume
	_son.pitch_scale = hauteur
	_son.play()


func _physics_process(delta: float) -> void:
	if _usure == null:
		return
	_temps += delta
	_repos += delta
	var leves: bool = _repos < 0.3
	_echappement.avancer(delta, _simulation.reacteur_actif and not leves)
	_souffler(delta)
	_battre(delta, leves)
	_salir()
	if _usure.a_nettoyer():
		if _mains.libres():
			_commande.proposer(_usure.geste(), _usure.nettoyage)
		else:
			_commande.informer(_mains.mains_prises())
	else:
		_commande.informer("Le grillage commence à s'encrasser" if _usure.se_sent() else "Grille d'échappement : la vapeur passe bien")


func _souffler(delta: float) -> void:
	var jet: float = _echappement.jet
	if jet > 0.0 and not _jet.emitting:
		# Plus la pression est haute, plus le jet est fort et grave.
		_jouer(Sons.vapeur(), lerpf(-15.0, -3.0, jet), lerpf(1.15, 0.78, jet))
	elif jet > 0.3 and not _son.playing:
		_jouer(Sons.vapeur(), lerpf(-15.0, -3.0, jet), lerpf(1.15, 0.78, jet))
	_souffle = move_toward(_souffle, jet, delta * (7.0 if jet > _souffle else 2.2))
	_jet.emitting = jet > 0.0
	_nuage.emitting = jet > 0.0
	if jet > 0.0:
		_jet.initial_velocity_min = lerpf(0.9, 3.2, jet)
		_jet.initial_velocity_max = lerpf(1.5, 5.2, jet)
		_nuage.initial_velocity_min = lerpf(0.35, 1.3, jet)
		_nuage.initial_velocity_max = lerpf(0.7, 2.6, jet)


func _battre(delta: float, leves: bool) -> void:
	for i: int in _angles.size():
		var butee: float = deg_to_rad(BUTEES[i])
		if leves:
			_angles[i] = lerpf(_angles[i], deg_to_rad(LEVES), 1.0 - exp(-delta * (9.0 + i)))
			_vitesses[i] = 0.0
			continue
		# La vapeur est tourbillonnante : aucun volet ne bat comme son voisin.
		var remous: float = 0.24 * sin(_temps * (17.0 + 3.1 * i) + i * 2.1) + 0.16 * sin(_temps * (31.0 - 2.3 * i) + i * 4.7)
		var poussee: float = _souffle * (1.0 + remous) * POUSSEE * cos(_angles[i])
		_vitesses[i] += (poussee - POIDS * sin(_angles[i]) - FROTTEMENT * _vitesses[i]) * delta
		_angles[i] = minf(_angles[i] + _vitesses[i] * delta, deg_to_rad(OUVERT_AU_PLUS))
		if _angles[i] < butee:
			_angles[i] = butee
			if _vitesses[i] < -SILENCE:
				_claquer(i, -_vitesses[i])
			_vitesses[i] *= -REBOND
	_poser()


func _claquer(i: int, vitesse: float) -> void:
	_claquement.stream = Sons.claquement(i)
	_claquement.volume_db = lerpf(-26.0, -5.0, clampf(vitesse / 9.0, 0.0, 1.0))
	_claquement.pitch_scale = randf_range(0.94, 1.06)
	if is_inside_tree():
		_claquement.play()


func _poser() -> void:
	for i: int in _volets.size():
		_volets[i].rotation.x = -_angles[i]


## La crasse gagne le grillage d'abord, puis coule sur les volets et le cadre.
func _salir() -> void:
	if _souffle != _blanchie:
		_blanchie = _souffle
		_maille.set_instance_shader_parameter("souffle", _souffle)
	var crasse: float = _usure.part * (1.0 - _usure.nettoyage)
	if absf(crasse - _montree) < 0.002:
		return
	_montree = crasse
	_maille.set_instance_shader_parameter("crasse", crasse)
	($Cadre as MeshInstance3D).set_instance_shader_parameter("crasse", 0.10 + 0.42 * crasse)
	for volet: MeshInstance3D in _volets:
		volet.set_instance_shader_parameter("crasse", 0.12 + 0.62 * crasse)
