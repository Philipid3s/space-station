extends CasTest
## Traduction des textes à l'affichage : voir scripts/langue.gd.


func _langue() -> Langue:
	return Langue.new("en", {"Cuve %d : %s": "Tank %d: %s", "RECYCLAGE": "RECYCLING", "Plein à %d %%": "%d%% full",
		"%s sur %s": "{2} of {1}", "Algues mûres. %s": "Algae ready. %s", "Mains prises": "Hands full", "%s : %s": "%s: %s", "Arrêt : tout s'éteint": "Shutdown: all goes dark", "%s quitter": "%s quit"})


func test_textes_simples_et_casse() -> void:
	var l: Langue = _langue()
	verifier_egal(l.traduire("Mains prises"), "Hands full", "traduction")
	verifier_egal(l.traduire("recyclage"), "recycling", "traduction")
	verifier_egal(l.traduire("MAINS PRISES"), "HANDS FULL", "traduction")
	verifier_egal(l.traduire("45,5 %"), "45.5%", "traduction")


func test_textes_composes() -> void:
	var l: Langue = _langue()
	verifier_egal(l.traduire("Cuve 3 : recyclage"), "Tank 3: recycling", "traduction")
	verifier_egal(l.traduire("Plein à 45 %"), "45% full", "traduction")
	verifier_egal(l.traduire("Algues mûres. Mains prises"), "Algae ready. Hands full", "traduction")
	verifier_egal(l.traduire("recyclage sur Mains prises"), "Hands full of recycling", "traduction")
	verifier_egal(l.traduire("  Mains prises\nPlein à 3 %"), "  Hands full\n3% full", "traduction")


func test_une_barre_d_aide_se_traduit_morceau_par_morceau() -> void:
	verifier_egal(_langue().traduire("Arrêt : tout s'éteint   Échap quitter"), "Shutdown: all goes dark   Échap quit", "traduction")


func test_un_texte_inconnu_reste_en_francais_et_se_note() -> void:
	var l: Langue = _langue()
	verifier_egal(l.traduire("Inconnu"), "Inconnu", "traduction")
	verifier(l.manquants.has("Inconnu"), "texte noté")


func test_les_etiquettes_du_jeu_changent_de_langue() -> void:
	var l: Langue = _langue()
	TranslationServer.add_translation(l)
	TranslationServer.set_locale("en")
	verifier_egal(tr("Cuve 3 : Mains prises"), "Tank 3: Hands full", "traduction")
	TranslationServer.set_locale("fr")
	verifier_egal(tr("Cuve 3 : Mains prises"), "Cuve 3 : Mains prises", "traduction")
	TranslationServer.remove_translation(l)


## Un texte ajouté aux données sans sa ligne dans data/textes_en.json fait échouer ce test.
func test_chaque_phrase_des_donnees_a_sa_traduction() -> void:
	var l: Langue = Langue.new("en")
	for fichier: String in ["programmes", "essais", "simulation", "modules", "visiteurs", "annonces"]:
		for texte: String in _phrases(Reglages.charger("res://data/%s.json" % fichier)):
			l.traduire(texte)
	verifier(l.manquants.is_empty(), "sans traduction : %s" % [l.manquants.keys()])


func _phrases(objet: Variant) -> PackedStringArray:
	var liste: PackedStringArray = []
	if objet is Dictionary:
		for cle: String in objet:
			if not cle.begins_with("_"):
				liste.append_array(_phrases(objet[cle]))
	elif objet is Array:
		for element: Variant in objet:
			liste.append_array(_phrases(element))
	elif objet is String and (objet as String).contains(" "):
		liste.append(objet)
	return liste
