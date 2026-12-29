class_name ImageAlertes
extends ImageMoniteur
## Image du petit écran d'alertes : une ligne par alerte, en rouge ce qui est grave. Ne fait que dessiner.

const PAS: float = 42.0
const BARRE_TITRE: float = 50.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), EcranPoste.FOND)
	if contenu == null:
		return
	var lignes: Array[Dictionary] = contenu.lignes()
	var grave: bool = lignes.any(func(ligne: Dictionary) -> bool: return ligne["grave"])
	var cadre: Rect2 = Rect2(8, 8, size.x - 16, size.y - 16)
	draw_rect(cadre, EcranPoste.ROUGE if grave else EcranPoste.CLAIR, false, 3.0)
	# La barre du titre clignote tant qu'il y a un danger.
	var barre: Color = EcranPoste.CHOISI
	if grave:
		barre = EcranPoste.ROUGE if EcranPoste._clignote() else EcranPoste.SOMBRE
	draw_rect(Rect2(cadre.position, Vector2(cadre.size.x, BARRE_TITRE)), barre)
	_ecrire(Vector2(cadre.position.x, cadre.position.y + 37), contenu.titre, EcranPoste.GRAND, EcranPoste.FOND, cadre.size.x)
	if lignes.is_empty():
		_ecrire(Vector2(cadre.position.x, size.y / 2.0), "Aucune", EcranPoste.GRAND, EcranPoste.SOMBRE, cadre.size.x)
	var y: float = cadre.position.y + BARRE_TITRE + 40.0
	for ligne: Dictionary in lignes:
		for morceau: String in _couper(ligne["titre"], cadre.size.x - 16.0):
			_ecrire(Vector2(cadre.position.x, y), morceau, EcranPoste.GRAND,
				EcranPoste.ROUGE if ligne["grave"] else EcranPoste.CLAIR, cadre.size.x)
			y += PAS


## Passe à la ligne entre deux mots plutôt que de réduire le texte.
static func _couper(texte: String, largeur: float) -> PackedStringArray:
	var morceaux: PackedStringArray = [""]
	for mot: String in texte.split(" "):
		var suite: String = (morceaux[-1] + " " + mot).strip_edges()
		if morceaux[-1] != "" and EcranPoste.POLICE.get_string_size(suite, HORIZONTAL_ALIGNMENT_LEFT, -1, EcranPoste.GRAND).x > largeur:
			morceaux.append(mot)
		else:
			morceaux[-1] = suite
	return morceaux
