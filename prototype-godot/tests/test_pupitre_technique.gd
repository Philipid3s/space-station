extends CasTest
## Poste de commande du local technique, avec les vrais réglages. Voir simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _plan: PlanStation = PlanStation.depuis_fichiers()
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres(), _plan.niveaux)
var _electrolyseur: Electrolyseur = Electrolyseur.new(_reglages["electrolyseur"], _s, "technique")
var _diffuseur: Diffuseur = Diffuseur.new(_reglages["diffuseur"], _s, "technique")
var _fondoir: Fondoir = Fondoir.new(_reglages["fondoir"], _s, "technique")
var _filtration: Filtration = Filtration.new(_reglages["filtration"], _s, "technique")
var _fuites: Fuites = Fuites.new(_reglages["fuites"], _s, {"cuisine": 1}, RandomNumberGenerator.new())
var _poste: PupitreTechnique = PupitreTechnique.new(_s, _fuites, _plan, _electrolyseur, _diffuseur, _fondoir, _filtration)


## Choisit la ligne de cette action et la valide.
func _faire(action: String) -> bool:
	for i: int in 20:
		if _poste.lignes()[_poste.rang()]["action"] == action:
			return _poste.valider()
		_poste.choisir(1)
	verifier(false, "action absente : " + action)
	return false


func _valeur(titre: String) -> String:
	for ligne: Dictionary in _poste.lignes():
		if ligne["titre"] == titre:
			return ligne["valeur"]
	return ""


func test_les_moniteurs_montrent_l_essentiel() -> void:
	var noms: Dictionary[String, String] = {"cuisine": "Réfectoire"}
	var courant: Moniteur = Moniteur.new(Moniteur.ELECTRICITE, _s, _fuites, noms)
	var eau: Moniteur = Moniteur.new(Moniteur.EAU, _s, _fuites, noms)
	for moniteur: Moniteur in [courant, eau]:
		verifier_egal(moniteur.lignes().size(), 4, moniteur.titre)
		verifier(not moniteur.lignes().any(func(l: Dictionary) -> bool: return l["grave"]), "rien d'inquiétant au départ")
	_s.couper_reacteur()
	_s.prelever("eau_propre", 150.0)
	_s.taux_oxygene = 18.0
	verifier(courant.lignes()[0]["grave"], "réacteur arrêté, en rouge")
	verifier(eau.lignes()[0]["grave"] and eau.lignes()[2]["grave"], "eau basse et taux bas, en rouge")
	verifier(is_equal_approx(eau.lignes()[0]["part"], 0.125), "la barre suit la réserve")


func test_le_moniteur_des_cultures_suit_sa_rangee() -> void:
	var noms: Dictionary[String, String] = {}
	var moniteur: Moniteur = Moniteur.new(Moniteur.CULTURES, _s, _fuites, noms)
	var pousses: Array[float] = [0.0, 0.42, 1.0]
	var cuves: Dictionary[int, BacAlgues] = {}
	for i: int in 3:
		cuves[i + 4] = BacAlgues.new(_reglages["culture"], _s, "culture", pousses[i])
	moniteur.suivre(cuves)
	verifier_egal(moniteur.titre, "CUVES 4 À 6", "le titre dit lesquelles")
	verifier_egal(moniteur.lignes()[1]["valeur"], "42 %", "la pousse")
	verifier(is_equal_approx(moniteur.lignes()[1]["part"], 0.42), "et sa barre")
	verifier_egal(moniteur.lignes()[2]["valeur"], "À RÉCOLTER", "une cuve mûre")
	_s.prelever("eau_propre", _s.reserves["eau_propre"])
	verifier(moniteur.lignes()[0]["grave"] and moniteur.lignes()[0]["valeur"] == "PAS D'EAU", "sans eau, en rouge")
	verifier(not moniteur.lignes()[2]["grave"], "mûre, elle n'a plus besoin d'eau")


func test_le_moniteur_d_arrimage_nomme_le_vaisseau() -> void:
	var arrimage: Arrimage = Arrimage.new(_reglages["arrimage"], _s, RandomNumberGenerator.new())
	var noms: Dictionary[String, String] = {}
	var moniteur: Moniteur = Moniteur.new(Moniteur.ARRIMAGE, _s, _fuites, noms, arrimage)
	verifier_egal(moniteur.lignes()[0]["valeur"], "aucun", "personne au départ")
	arrimage.attente = 0.0
	arrimage.avancer(0.01)
	verifier_egal(moniteur.lignes()[0]["titre"], "Vaisseau en approche", "il n'est pas encore amarré")
	verifier(moniteur.lignes()[1]["grave"], "sa demande attire l'œil")
	arrimage.accepter()
	verifier_egal(moniteur.lignes()[0]["titre"], "Vaisseau amarré", "accepté, il est à quai")
	verifier_egal(moniteur.lignes()[0]["valeur"], arrimage.vaisseau, "avec son nom")


