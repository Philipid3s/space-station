class_name AscenseurVue
extends Node3D
## Affiche l'ascenseur et transmet les boutons à la logique (classe Ascenseur).
##
## Enfants attendus : Cabine (avec Son et Moteur) et Grille (AnimatableBody3D), et pour chaque niveau n : Cabine/Commande_n,
## Porte_n (AnimatableBody3D), Seuil_n (Area3D), Appel_n (Interactif avec Voyant et Son), Coupure_n
## (Interactif), Etat_n (Label3D).

const COURSE_PORTE: float = 2.25

@export var hauteurs: PackedFloat32Array = [0.0, 9.0]
@export var niveau_depart: int = 1
## Nom de chaque niveau, affiché sur les boutons de la cabine.
@export var noms: PackedStringArray = ["bas", "haut"]

var logique: Ascenseur
var _coupe_a_la_main: bool = false
var _alimente: bool = true
var _portes: Array[AnimatableBody3D] = []
var _seuils: Array[Area3D] = []
var _y_portes: PackedFloat32Array = []
var _niveau_montre: int

@onready var _cabine: AnimatableBody3D = $Cabine
@onready var _moteur: AudioStreamPlayer3D = $Cabine/Moteur
@onready var _son: AudioStreamPlayer3D = $Cabine/Son
@onready var _grille: AnimatableBody3D = $Grille


func _ready() -> void:
	logique = Ascenseur.new(hauteurs, Reglages.charger("res://data/prototype.json")["ascenseur"], niveau_depart)
	for n: int in hauteurs.size():
		_portes.append(get_node("Porte_%d" % n) as AnimatableBody3D)
		_seuils.append(get_node("Seuil_%d" % n) as Area3D)
		_y_portes.append(_portes[n].position.y)
		(get_node("Appel_%d" % n) as Interactif).utilise.connect(
			func(_joueur: Joueur) -> void: _appeler(n))
		(get_node("Appel_%d/Son" % n) as AudioStreamPlayer3D).stream = Sons.bip()
		(get_node("Coupure_%d" % n) as Interactif).utilise.connect(
			func(_joueur: Joueur) -> void: _basculer_service())
		var commande: Interactif = get_node("Cabine/Commande_%d" % n)
		commande.libelle = "Niveau %d : %s" % [n, noms[n]]
		commande.utilise.connect(func(_joueur: Joueur) -> void: logique.appeler(n))
	_niveau_montre = logique.niveau
	_moteur.stream = Sons.moteur()
	_son.stream = Sons.pret()
	_afficher()


## Un bip confirme que l'appel est pris en compte.
func _appeler(n: int) -> void:
	if logique.appeler(n):
		(get_node("Appel_%d/Son" % n) as AudioStreamPlayer3D).play()


func _physics_process(delta: float) -> void:
	logique.obstacle = _seuils[logique.niveau].has_overlapping_bodies()
	logique.avancer(delta)
	_afficher()


func _basculer_service() -> void:
	_coupe_a_la_main = not _coupe_a_la_main
	_regler_service()


## Sans courant, l'ascenseur s'arrête comme si on l'avait coupé.
func alimenter(courant: bool) -> void:
	if courant != _alimente:
		_alimente = courant
		_regler_service()


func _regler_service() -> void:
	if _alimente and not _coupe_a_la_main:
		logique.retablir()
	else:
		logique.couper()


func _afficher() -> void:
	_cabine.position.y = logique.hauteur
	_grille.position.y = logique.hauteur + 1.1 + COURSE_PORTE * logique.portes
	# La cabine ronfle en route, puis sonne en arrivant.
	var roule: bool = logique.etat == Ascenseur.Etat.TRAJET
	if roule != _moteur.playing:
		_moteur.playing = roule
	if logique.niveau != _niveau_montre:
		_niveau_montre = logique.niveau
		_son.play()
	for n: int in hauteurs.size():
		var ouverture: float = logique.portes if n == logique.niveau else 0.0
		_portes[n].position.y = _y_portes[n] + COURSE_PORTE * ouverture
		_afficher_appel(n)
		(get_node("Coupure_%d" % n) as Interactif).libelle = (
			"Remettre l'ascenseur en service" if _coupe_a_la_main else "Couper l'ascenseur")
		(get_node("Coupure_%d" % n) as Interactif).actif = _alimente
		var etat: Label3D = get_node("Etat_%d" % n)
		if not logique.en_service:
			etat.text = "HORS SERVICE"
			etat.modulate = Color(1.0, 0.25, 0.15)
		elif logique.attend_equipage and n == logique.niveau:
			etat.text = "ATTEND\nL'ÉQUIPAGE"
			etat.modulate = Color(1.0, 0.65, 0.2)
		elif logique.arrive_a(n):
			etat.text = "ARRIVE"
			etat.modulate = Color(1.0, 0.65, 0.2)
		else:
			etat.text = "EN SERVICE"
			etat.modulate = Color(0.45, 1.0, 0.5)
		(get_node("Cabine/Commande_%d" % n) as Interactif).actif = (logique.en_service
			and logique.etat == Ascenseur.Etat.OUVERT and logique.niveau != n)


## Bouton d'appel : voyant vert s'il répond, orange tant que la cabine est en route, rouge à l'arrêt.
func _afficher_appel(n: int) -> void:
	var appel: Interactif = get_node("Appel_%d" % n)
	var voyant: Voyant = appel.get_node("Voyant")
	if not logique.en_service:
		voyant.montrer(voyant.rouge)
		appel.informer("Ascenseur hors service")
	elif logique.arrive_a(n):
		voyant.montrer(voyant.orange)
		appel.informer("L'ascenseur arrive")
	elif logique.etat == Ascenseur.Etat.TRAJET:
		voyant.montrer(voyant.orange)
		appel.informer("Ascenseur en route vers un autre niveau")
	elif logique.niveau == n:
		voyant.montrer(voyant.vert)
		appel.informer("L'ascenseur est là")
	else:
		voyant.montrer(voyant.vert)
		appel.proposer("Appeler l'ascenseur")
