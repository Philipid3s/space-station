class_name ImageAlertes
extends ImageMoniteur
## Image d'un écran d'alertes : une ligne par alerte, en rouge ce qui est grave. Ne fait que dessiner.

const PAS: float = 42.0
const PAS_PETIT: float = 32.0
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
	var haut: float = cadre.position.y + BARRE_TITRE
	var place: float = cadre.end.y - haut - 8.0
	var rangees: Array[Array] = _ranger(lignes, cadre.size.x, EcranPoste.GRAND)
	if rangees.size() * PAS <= place:
		for i: int in rangees.size():
			_ecrire(Vector2(cadre.position.x, haut + 40.0 + i * PAS), rangees[i][0], EcranPoste.GRAND, rangees[i][1], cadre.size.x)
		return
	# Trop d'alertes : en petit, sur deux colonnes si l'écran est large. Une alerte n'est jamais à cheval.
	var largeur: float = cadre.size.x / (2.0 if size.x > size.y else 1.0)
	var par_colonne: int = floori(place / PAS_PETIT)
	var colonne: int = 0
	var rang: int = 0
	for ligne: Dictionary in lignes:
		var morceaux: Array[Array] = _ranger([ligne], largeur, EcranPoste.PETIT)
		if rang + morceaux.size() > par_colonne:
			colonne += 1
			rang = 0
		for morceau: Array in morceaux:
			_ecrire(Vector2(cadre.position.x + largeur * colonne, haut + 32.0 + rang * PAS_PETIT), morceau[0], EcranPoste.PETIT, morceau[1], largeur)
			rang += 1


## Rangées de texte, chacune avec sa couleur. Une alerte trop longue en prend deux.
static func _ranger(lignes: Array[Dictionary], largeur: float, corps: int) -> Array[Array]:
	var rangees: Array[Array] = []
	for ligne: Dictionary in lignes:
		for morceau: String in _couper(TranslationServer.translate(ligne["titre"]), largeur - 16.0, corps):
			rangees.append([morceau, EcranPoste.ROUGE if ligne["grave"] else EcranPoste.CLAIR])
	return rangees


## Passe à la ligne entre deux mots plutôt que de réduire le texte.
static func _couper(texte: String, largeur: float, corps: int) -> PackedStringArray:
	var morceaux: PackedStringArray = [""]
	for mot: String in texte.split(" "):
		var suite: String = (morceaux[-1] + " " + mot).strip_edges()
		if morceaux[-1] != "" and EcranPoste.POLICE.get_string_size(suite, HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x > largeur:
			morceaux.append(mot)
		else:
			morceaux[-1] = suite
	return morceaux
