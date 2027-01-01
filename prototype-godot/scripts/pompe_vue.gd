class_name PompeVue
extends Node3D
## La pompe à carburant et son tuyau, à brancher à la main sur le vaisseau. Les règles sont dans
## Ravitaillement.
##
## Tant qu'il tient la touche, le joueur s'approche, sort le raccord de son étui, le présente devant la prise, l'enfile et
## visse la bague en trois tours de poignet. Il le lâche trop tôt : le raccord retourne dans l'étui.
##
## Enfants attendus : Etat (Label3D), Commande (Interactif à maintenir) avec Voyant, Raccord (Node3D) avec Bague,
## Tuyau (TuyauSouple), Son et Moteur (AudioStreamPlayer3D).

## Parts du geste : sorti de l'étui, présenté devant la prise. Ensuite il est enfilé, puis vissé.
const SORTI: float = 0.14
const PRESENTE: float = 0.40
const TOURS: int = 3
const ANGLE: float = 2.6
## Distance de la bouche du raccord au mur, avant et après le vissage.
const ENFILE: float = 0.215
const VISSE: float = 0.145
## Secondes pour que le raccord retourne seul dans son étui.
const RETOUR: float = 1.8

## Poses du raccord rangé, de la prise et du départ du tuyau, dans ce repère.
@export var etui: Transform3D
@export var prise: Vector3
@export var depart: Vector3

var logique: Ravitaillement

var _simulation: Simulation
var _mains: Mains
var _joueur: Joueur
## Vrai pendant l'étape où le joueur visse.
var _visse: bool = false
var _branche: bool = false
## Où en est le raccord, de 0 dans l'étui à 1 vissé, et la dernière part montrée.
var _part: float = 0.0
var _montree: float = -1.0
var _tour: int = -1

@onready var _ecran: Label3D = $Etat
@onready var _commande: Interactif = $Commande
@onready var _voyant: Voyant = $Commande/Voyant
@onready var _raccord: Node3D = $Raccord
@onready var _bague: Node3D = $Raccord/Bague
@onready var _tuyau: TuyauSouple = $Tuyau
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _moteur: AudioStreamPlayer3D = $Moteur


func relier(pompe: Ravitaillement, simulation: Simulation, joueur: Joueur) -> void:
	logique = pompe
	_simulation = simulation
	_joueur = joueur
	_mains = joueur.mains
	_moteur.stream = Sons.moteur()
	_commande.maintenu.connect(func(delta: float) -> void:
		if _mains.libres():
			_visse = true
			logique.brancher(delta)
			_accompagner(delta))
	_animer(0.0)
	_afficher()


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	if not _visse:
		logique.relacher(delta)
	_animer(delta)
	_afficher()


## Le joueur se place devant la prise, suit le raccord des yeux et le tient à deux mains.
func _accompagner(delta: float) -> void:
	_joueur.accompagner(to_global(Vector3(lerpf(depart.x, prise.x, 0.72), 0, 0.98)), _raccord.global_position, delta)
	var visse: float = _vissage(_part)
	var poignet: float = (fposmod(visse * TOURS, 1.0) - 0.5) * ANGLE if _part > Ravitaillement.ENGAGE else 0.0
	# Au bout de chaque tour, la main revient en arrière pour reprendre la bague.
	var retour: float = smoothstep(0.62, 1.0, fposmod(_avance(_part), 1.0))
	if retour > 0.0:
		poignet = lerpf(0.5, -0.5, retour) * ANGLE
	_joueur.corps.saisir(_raccord.to_global(Vector3(-0.088, 0, 0.158)), _raccord.to_global(Vector3(0.088 * cos(-poignet), 0.088 * sin(-poignet), 0.01)),
		-_raccord.global_basis.z, _raccord.global_position)


func _avance(part: float) -> float:
	return clampf((part - Ravitaillement.ENGAGE) / (1.0 - Ravitaillement.ENGAGE), 0.0, 0.9999) * TOURS


## Vissage de la bague, de 0 à 1 : elle avance par coups de poignet.
func _vissage(part: float) -> float:
	var a: float = _avance(part)
	return (floorf(a) + smoothstep(0.0, 0.62, fposmod(a, 1.0))) / TOURS


