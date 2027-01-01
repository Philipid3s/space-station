extends CasTest
## Vaisseaux, taxe et ventes au réfectoire. Les règles sont expliquées dans simulation.md.

const REGLAGES: Dictionary = {
	"temps": {"minutes_par_journee": 4.0},
	"reserves": {
		"pate": {"depart": 0.0, "capacite": 40.0},
		"jus": {"depart": 0.0, "capacite": 40.0},
		"oxygene": {"depart": 2.0, "capacite": 5.0},
		"argent": {"depart": 0.0}},
	"respiration": {"taux_normal": 21.0, "taux_alerte": 19.5, "taux_minimum": 16.0, "kilos_par_point": 0.1, "oxygene_par_heure": 0.0, "duree_asphyxie": 20.0, "duree_recuperation": 5.0},
	"reacteur": {"niveaux": [{"production": 10.0}], "duree_arret": 5.0, "duree_demarrage": 10.0},
	"groupe_electrogene": {"delai_demarrage": 2.0},
	"modules": {}}
## Une heure de la station dure ici 10 secondes.
const REGLES: Dictionary = {
	"satisfaction": {"rien": 0.0, "machine": 0.6, "armoire": 0.8, "servi": 1.0},
	"taxe": {"depart": 10.0, "pas": 5.0, "minimum": 0.0, "maximum": 20.0},
	"vaisseaux_par_jour": 4.0, "vaisseaux_perdus_par_credit": 0.1, "premier_appel": 1.0,
	"attente_reponse": 2.0, "duree_visite": 3.0, "delai_service": 0.5, "clients_min": 2, "clients_max": 2,
	"prix": {"pate": 4.0, "jus": 5.0}, "noms": ["Un", "Deux"],
	"prix_reglage": {"pas": 1.0, "minimum": 1.0, "maximum": 14.0, "refus_par_credit": 0.15}}

var _s: Simulation = Simulation.new(REGLAGES, {})
var _arrimage: Arrimage = Arrimage.new(REGLES, _s, _hasard())
var _departs: Array[bool] = []


func _hasard() -> RandomNumberGenerator:
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 7
	return hasard


func _passer(secondes: float) -> void:
	for i: int in roundi(secondes * 60.0):
		_arrimage.avancer(1.0 / 60.0)


## Accepte le vaisseau et laisse entrer tous ses clients.
func _accueillir(arrimage: Arrimage = _arrimage) -> bool:
	var fait: bool = arrimage.accepter()
	while arrimage.laisser_entrer():
		pass
	return fait


func test_un_vaisseau_appelle_puis_repart_sans_reponse() -> void:
	_arrimage.parti.connect(func(accepte: bool) -> void: _departs.append(accepte))
	_passer(9.0)
	verifier_egal(_arrimage.etat, Arrimage.Etat.LIBRE, "personne avant le délai")
	verifier(not _arrimage.accepter(), "rien à accepter")
	_passer(2.0)
	verifier_egal(_arrimage.etat, Arrimage.Etat.APPEL, "un vaisseau appelle")
	_passer(20.0)
	verifier_egal(_departs, [false] as Array[bool], "sans réponse, il repart")
	verifier_egal(_s.reserves["argent"], 0.0, "et ne paie rien")


func test_un_vaisseau_refuse_ne_paie_rien() -> void:
	_passer(11.0)
	verifier(_arrimage.refuser(), "refusé")
	verifier_egal(_arrimage.etat, Arrimage.Etat.LIBRE, "il s'en va")
	verifier_egal(_s.reserves["argent"], 0.0, "sans payer")


func test_la_taxe_est_fixee_a_la_demande() -> void:
	_passer(11.0)
	_arrimage.changer_taxe(1.0)
	_arrimage.changer_taxe(1.0)
	verifier_egal(_arrimage.taxe, 20.0, "la taxe monte pour les suivants")
	verifier(_arrimage.accepter(), "accepté")
	verifier_egal(_s.reserves["argent"], 10.0, "il paie celle de sa demande")
	while _arrimage.etat != Arrimage.Etat.LIBRE:
		_passer(1.0)
	while _arrimage.etat != Arrimage.Etat.APPEL:
		_passer(1.0)
	_arrimage.changer_taxe(-1.0)
	_arrimage.accepter()
	verifier_egal(_s.reserves["argent"], 30.0, "le suivant paie la nouvelle, même baissée après son appel")


