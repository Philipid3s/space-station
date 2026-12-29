extends CasTest
## Chaque étage de la colonne a un tableau électrique et une vanne d'eau.


func test_un_tableau_et_une_vanne_par_etage() -> void:
	var niveaux: Array = Reglages.charger("res://data/modules.json")["colonne"]["niveaux"].keys()
	var colonne: Node = (load("res://scenes/modules/colonne.tscn") as PackedScene).instantiate()
	for type: String in ["TableauElectrique", "VanneEau"]:
		var trouves: Array = colonne.find_children("*", type, true, false).map(
			func(n: Node) -> String: return n.get("niveau"))
		verifier_egal(trouves, niveaux, "%s : un par étage" % type)
	colonne.free()


func test_chaque_piece_connait_son_etage() -> void:
	var plan: PlanStation = PlanStation.depuis_fichiers()
	verifier_egal(plan.niveaux["cuisine"], "haut", "pièce branchée sur la colonne")
	verifier_egal(plan.niveaux["baie_a1"], "bas", "pièce branchée derrière deux autres")
	verifier(not plan.niveaux.has(PlanStation.COLONNE), "la colonne est sur tous les niveaux")
	verifier_egal(plan.niveaux.size(), plan.pieces.size() - 1, "toutes les autres ont un étage")
