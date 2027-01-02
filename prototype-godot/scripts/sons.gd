class_name Sons
extends RefCounted
## Petits sons fabriqués par calcul : aucun fichier, donc aucune licence à suivre.

const FREQUENCE: int = 22050

static var _faits: Dictionary[String, AudioStreamWAV] = {}


## Deux notes qui montent : quelque chose est prêt.
static func pret() -> AudioStreamWAV:
	return _notes("pret", [660.0, 990.0], 0.14)


## Bip court : l'appel est enregistré.
static func bip() -> AudioStreamWAV:
	return _notes("bip", [780.0], 0.12)


## Claquement sourd d'une serrure mécanique.
static func verrou() -> AudioStreamWAV:
	return _notes("verrou", [170.0, 90.0], 0.06)


## Relais d'un néon fatigué : un tout petit claquement sec.
static func relais() -> AudioStreamWAV:
	return _bouffee("relais", 0.03, 0.15, 0.5, 15000.0, 0.001)


## Un écran cathodique qu'on met sous tension : déclic de l'interrupteur, « bwong » du tube, crépitement et sifflement qui monte.
static func allumage() -> AudioStreamWAV:
	return _fabriquer("allumage", 1.8, func(t: float, hasard: RandomNumberGenerator) -> float:
		var bruit: float = hasard.randf_range(-1.0, 1.0)
		var declic: float = (bruit * 0.5 + sin(TAU * 160.0 * t) * 0.5) * exp(-t * 110.0)
		# Le tube se charge un court instant après l'interrupteur.
		var tube: float = maxf(0.0, t - 0.09)
		var montee: float = minf(1.0, tube * 60.0)
		var bwong: float = (sin(TAU * 100.0 * tube) * 0.5 + sin(TAU * 200.0 * tube) * 0.22 + sin(TAU * 300.0 * tube) * 0.12) * montee * exp(-tube * 4.2)
		var crepite: float = bruit * 0.16 * montee * exp(-tube * 6.0) * (0.4 + 0.6 * absf(sin(TAU * 50.0 * tube)))
		var siffle: float = sin(TAU * (5200.0 * tube + 900.0 * tube * (1.0 - exp(-tube * 3.0)))) * 0.035 * montee
		return (declic + bwong + crepite + siffle) * minf(1.0, t * 2000.0) * minf(1.0, (1.8 - t) * 2.5))


## Ronflement d'un écran cathodique allumé, en boucle, à peine audible.
static func tube() -> AudioStreamWAV:
	# Fréquences entières sur une seconde : la boucle se raccorde d'elle-même.
	var son: AudioStreamWAV = _fabriquer("tube", 1.0, func(t: float, _hasard: RandomNumberGenerator) -> float:
		return sin(TAU * 100.0 * t) * 0.16 + sin(TAU * 200.0 * t) * 0.07 + sin(TAU * 300.0 * t) * 0.03 + sin(TAU * 6100.0 * t) * 0.008)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = FREQUENCE
	return son


## Un caractère qui s'affiche sur un vieux terminal : un bip bref dans un petit haut-parleur.
## La note tient puis se coupe net. Une note qui s'éteint toute seule sonne comme un coup sur du bois.
static func caractere() -> AudioStreamWAV:
	return _fabriquer("caractere", 0.032, func(t: float, hasard: RandomNumberGenerator) -> float:
		# Onde carrée adoucie : les harmoniques impaires, de plus en plus faibles.
		var note: float = sin(TAU * 940.0 * t) * 0.5 + sin(TAU * 2820.0 * t) * 0.12 + sin(TAU * 4700.0 * t) * 0.04
		var gresille: float = hasard.randf_range(-1.0, 1.0) * 0.05
		return (note + gresille) * minf(1.0, t * 700.0) * minf(1.0, (0.032 - t) * 250.0))


