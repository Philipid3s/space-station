extends CasTest
## Ventilation, vapeur, gouttes et tôle, voir « Néons et ambiance » dans simulation.md. Réglages : data/ambiance.json.


func test_le_rythme_reste_entre_ses_bornes() -> void:
	var rythme: Rythme = Rythme.new([2.0, 5.0], 4)
	var temps: float = 0.0
	var precedent: float = -1.0
	var ecarts: Array[float] = []
	while ecarts.size() < 40:
		temps += 0.05
		if rythme.avancer(0.05):
			if precedent >= 0.0:
				ecarts.append(temps - precedent)
			else:
				verifier(temps <= 5.05, "la première fois ne tarde pas")
			precedent = temps
	verifier(ecarts.min() >= 1.9 and ecarts.max() <= 5.1, "de %.2f à %.2f secondes" % [ecarts.min(), ecarts.max()])
	verifier(ecarts.max() - ecarts.min() > 1.0, "jamais régulier comme une horloge")


## Comme pour les néons : au-delà de trois passages par seconde, l'ombre des pales ferait clignoter la pièce.
func test_les_pales_tournent_lentement() -> void:
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["ventilateurs"]
	verifier(float(regles["tours"]) * 7.0 < 3.0, "sept pales au plus passent %.1f fois par seconde" % (float(regles["tours"]) * 7.0))
	var ventilateur: VentilateurVue = (load("res://scenes/modules/cuisine.tscn") as PackedScene).instantiate().get_node("Ventilateur")
	var helice: Node3D = ventilateur.get_node("Helice")
	ventilateur._ready()
	ventilateur.vivre(0.5, 0.0)
	verifier(helice.rotation.y == 0.0, "sans courant, elles sont arrêtées")
	ventilateur.vivre(0.5, 1.0)
	verifier(helice.rotation.y > 0.1, "avec du courant, elles tournent")
	ventilateur.owner.free()


func test_les_bobines_s_arretent_avec_le_courant() -> void:
	var bureau: Node = (load("res://scenes/modules/bureau.tscn") as PackedScene).instantiate()
	var bandes: BandesVue = bureau.find_children("*", "BandesVue", true, false)[0]
	bandes._ready()
	var bobine: Node3D = bandes.get_node("Bobine_pleine")
	var repos: Basis = bobine.basis
	bandes.vivre(20.0, false)
	verifier(bobine.basis.is_equal_approx(repos), "sans courant, elles ne bougent pas")
	var arrets: int = 0
	var departs: int = 0
	var avant: bool = false
	for k: int in 6000:
		var ici: Basis = bobine.basis
		bandes.vivre(0.02, true)
		var tourne: bool = not bobine.basis.is_equal_approx(ici)
		departs += int(tourne and not avant)
		arrets += int(avant and not tourne)
		avant = tourne
	verifier(departs >= 5 and arrets >= 5, "avec du courant, elles avancent par à-coups : %d départs, %d arrêts en deux minutes" % [departs, arrets])
	bureau.free()


## La boucle de la ventilation ne claque pas, et aucun son ne sature.
func test_les_sons_sont_propres() -> void:
	for cas: Array in [["ventilation", Sons.ventilation()], ["goutte", Sons.goutte()], ["vapeur", Sons.vapeur()], ["relais", Sons.relais()],
			["caractère", Sons.caractere()], ["allumage", Sons.allumage()],
			["tôle", Sons.tole(0)], ["tôle", Sons.tole(1)], ["tôle", Sons.tole(2)]]:
		var donnees: PackedByteArray = (cas[1] as AudioStreamWAV).data
		var haut: int = 0
		var saut: int = 0
		for i: int in range(2, donnees.size(), 2):
			haut = maxi(haut, absi(donnees.decode_s16(i)))
			saut = maxi(saut, absi(donnees.decode_s16(i) - donnees.decode_s16(i - 2)))
		verifier(haut > 800 and haut < 30000, "%s : niveau %d" % [cas[0], haut])
		if cas[0] == "ventilation":
			verifier(absi(donnees.decode_s16(0) - donnees.decode_s16(donnees.size() - 2)) <= saut, "le raccord de la boucle ne s'entend pas")
		else:
			verifier(absi(donnees.decode_s16(donnees.size() - 2)) < 300, "%s : il finit en silence" % cas[0])


