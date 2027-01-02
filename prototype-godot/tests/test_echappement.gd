extends CasTest
## La grille de vapeur du réacteur, avec les vrais réglages. Voir « Grille de vapeur » dans simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres(), PlanStation.depuis_fichiers().niveaux)
var _combustible: Combustible = Combustible.new(_reglages["reacteur"], _s)
var _grille: Echappement = _combustible.echappement


## Nombre de jets, temps de jet et force moyenne en dix minutes, à cette pression.
func _observer(pression: float) -> Vector3:
	_combustible.refroidissement.part = pression
	var jets: int = 0
	var duree: float = 0.0
	var force: float = 0.0
	var avant: float = 0.0
	for k: int in 12000:
		_grille.avancer(0.05, true)
		if _grille.jet > 0.0:
			jets += 1 if avant == 0.0 else 0
			duree += 0.05
			force += _grille.jet * 0.05
		avant = _grille.jet
	return Vector3(jets, duree, force / duree)


func test_la_pression_se_lit_aux_jets() -> void:
	_grille.grillage.part = 0.0
	var calme: Vector3 = _observer(0.1)
	var forte: Vector3 = _observer(0.95)
	verifier(calme.x >= 12.0 and calme.x <= 30.0, "pression basse, un jet de temps en temps, ici %d en dix minutes" % roundi(calme.x))
	verifier(forte.x > calme.x * 3.0, "pression haute, ils se suivent, ici %d" % roundi(forte.x))
	verifier(forte.z > calme.z * 1.8, "et ils sont plus forts, %.2f contre %.2f" % [forte.z, calme.z])


func test_la_pression_monte_sans_attendre_le_jet_suivant() -> void:
	_grille.grillage.part = 0.0
	_combustible.refroidissement.part = 0.0
	_grille._attente = 40.0
	_combustible.refroidissement.part = 1.0
	for k: int in 100:
		_grille.avancer(0.05, true)
	verifier(_grille.jet > 0.9, "l'attente tirée avant la hausse ne cache pas le danger")


func test_reacteur_arrete_plus_de_vapeur() -> void:
	_grille.souffler()
	verifier(_grille.jet > 0.0, "un jet")
	_grille.avancer(0.05, false)
	verifier_egal(_grille.jet, 0.0, "réacteur arrêté, il retombe")
	for k: int in 2000:
		_grille.avancer(0.05, false)
	verifier_egal(_grille.jet, 0.0, "et rien ne repart")


func test_un_grillage_bouche_fait_monter_la_pression() -> void:
	_combustible.refroidissement.part = 0.0
	_grille.grillage.part = 0.4
	verifier_egal(_grille.surcroit(), 1.0, "jusqu'au seuil, la vapeur passe")
	_combustible.avancer(1.0)
	var propre: float = _combustible.refroidissement.part
	verifier(_grille.grillage.part > 0.4, "la vapeur encrasse le grillage")
	_combustible.refroidissement.part = 0.0
	_grille.grillage.part = 1.0
	_combustible.avancer(1.0)
	verifier(absf(_combustible.refroidissement.part / propre - 1.4) < 0.01, "bouché, 40 %% plus vite, ici %.2f" % (_combustible.refroidissement.part / propre))
	_grille.souffler()
	var etouffe: float = _grille.jet
	verifier(_grille.grillage.nettoyer(5.0), "cinq secondes de brosse")
	_grille.souffler()
	verifier(_grille.jet > etouffe and _grille.surcroit() == 1.0, "décrassé, la vapeur sort de nouveau")


func test_les_volets_battent_et_retombent() -> void:
	var module: Node3D = (load("res://scenes/modules/technique.tscn") as PackedScene).instantiate()
	var vue: GrilleVue = module.find_children("*", "GrilleVue", true, false)[0]
	# Les tests tournent sans arbre de scène : on réveille la grille à la main.
	vue.notification(Node.NOTIFICATION_READY)
	vue._souffle = 1.0
	for k: int in 60:
		vue._battre(1.0 / 60.0, false)
	var ouverts: float = rad_to_deg(vue._angles[0])
	verifier(ouverts > 45.0 and ouverts <= GrilleVue.OUVERT_AU_PLUS, "un jet plein les soulève, ici %.0f degrés" % ouverts)
	vue._souffle = 0.0
	for k: int in 120:
		vue._battre(1.0 / 60.0, false)
	for i: int in GrilleVue.BUTEES.size():
		verifier(absf(rad_to_deg(vue._angles[i]) - GrilleVue.BUTEES[i]) < 0.5, "le volet %d repose sur sa butée" % i)
	verifier(vue._claquement.stream != null, "ils ont claqué en retombant")
	module.free()
