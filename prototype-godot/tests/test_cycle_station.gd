extends CasTest
## Vérifie CycleStation : ordre d'avancement des sous-systèmes, visite libre, hangars multiples et crochets.


func _regles() -> Dictionary:
	return Reglages.charger("res://data/simulation.json").duplicate(true)


func _montage() -> Dictionary:
	var regles: Dictionary = _regles()
	var plan: PlanStation = PlanStation.depuis_fichiers()
	var s: Simulation = Simulation.new(regles, plan.types, plan.niveaux)
	var comb: Combustible = Combustible.new(regles["reacteur"], s)
	var hasard_fuites: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard_fuites.seed = 11
	var fuites: Fuites = Fuites.new(regles["fuites"], s, {"cuisine": 1}, hasard_fuites)
	var commandes: Commandes = Commandes.new(regles["commandes"], s)
	var ameliorations: Commandes = Commandes.new(regles["ameliorations"], s)
	var chantier: Chantier = Chantier.new(regles["extensions"], s, plan)
	var flotte: Array[Drone] = []
	var hangars: Array[Hangar] = [Hangar.new(regles["drone"], s, "hangar", flotte)]
	var hasard_arr: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard_arr.seed = 22
	var arrimage: Arrimage = Arrimage.new(regles["arrimage"], s, hasard_arr)
	var hasard_quai: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard_quai.seed = 33
	s.ajouter_module("quai", "quai", "bas")
	var quai: QuaiCargo = QuaiCargo.new(regles["quai_cargo"], s, "quai", regles["ravitaillement"], hasard_quai)
	var crasse: Crasse = Crasse.new(regles["lavage"], "Cuisine", 0.2, 24.0)
	var crasses: Dictionary[String, Crasse] = {"cuisine": crasse}
	var cycle: CycleStation = CycleStation.new(s, comb, fuites, commandes, ameliorations,
			chantier, hangars, arrimage, quai, null, crasses)
	return {"s": s, "comb": comb, "fuites": fuites, "commandes": commandes, "ameliorations": ameliorations,
			"chantier": chantier, "flotte": flotte, "hangars": hangars, "arrimage": arrimage, "quai": quai,
			"crasses": crasses, "cycle": cycle, "regles": regles}


func test_avancer_fait_progresser_les_sous_systemes() -> void:
	var m: Dictionary = _montage()
	var s: Simulation = m["s"]
	var fuites: Fuites = m["fuites"]
	var arrimage: Arrimage = m["arrimage"]
	var quai: QuaiCargo = m["quai"]
	var crasse: Crasse = (m["crasses"] as Dictionary)["cuisine"]
	var cycle: CycleStation = m["cycle"]
	var taux_avant: float = s.taux_oxygene
	var uranium_avant: float = s.reserves["uranium"]
	var fuite_avant: float = fuites.attente
	var arr_avant: float = arrimage.attente
	var quai_avant: float = quai.attente
	var crasse_avant: float = crasse.niveau
	cycle.avancer(10.0, true, false)
	verifier(s.taux_oxygene < taux_avant, "la simulation avance")
	verifier(s.reserves["uranium"] < uranium_avant, "le combustible se consomme")
	verifier(fuites.attente < fuite_avant, "le compteur de fuites décroît")
	verifier(arrimage.acces, "l'accès réfectoire est transmis à l'arrimage")
	verifier(arrimage.attente < arr_avant, "l'arrimage avance")
	verifier(quai.attente < quai_avant, "le quai des cargos avance")
	verifier(crasse.niveau > crasse_avant, "la crasse progresse sans crochet de lavage")
	cycle.avancer(1.0, false, false)
	verifier(not arrimage.acces, "l'accès réfectoire se coupe quand acces_refectoire est faux")


func test_visite_libre_suspend_combustible_fuites_arrimage_et_quai() -> void:
	var m: Dictionary = _montage()
	var s: Simulation = m["s"]
	var fuites: Fuites = m["fuites"]
	var arrimage: Arrimage = m["arrimage"]
	var quai: QuaiCargo = m["quai"]
	var cycle: CycleStation = m["cycle"]
	var taux_avant: float = s.taux_oxygene
	var uranium_avant: float = s.reserves["uranium"]
	var fuite_avant: float = fuites.attente
	var arr_avant: float = arrimage.attente
	var quai_avant: float = quai.attente
	var entretenu: Array[bool] = [false]
	cycle.avancer(10.0, true, true, {"sur_visite_libre": func() -> void: entretenu[0] = true})
	verifier(s.taux_oxygene < taux_avant, "la simulation continue en visite libre")
	verifier(entretenu[0], "le crochet sur_visite_libre est appelé")
	verifier_egal(s.reserves["uranium"], uranium_avant, "le combustible est suspendu en visite libre")
	verifier_egal(fuites.attente, fuite_avant, "les fuites sont suspendues en visite libre")
	verifier_egal(arrimage.attente, arr_avant, "l'arrimage est suspendu en visite libre")
	verifier_egal(quai.attente, quai_avant, "le quai est suspendu en visite libre")


func test_tous_les_hangars_avancent_meme_ajoutes_apres_coup() -> void:
	var m: Dictionary = _montage()
	var s: Simulation = m["s"]
	var regles: Dictionary = m["regles"]
	for i: int in 2:
		(regles["drone"]["niveaux"] as Array).append({"appareils": 4 + i, "prix": 0.0})
	var flotte: Array[Drone] = m["flotte"]
	var hangars: Array[Hangar] = m["hangars"]
	var cycle: CycleStation = m["cycle"]
	# Ajoute un deuxième hangar après la création de CycleStation, comme en cours de partie.
	s.ajouter_module("hangar_2", "hangar", "niveau_0")
	var second: Hangar = Hangar.new(regles["drone"], s, "hangar_2", flotte)
	hangars.append(second)
	for i: int in 4:
		s.ameliorer("drone")
	cycle.avancer(0.0, true, false)
	verifier_egal([hangars[0].drones.size(), second.drones.size()], [3, 2], "les deux hangars reçoivent leurs drones")
	hangars[0].drones[0].autonome = true
	second.drones[0].autonome = true
	cycle.avancer(0.05, true, false)
	verifier(hangars[0].en_manoeuvre != null, "le premier hangar avance")
	verifier(second.en_manoeuvre != null, "le deuxième hangar avance aussi")


func test_ordre_des_crochets_et_remplacement_du_lavage() -> void:
	var m: Dictionary = _montage()
	var crasse: Crasse = (m["crasses"] as Dictionary)["cuisine"]
	var cycle: CycleStation = m["cycle"]
	var ordre: Array[String] = []
	var crasse_avant: float = crasse.niveau
	cycle.avancer(10.0, true, false, {
		"apres_simulation": func() -> void: ordre.append("apres_simulation"),
		"avancer_clientele": func(_d: float) -> void: ordre.append("avancer_clientele"),
		"apres_clientele": func(_d: float) -> void: ordre.append("apres_clientele"),
		"avancer_visiteurs": func(_d: float) -> void: ordre.append("avancer_visiteurs"),
		"avancer_defense": func(_d: float) -> void: ordre.append("avancer_defense"),
		"avancer_lavage": func(_d: float) -> void: ordre.append("avancer_lavage"),
	})
	verifier_egal(ordre, [
		"apres_simulation", "avancer_clientele", "apres_clientele",
		"avancer_visiteurs", "avancer_defense", "avancer_lavage"], "ordre exact des crochets")
	verifier_egal(crasse.niveau, crasse_avant, "avancer_lavage remplace la boucle par défaut sur crasses")