## Un pas de botte sur du métal, en quatre variantes : un choc net, puis la plaque qui résonne un tiers de seconde. Ses
## notes, serrées et sans accord entre elles, sont placées d'après un enregistrement choisi par Julien, dont rien n'est
## repris. Un seul coup par pas : séparer le talon de la semelle faisait « toudoum ». Un caillebotis sonne plus clair.
static func pas(version: int, caillebotis: bool) -> AudioStreamWAV:
	var notes: Array[float] = [229.0, 299.0, 347.0, 390.0, 452.0, 479.0, 539.0, 607.0, 704.0, 1046.0]
	var forces: Array[float] = [0.55, 0.45, 0.35, 0.6, 1.0, 0.85, 0.8, 0.65, 0.6, 0.16]
	var ton: float = (1.32 if caillebotis else 1.0) * (1.0 + 0.025 * (version - 1.5))
	for k: int in notes.size():
		notes[k] *= TAU * ton
		forces[k] *= 0.10 * (1.0 + 0.45 * sin(version * 2.3 + k * 1.7))
	var sourd: Array[float] = [0.0, 0.0]
	return _fabriquer("pas_%d_%s" % [version, caillebotis], 0.4, func(t: float, hasard: RandomNumberGenerator) -> float:
		var bruit: float = hasard.randf_range(-1.0, 1.0)
		sourd[0] += (bruit - sourd[0]) * 0.07
		sourd[1] += (bruit - sourd[1]) * 0.24
		var choc: float = (sourd[0] * 1.5 + sourd[1] * 0.6) * exp(-t * 52.0) + sourd[0] * 0.5 * exp(-t * 13.0)
		var creux: float = (sin(TAU * 66.0 * ton * t) + sin(TAU * 97.0 * ton * t) * 0.6) * 0.15 * exp(-t * 10.0)
		var plaque: float = 0.0
		for k: int in notes.size():
			plaque += sin(notes[k] * t + k * 2.4) * forces[k] * exp(-t * (7.0 + k * 0.5))
		return 0.8 * (choc + creux + plaque) * minf(1.0, t * 600.0) * minf(1.0, (0.4 - t) * 20.0))


## Goutte d'eau qui tombe : une note brève qui monte.
static func goutte() -> AudioStreamWAV:
	return _fabriquer("goutte", 0.22, func(t: float, _hasard: RandomNumberGenerator) -> float:
		var hauteur: float = 620.0 * t + 1500.0 * t * t
		return sin(TAU * hauteur) * exp(-t * 26.0) * minf(1.0, t * 900.0) * 0.6)


## Petite bouffée de vapeur, plus sourde que le sifflement d'une fuite.
static func vapeur() -> AudioStreamWAV:
	return _bouffee("vapeur", 1.7, 0.10, 0.35, 9000.0, 0.08)


## Un volet de tôle qui retombe sur sa butée : un choc sec, puis la plaque qui tinte. « version » : lequel des quatre.
static func claquement(version: int) -> AudioStreamWAV:
	var ton: float = [1.0, 0.91, 1.12, 0.83][version % 4]
	return _fabriquer("claquement_%d" % (version % 4), 0.30, func(t: float, hasard: RandomNumberGenerator) -> float:
		var tole: float = 0.0
		for mode: Array in [[386.0, 0.30, 0.045], [1043.0, 0.26, 0.050], [1871.0, 0.20, 0.038], [2957.0, 0.12, 0.024], [4310.0, 0.06, 0.014]]:
			tole += float(mode[1]) * sin(TAU * float(mode[0]) * ton * t) * exp(-t / float(mode[2]))
		return (tole + hasard.randf_range(-0.8, 0.8) * exp(-t / 0.0035)) * minf(1.0, t / 0.0006))


## Une brosse dure sur un grillage : un va-et-vient qui gratte.
static func brosse() -> AudioStreamWAV:
	return _fabriquer("brosse", 0.62, func(t: float, hasard: RandomNumberGenerator) -> float:
		var geste: float = pow(absf(sin(PI * t / 0.31)), 0.7)
		var mailles: float = 0.55 + 0.45 * signf(sin(TAU * 118.0 * t * (0.6 + 0.4 * geste)))
		return hasard.randf_range(-1.0, 1.0) * geste * mailles * 0.42)


