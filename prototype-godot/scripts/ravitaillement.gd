class_name Ravitaillement
extends RefCounted
## Règles de la pompe qui remplit le réservoir d'un vaisseau à quai, sans affichage. Expliquées dans
## tests/simulation.md, chiffrées dans data/simulation.json (« ravitaillement »).

## Le plein est fini, ou la cuve de la station est vide : le tuyau se décroche seul.
signal decroche(livre: float, recette: float)

## Part du branchement à partir de laquelle le raccord tient sur la prise : lâché avant, il retourne dans son étui.
const ENGAGE: float = 0.5
## Secondes pour y retourner.
const RETOUR: float = 1.5

enum Etat { HORS_SERVICE, LIBRE, DEMANDE, POMPE, CUVE_VIDE, SANS_COURANT }

## Crédits par kilogramme, pour les prochains vaisseaux.
var prix: float = 0.0
## Prix du vaisseau présent : celui affiché quand il a appelé.
var prix_du: float = 0.0
## Kilogrammes que veut le vaisseau, et ce qu'il a déjà reçu.
var voulu: float = 0.0
var livre: float = 0.0
## Vrai quand le tuyau est branché au vaisseau.
var branche: bool = false
## Vrai quand un vaisseau est à quai, prêt à être ravitaillé.
var a_quai: bool = false
## Avancement du branchement, de 0 à 1.
var branchement: float = 0.0
## Faux tant que la pompe n'est pas en état : voir « pompe » dans les améliorations. Celle du quai des
## cargos est toujours prête.
var a_reparer: bool = true

var _regles: Dictionary
var _simulation: Simulation
var _piece: String
var _hasard: RandomNumberGenerator


func _init(regles: Dictionary, simulation: Simulation, piece: String, hasard: RandomNumberGenerator) -> void:
	_regles = regles
	_simulation = simulation
	_piece = piece
	_hasard = hasard
	prix = regles["prix"]


func en_service() -> bool:
	return not a_reparer or int(_simulation.niveau_machine("pompe")["appareils"]) > 0


func etat() -> Etat:
	if not en_service():
		return Etat.HORS_SERVICE
	if not _simulation.est_alimente(_piece):
		return Etat.SANS_COURANT
	if branche:
		return Etat.POMPE
	if not a_quai or reste() <= 0.0:
		return Etat.LIBRE
	return Etat.DEMANDE if _simulation.reserves["carburant"] >= 1.0 else Etat.CUVE_VIDE


func reste() -> float:
	return voulu - livre if voulu - livre > Simulation.ARRONDI else 0.0


## Vrai si le vaisseau reste à quai pour son plein : il attend le tuyau, ou il le remplit.
func attend() -> bool:
	return a_quai and en_service() and reste() > 0.0


## Un vaisseau appelle : il veut peut-être du carburant. Au-dessus du prix normal, certains s'en passent.
func demander(part: float, bornes: Array) -> void:
	finir()
	prix_du = prix
	if not en_service():
		return
	var veut: bool = _hasard.randf() < part
	var quantite: float = roundf(_hasard.randf_range(bornes[0], bornes[1]))
	if _hasard.randf() < preneurs() and veut:
		voulu = quantite


## Part des vaisseaux, de 0 à 1, qui achètent à ce prix.
func preneurs() -> float:
	var surcout: float = maxf(0.0, prix - float(_regles["prix"]))
	return clampf(1.0 - surcout * float(_regles["refus_par_credit"]), 0.0, 1.0)


## Monte (1) ou baisse (-1) le prix d'un cran, pour les prochains vaisseaux. Faux si c'est déjà la limite.
func changer_prix(sens: float) -> bool:
	var nouveau: float = snappedf(prix + sens * float(_regles["pas"]), 0.01)
	if nouveau < float(_regles["minimum"]) or nouveau > float(_regles["maximum"]):
		return false
	prix = nouveau
	return true


## Le joueur visse le tuyau pendant ce temps, en secondes réelles. Vrai une fois branché.
func brancher(delta: float) -> bool:
	if etat() != Etat.DEMANDE:
		return false
	branchement = minf(1.0, branchement + delta / float(_regles["duree_branchement"]))
	if branchement >= 1.0:
		branche = true
		branchement = 0.0
	return branche


## Le joueur a lâché le tuyau. Déjà pris sur le filetage, il reste où il est.
func relacher(delta: float) -> void:
	if branchement < ENGAGE:
		branchement = maxf(0.0, branchement - delta / RETOUR)


## Fait passer le temps, en secondes réelles. Le vaisseau paie ce qu'il reçoit, au fur et à mesure.
func avancer(delta: float) -> void:
	if etat() != Etat.POMPE:
		return
	var passe: float = _simulation.prelever("carburant", minf(float(_regles["kilos_par_seconde"]) * delta, reste()))
	livre += passe
	_simulation.ajouter("argent", passe * prix_du)
	if reste() <= 0.0 or _simulation.reserves["carburant"] <= Simulation.ARRONDI:
		branche = false
		decroche.emit(livre, livre * prix_du)


## Le vaisseau s'en va, ou un autre arrive.
func finir() -> void:
	voulu = 0.0
	livre = 0.0
	branche = false
	branchement = 0.0
	a_quai = false
