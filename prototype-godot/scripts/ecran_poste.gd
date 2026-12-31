class_name EcranPoste
extends Control
## Image d'un écran devant lequel on s'assoit : une barre, une fenêtre avec ses lignes, et l'aide des
## touches. Ne fait que dessiner. Le contenu vient d'un Poste, les touches de PosteVue.

const CLAIR: Color = Color(0.5, 1.0, 0.62)
## Fond de ce qui est choisi, moins vif que le texte pour rester lisible.
const CHOISI: Color = Color(0.36, 0.82, 0.48)
const SOMBRE: Color = Color(0.24, 0.66, 0.38)
const FOND: Color = Color(0.008, 0.05, 0.03)
const ROUGE: Color = Color(1.0, 0.24, 0.16)
const LIGNE: float = 42.0
## La police fait 11 points de haut : seuls ses multiples donnent des carrés réguliers.
const GRAND: int = 33
const PETIT: int = 22
const POLICE: FontFile = preload("res://assets/polices/ecran.fnt")

var logique: Poste
var assis: bool = false
var aide: String = ""


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Secondes entre deux images.
func periode() -> float:
	return 0.25


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FOND)
	if logique == null:
		return
	var barre: PackedStringArray = logique.systeme()
	_ecrire(34, 42, barre[0], PETIT, CLAIR)
	_ecrire(34, 42, barre[1], PETIT, CLAIR, size.x - 68, HORIZONTAL_ALIGNMENT_RIGHT)
	_fenetre()
	_ecrire(34, size.y - 16, aide if assis else "En veille", PETIT, SOMBRE)


## Cadre de la fenêtre.
func _cadre() -> Rect2:
	return Rect2(30, 62, size.x - 60, size.y - 114)


func _ecrire(x: float, y: float, texte: String, corps: int, couleur: Color, largeur: float = -1.0,
		cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(POLICE, Vector2(x, y), tr(texte), cote, largeur, corps, couleur)


static func _clignote() -> bool:
	return fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5


func _fenetre() -> void:
	var cadre: Rect2 = _cadre()
	draw_rect(cadre, CLAIR, false, 3.0)
	draw_rect(Rect2(cadre.position, Vector2(cadre.size.x, 39)), CHOISI)
	for k: int in 4:
		draw_rect(Rect2(cadre.position + Vector2(12, 9 + k * 6), Vector2(cadre.size.x - 24, 3)), FOND)
	var largeur: float = tr(logique.titre()).length() * 18.0 + 36.0
	draw_rect(Rect2(cadre.get_center().x - largeur / 2.0, cadre.position.y, largeur, 39), CHOISI)
	_ecrire(cadre.position.x, cadre.position.y + 30, logique.titre(), GRAND, FOND, cadre.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_contenu(Rect2(cadre.position + Vector2(28, 39), cadre.size - Vector2(56, 39)))
	if logique.message != "":
		_ecrire(cadre.position.x + 28, cadre.end.y - 16, "> " + logique.message, PETIT, CLAIR)


func _contenu(place: Rect2) -> void:
	_lister(place, logique.lignes(), logique.rang() if assis else -1)


## Une ligne par information : son titre à gauche, sa valeur à droite, en négatif si elle est choisie. Une
## liste trop longue défile avec la ligne choisie.
func _lister(place: Rect2, lignes: Array[Dictionary], rang: int) -> void:
	var visibles: int = floori((place.size.y - 16.0) / LIGNE)
	var premiere: int = clampi(rang - visibles + 2, 0, maxi(0, lignes.size() - visibles))
	for i: int in range(premiere, mini(lignes.size(), premiere + visibles)):
		var base: float = place.position.y + 40.0 + (i - premiere) * LIGNE
		var couleur: Color = _couleur(lignes[i])
		var valeur: String = lignes[i]["valeur"]
		if i == rang:
			draw_rect(Rect2(place.position.x - 12, base - 31, place.size.x + 24, LIGNE - 2), ROUGE if couleur == ROUGE else CHOISI)
			couleur = FOND
			if logique.reglable():
				valeur = "< %s >" % valeur
		_ecrire(place.position.x, base, lignes[i]["titre"], GRAND, couleur)
		_ecrire(place.position.x, base, valeur, GRAND, couleur, place.size.x, HORIZONTAL_ALIGNMENT_RIGHT)


func _couleur(ligne: Dictionary) -> Color:
	if ligne["valeur"] in Terminal.PANNES or String(ligne["titre"]).begins_with("Alerte"):
		return ROUGE
	return SOMBRE if ligne["action"] == "" else CLAIR
