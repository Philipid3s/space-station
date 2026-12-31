extends CasTest
## L'usure des néons, voir « Néons » dans simulation.md. Réglages : « neons » de data/ambiance.json.

const PAS: float = 1.0 / 60.0

var _regles: Dictionary = Reglages.charger("res://data/ambiance.json")["neons"]


func test_un_tube_sain_ou_mort_ne_change_pas() -> void:
	for cas: Array in [[UsureTube.SAIN, 1.0], [UsureTube.MORT, 0.0]]:
		var tube: UsureTube = UsureTube.new(cas[0], _regles, 1)
		for i: int in 6000:
			tube.avancer(PAS)
			if tube.clarte != cas[1] or tube.claque:
				verifier(false, "« %s » bouge tout seul" % cas[0])
				return
	verifier(true, "ils restent comme ils sont")


func test_un_tube_faible_respire_sans_s_eteindre() -> void:
	var tube: UsureTube = UsureTube.new(UsureTube.FAIBLE, _regles, 1)
	var bas: float = 1.0
	var haut: float = 0.0
	var saut: float = 0.0
	tube.avancer(PAS)
	for i: int in 6000:
		var avant: float = tube.clarte
		tube.avancer(PAS)
		bas = minf(bas, tube.clarte)
		haut = maxf(haut, tube.clarte)
		saut = maxf(saut, absf(tube.clarte - avant))
	verifier(bas >= float(_regles["faible"]["bas"]) - 0.001 and haut <= float(_regles["faible"]["haut"]) + 0.001, "entre ses deux bornes")
	verifier(haut - bas > 0.2, "il varie pour de vrai")
	verifier(saut < 0.02, "sans à-coup")


## Au-delà de trois éclairs par seconde, une lumière peut déclencher une crise d'épilepsie.
func test_un_tube_qui_clignote_reste_calme() -> void:
	for graine: int in 12:
		var tube: UsureTube = UsureTube.new(UsureTube.CLIGNOTE, _regles, graine)
		var coupures: Array[float] = []
		var eteint: float = 0.0
		for i: int in 60 * 600:
			var avant: float = tube.clarte
			tube.avancer(PAS)
			if tube.clarte == 0.0:
				eteint += PAS
				if avant > 0.0:
					coupures.append(i * PAS)
		verifier(coupures.size() >= 10 and coupures.size() <= 160, "graine %d : %d coupures en dix minutes" % [graine, coupures.size()])
		verifier(eteint < 600.0 * 0.06, "graine %d : presque toujours allumé" % graine)
		for i: int in range(3, coupures.size()):
			if coupures[i] - coupures[i - 3] < 1.0:
				verifier(false, "graine %d : plus de trois éclairs en une seconde" % graine)
				break


func test_les_etats_ecrits_sont_connus() -> void:
	var modules: Dictionary = Reglages.charger("res://data/modules.json")["modules"]
	var jaunis: int = 0
	var total: int = 0
	for module: String in _regles["etats"]:
		verifier(module == "colonne" or modules.has(module), "« %s » est un module" % module)
		for etat: String in _regles["etats"][module]:
			total += 1
			for mot: String in etat.split(" ", false):
				verifier(mot in [UsureTube.MORT, UsureTube.CLIGNOTE, UsureTube.FAIBLE, "jauni", "abime"], "« %s » est un état" % mot)
				jaunis += 1 if mot == "jauni" else 0
	verifier(jaunis * 3 <= total, "les vieux néons jaunis restent rares : %d sur %d" % [jaunis, total])
