class_name Sons
extends RefCounted
## Petits sons fabriqués par calcul : aucun fichier, donc aucune licence à suivre.

const FREQUENCE: int = 22050

static var _faits: Dictionary[String, AudioStreamWAV] = {}


## Deux notes qui montent : quelque chose est prêt.
static func pret() -> AudioStreamWAV:
	return _notes("pret", [660.0, 990.0], 0.14)


## Un grognement grave : la machine s'arrête.
static func arret() -> AudioStreamWAV:
	return _notes("arret", [150.0, 95.0], 0.22)


## Ronflement continu, en boucle.
static func moteur() -> AudioStreamWAV:
	var son: AudioStreamWAV = _notes("moteur", [70.0], 1.0, false)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	son.loop_end = FREQUENCE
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
	var son: AudioStreamWAV = AudioStreamWAV.new()
	son.format = AudioStreamWAV.FORMAT_16_BITS
	son.mix_rate = FREQUENCE
	son.data = donnees
	_faits[nom] = son
	return son
