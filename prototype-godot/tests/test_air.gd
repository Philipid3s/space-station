extends CasTest
## Air de la station, réservoir d'oxygène et diffuseur, avec les vrais réglages. Voir simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres())
var _diffuseur: Diffuseur = Diffuseur.new(_reglages["diffuseur"], _s, "technique")


## Fait passer des heures de la station, par pas de six minutes.
func _passer(heures: float) -> void:
	var pas: float = 0.1 / _s.heures(1.0)
	for i: int in roundi(heures * 10.0):
		_s.avancer(pas)
		_diffuseur.avancer(pas)


func test_le_diffuseur_garde_l_air_a_21_pour_cent() -> void:
	verifier_egal(_s.taux_oxygene, 21.0, "au départ")
	var stock: float = _s.reserves["oxygene"]
	_passer(10.0)
	verifier(is_equal_approx(_s.taux_oxygene, 21.0), "dix heures plus tard, ici %.2f" % _s.taux_oxygene)
	verifier(absf(stock - 0.35 - _s.reserves["oxygene"]) < 0.001, "il prend au réservoir ce que le joueur respire")


func test_sans_courant_le_taux_baisse_puis_remonte_seul() -> void:
	_s.couper_module("technique")
	var stock: float = _s.reserves["oxygene"]
	_passer(8.0)
	verifier_egal(_diffuseur.etat(), Diffuseur.Etat.SANS_COURANT, "arrêté")
	verifier_egal(_s.reserves["oxygene"], stock, "le réservoir ne bouge plus")
	verifier(_s.taux_oxygene < _s.taux_alerte() and _s.air_respirable(), "bas, mais respirable : %.1f" % _s.taux_oxygene)
	verifier(Annonces.alertes(_s).has("taux"), "la station prévient")
	_s.retablir_module("technique")
	_passer(3.0)
	verifier(is_equal_approx(_s.taux_oxygene, 21.0), "le courant revenu, il refait l'air seul")
	verifier(not Annonces.alertes(_s).has("taux"), "fin de l'alerte")


func test_le_manque_d_oxygene_se_ressent_peu_a_peu() -> void:
	verifier_egal(_s.vertige(), 0.0, "rien à 21 %")
	_s.taux_oxygene = _s.taux_alerte()
	verifier_egal(_s.vertige(), 0.0, "rien jusqu'à l'alerte")
	_s.taux_oxygene = 17.75
	verifier(is_equal_approx(_s.vertige(), 0.5), "à moitié entre l'alerte et le minimum")
	_s.taux_oxygene = 10.0
	verifier_egal(_s.vertige(), 1.0, "au plus fort sous le minimum")


func test_il_ne_remonte_pas_l_air_d_un_coup() -> void:
	_diffuseur.basculer()
	_passer(12.0)
	verifier_egal(_diffuseur.etat(), Diffuseur.Etat.ARRETE, "arrêté à la main")
	var bas: float = _s.taux_oxygene
	_diffuseur.basculer()
	_passer(0.5)
	verifier(_s.taux_oxygene > bas + 0.5 and _s.taux_oxygene < 20.9, "il remonte peu à peu : %.1f" % _s.taux_oxygene)


func test_reservoir_vide_l_air_finit_irrespirable() -> void:
	_s.prelever("oxygene", 100.0)
	_passer(0.2)
	verifier_egal(_diffuseur.etat(), Diffuseur.Etat.RESERVOIR_VIDE, "plus rien à diffuser")
	_passer(15.0)
	verifier(_s.air_respirable(), "il reste l'air de la station")
	_passer(10.0)
	verifier(not _s.air_respirable() and Annonces.alertes(_s).has("air"), "puis il ne suffit plus")


func test_l_oxygene_des_algues_va_d_abord_dans_l_air() -> void:
	_s.couper_module("technique")
	_passer(10.0)
	var stock: float = _s.reserves["oxygene"]
	var bas: float = _s.taux_oxygene
	_s.rejeter_oxygene(0.07)
	verifier(_s.taux_oxygene > bas and _s.reserves["oxygene"] == stock, "dans l'air")
	_s.rejeter_oxygene(1.0)
	verifier(is_equal_approx(_s.taux_oxygene, 21.0) and _s.reserves["oxygene"] > stock, "le surplus dans le réservoir")


func test_l_ecran_garde_les_dernieres_heures() -> void:
	var suivi: SuiviAir = SuiviAir.new({"duree": 4.0, "pas": 0.5}, _s)
	verifier_egal(suivi.taux().size(), 2, "le premier relevé et maintenant")
	_s.taux_oxygene = 18.0
	suivi.avancer(1.0)
	var courbe: PackedVector2Array = suivi.taux()
	verifier_egal(courbe[0], Vector2(1.0, 21.0), "21 % il y a une heure")
	verifier_egal(courbe[-1], Vector2(0.0, 18.0), "18 % maintenant")
	verifier_egal(floori(suivi.stock()[-1].y), 45, "l'oxygène stocké, en heures d'air")
	for i: int in 40:
		suivi.avancer(0.25)
	verifier(suivi.taux()[0].x <= 4.0 and suivi.taux()[0].x > 3.0, "rien de plus vieux que quatre heures")