## Ventilation d'une pièce, en boucle : un souffle sourd sur un ronronnement à peine audible.
static func ventilation() -> AudioStreamWAV:
	if _faits.has("ventilation"):
		return _faits["ventilation"]
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 17
	var nombre: int = 5 * FREQUENCE
	# La fin est fondue dans le début : on n'entend pas la boucle.
	var fondu: int = FREQUENCE / 2
	var valeurs: PackedFloat32Array = []
	valeurs.resize(nombre + fondu)
	var grave: float = 0.0
	var doux: float = 0.0
	for i: int in nombre + fondu:
		grave = lerpf(grave, hasard.randf_range(-1.0, 1.0), 0.09)
		doux = lerpf(doux, grave, 0.12)
		var t: float = float(i) / FREQUENCE
		# Fréquences entières sur cinq secondes : elles se raccordent d'elles-mêmes.
		valeurs[i] = doux * 3.4 * (1.0 + 0.10 * sin(TAU * 0.4 * t)) + 0.030 * sin(TAU * 50.0 * t) + 0.016 * sin(TAU * 100.2 * t)
	var donnees: PackedByteArray = []
	donnees.resize(nombre * 2)
	for i: int in nombre:
		var valeur: float = valeurs[i]
		if i < fondu:
			var part: float = float(i) / fondu
			valeur = valeur * sqrt(part) + valeurs[nombre + i] * sqrt(1.0 - part)
		donnees.encode_s16(i * 2, roundi(clampf(valeur, -1.0, 1.0) * 16000.0))
	var son: AudioStreamWAV = _wav(donnees)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = nombre
	_faits["ventilation"] = son
	return son


## La tôle de la coque travaille : un long grincement grave. Trois versions, de 0 à 2.
static func tole(version: int) -> AudioStreamWAV:
	var base: float = [74.0, 91.0, 58.0][version]
	return _fabriquer("tole_%d" % version, [2.6, 1.9, 3.2][version], func(t: float, hasard: RandomNumberGenerator) -> float:
		var duree: float = [2.6, 1.9, 3.2][version]
		var glisse: float = base * (1.0 + 0.10 * sin(t * 1.7) + 0.05 * sin(t * 4.3))
		# Le métal colle et glisse : de petites secousses, de plus en plus serrées.
		var secousse: float = pow(0.5 + 0.5 * sin(TAU * (9.0 * t + 3.0 * t * t)), 3.0)
		var valeur: float = 0.0
		for partiel: Array in [[1.0, 0.5], [2.32, 0.30], [3.87, 0.20], [5.21, 0.10], [7.6, 0.05]]:
			valeur += sin(TAU * glisse * float(partiel[0]) * t) * float(partiel[1])
		var enveloppe: float = sin(PI * clampf(t / duree, 0.0, 1.0))
		return (valeur * (0.35 + 0.65 * secousse) + hasard.randf_range(-0.05, 0.05) * secousse) * enveloppe * enveloppe * 0.6)


## Son calculé point par point. « onde » : (secondes, hasard) -> valeur de -1 à 1.
static func _fabriquer(nom: String, duree: float, onde: Callable) -> AudioStreamWAV:
	if _faits.has(nom):
		return _faits[nom]
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 13
	var nombre: int = roundi(duree * FREQUENCE)
	var donnees: PackedByteArray = []
	donnees.resize(nombre * 2)
	for i: int in nombre:
		donnees.encode_s16(i * 2, roundi(clampf(onde.call(float(i) / FREQUENCE, hasard), -1.0, 1.0) * 20000.0))
	var son: AudioStreamWAV = _wav(donnees)
	_faits[nom] = son
	return son


## Un grognement grave : la machine s'arrête.
static func arret() -> AudioStreamWAV:
	return _notes("arret", [150.0, 95.0], 0.22)