## Pose du raccord à ce moment du geste.
func pose_du_raccord(part: float) -> Transform3D:
	var sorti: Transform3D = Transform3D(etui.basis, etui.origin + Vector3(0, 0.2, 0.1))
	var presente: Transform3D = Transform3D(Basis.IDENTITY, prise + Vector3(0, 0.02, 0.36))
	if part < SORTI:
		return etui.interpolate_with(sorti, smoothstep(0.0, 1.0, part / SORTI))
	if part < PRESENTE:
		return sorti.interpolate_with(presente, smoothstep(0.0, 1.0, (part - SORTI) / (PRESENTE - SORTI)))
	var enfile: float = smoothstep(PRESENTE, Ravitaillement.ENGAGE, part)
	return presente.interpolate_with(Transform3D(Basis.IDENTITY, prise + Vector3(0, 0, lerpf(ENFILE, VISSE, _vissage(part)))), enfile)


func _animer(delta: float) -> void:
	var voulue: float = 1.0 if logique.branche else logique.branchement
	_part = move_toward(_part, voulue, delta / (RETOUR if voulue < _part else 2.5))
	if _part == _montree:
		return
	_montree = _part
	_raccord.transform = pose_du_raccord(_part)
	_bague.rotation.z = -_vissage(_part) * TOURS * ANGLE
	_tuyau.tendre(depart, Vector3(signf(depart.x), 0, 0), _raccord.transform * Vector3(0, 0, 0.3), _raccord.basis.z)
	# Un cliquetis à chaque coup de poignet, un choc quand le raccord touche la prise.
	var tour: int = -1 if _part <= Ravitaillement.ENGAGE else int(_avance(_part))
	if tour > _tour and not logique.branche:
		_jouer(Sons.verrou() if tour == 0 else Sons.cliquet())
	_tour = tour


func _afficher() -> void:
	var etat: Ravitaillement.Etat = logique.etat()
	var pompe: bool = etat == Ravitaillement.Etat.POMPE
	if pompe != _moteur.playing:
		_moteur.playing = pompe
	if logique.branche != _branche:
		_branche = logique.branche
		_jouer(Sons.verrou() if _branche else Sons.pret())
	_visse = false
	match etat:
		Ravitaillement.Etat.HORS_SERVICE:
			_montrer("HORS SERVICE", _voyant.rouge, "Pompe hors service : à réparer au bureau, dans Station")
		Ravitaillement.Etat.SANS_COURANT:
			_montrer("PAS DE COURANT", _voyant.rouge, "Pompe à carburant : pas de courant")
		Ravitaillement.Etat.CUVE_VIDE:
			_montrer("CUVE VIDE\nVOULU  %d kg" % ceili(logique.reste()), _voyant.rouge, "La station n'a plus de carburant")
		Ravitaillement.Etat.LIBRE:
			_montrer("PRÊTE\nCUVE  %d kg" % floori(_simulation.reserves["carburant"]), _voyant.vert,
				"Pompe à carburant : aucun vaisseau à ravitailler")
		Ravitaillement.Etat.POMPE:
			_montrer("%d / %d kg\n%d cr" % [floori(logique.livre), int(logique.voulu), floori(logique.livre * logique.prix_du)],
				_voyant.orange, "Le plein se fait tout seul : %d kg sur %d" % [floori(logique.livre), int(logique.voulu)])
		Ravitaillement.Etat.DEMANDE:
			_montrer("TUYAU À BRANCHER\nVOULU  %d kg" % ceili(logique.reste()), _voyant.orange, "")
			if _mains.libres():
				_commande.proposer("Brancher le tuyau (maintenir)", logique.branchement)
			else:
				_commande.informer("Il faut avoir les mains libres pour brancher le tuyau")


func _montrer(texte: String, couleur: Material, info: String) -> void:
	_ecran.text = texte
	_voyant.montrer(couleur)
	_commande.informer(info)


func _jouer(son: AudioStreamWAV) -> void:
	_son.stream = son
	_son.play()
