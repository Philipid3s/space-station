extends CasTest
## La course du soleil et de la planète vus de la station, sans affichage. Expliquée dans tests/simulation.md.

var _orbite: Orbite = Orbite.new(Reglages.charger("res://data/espace.json"))


func test_le_soleil_fait_le_tour_du_ciel_en_une_journee() -> void:
	var depart: Vector3 = _orbite.soleil()
	_orbite.avancer(12.0)
	verifier(_orbite.soleil().dot(depart) < -0.8, "de l'autre côté après douze heures")
	_orbite.avancer(12.0)
	verifier(_orbite.soleil().dot(depart) > 0.99, "presque revenu après une journée")
	verifier(is_equal_approx(_orbite.soleil().length(), 1.0), "une direction")


func test_une_eclipse_quand_il_passe_derriere_la_planete() -> void:
	_orbite.aller_a(0.0)
	verifier_egal(_orbite.lumiere(), 0.0, "caché par la planète")
	_orbite.aller_a(60.0)
	verifier_egal(_orbite.lumiere(), 1.0, "plein soleil à côté")
	_orbite.aller_a(180.0)
	verifier_egal(_orbite.lumiere(), 1.0, "et de l'autre côté")


func test_une_eclipse_chaque_jour_de_l_annee() -> void:
	# La planète est un peu sous les anneaux : une saison trop forte ferait passer le soleil à côté.
	for jour: int in 28:
		var cachees: float = 0.0
		var passages: int = 0
		var avant: float = _orbite.lumiere()
		for pas: int in 480:
			_orbite.avancer(0.05)
			cachees += 0.05 if _orbite.lumiere() < 0.5 else 0.0
			passages += 1 if _orbite.lumiere() < 0.5 and avant >= 0.5 else 0
			avant = _orbite.lumiere()
		verifier_egal(passages, 1, "une éclipse le jour %d" % (jour + 1))
		verifier(cachees > 0.7 and cachees < 2.6, "elle reste un moment à part, ici %.1f heures" % cachees)


func test_l_essai_commence_avec_l_eclipse() -> void:
	for jour: int in 28:
		_orbite.aller_a_l_eclipse()
		verifier_egal(_orbite.lumiere(), 0.0, "soleil caché")
		_orbite.avancer(0.5)
		verifier_egal(_orbite.lumiere(), 0.0, "encore une demi-heure après")
		_orbite.avancer(23.5)


func test_les_saisons_changent_la_hauteur_du_soleil() -> void:
	var hauteurs: Array[float] = []
	for jour: int in 28:
		hauteurs.append(_orbite.hauteur())
		_orbite.avancer(24.0)
	verifier(hauteurs.max() > 9.0 and hauteurs.min() < -9.0, "au-dessus puis en dessous des anneaux")
	verifier(absf(_orbite.hauteur() - hauteurs[0]) < 0.01, "une année plus tard, la même")


func test_la_station_est_au_dessus_des_anneaux() -> void:
	verifier(_orbite.planete.dot(_orbite.axe) < -0.05, "la planète est un peu plus bas")
	verifier(is_equal_approx(_orbite.axe.length(), 1.0), "un axe")


func test_un_essai_ne_change_pas_l_heure() -> void:
	_orbite.avancer(5.0)
	_orbite.aller_a(38.0)
	verifier(is_equal_approx(_orbite.phase(), 38.0) and _orbite.heures == 5.0, "placé où on veut")
