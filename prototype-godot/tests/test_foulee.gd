extends CasTest
## Les pas du joueur suivent la distance parcourue, pas le temps.

const REGLES: Dictionary = {"longueur_marche": 1.5, "longueur_course": 2.0}


func _compter(distance: float, course: bool) -> int:
	var foulee: Foulee = Foulee.new(REGLES)
	var pas: int = 0
	for k: int in roundi(distance / 0.05):
		pas += 1 if foulee.avancer(0.05, course) else 0
	return pas


func test_un_pas_par_foulee() -> void:
	verifier(absi(_compter(30.0, false) - 20) <= 1, "20 pas pour 30 mètres en marchant")
	verifier(absi(_compter(30.0, true) - 15) <= 1, "15 en courant : les foulées sont plus longues")
	verifier_egal(_compter(0.3, false), 0, "aucun pour un simple écart")


func test_repartir_fait_un_pas_tout_de_suite() -> void:
	var foulee: Foulee = Foulee.new(REGLES)
	foulee.avancer(0.6, false)
	foulee.arreter()
	verifier(not foulee.avancer(0.1, false) and foulee.avancer(0.5, false), "le premier pas vient vite")


## Julien entendait « toudoum », deux coups puis un silence : chaque pas n'en fait qu'un, qui s'éteint.
func test_un_seul_coup_par_pas() -> void:
	for caillebotis: bool in [false, true]:
		for version: int in 4:
			var son: AudioStreamWAV = Sons.pas(version, caillebotis)
			var part: int = roundi(0.04 * son.mix_rate)
			var avant: float = INF
			for k: int in son.data.size() / 2 / part:
				var force: float = 0.0
				for i: int in part:
					force += absf(son.data.decode_s16((k * part + i) * 2))
				verifier(force < avant * 1.1, "pas %d : le son ne remonte pas après %d ms" % [version, k * 40])
				avant = force
