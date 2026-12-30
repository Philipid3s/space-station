extends CasTest
## Le visage de chacun : toujours le même pour une même personne, différent d'une personne à l'autre.

var _regles: Dictionary = Reglages.charger(Apparence.FICHIER)


func test_la_meme_graine_donne_le_meme_visage() -> void:
	var a: Apparence = Apparence.au_hasard(_regles, 12, "homme", 40, 180.0)
	verifier_egal(Apparence.au_hasard(_regles, 12, "homme", 40, 180.0).signature(), a.signature(), "le même")
	verifier(Apparence.au_hasard(_regles, 13, "homme", 40, 180.0).signature() != a.signature(), "un autre")


func test_deux_cents_personnes_toutes_differentes() -> void:
	var vues: Dictionary[String, bool] = {}
	var traits: Dictionary[String, bool] = {}
	for graine: int in 200:
		var a: Apparence = Apparence.au_hasard(_regles, graine, "femme" if graine % 5 < 2 else "homme", 22 + graine % 45, 175.0)
		vues[a.signature()] = true
		traits["%s %s %s" % [a.coiffure, a.barbe, a.accessoire]] = true
		verifier(absf(a.visages.values().reduce(func(t: float, v: float) -> float: return t + v) - 1.0) < 0.001, "un visage entier")
		if a.sexe == "femme" and a.barbe != "rasee":
			verifier(false, "pas de barbe ici")
	verifier_egal(vues.size(), 200, "pas de sosie")
	verifier(traits.size() > 45, "des allures variées, ici %d" % traits.size())


func test_les_cheveux_blanchissent_avec_l_age() -> void:
	var blancs: Array[int] = [0, 0]
	for graine: int in 60:
		for k: int in 2:
			if Apparence.au_hasard(_regles, graine, "homme", [25, 64][k], 180.0).gris > 0.3:
				blancs[k] += 1
	verifier(blancs[0] == 0 and blancs[1] > 35, "à 25 ans %d, à 64 ans %d" % [blancs[0], blancs[1]])


func test_chaque_piece_a_ses_images() -> void:
	for sexe: String in _regles["sexes"]:
		var dossier: String = "res://assets/personnages/%s/" % sexe
		for visage: String in _regles["sexes"][sexe]["visages"]:
			verifier(ResourceLoader.exists(dossier + "peau_%s.jpg" % visage), "peau " + visage)
		for coiffure: String in _regles["sexes"][sexe]["coiffures"]:
			verifier(ResourceLoader.exists(dossier + "cheveux_%s.jpg" % coiffure), "coiffure " + coiffure)
		for tenue: String in _regles["sexes"][sexe]["tenues"]:
			verifier(ResourceLoader.exists(dossier + "couleur_%s.jpg" % tenue), "tenue " + tenue)
