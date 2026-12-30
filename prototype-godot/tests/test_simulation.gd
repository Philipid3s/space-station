extends CasTest
## Les règles vérifiées ici sont expliquées dans simulation.md.

const REGLAGES: Dictionary = {
	"temps": {"minutes_par_journee": 4.0},
	"reserves": {
		"eau_propre": {"depart": 50.0, "capacite": 80.0},
		"oxygene": {"depart": 2.0, "capacite": 5.0},
		"argent": {"depart": 100.0}},
	"respiration": {"taux_normal": 21.0, "taux_alerte": 19.5, "taux_minimum": 16.0, "kilos_par_point": 0.1,
		"oxygene_par_heure": 1.0, "duree_asphyxie": 20.0, "duree_recuperation": 5.0},
	"reacteur": {"niveaux": [{"production": 10.0}], "duree_arret": 5.0, "duree_demarrage": 10.0},
	"groupe_electrogene": {"delai_demarrage": 2.0},
	"modules": {
		"vital": {"puissance": 2.0, "priorite": 1},
		"gros": {"puissance": 5.0, "priorite": 2},
		"petit": {"puissance": 1.0, "priorite": 3}}}
const PIECES: Dictionary = {"p": "petit", "g": "gros", "v": "vital"}


func _neuve(pieces: Dictionary = PIECES) -> Simulation:
	return Simulation.new(REGLAGES, pieces)


func _simuler(s: Simulation, secondes: float) -> void:
	for i: int in roundi(secondes * 60.0):
		s.avancer(1.0 / 60.0)


func _allumes(s: Simulation) -> String:
	var texte: String = ""
	for id: String in ["v", "g", "p"]:
		texte += id if s.est_alimente(id) else "-"
	return texte


func test_la_station_demarre_avec_ses_reserves_et_du_courant() -> void:
	var s: Simulation = _neuve()
	verifier_egal(s.reserves["eau_propre"], 50.0, "eau au départ")
	verifier_egal(s.reserves["oxygene"], 2.0, "oxygène au départ")
	verifier_egal(s.demande(), 8.0, "somme des modules")
	verifier_egal(_allumes(s), "vgp", "tout est allumé")


func test_l_eau_se_compte_en_jours_d_air() -> void:
	var s: Simulation = Simulation.new(Reglages.charger("res://data/simulation.json"), {})
	verifier_egal(floori(s.heures_d_air_au_plus()), 85, "3 kg à 35 g par heure")
	verifier_egal(floori(s.jours_d_air_dans_l_eau()), 211, "200 L donnent 178 kg d'oxygène")
	s.prelever("eau_propre", 1000.0)
	verifier_egal(s.jours_d_air_dans_l_eau(), 0.0, "sans eau, plus d'air à en tirer")


func test_l_ecran_annonce_les_heures_d_air() -> void:
	var s: Simulation = _neuve()
	verifier_egal(s.heures_d_air(), 2.0, "2 kg à 1 kg par heure")
	s.prelever("oxygene", 2.0)
	verifier_egal(s.heures_d_air(), 0.0, "plus rien")


func test_une_reserve_ne_deborde_pas_et_ne_passe_pas_sous_zero() -> void:
	var s: Simulation = _neuve()
	verifier_egal(s.prelever("eau_propre", 70.0), 50.0, "on ne prend que ce qu'il y a")
	verifier_egal(s.reserves["eau_propre"], 0.0, "réserve vide")
	verifier_egal(s.ajouter("eau_propre", 90.0), 80.0, "on ne met que ce qui tient")
	verifier_egal(s.prelever("eau_propre", -5.0), 0.0, "un retrait négatif n'ajoute rien")
	verifier_egal(s.ajouter("argent", 1000000.0), 1000000.0, "l'argent n'a pas de limite")