func test_le_petit_ecran_reunit_toutes_les_alertes() -> void:
	var arrimage: Arrimage = Arrimage.new(_reglages["arrimage"], _s, RandomNumberGenerator.new())
	var noms: Dictionary[String, String] = {"culture": "Culture"}
	var moniteur: Moniteur = Moniteur.new(Moniteur.ALERTES, _s, _fuites, noms, arrimage)
	var textes: Callable = func(grave: bool) -> Array:
		return moniteur.lignes().filter(func(l: Dictionary) -> bool: return l["grave"] == grave).map(
			func(l: Dictionary) -> String: return l["titre"])
	_s.ajouter("algues", 3.0)
	verifier(moniteur.lignes().is_empty(), "rien à signaler")
	_s.prelever("algues", 1.0)
	verifier_egal(textes.call(false), ["Peu d'algues"], "stock bas, sans danger")
	_s.prelever("algues", 3.0)
	verifier_egal(textes.call(false), ["Plus d'algues"], "vide ; la pâte et le jus, qu'on en tire, n'ont pas d'alerte")
	arrimage.attente = 0.0
	arrimage.avancer(0.01)
	verifier_egal(textes.call(false)[0], "Demande d'arrimage", "un vaisseau attend une réponse")
	arrimage.refuser()
	verifier(not "Demande d'arrimage" in textes.call(false), "il l'a eue")
	verifier(textes.call(true).is_empty(), "toujours aucun danger")
	_s.regler_machine("technique", "essai", 1000.0)
	verifier_egal(textes.call(true), ["Manque de courant"], "trop de courant demandé")
	_s.regler_machine("technique", "essai", 0.0)
	_s.prelever("eau_propre", 1000.0)
	_fuites.piece = "culture"
	verifier_egal(textes.call(true), ["Fuite : Culture", "Eau basse"], "les dangers en premier")
	verifier(moniteur.lignes()[0]["grave"], "en haut de l'écran")
	_fuites.piece = ""


func test_il_arrete_et_relance_le_reacteur() -> void:
	verifier(_faire("reacteur") and not _s.reacteur_actif, "arrêté")
	verifier_egal(_valeur("Réacteur"), "À L'ARRÊT", "l'écran le dit")
	verifier(_faire("reacteur") and _s.reacteur_actif, "relancé")


func test_il_coupe_un_etage() -> void:
	verifier(_faire("etage:haut"), "coupé")
	verifier(not _s.est_alimente("cuisine") and _s.est_alimente("bureau"), "seulement le niveau 1")
	verifier_egal(_valeur("Courant du niveau 1"), "COUPÉ", "l'écran le dit")
	verifier(_faire("etage:haut") and _s.est_alimente("cuisine"), "rétabli")


func test_il_commande_chaque_machine() -> void:
	_poste.changer(1)
	verifier_egal(_poste.titre(), "MACHINES", "deuxième page")
	verifier(_faire("machine:diffuseur") and _diffuseur.etat() == Diffuseur.Etat.ARRETE, "diffuseur")
	_s.ajouter("glace", 50.0)
	verifier(_faire("machine:fondoir") and _fondoir.etat() == Fondoir.Etat.ARRETE, "fondoir")
	_fondoir.avancer(10.0)
	verifier_egal(_s.reserves["glace"], 50.0, "la glace ne fond plus")
	_s.ajouter("eau_usee", 50.0)
	verifier(_faire("machine:filtration") and _filtration.etat() == Filtration.Etat.ARRETE, "filtration")
	_filtration.avancer(10.0)
	verifier_egal(_s.reserves["eau_usee"], 50.0, "l'eau usée attend")
	verifier(_faire("machine:filtration"), "remise en service")
	_filtration.avancer(1.0)
	verifier(_s.reserves["eau_usee"] < 50.0, "elle recycle de nouveau")
	verifier(_faire("machine:electrolyseur") and _electrolyseur.actif, "électrolyseur")


func test_il_dit_pourquoi_une_machine_ne_demarre_pas() -> void:
	_poste.changer(1)
	_s.ajouter("oxygene", 100.0)
	verifier(not _faire("machine:electrolyseur") and _poste.message.contains("plein"), "réservoir plein")
	_s.couper_module("technique")
	verifier(not _faire("machine:electrolyseur") and _poste.message.contains("courant"), "pas de courant")


func test_il_ferme_l_eau_et_coupe_les_modules() -> void:
	_poste.changer(2)
	verifier(_faire("vanne:sommet") and not _s.vanne_ouverte("sommet"), "eau du niveau 2 fermée")
	verifier(_faire("vanne:sommet") and _s.vanne_ouverte("sommet"), "puis rouverte")
	_poste.changer(1)
	verifier_egal(_poste.lignes().size(), _s.pieces().size(), "une ligne par module")
	verifier(_faire("module:chambre") and _s.module_coupe("chambre"), "chambre coupée")
	_poste.changer(1)
	verifier_egal(_poste.lignes().size(), _s.usures.size(), "une ligne par machine qui s'use")
	verifier(not _poste.valider(), "l'entretien se fait à la main")
	_poste.changer(1)
	verifier_egal(_poste.titre(), "ÉNERGIE", "les pages tournent en boucle")
