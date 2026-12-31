class_name ImageElectrolyseur
extends Control
## Image de l'écran de l'électrolyseur : la cellule où l'eau se sépare, l'eau disponible, les jours
## d'air qu'elle peut donner et l'hydrogène stocké. Ne fait que dessiner.

const CELLULE: Rect2 = Rect2(52, 96, 210, 360)
## Colonne des chiffres.
const GAUCHE: float = 304.0
const LARGEUR: float = 404.0
## Pixels par seconde.
const MONTEE: float = 70.0

var etat: String = ""
var tourne: bool = false
var panne: bool = false
## Litres.
var eau: float = 0.0
var eau_au_plus: float = 1.0
## Jours d'air que donnerait toute l'eau.
var jours: int = 0
## Réserve d'hydrogène, de 0 à 1.
var hydrogene: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	var cadre: Rect2 = Rect2(20, 20, size.x - 40, size.y - 40)
	draw_rect(cadre, EcranPoste.CLAIR, false, 3.0)
	draw_rect(Rect2(cadre.position, Vector2(cadre.size.x, 46)), EcranPoste.CHOISI)
	_ecrire(Vector2(20, 55), "ÉLECTROLYSE DE L'EAU", EcranPoste.GRAND, EcranPoste.FOND, cadre.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_cellule()
	var part: float = eau / eau_au_plus
	var couleur: Color = EcranPoste.ROUGE if part < Annonces.RESERVE_BASSE else EcranPoste.CLAIR
	_chiffre(112, "Eau disponible", "%d / %d L" % [floori(eau), int(eau_au_plus)], couleur)
	_barre(178, part, couleur)
	_chiffre(248, "Oxygène à en tirer", "%d jour%s" % [jours, "s" if jours > 1 else ""], couleur)
	_chiffre(372, "Hydrogène stocké", "%d %%" % roundi(hydrogene * 100.0), EcranPoste.CLAIR)
	_barre(438, hydrogene, EcranPoste.CLAIR)
	_etat()


## Deux électrodes dans l'eau. L'oxygène monte à gauche, l'hydrogène à droite, deux fois plus : c'est
## la proportion de l'eau.
func _cellule() -> void:
	var surface: float = CELLULE.position.y + 46.0
	draw_rect(CELLULE, EcranPoste.CLAIR, false, 3.0)
	var y: float = surface
	while y < CELLULE.end.y - 6.0 and eau > 0.0:
		draw_line(Vector2(CELLULE.position.x + 6, y), Vector2(CELLULE.end.x - 6, y), Color(EcranPoste.SOMBRE, 0.9 if y == surface else 0.22), 3.0)
		y += 12.0
	for cote: Array in [["O2", 0.27, 1], ["H2", 0.73, 2]]:
		var x: float = CELLULE.position.x + CELLULE.size.x * float(cote[1])
		_ecrire(Vector2(x - 50, CELLULE.position.y + 34), cote[0], EcranPoste.GRAND, EcranPoste.CLAIR if tourne else EcranPoste.SOMBRE,
			100, HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(Rect2(x - 7, CELLULE.end.y - 150, 14, 150), EcranPoste.CLAIR if tourne else EcranPoste.SOMBRE)
		if tourne:
			_bulles(x, surface, cote[2])


func _bulles(x: float, surface: float, files: int) -> void:
	var course: float = CELLULE.end.y - 20.0 - surface
	var temps: float = Time.get_ticks_msec() / 1000.0
	for k: int in 6 * files:
		var chemin: float = fposmod(temps * MONTEE + k * course / (6.0 * files), course)
		var cote: float = -1.0 if k % 2 == 0 else 1.0
		var taille: float = 5.0 + 5.0 * chemin / course
		draw_rect(Rect2(x + cote * (18.0 + 5.0 * (k % 3)) - taille / 2.0, CELLULE.end.y - 20.0 - chemin, taille, taille), EcranPoste.CLAIR, false, 2.0)


func _etat() -> void:
	var bande: Rect2 = Rect2(52, size.y - 118, size.x - 104, 56)
	if panne and not EcranPoste._clignote():
		draw_rect(bande, EcranPoste.ROUGE, false, 3.0)
		_ecrire(Vector2(bande.position.x, bande.position.y + 40), etat, EcranPoste.GRAND, EcranPoste.ROUGE, bande.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var pleine: bool = tourne or panne
	draw_rect(bande, EcranPoste.ROUGE if panne else (EcranPoste.CHOISI if tourne else EcranPoste.SOMBRE), pleine, -1.0 if pleine else 3.0)
	_ecrire(Vector2(bande.position.x, bande.position.y + 40), etat, EcranPoste.GRAND, EcranPoste.FOND if pleine else EcranPoste.CLAIR,
		bande.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _chiffre(y: float, titre: String, valeur: String, couleur: Color) -> void:
	_ecrire(Vector2(GAUCHE, y), titre, EcranPoste.PETIT, EcranPoste.SOMBRE, LARGEUR)
	_ecrire(Vector2(GAUCHE, y + 52), valeur, ImageMoniteur.ENORME, couleur, LARGEUR)


func _barre(y: float, part: float, couleur: Color) -> void:
	var barre: Rect2 = Rect2(GAUCHE, y, LARGEUR, 22)
	draw_rect(barre, EcranPoste.SOMBRE, false, 2.0)
	draw_rect(Rect2(barre.position + Vector2(4, 4), Vector2((barre.size.x - 8) * part, 14)), couleur)


func _ecrire(place: Vector2, texte: String, corps: int, couleur: Color, largeur: float,
		cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(EcranPoste.POLICE, place, tr(texte), cote, largeur, corps, couleur)
