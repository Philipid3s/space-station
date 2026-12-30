extends CasTest
## Commandes passées depuis le bureau. Les règles sont expliquées dans simulation.md.

const REGLAGES: Dictionary = {
	"temps": {"minutes_par_journee": 4.0},
	"reserves": {
		"eau_propre": {"depart": 50.0, "capacite": 80.0},
		"oxygene": {"depart": 2.0, "capacite": 5.0},
		"argent": {"depart": 100.0}},
	"respiration": {"taux_normal": 21.0, "taux_alerte": 19.5, "taux_minimum": 16.0, "kilos_par_point": 0.1, "oxygene_par_heure": 0.0, "duree_asphyxie": 20.0, "duree_recuperation": 5.0},
	"reacteur": {"niveaux": [{"production": 10.0}], "duree_arret": 5.0, "duree_demarrage": 10.0},
	"groupe_electrogene": {"delai_demarrage": 2.0},
	"filtration": {"niveaux": [{"prix": 0.0}, {"prix": 30.0}]},
	"modules": {}}
## Une heure de la station dure ici 10 secondes.
const REGLES: Dictionary = {"delai": 2.0,
	"articles": {"eau": {"nom": "Eau", "reserve": "eau_propre", "quantite": 40.0, "prix": 60.0},
		"recycleur": {"nom": "Recycleur", "ameliore": "filtration"}}}

var _s: Simulation = Simulation.new(REGLAGES, {})
var _commandes: Commandes = Commandes.new(REGLES, _s)
var _arrivees: Array[String] = []


func _passer(secondes: float) -> void:
	for i: int in roundi(secondes * 60.0):
		_commandes.avancer(1.0 / 60.0)


func test_une_commande_se_paie_puis_arrive() -> void:
	_commandes.livree.connect(func(nom: String) -> void: _arrivees.append(nom))
	_s.prelever("eau_propre", 30.0)
	verifier(_commandes.passer("eau"), "commande passée")
	verifier_egal(_s.reserves["argent"], 40.0, "payée tout de suite")
	verifier_egal(_commandes.manque("eau"), "livraison", "une seule à la fois")
	verifier(not _commandes.passer("eau") and _s.reserves["argent"] == 40.0, "pas payée deux fois")
	_passer(19.0)
	verifier_egal(_s.reserves["eau_propre"], 20.0, "encore en route")
	_passer(2.0)
	verifier_egal(_s.reserves["eau_propre"], 60.0, "livrée")
	verifier_egal(_arrivees.size(), 1, "annoncée une fois")
	verifier_egal(_commandes.manque("eau"), "argent", "plus assez de crédits pour une autre")
	verifier(not _commandes.passer("eau"), "refusée")


func test_ce_qui_ne_tient_pas_attend_a_quai() -> void:
	_commandes.passer("eau")
	_passer(21.0)
	verifier_egal(_s.reserves["eau_propre"], 80.0, "cuve pleine")
	verifier(is_equal_approx(_commandes.reste, 10.0), "10 L attendent")
	_s.prelever("eau_propre", 15.0)
	_passer(1.0)
	verifier(is_equal_approx(_s.reserves["eau_propre"], 75.0), "ils se vident dès qu'il y a de la place")
	verifier_egal(_commandes.article, "", "livraison finie")


func test_une_amelioration_se_pose_a_la_livraison() -> void:
	verifier(_commandes.passer("recycleur"), "commandée")
	verifier_egal(_s.reserves["argent"], 70.0, "au prix du niveau suivant")
	verifier_egal(_s.niveaux_machines["filtration"], 0, "pas encore là")
	_passer(21.0)
	verifier_egal(_s.niveaux_machines["filtration"], 1, "posée")
	verifier_egal(_commandes.manque("recycleur"), "maximum", "il n'y a pas mieux")
	verifier_egal(_commandes.manque("eau"), "", "la livraison est finie")


func test_on_achete_un_drone_puis_un_autre() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	var s: Simulation = Simulation.new(reglages, {})
	var ventes: Commandes = Commandes.new(reglages["ameliorations"], s)
	verifier_egal(ventes.performance("drone"), "1", "un drone fourni")
	verifier_egal(ventes.designation("drone"), "Drone n° 2", "le suivant")
	verifier_egal(ventes.designation("recycleur"), "Recycleur 65 %", "les machines gardent leur rendement")
	s.ameliorer("drone")
	verifier_egal(ventes.designation("drone"), "Drone n° 3", "puis le dernier")
	s.ameliorer("drone")
	verifier_egal(ventes.manque("drone"), "maximum", "le rack est plein")


func test_les_vrais_reglages_permettent_une_commande_au_depart() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	verifier_egal(Commandes.new(reglages["commandes"], _s).fournisseur(), "Kessler-Moriyama", "un seul fournisseur")
	for nom: String in reglages["ameliorations"]["articles"]:
		verifier(reglages[reglages["ameliorations"]["articles"][nom]["ameliore"]].has("niveaux"), "des niveaux pour : " + nom)
	for nom: String in reglages["commandes"]["articles"]:
		var fiche: Dictionary = reglages["commandes"]["articles"][nom]
		verifier(reglages["reserves"].has(fiche.get("reserve", fiche.get("evacue"))), "une réserve pour : " + nom)
		verifier(fiche["prix"] <= reglages["reserves"]["argent"]["depart"], "abordable au départ : " + nom)
