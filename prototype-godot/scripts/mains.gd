class_name Mains
extends RefCounted
## Ce que le joueur porte, sans affichage : un sac à dos fait de cases, une barre rapide, et l'objet qu'il tient.
## Ce qu'il tient garde sa place dans le sac. Expliqué dans tests/simulation.md, chiffré dans data/prototype.json.

const ALGUES: String = "algues"
## Les plats portent le nom de leur recette et de leur réserve.
const PATE: String = "pate"
const JUS: String = "jus"
## Ce qui se range à la salle d'armes.
const LANCE_FLAMMES: String = "lance_flammes"
const POSTE_A_SOUDER: String = "poste_a_souder"
const NETTOYEUR: String = "nettoyeur"
const TROUSSE: String = "trousse_electrique"
## Accroché dans la colonne, un par niveau.
const EXTINCTEUR: String = "extincteur"
## Porte le nom de sa réserve, comme les plats.
const KIT: String = "kit_medical"


## Un objet dans le sac. « origine » : le râtelier d'où il vient, ou rien.
class Paquet extends RefCounted:
	var objet: String
	var place: Vector2i
	var taille: Vector2i
	var origine: Object

	func cases() -> Rect2i:
		return Rect2i(place, taille)


var sac: Array[Paquet] = []
## Un paquet du sac par touche, ou rien.
var barre: Array[Paquet] = []
## Le paquet que le joueur tient, ou rien.
var tenu: Paquet = null
## Nom de l'objet tenu, vide quand les mains sont libres.
var objet: String:
	get:
		return tenu.objet if tenu != null else ""

## Ce qu'il reste dans un paquet, de 0 à 1, ou -1 pour un objet sans réservoir.
var charge: Callable = func(_paquet: Paquet) -> float: return -1.0

var _regles: Dictionary = Reglages.charger("res://data/prototype.json")["inventaire"]


func _init() -> void:
	barre.resize(_regles["barre"])


func dimensions() -> Vector2i:
	return Vector2i(_regles["colonnes"], _regles["lignes"])


## Nom et cases d'un objet.
func fiche(nom: String) -> Dictionary:
	return _regles["objets"][nom]


func libres() -> bool:
	return tenu == null


## Pourquoi il ne peut pas prendre cet objet, ou un texte vide.
func refus(nouveau: String) -> String:
	if not libres():
		return mains_prises()
	return "" if _chercher(_taille(nouveau)).size != Vector2i.ZERO else "Sac à dos plein"


## Ce que dit le viseur quand un geste demande des mains vides.
func mains_prises() -> String:
	var touche: int = barre.find(tenu)
	return "Mains prises : %s" % ("rangez avec la touche %d" % (touche + 1) if touche >= 0 else "ouvrez le sac pour ranger")


## Met l'objet dans le sac et le garde en main. Il va aussi sur la première touche libre. Renvoie faux s'il ne
## peut pas.
func prendre(nouveau: String, origine: Object = null) -> bool:
	if refus(nouveau) != "":
		return false
	var cases: Rect2i = _chercher(_taille(nouveau))
	var paquet: Paquet = Paquet.new()
	paquet.objet = nouveau
	paquet.place = cases.position
	paquet.taille = cases.size
	paquet.origine = origine
	sac.append(paquet)
	tenu = paquet
	var libre: int = barre.find(null)
	if libre >= 0:
		barre[libre] = paquet
	return true


## Lâche l'objet attendu. Renvoie faux si le joueur ne le tient pas.
func deposer(attendu: String) -> bool:
	if objet != attendu:
		return false
	_retirer(tenu)
	return true


## Rend un objet à son râtelier, qu'il soit en main ou dans le sac.
func rendre(paquet: Paquet) -> void:
	_retirer(paquet)


## Le paquet de cet objet, ou rien. « origine » : seulement s'il vient de là.
func trouver(nom: String, origine: Object = null) -> Paquet:
	for paquet: Paquet in sac:
		if paquet.objet == nom and (origine == null or paquet.origine == origine):
			return paquet
	return null


## Tout disparaît du sac. Pour les essais, et quand le joueur perd connaissance.
func vider() -> void:
	sac.clear()
	barre.fill(null)
	tenu = null


func _retirer(paquet: Paquet) -> void:
	sac.erase(paquet)
	if paquet in barre:
		barre[barre.find(paquet)] = null
	if tenu == paquet:
		tenu = null


# --- En main ---

## Prend en main l'objet de cette touche, ou le range s'il y est déjà.
func basculer(touche: int) -> void:
	if barre[touche] != null:
		tenir(barre[touche])


func tenir(paquet: Paquet) -> void:
	tenu = null if tenu == paquet else paquet


## Met un paquet sur une touche. S'il était sur une autre, les deux s'échangent.
func affecter(paquet: Paquet, touche: int) -> void:
	var avant: int = barre.find(paquet)
	if avant >= 0:
		barre[avant] = barre[touche]
	barre[touche] = paquet


func liberer(touche: int) -> void:
	barre[touche] = null


# --- Cases ---

func _taille(nom: String) -> Vector2i:
	var cases: Array = fiche(nom)["cases"]
	return Vector2i(cases[0], cases[1])


## Vrai si ces cases sont dans le sac et vides, sans compter ce paquet.
func tient(cases: Rect2i, sauf: Paquet = null) -> bool:
	return Rect2i(Vector2i.ZERO, dimensions()).encloses(cases) and not sac.any(func(p: Paquet) -> bool:
		return p != sauf and p.cases().intersects(cases))


## Première place libre, l'objet droit ou couché. Taille nulle s'il n'y en a pas.
func _chercher(taille: Vector2i) -> Rect2i:
	for sens: Vector2i in [taille, Vector2i(taille.y, taille.x)]:
		for y: int in dimensions().y:
			for x: int in dimensions().x:
				if tient(Rect2i(Vector2i(x, y), sens)):
					return Rect2i(Vector2i(x, y), sens)
	return Rect2i()


## Déplace un paquet dans le sac. Renvoie faux, sans rien changer, si la place est prise.
func deplacer(paquet: Paquet, cases: Rect2i) -> bool:
	if not tient(cases, paquet):
		return false
	paquet.place = cases.position
	paquet.taille = cases.size
	return true


## Cases occupées.
func remplies() -> int:
	return sac.reduce(func(total: int, p: Paquet) -> int: return total + p.taille.x * p.taille.y, 0)