func test_les_clients_se_servent_et_paient() -> void:
	_s.ajouter("pate", 2.0)
	_s.ajouter("jus", 1.0)
	_passer(11.0)
	verifier(_accueillir(), "accepté")
	verifier_egal(_s.reserves["argent"], 10.0, "la taxe est payée à l'arrimage")
	_passer(6.0)
	verifier_egal(_s.reserves["pate"], 1.0, "un plat à la fois")
	verifier_egal(_s.reserves["argent"], 14.0, "payé 4 crédits")
	_passer(12.0)
	verifier_egal(_s.reserves["argent"], 23.0, "deux pâtes et un jus")
	verifier_egal(_arrimage.envies, ["jus"] as Array[String], "il manque un jus")
	_s.ajouter("jus", 1.0)
	_passer(6.0)
	verifier_egal(_arrimage.ventes, 18.0, "rempli à temps, il se vend")
	verifier_egal(_arrimage.etat, Arrimage.Etat.LIBRE, "servis, ils repartent")


func test_personne_n_achete_avant_d_etre_autorise() -> void:
	_s.ajouter("pate", 5.0)
	_s.ajouter("jus", 5.0)
	_passer(11.0)
	_arrimage.accepter()
	verifier_egal(_arrimage.visiteurs.size(), 2, "deux personnes au portail")
	_passer(20.0)
	verifier_egal(_s.reserves["argent"], 10.0, "au portail, elles n'achètent rien")
	verifier(_arrimage.laisser_entrer(), "la première entre")
	verifier(is_equal_approx(_arrimage.attente, 3.0), "le vaisseau lui laisse une visite entière")
	verifier(_arrimage.refouler(), "la seconde est refusée")
	verifier(not _arrimage.laisser_entrer() and not _arrimage.refouler(), "plus personne")
	_passer(11.0)
	verifier_egal(_arrimage.ventes, 9.0, "seule la première achète")
	verifier_egal(_arrimage.etat, Arrimage.Etat.LIBRE, "puis le vaisseau repart")


func test_si_tous_sont_refuses_le_vaisseau_repart() -> void:
	_passer(11.0)
	_arrimage.accepter()
	while _arrimage.refouler():
		pass
	_passer(0.1)
	verifier_egal(_arrimage.etat, Arrimage.Etat.LIBRE, "il repart")
	verifier_egal(_s.reserves["argent"], 10.0, "la taxe reste payée")


func test_sans_reponse_au_portail_ils_repartent() -> void:
	_passer(11.0)
	_arrimage.accepter()
	_passer(31.0)
	verifier_egal(_arrimage.etat, Arrimage.Etat.LIBRE, "ils n'attendent pas sans fin")
	verifier(_arrimage.visiteurs.is_empty(), "plus personne au portail")


func test_le_prix_est_fixe_a_la_demande() -> void:
	_s.ajouter("pate", 5.0)
	verifier(_arrimage.changer_prix("pate", -1.0), "le joueur baisse le prix")
	_passer(11.0)
	_arrimage.changer_prix("pate", 1.0)
	_accueillir()
	_passer(6.0)
	verifier_egal(_s.reserves["argent"], 13.0, "le client paie le prix de sa demande")


func test_un_prix_haut_fait_renoncer() -> void:
	verifier_egal(_arrimage.preneurs(_arrimage.prix, "jus"), 1.0, "tous achètent au prix normal")
	_arrimage.changer_prix("jus", 1.0)
	verifier(is_equal_approx(_arrimage.preneurs(_arrimage.prix, "jus"), 0.85), "un peu moins un crédit plus haut")
	while _arrimage.changer_prix("jus", 1.0):
		pass
	verifier_egal(_arrimage.prix["jus"], 14.0, "borné")
	verifier_egal(_arrimage.preneurs(_arrimage.prix, "jus"), 0.0, "trop cher, personne n'en veut")
	_passer(11.0)
	_accueillir()
	verifier_egal(_arrimage.envies, ["pate", "pate"] as Array[String], "ils ne veulent que la pâte")


func test_sans_ascenseur_ou_sans_plat_ils_repartent_dehors() -> void:
	_s.ajouter("pate", 5.0)
	_arrimage.acces = false
	_passer(11.0)
	_accueillir()
	_passer(31.0)
	verifier_egal(_arrimage.etat, Arrimage.Etat.LIBRE, "ils n'attendent pas sans fin")
	verifier_egal(_s.reserves["argent"], 10.0, "seule la taxe est payée")
	verifier_egal(_s.reserves["pate"], 5.0, "rien n'est pris")


