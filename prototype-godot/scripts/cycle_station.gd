class_name CycleStation
extends RefCounted
## Fait avancer d'une étape tous les sous-systèmes de la station, dans un ordre unique.
## Partagé entre le jeu (Station._physics_process) et l'outil d'équilibrage (tools/equilibre.gd).

var simulation: Simulation
var combustible: Combustible
var fuites: Fuites
var commandes: Commandes
var ameliorations: Commandes
var chantier: Chantier
## Liste vivante des hangars de la station (peut grandir en cours de partie).
var hangars: Array[Hangar]
var arrimage: Arrimage
## Le quai des cargos, ou null tant qu'il n'est pas acheté.
var quai: QuaiCargo = null
## La foule de clients, ou null avant le premier pas de physique.
var clientele: Clientele = null
## Pièce -> sa saleté. Utilisé quand aucun crochet de lavage spécifique n'est fourni.
var crasses: Dictionary[String, Crasse] = {}


func _init(
		p_simulation: Simulation,
		p_combustible: Combustible,
		p_fuites: Fuites,
		p_commandes: Commandes,
		p_ameliorations: Commandes,
		p_chantier: Chantier,
		p_hangars: Array[Hangar],
		p_arrimage: Arrimage,
		p_quai: QuaiCargo = null,
		p_clientele: Clientele = null,
		p_crasses: Dictionary[String, Crasse] = {}) -> void:
	simulation = p_simulation
	combustible = p_combustible
	fuites = p_fuites
	commandes = p_commandes
	ameliorations = p_ameliorations
	chantier = p_chantier
	hangars = p_hangars
	arrimage = p_arrimage
	quai = p_quai
	clientele = p_clientele
	crasses = p_crasses


## Avance la simulation d'une étape « delta » (secondes réelles), dans l'ordre du jeu.
##
## Paramètres :
## - acces_refectoire : vrai si le réfectoire est alimenté et ouvert aux clients.
## - visite_libre : vrai en mode visite libre (suspend combustible, fuites, arrimage et quai).
## - crochets : dictionnaire optionnel de Callable pour les différences intentionnelles
##   entre le jeu (nœuds 3D, joueur, UI) et l'outil d'équilibrage (sans SceneTree actif) :
##     - apres_simulation() : appelé juste après simulation.avancer(delta)
##     - sur_visite_libre() : appelé à la place de combustible et fuites en visite libre
##     - avancer_clientele(delta) : remplace clientele.avancer(delta)
##     - apres_clientele(delta) : appelé juste après la clientèle (ex. portail et ascenseur hors scène)
##     - avancer_visiteurs(delta) : appelé après arrimage et quai
##     - avancer_defense(delta) : appelé après visiteurs
##     - avancer_lavage(delta) : remplace la boucle sur crasses
func avancer(delta: float, acces_refectoire: bool, visite_libre: bool = false, crochets: Dictionary = {}) -> void:
	simulation.avancer(delta)
	_appeler(crochets, "apres_simulation")
	if visite_libre:
		_appeler(crochets, "sur_visite_libre")
	else:
		if combustible != null:
			combustible.avancer(delta)
		if fuites != null:
			fuites.avancer(delta)
	if commandes != null:
		commandes.avancer(delta)
	if ameliorations != null:
		ameliorations.avancer(delta)
	if chantier != null:
		chantier.avancer(delta)
	for abri: Hangar in hangars:
		abri.avancer(delta)
	if arrimage != null:
		arrimage.acces = acces_refectoire
	if crochets.has("avancer_clientele"):
		(crochets["avancer_clientele"] as Callable).call(delta)
	elif clientele != null:
		clientele.avancer(delta)
	_appeler_delta(crochets, "apres_clientele", delta)
	if arrimage != null:
		if arrimage.ravitaillement != null:
			arrimage.ravitaillement.avancer(delta)
		if not visite_libre:
			arrimage.avancer(delta)
	if quai != null and not visite_libre:
		var prix_carburant: float = arrimage.ravitaillement.prix if arrimage != null and arrimage.ravitaillement != null else 0.0
		quai.avancer(delta, prix_carburant)
	_appeler_delta(crochets, "avancer_visiteurs", delta)
	_appeler_delta(crochets, "avancer_defense", delta)
	if crochets.has("avancer_lavage"):
		(crochets["avancer_lavage"] as Callable).call(delta)
	else:
		var heures: float = simulation.heures(delta)
		for crasse: Crasse in crasses.values():
			crasse.avancer(heures)


func _appeler(crochets: Dictionary, nom: String) -> void:
	if crochets.has(nom):
		(crochets[nom] as Callable).call()


func _appeler_delta(crochets: Dictionary, nom: String, delta: float) -> void:
	if crochets.has(nom):
		(crochets[nom] as Callable).call(delta)