## Ronflement continu, en boucle.
static func moteur() -> AudioStreamWAV:
	var son: AudioStreamWAV = _notes("moteur", [70.0], 1.0, false)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = FREQUENCE
	return son


## Cliquetis d'une bague qu'on visse.
static func cliquet() -> AudioStreamWAV:
	return _notes("cliquet", [310.0, 205.0, 330.0, 215.0, 350.0, 190.0], 0.028)


## Sirène à deux tons, deux fois.
static func alarme() -> AudioStreamWAV:
	return _notes("alarme", [740.0, 520.0, 740.0, 520.0], 0.25)


## Trois notes claires, deux fois : un vaisseau appelle.
static func appel() -> AudioStreamWAV:
	return _notes("appel", [880.0, 1100.0, 1320.0, 880.0, 1100.0, 1320.0], 0.16)


## Tintement : un client a payé.
static func caisse() -> AudioStreamWAV:
	return _notes("caisse", [1320.0, 1760.0], 0.08)


## Sifflement de l'eau qui s'échappe, en boucle.
static func jet() -> AudioStreamWAV:
	return _souffle("jet", 1.0, 0.35)


## Nettoyeur haute pression, en boucle : un souffle serré.
static func lavage() -> AudioStreamWAV:
	return _souffle("lavage", 1.3, 0.55)


## Une surface finie au jet : une note claire.
static func surface_propre() -> AudioStreamWAV:
	return _notes("surface_propre", [1568.0, 2093.0], 0.32)


## Toute une pièce finie : un petit air qui monte.
static func piece_propre() -> AudioStreamWAV:
	return _notes("piece_propre", [1046.5, 1318.5, 1568.0, 2093.0], 0.9)


## Flamme du lance-flammes, en boucle : un grondement sourd.
static func flamme() -> AudioStreamWAV:
	return _souffle("flamme", 1.5, 0.07)


## Le blob, en boucle : des bulles épaisses, à intervalles irréguliers.
static func gargouillis() -> AudioStreamWAV:
	if _faits.has("gargouillis"):
		return _faits["gargouillis"]
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 3
	var nombre: int = 4 * FREQUENCE
	var valeurs: PackedFloat32Array = []
	valeurs.resize(nombre)
	for bulle: int in 26:
		var debut: int = hasard.randi_range(0, nombre - FREQUENCE / 2)
		var duree: int = roundi(hasard.randf_range(0.08, 0.28) * FREQUENCE)
		var grave: float = hasard.randf_range(55.0, 150.0)
		var phase: float = 0.0
		for i: int in duree:
			var part: float = float(i) / duree
			phase += TAU * grave * (1.0 + 1.6 * part * part) / FREQUENCE
			valeurs[debut + i] += sin(phase) * sin(PI * part) * 0.5
	var donnees: PackedByteArray = []
	donnees.resize(nombre * 2)
	for i: int in nombre:
		donnees.encode_s16(i * 2, roundi(clampf(valeurs[i], -1.0, 1.0) * 14000.0))
	var son: AudioStreamWAV = _wav(donnees)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = nombre
	_faits["gargouillis"] = son
	return son


## Départ du drone : une poussée sourde qui s'éloigne, puis le silence.
static func depart() -> AudioStreamWAV:
	return _bouffee("depart", 3.0, 0.02, 0.08, 16000.0)


## Air qui quitte le sas ou qui y revient, puis le silence.
static func air() -> AudioStreamWAV:
	return _bouffee("air", 2.6, 0.12, 0.2, 5000.0)


## Souffle qui s'éteint, sans boucle. De « sourd » à « vif », comme pour _souffle.
static func _bouffee(nom: String, duree: float, sourd: float, vif: float, force: float, attaque: float = 0.2) -> AudioStreamWAV:
	if _faits.has(nom):
		return _faits[nom]
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 5
	var nombre: int = roundi(duree * FREQUENCE)
	var donnees: PackedByteArray = []
	donnees.resize(nombre * 2)
	var souffle: float = 0.0
	for i: int in nombre:
		var fin: float = 1.0 - float(i) / nombre
		souffle = lerpf(souffle, hasard.randf_range(-1.0, 1.0), sourd + vif * fin)
		var volume: float = minf(1.0, i / (attaque * FREQUENCE)) * fin * fin
		donnees.encode_s16(i * 2, roundi(souffle * volume * force))
	var son: AudioStreamWAV = _wav(donnees)
	_faits[nom] = son
	return son