## Une poutrelle qui traverse un néon se verrait tout de suite.
func test_la_charpente_evite_ce_qui_pend_au_plafond() -> void:
	var fiches: Dictionary = Reglages.charger("res://data/ambiance.json")["charpente"]["modules"]
	for module: String in fiches:
		var racine: Node3D = (load("res://scenes/modules/%s.tscn" % module) as PackedScene).instantiate()
		var pendus: Array[Node] = racine.find_children("Neon*", "", false, false)
		pendus.append_array(racine.find_children("Secours*", "", false, false))
		pendus.append_array(racine.find_children("Ventilateur*", "", false, false))
		verifier(not pendus.is_empty(), "%s : des lampes à éviter" % module)
		for pendu: Node3D in pendus:
			# Demi-place prise dans la profondeur, puis dans la largeur.
			var demi: Vector2 = Vector2(0.13, 0.13)
			if pendu is Neon:
				demi = Vector2(0.62, 0.12) if absf(pendu.rotation.y) > 0.1 else Vector2(0.12, 0.62)
			elif pendu is VentilateurVue:
				demi = Vector2(0.41, 0.41)
			for z: float in fiches[module]["nervures"]:
				verifier(absf(pendu.position.z - z) > demi.x + 0.08, "%s : la poutrelle à %.1f traverse %s" % [module, z, pendu.name])
			for trajet: Array in fiches[module]["chemins"]:
				var longe: bool = pendu.position.z < float(trajet[1]) + demi.x and pendu.position.z > float(trajet[2]) - demi.x
				verifier(not longe or absf(pendu.position.x - float(trajet[0])) > demi.y + 0.17, "%s : les câbles à %.1f traversent %s" % [module, trajet[0], pendu.name])
		racine.free()


func test_les_reflets_s_eteignent_avec_le_courant() -> void:
	var racine: Node3D = (load("res://scenes/modules/bureau.tscn") as PackedScene).instantiate()
	var sonde: ReflectionProbe = racine.get_node("Reflets")
	var eclairage: Eclairage = Eclairage.new(racine, Reglages.charger("res://data/prototype.json")["eclairage"])
	eclairage.regler(false, true)
	eclairage._process(10.0)
	eclairage._process(0.1)
	verifier(sonde.intensity < 0.1, "sans courant, ici %.2f" % sonde.intensity)
	eclairage.regler(true, false)
	eclairage._process(10.0)
	eclairage._process(0.1)
	verifier(sonde.intensity == 1.0, "le courant revenu")
	eclairage.free()
	racine.free()


func test_une_piece_vide_s_endort_et_se_reveille_neon_apres_neon() -> void:
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["mise_en_scene"]
	var racine: Node3D = (load("res://scenes/modules/cuisine.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(racine)
	var eclairage: Eclairage = Eclairage.new(racine, Reglages.charger("res://data/prototype.json")["eclairage"])
	racine.add_child(eclairage)
	var allumes: Callable = func() -> int:
		return racine.find_children("Neon*", "Neon", true, false).filter(func(n: Node) -> bool: return (n.get_node("Lampe") as Light3D).visible).size()
	var tous: int = allumes.call()
	eclairage.veiller(false, 0.1)
	verifier(allumes.call() == 0 and eclairage.dort(), "vide au départ, ses néons dorment")
	verifier((racine.find_children("Projecteur*", "SpotLight3D", true, false)[0] as Light3D).visible, "ses projecteurs restent")
	eclairage.veiller(true, 0.1)
	verifier(allumes.call() == 1, "on entre : un premier néon, ici %d" % allumes.call())
	var pas: float = 0.0
	while eclairage.dort() and pas < 10.0:
		eclairage.veiller(true, 0.05)
		pas += 0.05
	verifier(allumes.call() == tous and pas <= float(regles["duree"]) + 0.1, "puis tous, en %.1f s" % pas)
	eclairage.veiller(false, float(regles["delai"]) - 1.0)
	verifier(not eclairage.dort(), "sorti depuis peu, ils restent allumés")
	eclairage.regler(false, true)
	eclairage._process(10.0)
	eclairage._process(0.1)
	eclairage.veiller(false, 2.0)
	eclairage.veiller(true, 5.0)
	verifier(allumes.call() == 0, "sans courant, entrer n'allume rien")
	racine.free()


func test_une_seule_ombre_de_projecteur_par_piece() -> void:
	var fiches: Dictionary = Reglages.charger("res://data/ambiance.json")["mise_en_scene"]["projecteurs"]
	for module: String in fiches:
		verifier(fiches[module].filter(func(f: Dictionary) -> bool: return f.get("ombre", false)).size() <= 1, "%s a une seule ombre" % module)
