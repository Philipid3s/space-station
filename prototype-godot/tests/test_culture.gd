extends CasTest
## Bacs d'algues, machine à pâte et objet porté. Les règles sont expliquées dans simulation.md.

const REGLAGES: Dictionary = {
	"temps": {"minutes_par_journee": 4.0},
	"reserves": {
		"eau_propre": {"depart": 50.0, "capacite": 80.0},
		"eau_usee": {"depart": 0.0, "capacite": 20.0},
		"oxygene": {"depart": 2.0, "capacite": 5.0},
		"algues": {"depart": 0.0, "capacite": 5.0}},
	"respiration": {"taux_normal": 21.0, "taux_alerte": 19.5, "taux_minimum": 16.0, "kilos_par_point": 0.1, "oxygene_par_heure": 0.0, "duree_asphyxie": 20.0, "duree_recuperation": 5.0},
	"reacteur": {"niveaux": [{"production": 10.0}], "duree_arret": 5.0, "duree_demarrage": 10.0},
	"groupe_electrogene": {"delai_demarrage": 2.0},
	"modules": {"salle": {"puissance": 2.0, "priorite": 1}}}
const BAC: Dictionary = {"duree_pousse": 2.0, "eau_par_heure": 3.0, "eau_rendue": 0.5, "oxygene_par_heure": 0.5, "recolte": 2.0}
const MACHINE: Dictionary = {"eau_rendue": 0.5, "recettes": {
	"pate": {"algues": 1.0, "eau": 1.5, "duree": 4.0},
	"jus": {"algues": 0.5, "eau": 4.0, "duree": 2.0}}}

var _s: Simulation = Simulation.new(REGLAGES, {"salle": "salle"}, {"salle": "haut"})
var _bac: BacAlgues = BacAlgues.new(BAC, _s, "salle")
var _machine: MachinePate = MachinePate.new(MACHINE, _s, "salle")


func _passer(secondes: float) -> void:
	for i: int in roundi(secondes * 60.0):
		_bac.avancer(1.0 / 60.0)
		_machine.avancer(1.0 / 60.0)


func _proche(a: float, b: float) -> bool:
	return absf(a - b) < 0.01


func test_un_bac_pousse_boit_et_rejette_de_l_oxygene() -> void:
	_passer(10.0)
	verifier(_proche(_bac.pousse, 0.5), "à moitié après une heure sur deux")
	verifier(not _bac.recolter(), "pas encore mûr")
	_passer(15.0)
	verifier_egal(_bac.etat(), BacAlgues.Etat.MUR, "mûr")
	verifier(_proche(_s.reserves["eau_propre"], 44.0), "6 L bus, et plus rien une fois mûr")
	verifier(_proche(_s.reserves["eau_usee"], 3.0), "la moitié revient en eau usée")
	verifier(_proche(_s.reserves["oxygene"], 3.0), "1 kg d'oxygène rejeté")
	verifier(_bac.recolter() and _bac.pousse == 0.0, "la récolte vide le bac")
	verifier(not _bac.recolter(), "une seule récolte")


func test_fermer_la_vanne_arrete_la_pousse() -> void:
	_passer(5.0)
	_s.fermer_vanne("haut")
	_passer(10.0)
	verifier_egal(_bac.etat(), BacAlgues.Etat.SANS_EAU, "sans eau")
	verifier(_proche(_bac.pousse, 0.25), "la pousse attend, sans rien perdre")
	verifier(_proche(_s.reserves["eau_propre"], 48.5), "l'eau n'est plus bue")
	_s.ouvrir_vanne("haut")
	_passer(5.0)
	verifier(_proche(_bac.pousse, 0.5), "elle reprend avec l'eau")


func test_couper_l_etage_arrete_la_pousse() -> void:
	_s.couper_etage("haut")
	_passer(5.0)
	verifier_egal(_bac.etat(), BacAlgues.Etat.SANS_COURANT, "sans courant")
	verifier_egal(_bac.pousse, 0.0, "rien ne pousse")


func test_une_reserve_vide_arrete_la_pousse() -> void:
	_s.prelever("eau_propre", 47.0)
	_passer(20.0)
	verifier_egal(_bac.etat(), BacAlgues.Etat.SANS_EAU, "plus d'eau")
	verifier(_proche(_bac.pousse, 0.5), "3 L font la moitié de la pousse")


