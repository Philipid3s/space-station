extends CasTest
## Les écrans de suivi du bureau, avec les vrais réglages. Voir simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres())
var _arrimage: Arrimage = Arrimage.new(_reglages["arrimage"], _s, RandomNumberGenerator.new())
var _noms: Dictionary[String, String] = {}


func _suivre(sujet: String) -> Suivi:
	for id: String in _s.pieces():
		_noms[id] = id
	return Suivi.new(sujet, _s, _noms, _arrimage)


func _ligne(suivi: Suivi, titre: String) -> Dictionary:
	for ligne: Dictionary in suivi.lignes():
		if ligne["titre"] == titre:
			return ligne
	verifier(false, "la ligne %s existe" % titre)
	return {"titre": "", "valeur": "", "grave": false, "part": -1.0}


func test_une_jauge_passe_au_rouge_quand_la_reserve_est_basse() -> void:
	var eau: Suivi = _suivre("eau_propre")
	verifier(eau.est_une_jauge(), "un gros chiffre")
	verifier_egal(eau.titre(), "EAU PROPRE", "son titre")
	verifier_egal(eau.lignes()[0], {"titre": "200 sur 400 L", "valeur": "50 %", "grave": false, "part": 0.5}, "à moitié pleine")
	_s.prelever("eau_propre", 160.0)
	verifier(eau.lignes()[0]["grave"] and eau.lignes()[0]["valeur"] == "10 %", "presque vide")
	verifier(String(_suivre("oxygene").lignes()[0]["titre"]).ends_with("h d'air"), "l'oxygène se compte en heures")


func test_la_jauge_du_courant_ne_depasse_pas_cent() -> void:
	var courant: Suivi = _suivre("courant")
	verifier(not courant.lignes()[0]["grave"], "au départ, le réacteur suffit")
	_s.regler_machine("technique", "essai", 1000.0)
	verifier(courant.lignes()[0]["grave"] and courant.lignes()[0]["part"] == 1.0, "trop demandé : barre pleine, en rouge")


func test_les_listes_du_bureau() -> void:
	verifier_egal(_ligne(_suivre("ressources"), "Glace")["valeur"], "0,0 kg", "une réserve")
	verifier_egal(_ligne(_suivre("ressources"), "Argent")["part"], -1.0, "l'argent n'a pas de barre")
	_s.couper_module("culture")
	var modules: Suivi = _suivre("modules")
	verifier(_ligne(modules, "culture")["grave"] and _ligne(modules, "culture")["valeur"] == "ÉTEINT", "une pièce sans courant, en rouge")
	verifier(not _ligne(modules, "bureau")["grave"], "les autres non")


func test_l_arrimage_suit_le_vaisseau() -> void:
	var quai: Suivi = _suivre("arrimage")
	verifier_egal(_ligne(quai, "Vaisseau")["valeur"], "aucun", "personne au départ")
	_arrimage.attente = 0.0
	_arrimage.avancer(0.01)
	verifier_egal(_ligne(quai, "Vaisseau")["valeur"], _arrimage.vaisseau, "son nom")
	verifier(_ligne(quai, "Attente")["valeur"] != "", "le temps qu'il lui reste pour attendre")
	_arrimage.accepter()
	verifier(_ligne(quai, "Départ")["valeur"] != "", "à quai, l'heure du départ")
