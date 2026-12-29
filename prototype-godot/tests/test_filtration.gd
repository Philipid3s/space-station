extends CasTest
## Recyclage de l'eau usée. Les règles sont expliquées dans simulation.md.

const REGLAGES: Dictionary = {
	"temps": {"minutes_par_journee": 4.0},
	"reserves": {
		"eau_propre": {"depart": 50.0, "capacite": 80.0},
		"eau_usee": {"depart": 0.0, "capacite": 20.0},
		"oxygene": {"depart": 2.0, "capacite": 5.0}},
	"respiration": {"oxygene_par_heure": 0.0, "duree_asphyxie": 20.0, "duree_recuperation": 5.0},
	"reacteur": {"puissance": 10.0, "duree_arret": 5.0, "duree_demarrage": 10.0},
	"groupe_electrogene": {"delai_demarrage": 2.0},
	"modules": {"salle": {"puissance": 1.0, "priorite": 1}}}
## Une heure de la station dure ici 10 secondes.
const REGLES: Dictionary = {"litres_par_heure": 10.0, "rendement": 0.9, "litres_pour_demarrer": 5.0}

var _s: Simulation = Simulation.new(REGLAGES, {"salle": "salle"}, {"salle": "bas"})
var _filtration: Filtration = Filtration.new(REGLES, _s, "salle")


func _passer(secondes: float) -> void:
	for i: int in roundi(secondes * 60.0):
		_filtration.avancer(1.0 / 60.0)


func _proche(a: float, b: float) -> bool:
	return absf(a - b) < 0.01


func test_l_eau_utilisee_revient_en_partie_en_eau_usee() -> void:
	verifier_egal(_s.utiliser_eau(10.0, 0.8), 10.0, "l'eau est servie")
	verifier(_proche(_s.reserves["eau_propre"], 40.0) and _proche(_s.reserves["eau_usee"], 8.0), "80 % reviennent")
	_s.utiliser_eau(30.0, 0.8)
	verifier_egal(_s.reserves["eau_usee"], 20.0, "ce qui déborde est perdu")
	verifier_egal(_s.utiliser_eau(30.0, 0.0), 10.0, "on n'utilise que ce qu'il y a")


func test_elle_attend_assez_d_eau_puis_filtre_tout() -> void:
	_s.utiliser_eau(4.0, 1.0)
	_passer(5.0)
	verifier_egal(_filtration.etat(), Filtration.Etat.ATTENTE, "pas assez pour démarrer")
	verifier(_proche(_s.reserves["eau_usee"], 4.0), "rien n'est filtré")
	_s.utiliser_eau(6.0, 1.0)
	_passer(5.0)
	verifier_egal(_filtration.etat(), Filtration.Etat.EN_MARCHE, "elle tourne")
	verifier(_proche(_s.reserves["eau_usee"], 5.0) and _proche(_s.reserves["eau_propre"], 44.5), "10 L par heure, 10 % de perte")
	_passer(6.0)
	verifier_egal(_filtration.etat(), Filtration.Etat.ATTENTE, "plus rien à filtrer")
	verifier(_proche(_s.reserves["eau_propre"], 49.0), "9 L rendus sur 10")


func test_elle_s_arrete_sans_courant_ou_cuve_pleine() -> void:
	_s.utiliser_eau(10.0, 1.0)
	_s.couper_etage("bas")
	_passer(5.0)
	verifier_egal(_filtration.etat(), Filtration.Etat.SANS_COURANT, "pas de courant")
	verifier_egal(_s.reserves["eau_usee"], 10.0, "l'eau usée attend")
	_s.retablir_etage("bas")
	_s.ajouter("eau_propre", 40.0)
	_passer(5.0)
	verifier_egal(_filtration.etat(), Filtration.Etat.CUVE_PLEINE, "cuve pleine")
	verifier_egal(_s.reserves["eau_usee"], 10.0, "rien n'est perdu")


## Deux semaines avec les vrais réglages, un joueur qui récolte dès que c'est mûr, sert des plats et met
## deux heures de la station à fermer la vanne à chaque fuite.
func test_les_vrais_reglages_tiennent_deux_semaines() -> void:
	verifier(_jours_avant_la_panne_seche(false) < 3.0, "sans recyclage, la cuve est vide en moins de trois jours")
	var jours: float = _jours_avant_la_panne_seche(true)
	verifier(jours >= 14.0, "avec le recyclage, la cuve tient deux semaines, ici %.1f jours" % jours)


func _jours_avant_la_panne_seche(recyclage: bool) -> float:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	var s: Simulation = Simulation.new(reglages, {"t": "technique", "c": "culture", "r": "cuisine"},
		{"t": "bas", "c": "milieu", "r": "haut"})
	var filtration: Filtration = Filtration.new(reglages["filtration"], s, "t")
	var bacs: Array[BacAlgues] = []
	for depart: float in reglages["culture"]["pousse_depart"]:
		bacs.append(BacAlgues.new(reglages["culture"], s, "c", depart))
	var recettes: Dictionary = reglages["machine_a_pate"]["recettes"]
	# Pas d'un dixième d'heure de la station.
	var pas: float = 0.1 / s.heures(1.0)
	for tour: int in 28 * 240:
		for bac: BacAlgues in bacs:
			bac.avancer(pas)
			bac.recolter()
		# Cinq pâtes et cinq jus par jour, puis deux fuites par semaine.
		if tour % 48 == 0:
			for nom: String in recettes:
				s.utiliser_eau(recettes[nom]["eau"], reglages["machine_a_pate"]["eau_rendue"])
		if tour % 840 >= 820:
			s.utiliser_eau(0.1 * float(reglages["fuites"]["litres_par_heure"]), reglages["fuites"]["eau_rendue"])
		if recyclage:
			filtration.avancer(pas)
		if s.reserves["eau_propre"] <= 0.0:
			return tour / 240.0
	return 28.0
