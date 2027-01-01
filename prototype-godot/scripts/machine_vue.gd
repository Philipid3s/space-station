class_name MachineVue
extends Node3D
## Affiche la machine à pâte et à jus. Les règles sont dans MachinePate.
##
## Enfants attendus : Tremie, Trappe, une Commande_<recette> par recette (avec Voyant) et Sortie (avec un
## enfant par plat, à son nom), des Interactif ; Image (MeshInstance3D) et Vue (SubViewport) avec Ecran
## (ImageMachine) ; Vapeur (VapeurVue) ; Son et Moteur (AudioStreamPlayer3D).

## Recette -> [ce que fait le bouton, nom à l'écran].
const RECETTES: Dictionary[String, Array] = {
	Mains.PATE: ["Faire une portion de Nutri-G", "NUTRI-G"],
	Mains.JUS: ["Tirer un verre de Flux", "FLUX"],
}

## Secondes entre deux images de l'écran.
const PERIODE: float = 0.25

var logique: MachinePate

var _simulation: Simulation
var _mains: Mains
var _recolte: float = 0.0
var _etat: MachinePate.Etat
var _attente: float = 0.0

@onready var _tremie: Interactif = $Tremie
@onready var _trappe: Interactif = $Trappe
@onready var _sortie: Interactif = $Sortie
@onready var _vue: SubViewport = $Vue
@onready var _ecran: ImageMachine = $Vue/Ecran
@onready var _son: AudioStreamPlayer3D = $Son
@onready var _moteur: AudioStreamPlayer3D = $Moteur
@onready var _vapeur: VapeurVue = $Vapeur