## Arc de soudure, en boucle : un ronflement grave, un souffle sourd et des crépitements irréguliers.
static func soudure() -> AudioStreamWAV:
	if _faits.has("soudure"):
		return _faits["soudure"]
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 11
	# Assez long pour que l'oreille ne repère pas la répétition.
	var nombre: int = 3 * FREQUENCE
	var donnees: PackedByteArray = []
	donnees.resize(nombre * 2)
	var souffle: float = 0.0
	var eclat: float = 0.0
	var filtre: float = 0.0
	for i: int in nombre:
		var t: float = float(i) / FREQUENCE
		var bruit: float = hasard.randf_range(-1.0, 1.0)
		if hasard.randf() < 22.0 / FREQUENCE:
			eclat = hasard.randf_range(0.3, 1.0)
		eclat *= 0.994
		souffle = lerpf(souffle, bruit, 0.12)
		filtre = lerpf(filtre, bruit * eclat, 0.3)
		var arc: float = 0.10 * sin(TAU * 100.0 * t) + 0.05 * sin(TAU * 200.0 * t)
		var valeur: float = arc + souffle * (0.35 + 0.25 * absf(sin(TAU * 50.0 * t))) + filtre * 0.7
		# Un court fondu aux deux bouts évite un claquement à chaque tour.
		var bord: float = minf(1.0, minf(i, nombre - 1 - i) / (0.004 * FREQUENCE))
		donnees.encode_s16(i * 2, roundi(clampf(valeur * bord, -1.0, 1.0) * 9000.0))
	var son: AudioStreamWAV = _wav(donnees)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = nombre
	_faits["soudure"] = son
	return son


## Bruit en boucle. « vif » : près de 0 pour un souffle sourd ; plus il est haut, plus il est strident.
static func _souffle(nom: String, duree: float, vif: float) -> AudioStreamWAV:
	if _faits.has(nom):
		return _faits[nom]
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 7
	var nombre: int = roundi(duree * FREQUENCE)
	var donnees: PackedByteArray = []
	donnees.resize(nombre * 2)
	var valeur: float = 0.0
	for i: int in nombre:
		valeur = lerpf(valeur, hasard.randf_range(-1.0, 1.0), vif)
		donnees.encode_s16(i * 2, roundi(valeur * 7000.0))
	var son: AudioStreamWAV = _wav(donnees)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = nombre
	_faits[nom] = son
	return son


static func _wav(donnees: PackedByteArray) -> AudioStreamWAV:
	var son: AudioStreamWAV = AudioStreamWAV.new()
	son.format = AudioStreamWAV.FORMAT_16_BITS
	son.mix_rate = FREQUENCE
	son.data = donnees
	return son


static func _notes(nom: String, hauteurs: Array, duree: float, fondu: bool = true) -> AudioStreamWAV:
	if _faits.has(nom):
		return _faits[nom]
	var par_note: int = roundi(duree * FREQUENCE)
	var donnees: PackedByteArray = []
	donnees.resize(par_note * hauteurs.size() * 2)
	for n: int in hauteurs.size():
		for i: int in par_note:
			var t: float = float(i) / FREQUENCE
			var onde: float = sin(TAU * hauteurs[n] * t) + 0.4 * sin(TAU * 2.0 * hauteurs[n] * t)
			var volume: float = sin(PI * i / par_note) if fondu else 1.0
			donnees.encode_s16((n * par_note + i) * 2, roundi(onde * volume * 9000.0))
	var son: AudioStreamWAV = _wav(donnees)
	_faits[nom] = son
	return son
