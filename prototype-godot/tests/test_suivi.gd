extends CasTest
## Les écrans de suivi du bureau, avec les vrais réglages. Voir simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _s: Simulation = Simulation.new(_reglages, PlanStation.types_livres())


func _suivre(sujet: String) -> Suivi:
	return Suivi.new(sujet, _s)


func _ligne(suivi: Suivi, titre: String) -> Dictionary:
	for ligne: Dictionary in suivi.lignes():
		if ligne["titre"] == titre:
			return ligne
	verifier(false, "la ligne %s existe" % titre)
	return {"titre": "", "valeur": "", "grave": false, "part": -1.0}


func test_une_jauge_passe_au_rouge_quand_la_reserve_est_basse() -> void:
	var eau: Suivi = _suivre("eau_propre")
	verifier_egal(eau.lignes().size(), 1, "un gros chiffre")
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


func test_la_liste_des_ressources() -> void:
	verifier_egal(_ligne(_suivre("ressources"), "Glace")["valeur"], "0,0 kg", "une réserve")
	verifier_egal(_ligne(_suivre("ressources"), "Argent")["part"], -1.0, "l'argent n'a pas de barre")
	verifier(not _ligne(_suivre("ressources"), "Eau propre")["grave"], "assez d'eau")
	_s.prelever("eau_propre", 160.0)
	verifier(_ligne(_suivre("ressources"), "Eau propre")["grave"], "presque plus : en rouge")
