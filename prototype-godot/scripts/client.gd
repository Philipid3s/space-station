class_name Client
extends RefCounted
## Une personne descendue d'un vaisseau, du sas au réfectoire et retour, sans affichage. Clientele fait vivre
## le groupe, ClientVue montre la personne. Règles expliquées dans tests/simulation.md, chiffres dans
## data/clients.json.

enum Etat { DEHORS, ARRIVE, BANC, GUICHET, PORTAIL, MONTE, SE_SERT, A_LA_MACHINE, VERS_TABLE, MANGE, AU_BAR, DESCEND, SORT, EMBARQUE, PARTI }
## Ce que fait son corps.
enum Geste { DEBOUT, MARCHE, S_ASSOIT, ASSIS, MANGE, BOIT, SE_LEVE, SE_SERT, APPUIE }

var visiteur: Visiteur
var etat: Etat = Etat.DEHORS
var geste: Geste = Geste.DEBOUT
## Dans la station, en mètres (x, z), et hauteur des pieds.
var position: Vector2
var hauteur: float = 0.0
var niveau: int = 0
## Direction du regard, vue de dessus.
var face: Vector2 = Vector2(0, 1)
## Vitesse réelle, pour accorder les pas.
var allure: float = 0.0
## Siège où il est, ou va s'asseoir : rang du banc ou du tabouret, -1 sans siège.
var siege: int = -1
## Son numéro dans la file de l'armoire : le plus petit passe d'abord.
var tour: int = 0
var assise: Transform3D
## Côté par lequel il monte sur un tabouret de bar : 1 à droite, -1 à gauche. 0 pour un siège de table.
var cote: float = 0.0
## Plats pris dans l'armoire, tenus ou posés sur la table.
var plats: Array[String] = []
## Plat qu'il est en train de prendre dans l'armoire.
var choix: String = ""
## Plat qu'il commande à la machine, et vrai une fois la recette lancée.
var commande: String = ""
var lancee: bool = false
var dans_cabine: bool = false
## Ce qu'il regarde, dans la station, ou rien.
var regarde: Vector3 = Vector3.INF
## Vrai quand il a fini ce qu'il avait à faire là-haut.
var fini: bool = false
## Secondes passées dans l'étape en cours.
var temps: float = 0.0
## À table, le moment où il aura fini, compté comme « temps ».
var fin_du_repas: float = INF
## Allure de marche qui lui est propre, en mètres par seconde.
var vitesse: float = 1.3

var route: Array[Vector2] = []
var but: Vector2 = Vector2.INF
var bloque: float = 0.0
## Secondes pendant lesquelles il se faufile, après être resté nez à nez avec quelqu'un.
var elan: float = 0.0


func _init(personne: Visiteur) -> void:
	visiteur = personne


func passer_a(nouvel_etat: Etat) -> void:
	etat = nouvel_etat
	temps = 0.0
	but = Vector2.INF
	route.clear()


func est_assis() -> bool:
	return geste in [Geste.S_ASSOIT, Geste.ASSIS, Geste.MANGE, Geste.BOIT, Geste.SE_LEVE]


## Où il en est de son geste devant l'armoire, de 0 à 1.
func part_du_service(regles: Dictionary) -> float:
	return clampf(temps / float(regles["service"]), 0.0, 1.0)


## Admis, il n'est pas encore revenu du bon côté du portail.
func est_entre() -> bool:
	return etat >= Etat.PORTAIL and etat < Etat.EMBARQUE
