extends CasTest
## Les règles vérifiées ici sont expliquées dans simulation.md.

const REGLAGES: Dictionary = {
	"temps": {"minutes_par_journee": 4.0},
	"reserves": {"eau_propre": {"depart": 50.0, "capacite": 80.0}, "eau_usee": {"depart": 0.0, "capacite": 20.0},
		"oxygene": {"depart": 2.0, "capacite": 5.0}},
	"respiration": {"taux_normal": 21.0, "taux_alerte": 19.5, "taux_minimum": 16.0, "kilos_par_point": 0.1, "oxygene_par_heure": 0.0, "duree_asphyxie": 20.0, "duree_recuperation": 5.0},
	"reacteur": {"niveaux": [{"production": 10.0}], "duree_arret": 5.0, "duree_demarrage": 10.0},
	"groupe_electrogene": {"delai_demarrage": 2.0},
	"modules": {"salle": {"puissance": 1.0, "priorite": 1}}}
## Une heure de la station dure ici 10 secondes.
const REGLES: Dictionary = {"premiere_min": 0.5, "premiere_max": 0.8, "attente_min": 2.0, "attente_max": 3.0,
	"litres_par_heure": 20.0, "eau_rendue": 0.5, "duree_soudure": 4.0}

var _s: Simulation = Simulation.new(REGLAGES, {"a": "salle", "b": "salle", "c": "salle"},
	{"a": "bas", "b": "haut", "c": "haut"})
var _fuites: Fuites = _neuves(["a", "b", "c"], 1)


func _neuves(pieces: Array[String], graine: int, raccords: int = 1) -> Fuites:
	var points: Dictionary[String, int] = {}
	for piece: String in pieces:
		points[piece] = raccords
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = graine
	return Fuites.new(REGLES, _s, points, hasard)


func _passer(secondes: float) -> void:
	for i: int in roundi(secondes * 60.0):
		_fuites.avancer(1.0 / 60.0)


func test_une_fuite_arrive_et_vide_la_reserve() -> void:
	_passer(4.9)
	verifier_egal(_fuites.piece, "", "rien avant le délai")
	_passer(3.2)
	verifier(_fuites.piece != "" and _fuites.coule(), "une fuite coule")
	var avant: float = _s.reserves["eau_propre"]
	_passer(5.0)
	verifier(absf(avant - _s.reserves["eau_propre"] - 10.0) < 0.01, "20 L par heure")
	_passer(60.0)
	verifier_egal(_s.reserves["eau_propre"], 0.0, "négligée, elle vide tout")
	verifier(not _fuites.coule(), "puis il n'y a plus rien à couler")


func test_il_faut_fermer_la_vanne_avant_de_souder() -> void:
	_fuites.declencher("b")
	verifier(not _fuites.souder(1.0), "pas de soudure sous l'eau")
	_s.fermer_vanne("bas")
	verifier(not _fuites.souder(1.0), "la vanne d'un autre étage ne suffit pas")
	_s.fermer_vanne("haut")
	_passer(5.0)
	verifier_egal(_s.reserves["eau_propre"], 50.0, "vanne fermée, l'eau ne se perd plus")
	verifier(_fuites.souder(2.0) and _fuites.soudure == 0.5, "la soudure avance")
	verifier_egal(_fuites.piece, "b", "pas encore réparée")
	_s.ouvrir_vanne("haut")
	verifier(_fuites.coule(), "rouvrir trop tôt fait couler de nouveau")
	_s.fermer_vanne("haut")
	_fuites.souder(2.0)
	verifier_egal(_fuites.piece, "", "réparée")
	_s.ouvrir_vanne("haut")
	verifier(not _fuites.coule(), "l'eau revient sans fuir")
	verifier(_fuites.attente >= 2.0 and _fuites.attente <= 3.0, "la prochaine viendra plus tard")


func test_une_fuite_n_arrive_que_la_ou_l_eau_arrive() -> void:
	_s.fermer_vanne("haut")
	for graine: int in 20:
		_s.ajouter("eau_propre", 80.0)
		_fuites = _neuves(["a", "b", "c"], graine)
		_passer(9.0)
		verifier_egal(_fuites.piece, "a", "seule pièce qui a de l'eau")
	_s.fermer_vanne("bas")
	_fuites = _neuves(["a", "b", "c"], 1)
	_passer(20.0)
	verifier_egal(_fuites.piece, "", "tout fermé, aucune fuite")
	_s.ouvrir_vanne("bas")
	_passer(0.1)
	verifier_egal(_fuites.piece, "a", "elle attendait l'eau")


func test_pas_deux_fois_de_suite_au_meme_endroit() -> void:
	for graine: int in 20:
		_s.ajouter("eau_propre", 80.0)
		_fuites = _neuves(["a", "b", "c"], graine)
		_fuites.declencher("c")
		_s.fermer_vanne("haut")
		_fuites.souder(4.0)
		_s.ouvrir_vanne("haut")
		_passer(31.0)
		verifier(_fuites.piece in ["a", "b"], "ailleurs que dans c")


func test_tous_les_raccords_d_une_piece_peuvent_fuir() -> void:
	var vus: Dictionary[int, bool] = {}
	for graine: int in 40:
		_s.ajouter("eau_propre", 80.0)
		_fuites = _neuves(["a"], graine, 3)
		_passer(9.0)
		vus[_fuites.point] = true
	vus.sort()
	verifier_egal(vus.keys(), [0, 1, 2], "les trois raccords, et aucun autre")


func test_les_vrais_reglages_laissent_le_temps_de_reagir() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	var regles: Dictionary = reglages["fuites"]
	var secondes_par_heure: float = float(reglages["temps"]["minutes_par_journee"]) * 60.0 / 24.0
	var par_seconde: float = float(regles["litres_par_heure"]) / secondes_par_heure
	verifier(reglages["reserves"]["eau_propre"]["depart"] / par_seconde > 180.0, "plus de trois minutes avant de tout perdre")


func test_une_a_deux_fuites_par_semaine() -> void:
	var regles: Dictionary = Reglages.charger("res://data/simulation.json")["fuites"]
	var semaine: float = 7.0 * 24.0
	verifier(semaine / float(regles["attente_max"]) >= 1.0, "au moins une")
	verifier(semaine / float(regles["attente_min"]) <= 2.0, "au plus deux")
	verifier(regles["premiere_min"] >= 24.0, "aucune le premier jour")
