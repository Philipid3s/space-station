class_name EcranTechnique
extends EcranPoste
## Image du poste de commande du local technique : la page ouverte, et la barre des pages en bas.

## Valeurs écrites en rouge.
const GRAVES: Array[String] = ["À L'ARRÊT", "AU RALENTI", "SURCHAUFFE", "BOUCHÉ", "EN PANNE", "COUPÉ", "ÉTEINT", "FERMÉE", "PAS DE COURANT", "PAS D'EAU", "RÉSERVOIR VIDE"]


func _draw() -> void:
	super()
	if logique == null:
		return
	var largeur: float = _cadre().size.x / PupitreTechnique.TITRES.size()
	for i: int in PupitreTechnique.TITRES.size():
		var onglet: Rect2 = Rect2(_cadre().position.x + i * largeur + 4, _cadre().end.y + 12, largeur - 8, 46)
		var ouvert: bool = i == (logique as PupitreTechnique).page
		draw_rect(onglet, CHOISI if ouvert else SOMBRE, ouvert, -1.0 if ouvert else 2.0)
		_ecrire(onglet.position.x, onglet.position.y + 31, PupitreTechnique.TITRES[i], PETIT, FOND if ouvert else CLAIR,
			onglet.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _cadre() -> Rect2:
	return Rect2(30, 62, size.x - 60, size.y - 176)


func _couleur(ligne: Dictionary) -> Color:
	return ROUGE if ligne["valeur"] in GRAVES else super(ligne)