func test_la_machine_fait_une_portion() -> void:
	verifier_egal(_machine.manque("pate"), "algues", "vide au départ")
	verifier(not _machine.lancer("pate"), "elle ne démarre pas à vide")
	verifier_egal(_machine.verser(2.0), 2.0, "une récolte versée")
	verifier(_machine.lancer("pate"), "elle démarre")
	verifier(_proche(_s.reserves["algues"], 1.0) and _proche(_s.reserves["eau_propre"], 48.5), "ingrédients pris")
	verifier(not _machine.lancer("jus"), "une seule préparation à la fois")
	_machine.avancer(3.9)
	verifier_egal(_machine.retirer(), "", "pas encore prête")
	_machine.avancer(0.2)
	verifier_egal(_machine.etat(), MachinePate.Etat.PLAT_PRET, "portion prête")
	verifier(not _machine.lancer("pate"), "le plateau est occupé")
	verifier_egal(_machine.retirer(), "pate", "une portion de pâte")
	verifier_egal(_machine.retirer(), "", "une seule à prendre")
	verifier(_machine.lancer("pate"), "une récolte fait deux portions")


func test_la_machine_fait_aussi_du_jus() -> void:
	_machine.verser(0.5)
	verifier_egal(_machine.manque("pate"), "algues", "pas assez d'algues pour une pâte")
	verifier(_machine.lancer("jus"), "mais assez pour un jus")
	verifier(_proche(_s.reserves["algues"], 0.0) and _proche(_s.reserves["eau_propre"], 46.0), "peu d'algues, beaucoup d'eau")
	_machine.avancer(2.0)
	verifier_egal(_machine.retirer(), "jus", "un verre de jus")
	_machine.verser(2.0)
	_s.prelever("eau_propre", 44.0)
	verifier_egal(_machine.manque("jus"), "eau", "pas assez d'eau pour un jus")
	verifier_egal(_machine.manque("pate"), "", "mais assez pour une pâte")


func test_la_machine_s_arrete_sans_courant_ni_eau() -> void:
	_machine.verser(9.0)
	verifier_egal(_s.reserves["algues"], 5.0, "le surplus est perdu")
	_s.fermer_vanne("haut")
	verifier_egal(_machine.manque("pate"), "eau", "vanne fermée")
	_s.ouvrir_vanne("haut")
	_machine.lancer("pate")
	_machine.avancer(2.0)
	_s.couper_etage("haut")
	_machine.avancer(10.0)
	verifier_egal(_machine.etat(), MachinePate.Etat.SANS_COURANT, "arrêtée en cours de route")
	_s.retablir_etage("haut")
	verifier_egal(_machine.avancement, 0.5, "la portion a attendu")
	_machine.avancer(2.0)
	verifier_egal(_machine.retirer(), "pate", "puis se termine")


func test_le_joueur_porte_un_seul_objet() -> void:
	var mains: Mains = Mains.new()
	verifier(mains.libres() and mains.prendre(Mains.ALGUES), "mains libres au départ")
	verifier(not mains.prendre(Mains.PATE), "un seul objet")
	verifier(not mains.deposer(Mains.PATE), "on ne pose que ce qu'on porte")
	verifier(mains.deposer(Mains.ALGUES) and mains.libres(), "mains libres après")


func test_les_vrais_reglages_laissent_faire_une_portion_des_le_debut() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	var bacs: Array = reglages["culture"]["pousse_depart"]
	verifier(bacs.max() >= 1.0, "un bac est mûr au départ")
	for recette: String in reglages["machine_a_pate"]["recettes"]:
		verifier(reglages["culture"]["recolte"] >= reglages["machine_a_pate"]["recettes"][recette]["algues"],
			"une récolte suffit pour : " + recette)
		verifier(reglages["reserves"].has(recette), "une réserve pour : " + recette)
	var air: float = bacs.size() * float(reglages["culture"]["oxygene_par_heure"])
	verifier(air < reglages["respiration"]["oxygene_par_heure"], "les algues aident, mais ne suffisent pas à respirer")