func test_couper_le_reacteur_eteint_tout_par_priorite() -> void:
	var s: Simulation = _neuve()
	s.couper_reacteur()
	var etapes: PackedStringArray = [_allumes(s)]
	for i: int in 360:
		s.avancer(1.0 / 60.0)
		if _allumes(s) != etapes[-1]:
			etapes.append(_allumes(s))
	verifier_egal(etapes, PackedStringArray(["vgp", "vg-", "v--", "---"]), "du moins au plus important")
	verifier_egal(s.production, 0.0, "plus de courant")


func test_relancer_le_reacteur_rallume_dans_l_ordre_inverse() -> void:
	var s: Simulation = _neuve()
	s.couper_reacteur()
	_simuler(s, 6.0)
	s.relancer_reacteur()
	_simuler(s, 3.0)
	verifier_egal(_allumes(s), "v--", "le vital d'abord")
	_simuler(s, 8.0)
	verifier_egal(_allumes(s), "vgp", "tout est revenu")


func test_un_petit_module_ne_passe_pas_devant_un_important() -> void:
	# Il reste 3 kW après le vital : assez pour « petit », pas pour « gros ».
	var s: Simulation = _neuve()
	s.couper_reacteur()
	_simuler(s, 2.5)
	verifier(s.production > 3.0 and s.production < 7.0, "production entre les deux")
	verifier_egal(_allumes(s), "v--", "« petit » attend « gros »")


func test_couper_un_module_libere_son_courant() -> void:
	var s: Simulation = _neuve()
	s.couper_reacteur()
	_simuler(s, 2.5)
	s.couper_module("g")
	verifier_egal(_allumes(s), "v-p", "« petit » récupère le courant de « gros »")
	verifier_egal(s.demande(), 3.0, "la demande baisse")
	s.retablir_module("g")
	verifier_egal(_allumes(s), "v--", "retour à la priorité")


func test_a_priorite_egale_la_premiere_piece_posee_est_servie() -> void:
	var s: Simulation = _neuve({"v": "gros", "g": "gros", "p": "gros"})
	verifier_egal(_allumes(s), "vg-", "deux pièces de 5 kW pour 10 kW")


func _a_etages() -> Simulation:
	return Simulation.new(REGLAGES, PIECES, {"g": "haut", "p": "haut"})


func test_le_tableau_coupe_toutes_les_pieces_de_son_etage() -> void:
	var s: Simulation = _a_etages()
	verifier_egal(s.pieces_de_l_etage("haut"), ["g", "p"] as Array[String], "pièces de l'étage")
	s.couper_etage("bas")
	verifier_egal(_allumes(s), "vgp", "un autre étage ne change rien")
	s.couper_etage("haut")
	verifier(s.etage_coupe("haut"), "étage coupé")
	verifier_egal(_allumes(s), "v--", "la pièce sans étage reste allumée")
	verifier_egal(s.demande(), 2.0, "l'étage ne demande plus rien")
	_simuler(s, 5.0)
	verifier(not s.secours_actif, "le groupe électrogène reste en veille")
	s.couper_module("p")
	s.retablir_etage("haut")
	verifier_egal(_allumes(s), "vg-", "une pièce coupée seule le reste")


func test_la_vanne_ferme_l_eau_de_son_etage() -> void:
	var s: Simulation = _a_etages()
	verifier(s.vanne_ouverte("haut") and s.eau_arrive("g"), "ouverte au départ")
	s.fermer_vanne("haut")
	verifier(not s.eau_arrive("g") and not s.eau_arrive("p"), "plus d'eau dans l'étage")
	verifier(s.vanne_ouverte("bas") and s.eau_arrive("v"), "le reste garde son eau")
	verifier_egal(_allumes(s), "vgp", "le courant n'est pas touché")
	s.ouvrir_vanne("haut")
	verifier(s.eau_arrive("g"), "l'eau revient")


func test_le_groupe_electrogene_demarre_apres_un_noir_complet() -> void:
	var s: Simulation = _neuve()
	_simuler(s, 5.0)
	verifier(not s.secours_actif, "en veille quand tout va bien")
	s.couper_reacteur()
	_simuler(s, 6.0)
	verifier(not s.secours_actif and not s.est_en_secours("v"), "le noir complet d'abord")
	_simuler(s, 2.0)
	verifier(s.secours_actif, "puis le groupe démarre")
	verifier(s.est_en_secours("v") and not s.est_alimente("v"), "il n'alimente que les lampes de secours")


