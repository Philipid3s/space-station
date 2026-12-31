class_name ImageMoniteur
extends Control
## Image d'un écran de surveillance : un titre, puis de gros chiffres. Ne fait que dessiner.

const ENORME: int = 44
const BARRE: float = 22.0
## Place prévue, même si l'écran a moins à dire.
const LIGNES: int = 4

var contenu: Moniteur


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	if contenu == null:
		return
	var cadre: Rect2 = Rect2(24, 24, size.x - 48, size.y - 48)
	draw_rect(cadre, EcranPoste.CLAIR, false, 3.0)
	draw_rect(Rect2(cadre.position, Vector2(cadre.size.x, 50)), EcranPoste.CHOISI)
	_ecrire(Vector2(cadre.position.x, cadre.position.y + 37), contenu.titre, EcranPoste.GRAND, EcranPoste.FOND, cadre.size.x)
	var lignes: Array[Dictionary] = contenu.lignes()
	var pas: float = (cadre.size.y - 70.0) / LIGNES
	for i: int in lignes.size():
		var haut: float = cadre.position.y + 70.0 + i * pas
		var couleur: Color = EcranPoste.ROUGE if lignes[i]["grave"] else EcranPoste.CLAIR
		_ecrire(Vector2(cadre.position.x, haut + 30), lignes[i]["titre"], EcranPoste.PETIT, EcranPoste.SOMBRE, cadre.size.x)
		_ecrire(Vector2(cadre.position.x, haut + 82), lignes[i]["valeur"], ENORME, couleur, cadre.size.x)
		var part: float = lignes[i]["part"]
		if part >= 0.0:
			var barre: Rect2 = Rect2(cadre.position.x + 24, haut + 102, cadre.size.x - 48, BARRE)
			draw_rect(barre, EcranPoste.SOMBRE, false, 2.0)
			draw_rect(Rect2(barre.position + Vector2(4, 4), Vector2((barre.size.x - 8) * part, BARRE - 8)), couleur)


func _ecrire(place: Vector2, texte: String, corps: int, couleur: Color, largeur: float) -> void:
	texte = tr(texte)
	# Un nom trop long passe dans la taille en dessous.
	if EcranPoste.POLICE.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x > largeur - 16.0:
		corps -= 11
	draw_string(EcranPoste.POLICE, place, texte, HORIZONTAL_ALIGNMENT_CENTER, largeur, corps, couleur)