func test_la_taxe_change_le_nombre_de_vaisseaux() -> void:
	verifier(is_equal_approx(_arrimage.frequence(), 3.0), "trois par jour à 10 crédits")
	for i: int in 5:
		_arrimage.changer_taxe(1.0)
	verifier_egal(_arrimage.taxe, 20.0, "bornée en haut")
	verifier(is_equal_approx(_arrimage.frequence(), 2.0), "moins de monde")
	for i: int in 9:
		_arrimage.changer_taxe(-1.0)
	verifier_egal(_arrimage.taxe, 0.0, "bornée en bas")


## Avec les vrais réglages, un joueur qui accepte tout et garde l'armoire pleine gagne sa vie. Il lui faut
## une heure et demie de la station, presque une minute, pour descendre du bureau au portail.
func test_les_vrais_reglages_sont_rentables() -> void:
	var reglages: Dictionary = Reglages.charger("res://data/simulation.json")
	var gains: Dictionary[float, float] = {}
	for taxe: float in [0.0, 10.0, 30.0]:
		var s: Simulation = Simulation.new(reglages, {})
		var arrimage: Arrimage = Arrimage.new(reglages["arrimage"], s, _hasard())
		verifier(float(reglages["arrimage"]["taxe"]["maximum"]) >= taxe, "taxe possible")
		arrimage.taxe = taxe
		var depart: float = s.reserves["argent"]
		var pas: float = 0.1 / s.heures(1.0)
		for tour: int in 60 * 240:
			s.reserves["pate"] = 10.0
			s.reserves["jus"] = 10.0
			arrimage.accepter()
			if arrimage.attente < float(reglages["arrimage"]["duree_visite"]) - 1.5:
				while arrimage.laisser_entrer():
					pass
			arrimage.avancer(pas)
		gains[taxe] = (s.reserves["argent"] - depart) / 60.0
	verifier(gains[10.0] > 60.0 and gains[10.0] < 110.0, "60 à 110 crédits par jour, ici %.0f" % gains[10.0])
	verifier(gains[10.0] > gains[0.0] and gains[10.0] > gains[30.0],
		"une taxe moyenne rapporte plus : %.0f, %.0f et %.0f" % [gains[0.0], gains[10.0], gains[30.0]])


func test_le_prix_et_la_proprete_changent_l_avis_des_clients() -> void:
	var regles: Dictionary = REGLES.duplicate()
	regles["deception_par_credit"] = 0.1
	for cas: Array in [[0.0, 1.0, 0.8, 0], [2.0, 1.0, 0.6, 1], [-1.0, 1.0, 0.9, 0], [0.0, 0.5, 0.4, 0]]:
		var arrimage: Arrimage = Arrimage.new(regles, _s, _hasard())
		_s.ajouter("pate", 1.0)
		arrimage.accueil = func() -> float: return cas[1]
		arrimage.prix_dus["pate"] = 4.0 + float(cas[0])
		var client: Visiteur = Visiteur.au_hasard(Reglages.charger("res://data/visiteurs.json"), 1)
		client.envies.assign(["pate"])
		arrimage.servir(client)
		verifier(is_equal_approx(arrimage.satisfaction(), cas[2]), "prix %+d, accueil %.1f : attendu %.1f, obtenu %.2f" % [cas[0], cas[1], cas[2], arrimage.satisfaction()])
		verifier_egal(arrimage.reproches.size(), cas[3], "ce qu'il reproche")


func test_le_radar_montre_le_vaisseau_qui_appelle() -> void:
	var radar: RadarVue = RadarVue.new()
	radar.relier(_arrimage)
	verifier(not radar.voit_un_vaisseau(), "l'espace est vide")
	_passer(11.0)
	verifier(radar.voit_un_vaisseau() and radar.place_voulue().length() > 0.6, "il appelle : un écho au bord")
	_accueillir()
	verifier(radar.voit_un_vaisseau() and radar.place_voulue().length() < 0.3, "à quai : un écho au centre")
	while _arrimage.etat != Arrimage.Etat.LIBRE:
		_passer(1.0)
	verifier(not radar.voit_un_vaisseau(), "reparti, l'écran se vide")
	radar.free()


func test_une_belle_vue_plait_aux_clients() -> void:
	var avis: Dictionary = Reglages.charger("res://data/simulation.json")["lavage"]["avis"]
	verifier(Lavage.note_d_accueil(avis, 1.0, true) > Lavage.note_d_accueil(avis, 1.0, false), "l'observatoire fait plaisir")
	verifier(Lavage.note_d_accueil(avis, 0.2, true) < 1.0, "il ne fait pas oublier la saleté")