func test_le_groupe_electrogene_s_arrete_quand_tout_est_revenu() -> void:
	var s: Simulation = _neuve()
	s.couper_reacteur()
	_simuler(s, 8.0)
	s.relancer_reacteur()
	_simuler(s, 3.0)
	verifier(not s.est_en_secours("v") and s.est_en_secours("g"), "seules les pièces éteintes restent en rouge")
	_simuler(s, 6.0)
	verifier(not s.secours_actif, "retour en veille")


## Un kilogramme par heure, dix secondes par heure et 0,1 kg par point : un point par seconde.
func test_le_joueur_use_l_air_de_la_station() -> void:
	var s: Simulation = _neuve()
	_simuler(s, 4.0)
	verifier(absf(s.taux_oxygene - 17.0) < 0.01, "quatre points en quatre secondes, ici %.2f" % s.taux_oxygene)
	verifier(s.air_respirable(), "encore respirable")
	verifier_egal(s.reserves["oxygene"], 2.0, "sans diffuseur, le réservoir ne sert à rien")
	_simuler(s, 1.5)
	verifier(not s.air_respirable(), "sous 16 %, irrespirable")


func test_sans_air_le_souffle_baisse_puis_revient() -> void:
	var s: Simulation = _neuve()
	_simuler(s, 15.0)
	verifier(absf(s.souffle - 0.5) < 0.01, "à moitié après 10 s sur 20")
	s.rejeter_oxygene(5.0)
	_simuler(s, 3.0)
	verifier_egal(s.souffle, 1.0, "le joueur récupère")
	_simuler(s, 80.0)
	verifier_egal(s.souffle, 0.0, "il finit par perdre connaissance")


func test_un_grand_pas_de_temps_donne_le_meme_resultat() -> void:
	var fin: Simulation = _neuve()
	_simuler(fin, 15.0)
	var gros: Simulation = _neuve()
	gros.avancer(15.0)
	verifier(absf(fin.souffle - gros.souffle) < 0.01, "même souffle (%s, %s)" % [fin.souffle, gros.souffle])


func test_les_vrais_reglages_font_tourner_la_station_livree() -> void:
	var s: Simulation = Simulation.new(Reglages.charger("res://data/simulation.json"), PlanStation.types_livres())
	verifier(s.demande() <= s.production, "le réacteur suffit à toute la station")
	for id: String in PlanStation.types_livres():
		verifier(s.est_alimente(id), "%s est alimenté au départ" % id)
	for nom: String in ["glace", "eau_propre", "eau_usee", "oxygene", "hydrogene", "algues", "pate", "jus", "argent"]:
		verifier(s.reserves.has(nom), "réserve de %s" % nom)
	verifier(s.reserves["oxygene"] > 0.0 and s.reserves["eau_propre"] > 0.0, "de l'air et de l'eau au départ")
	s.couper_reacteur()
	_simuler(s, 15.0)
	for id: String in PlanStation.types_livres():
		verifier(not s.est_alimente(id), "%s s'éteint sans réacteur" % id)


func test_la_duree_des_journees_se_regle() -> void:
	var s: Simulation = Simulation.new(REGLAGES, {})
	verifier(is_equal_approx(s.heures(4.0 * 60.0), 24.0), "une journée en 4 minutes")
	s.minutes_par_journee = 30.0
	verifier(is_equal_approx(s.heures(30.0 * 60.0), 24.0), "puis en 30 minutes")
	var temps: Dictionary = Reglages.charger("res://data/simulation.json")["temps"]
	verifier_egal(temps["minutes_par_journee"], 15.0, "15 minutes au départ")
	verifier(temps["minimum"] <= 15.0 and temps["maximum"] >= 15.0, "dans les limites du menu")
