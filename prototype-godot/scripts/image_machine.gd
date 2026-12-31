class_name ImageMachine
extends Control
## Image du petit écran de la machine à pâte et à jus : son état et les algues dans la trémie. Ne fait
## que dessiner.

const MARGE: float = 32.0

var etat: String = ""
## Panne : l'état s'affiche en rouge.
var panne: bool = false
## Avancement du plat en cours, de 0 à 1, ou -1 si rien ne se prépare.
var avancement: float = -1.0
## Kilogrammes.
var algues: float = 0.0
var algues_au_plus: float = 1.0
## Vrai s'il n'y en a plus assez pour un plat.
var manque: bool = false


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	draw_rect(Rect2(12, 12, size.x - 24, size.y - 24), EcranPoste.CLAIR, false, 3.0)
	# En négatif, sauf pendant le travail où la bande se remplit.
	var bande: Rect2 = Rect2(12, 12, size.x - 24, 50)
	if avancement < 0.0:
		draw_rect(bande, EcranPoste.ROUGE if panne else EcranPoste.CHOISI)
		_ecrire(12, 48, etat, EcranPoste.GRAND, EcranPoste.FOND, bande.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_ecrire(12, 48, etat, EcranPoste.GRAND, EcranPoste.CLAIR, bande.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_barre(62, 18, avancement, EcranPoste.CLAIR)
	var couleur: Color = EcranPoste.ROUGE if manque else EcranPoste.CLAIR
	_ecrire(MARGE, 116, "Algues", EcranPoste.PETIT, EcranPoste.SOMBRE)
	_ecrire(MARGE, 170, "%.1f / %d kg" % [algues, int(algues_au_plus)], ImageMoniteur.ENORME, couleur)
	_barre(194, 26, algues / algues_au_plus, couleur)


func _barre(y: float, haut: float, part: float, couleur: Color) -> void:
	var barre: Rect2 = Rect2(MARGE, y, size.x - 2.0 * MARGE, haut)
	draw_rect(barre, EcranPoste.SOMBRE, false, 2.0)
	draw_rect(Rect2(barre.position + Vector2(4, 4), Vector2((barre.size.x - 8) * part, haut - 8)), couleur)


func _ecrire(x: float, y: float, texte: String, corps: int, couleur: Color, largeur: float = -1.0,
		cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(EcranPoste.POLICE, Vector2(x, y), tr(texte), cote, largeur, corps, couleur)
