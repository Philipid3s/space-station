extends CasTest
## Encrassement des machines et gestes d'entretien, avec les vrais réglages. Voir simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres(), PlanStation.depuis_fichiers().niveaux)


func test_une_machine_s_encrasse_puis_se_nettoie() -> void:
	var usure: Usure = Usure.new(_reglages["culture"]["usure"], _s, "Cuve 1", "culture", 3)
	verifier(usure.part == 0.0 and not usure.a_nettoyer() and usure.rendement() == 1.0, "neuve")
	verifier(not usure.nettoyer(1.0), "rien à nettoyer")
	usure.user(119.0)
	verifier_egal(usure.rendement(), 1.0, "jusqu'au seuil, elle travaille aussi bien")
	usure.user(61.0)
	verifier(usure.a_nettoyer() and is_equal_approx(usure.rendement(), 0.7), "au-delà, de moins en moins")
	usure.user(1000.0)
	verifier(usure.bouchee() and is_equal_approx(usure.rendement(), 0.4), "bouchée, elle est au plus bas")
	verifier("Cuve 1 : parois encrassées" in Terminal.alertes_en_cours(_s, _sans_fuite(), {} as Dictionary[String, String]), "les écrans le disent")
	verifier(not usure.nettoyer(3.0) and usure.nettoyage == 0.75, "le geste garde son avancement")
	verifier(usure.nettoyer(1.0) and usure.part == 0.0 and usure.nettoyage == 0.0, "remise à neuf")


func test_une_cuve_sale_pousse_moins_vite() -> void:
	var propre: BacAlgues = BacAlgues.new(_reglages["culture"], _s, "culture")
	var sale: BacAlgues = BacAlgues.new(_reglages["culture"], _s, "culture")
	propre.usure.part = 0.0
	sale.usure.part = 1.0
	for bac: BacAlgues in [propre, sale]:
		bac.avancer(30.0)
	verifier(absf(sale.pousse / propre.pousse - 0.4) < 0.01, "à 40 %% de sa vitesse, ici %.2f" % (sale.pousse / propre.pousse))
	verifier(propre.usure.part > 0.0, "pousser encrasse")


func test_bouchee_la_machine_a_pate_ne_fait_plus_rien() -> void:
	var machine: MachinePate = MachinePate.new(_reglages["machine_a_pate"], _s, "cuisine")
	_s.reserves["algues"] = 10.0
	machine.usure.part = 0.0
	verifier(machine.lancer("jus") and machine.usure.part > 0.0, "chaque plat l'encrasse")
	machine.avancer(60.0)
	machine.retirer()
	machine.usure.part = 1.0
	verifier(machine.manque("jus") == "entretien" and not machine.lancer("jus"), "plus aucun plat, ni pour les clients")
	machine.usure.nettoyer(5.0)
	verifier(machine.lancer("jus"), "débouchée, elle repart")


func test_des_filtres_sales_rendent_moins_d_eau() -> void:
	var filtration: Filtration = Filtration.new(_reglages["filtration"], _s, "technique")
	filtration.usure.part = 0.0
	verifier_egal(filtration.rendement(), 0.5, "neufs")
	filtration.usure.part = 1.0
	verifier_egal(filtration.rendement(), 0.25, "colmatés, la moitié")


func test_refroidissement_bouche_arret_d_urgence() -> void:
	var combustible: Combustible = Combustible.new(_reglages["reacteur"], _s)
	combustible.avancer(1.0)
	verifier(_s.reacteur_actif and combustible.refroidissement.part > 0.15, "le réacteur encrasse son circuit en tournant")
	combustible.refroidissement.part = 1.0
	combustible.avancer(0.1)
	verifier(not _s.reacteur_actif and _s.surchauffe and PupitreTechnique.reacteur(_s) == "SURCHAUFFE", "arrêt d'urgence")
	verifier(not _s.relancer_reacteur() and not _s.reacteur_actif, "il ne repart pas sans purge")
	combustible.refroidissement.nettoyer(6.0)
	combustible.avancer(0.1)
	verifier(_s.relancer_reacteur() and _s.reacteur_actif, "purgé, il repart")


## Julien veut des journées calmes : prévenir longtemps avant, et ne pas tout demander à la fois.
func test_l_entretien_laisse_plusieurs_jours() -> void:
	var regles: Dictionary = _reglages["reacteur"]["usure"]
	# Au pire, sa grille de vapeur est bouchée elle aussi.
	var par_jour: float = 100.0 * 24.0 * (1.0 + float(_reglages["reacteur"]["echappement"]["surcroit"]))
	verifier(float(regles["vie"]) * (1.0 - float(regles["seuil"])) / par_jour > 2.0,
		"même au plus fort, plus de deux jours entre l'avertissement et l'arrêt d'urgence")
	var departs: Array = _reglages["culture"]["usure"]["departs"]
	for i: int in departs.size():
		verifier(departs.count(departs[i]) == 1, "les cuves ne se salissent pas toutes ensemble")


func _sans_fuite() -> Fuites:
	return Fuites.new(_reglages["fuites"], _s, {}, RandomNumberGenerator.new())
