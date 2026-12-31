class_name MachinePate
extends RefCounted
## Règles de la machine à pâte et à jus, sans affichage. Expliquées dans tests/simulation.md, chiffrées
## dans data/simulation.json. Sa trémie est la réserve d'algues de la station.

enum Etat { LIBRE, EN_COURS, PLAT_PRET, SANS_COURANT }

## Avancement du plat en cours, de 0 à 1.
var avancement: float = 0.0
## Recette en préparation ou posée sur le plateau, sinon texte vide.
var recette: String = ""
## Vrai si un client l'a lancée : le plat est à lui.
var pour_client: bool = false
## Encrassement de ses tuyaux : elle travaille moins vite, puis plus du tout.
var usure: Usure

var _recettes: Dictionary
var _eau_rendue: float
var _simulation: Simulation
var _piece: String
var _pret: bool = false


func _init(regles: Dictionary, simulation: Simulation, piece: String) -> void:
	_recettes = regles["recettes"]
	_eau_rendue = regles["eau_rendue"]
	_simulation = simulation
	_piece = piece
	usure = Usure.new(regles.get("usure", {}), simulation, "Machine à Nutri-G", piece)


func etat() -> Etat:
	if _pret:
		return Etat.PLAT_PRET
	if not _simulation.est_alimente(_piece):
		return Etat.SANS_COURANT
	return Etat.LIBRE if recette == "" else Etat.EN_COURS


## Ce qui manque pour cette recette : « entretien », « algues », « eau », ou texte vide si tout y est.
func manque(nom: String) -> String:
	var besoins: Dictionary = _recettes[nom]
	if usure.bouchee():
		return "entretien"
	if _simulation.reserves["algues"] < float(besoins["algues"]):
		return "algues"
	if not _simulation.eau_arrive(_piece) or _simulation.reserves["eau_propre"] < float(besoins["eau"]):
		return "eau"
	return ""


## Verse des algues dans la trémie, et renvoie la quantité qui a tenu. Le surplus est perdu.
func verser(quantite: float) -> float:
	return _simulation.ajouter("algues", quantite)


## Prend les ingrédients et démarre. Renvoie faux si la machine n'est pas libre ou s'il manque quelque chose.
func lancer(nom: String, client: bool = false) -> bool:
	if etat() != Etat.LIBRE or manque(nom) != "":
		return false
	_simulation.prelever("algues", _recettes[nom]["algues"])
	_simulation.utiliser_eau(_recettes[nom]["eau"], _eau_rendue)
	recette = nom
	pour_client = client
	usure.user(1.0)
	avancement = 0.0
	return true


## Sans courant, le plat en cours attend.
func avancer(delta: float) -> void:
	if etat() != Etat.EN_COURS:
		return
	avancement = minf(1.0, avancement + delta * usure.rendement() / float(_recettes[recette]["duree"]))
	_pret = avancement >= 1.0


## Vide le plateau et renvoie le plat pris, ou un texte vide s'il n'y en a pas.
func retirer() -> String:
	if not _pret:
		return ""
	var plat: String = recette
	_pret = false
	recette = ""
	pour_client = false
	return plat
