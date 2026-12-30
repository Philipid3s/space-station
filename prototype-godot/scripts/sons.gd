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


## Un grognement grave : la machine s'arrête.
static func arret() -> AudioStreamWAV:
	return _notes("arret", [150.0, 95.0], 0.22)


## Ronflement continu, en boucle.
static func moteur() -> AudioStreamWAV:
	var son: AudioStreamWAV = _notes("moteur", [70.0], 1.0, false)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = FREQUENCE
	return son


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
static func _bouffee(nom: String, duree: float, sourd: float, vif: float, force: float) -> AudioStreamWAV:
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
		var volume: float = minf(1.0, i / (0.2 * FREQUENCE)) * fin * fin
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