func _ready() -> void:
	(($Image as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("image", _vue.get_texture())


func relier(simulation: Simulation, piece: String, mains: Mains) -> void:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	logique = MachinePate.new(reglages["machine_a_pate"], simulation, piece)
	_recolte = reglages["culture"]["recolte"]
	_simulation = simulation
	_mains = mains
	_etat = logique.etat()
	_moteur.stream = Sons.moteur()
	_tremie.utilise.connect(func(_joueur: Joueur) -> void: _verser())
	_trappe.maintenu.connect(_deboucher)
	_sortie.utilise.connect(func(_joueur: Joueur) -> void: _prendre())
	for recette: String in RECETTES:
		_commande(recette).utilise.connect(func(_joueur: Joueur) -> void: logique.lancer(recette))
	_afficher()


func _commande(recette: String) -> Interactif:
	return get_node("Commande_" + recette)


func _verser() -> void:
	if _mains.deposer(Mains.ALGUES):
		logique.verser(_recolte)


func _prendre() -> void:
	if logique.recette == "" or _mains.refus(logique.recette) != "" or logique.pour_client:
		return
	var plat: String = logique.retirer()
	if plat != "":
		_mains.prendre(plat)


func _deboucher(delta: float) -> void:
	if _mains.libres() and logique.usure.nettoyer(delta):
		_son.stream = Sons.pret()
		_son.play()


## Un client a pris son plat ici et a payé.
func encaisser() -> void:
	_son.stream = Sons.caisse()
	_son.play()


func _physics_process(delta: float) -> void:
	if logique == null:
		return
	logique.avancer(delta)
	_attente -= delta
	_afficher()


func _afficher() -> void:
	var etat: MachinePate.Etat = logique.etat()
	var tourne: bool = etat == MachinePate.Etat.EN_COURS
	var pret: bool = etat == MachinePate.Etat.PLAT_PRET
	_vapeur.marche = tourne
	if tourne != _moteur.playing:
		_moteur.playing = tourne
	if etat != _etat and etat in [MachinePate.Etat.PLAT_PRET, MachinePate.Etat.SANS_COURANT]:
		_son.stream = Sons.pret() if pret else Sons.arret()
		_son.play()
	_etat = etat

	var algues: String = "%.1f kg" % _simulation.reserves["algues"]
	var texte: String = "LIBRE"
	if tourne:
		texte = "%s  %d %%" % [RECETTES[logique.recette][1], floori(logique.avancement * 100.0)]
	elif pret:
		texte = "%s À PRENDRE" % RECETTES[logique.recette][1]
	elif etat == MachinePate.Etat.SANS_COURANT:
		texte = "PAS DE COURANT"
	elif logique.usure.bouchee():
		texte = "BOUCHÉE"
	if _attente <= 0.0 and Veille.reveille(self):
		_attente = PERIODE
		_dessiner(texte)

	for recette: String in RECETTES:
		_afficher_commande(recette, etat, texte)

	if _mains.objet == Mains.ALGUES:
		var place: float = _simulation.capacite("algues") - _simulation.reserves["algues"]
		_tremie.proposer("Verser les algues" if place >= _recolte else "Verser les algues (trémie pleine, surplus perdu)")
	else:
		_tremie.informer("Trémie : %s d'algues" % algues)

	_afficher_trappe()
	for plat: String in RECETTES:
		(_sortie.get_node(plat) as Node3D).visible = pret and logique.recette == plat
	if pret and logique.pour_client:
		_sortie.informer("La commande d'un client")
	elif pret and _mains.refus(logique.recette) == "":
		_sortie.proposer("Prendre la portion de Nutri-G" if logique.recette == Mains.PATE else "Prendre le verre de Flux")
	else:
		_sortie.informer("C'est prêt. " + _mains.refus(logique.recette) if pret else "Plateau vide")


func _afficher_trappe() -> void:
	var usure: Usure = logique.usure
	var voyant: Voyant = _trappe.get_node("Voyant")
	if not usure.a_nettoyer():
		voyant.montrer(voyant.vert)
		_trappe.informer("Les filtres commencent à s'encrasser" if usure.se_sent() else "Filtres propres")
		return
	voyant.montrer(voyant.rouge if usure.bouchee() else voyant.orange)
	if _mains.libres():
		_trappe.proposer(usure.geste(), usure.nettoyage)
	else:
		_trappe.informer("Filtres encrassés. " + _mains.mains_prises())


func _dessiner(texte: String) -> void:
	_ecran.etat = texte
	_ecran.panne = _etat == MachinePate.Etat.SANS_COURANT or (logique.usure.bouchee() and _etat == MachinePate.Etat.LIBRE)
	_ecran.avancement = logique.avancement if _etat == MachinePate.Etat.EN_COURS else -1.0
	_ecran.algues = _simulation.reserves["algues"]
	_ecran.algues_au_plus = _simulation.capacite("algues")
	_ecran.manque = RECETTES.keys().all(func(recette: String) -> bool: return logique.manque(recette) == "algues")
	_ecran.queue_redraw()
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE


## Le voyant d'un bouton : vert si on peut lancer la recette, orange si elle est en cours ou à prendre,
## rouge sinon.
func _afficher_commande(recette: String, etat: MachinePate.Etat, texte: String) -> void:
	var commande: Interactif = _commande(recette)
	var voyant: Voyant = commande.get_node("Voyant")
	var manque: String = logique.manque(recette)
	if etat != MachinePate.Etat.LIBRE:
		var en_marche: bool = logique.recette == recette and etat != MachinePate.Etat.SANS_COURANT
		voyant.montrer(voyant.orange if en_marche else voyant.rouge)
		commande.informer("Machine : " + texte.to_lower())
	elif manque == "entretien":
		voyant.montrer(voyant.rouge)
		commande.informer("Filtres bouchés : ouvrez la trappe, en bas à gauche")
	elif manque != "":
		voyant.montrer(voyant.rouge)
		commande.informer("%s : pas assez d'%s" % [_simulation.description(recette)["nom"], manque])
	else:
		voyant.montrer(voyant.vert)
		commande.proposer(RECETTES[recette][0])
