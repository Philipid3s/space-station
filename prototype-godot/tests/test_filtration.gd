extends CasTest
## Recyclage de l'eau usée. Les règles sont expliquées dans simulation.md.

const REGLAGES: Dictionary = {
	"temps": {"minutes_par_journee": 4.0},
	"reserves": {
		"eau_propre": {"depart": 50.0, "capacite": 80.0},
		"eau_usee": {"depart": 0.0, "capacite": 20.0},
		"oxygene": {"depart": 2.0, "capacite": 5.0}},
	"respiration": {"taux_normal": 21.0, "taux_alerte": 19.5, "taux_minimum": 16.0, "kilos_par_point": 0.1, "oxygene_par_heure": 0.0, "duree_asphyxie": 20.0, "duree_recuperation": 5.0},
	"reacteur": {"niveaux": [{"production": 10.0}], "duree_arret": 5.0, "duree_demarrage": 10.0},
	"groupe_electrogene": {"delai_demarrage": 2.0},
	"filtration": {"niveaux": [
		{"rendement": 0.9, "puissance": 2.0, "prix": 0.0}, {"rendement": 1.0, "puissance": 3.0, "prix": 50.0}]},
	"modules": {"salle": {"puissance": 1.0, "priorite": 1}}}
## Une heure de la station dure ici 10 secondes.
const REGLES: Dictionary = {"litres_par_heure": 10.0, "litres_pour_demarrer": 5.0}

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


func test_en_marche_elle_demande_du_courant_et_s_ameliore() -> void:
	verifier_egal(_s.demande(), 1.0, "au repos, la pièce seule")
	_s.utiliser_eau(10.0, 1.0)
	_passer(1.0)
	verifier_egal(_s.demande(), 3.0, "2 kW de plus en marche")
	_s.ameliorer("filtration")
	_passer(1.0)
	verifier_egal(_s.demande(), 4.0, "la meilleure consomme plus")
	verifier_egal(_filtration.rendement(), 1.0, "et rend plus")
	_s.ameliorer("filtration")
	verifier_egal(_filtration.rendement(), 1.0, "pas de niveau au-delà")
	_passer(15.0)
	verifier_egal(_s.demande(), 1.0, "plus rien une fois l'eau filtrée")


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


## Un joueur actif, avec les vrais réglages : plus la machine est bonne, moins il achète d'eau, et les
## ventes paient largement l'eau perdue.
func test_les_vrais_reglages_recompensent_une_meilleure_machine() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	var pertes: Array[float] = []
	for niveau: int in reglages["filtration"]["niveaux"].size():
		pertes.append(perte_par_jour(niveau))
	verifier(pertes[0] > pertes[1] and pertes[1] > pertes[2], "pertes par jour : %s" % [pertes])
	verifier(reglages["reserves"]["eau_propre"]["depart"] / pertes[0] > 3.0, "plus de trois jours sur la cuve de départ")
	var eau: Dictionary = reglages["commandes"]["articles"]["eau"]
	verifier(pertes[0] * eau["prix"] / eau["quantite"] < 40.0, "l'eau coûte moins de la moitié des gains")
	var total: float = 0.0
	for type: String in PlanStation.types_livres().values():
		total += reglages["modules"][type]["puissance"]
	verifier(total + reglages["filtration"]["niveaux"][-1]["puissance"] + reglages["fondoir"]["puissance"]
		<= reglages["reacteur"]["niveaux"][0]["production"], "le réacteur suffit à la meilleure machine et au fondoir")


## Litres perdus par jour : cinq récoltes, six pâtes et six jus, deux fuites de deux heures par semaine.
func perte_par_jour(niveau: int) -> float:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	var s: Simulation = Simulation.new(reglages, {"t": "technique", "c": "culture"}, {"t": "bas", "c": "haut"})
	for i: int in niveau:
		s.ameliorer("filtration")
	var filtration: Filtration = Filtration.new(reglages["filtration"], s, "t")
	var recettes: Dictionary = reglages["machine_a_pate"]["recettes"]
	var bacs: Dictionary = reglages["culture"]
	var fuites: Dictionary = reglages["fuites"]
	var pas: float = 0.1 / s.heures(1.0)
	var debut: float = s.reserves["eau_propre"]
	var achats: float = 0.0
	for tour: int in 28 * 240:
		s.utiliser_eau(5.0 / 240.0 * bacs["duree_pousse"] * bacs["eau_par_heure"], bacs["eau_rendue"])
		if tour % 40 == 0:
			for nom: String in recettes:
				s.utiliser_eau(recettes[nom]["eau"], reglages["machine_a_pate"]["eau_rendue"])
		if tour % 840 >= 820:
			s.utiliser_eau(0.1 * float(fuites["litres_par_heure"]), fuites["eau_rendue"])
		filtration.avancer(pas)
		if s.reserves["eau_propre"] < 100.0:
			achats += s.ajouter("eau_propre", 100.0)
	return (debut + achats - s.reserves["eau_propre"]) / 28.0
