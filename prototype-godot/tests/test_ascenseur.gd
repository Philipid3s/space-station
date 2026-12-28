extends CasTest

const REGLAGES: Dictionary = {
	"vitesse": 2.0, "vitesse_secours": 0.5, "duree_portes": 1.0, "attente_obstacle": 1.0}


func _neuf(depart: int = 1) -> Ascenseur:
	return Ascenseur.new(PackedFloat32Array([0.0, 8.0]), REGLAGES, depart)


func _simuler(a: Ascenseur, secondes: float) -> void:
	for i: int in roundi(secondes * 60.0):
		a.avancer(1.0 / 60.0)


func test_un_appel_amene_la_cabine_portes_ouvertes() -> void:
	var a: Ascenseur = _neuf()
	verifier(a.appeler(0), "appel accepté")
	_simuler(a, 7.0)
	verifier_egal(a.niveau, 0, "arrivée en bas")
	verifier_egal(a.etat, Ascenseur.Etat.OUVERT, "portes ouvertes")


func test_la_cabine_ne_bouge_que_portes_fermees() -> void:
	var a: Ascenseur = _neuf()
	a.appeler(0)
	var fautes: int = 0
	for i: int in 600:
		var avant: float = a.hauteur
		a.avancer(1.0 / 60.0)
		if a.hauteur != avant and a.portes > 0.0:
			fautes += 1
	verifier_egal(fautes, 0, "mouvement portes ouvertes")
	verifier_egal(a.niveau, 0, "trajet terminé")


func test_coupe_il_refuse_les_appels() -> void:
	var a: Ascenseur = _neuf()
	a.couper()
	verifier(not a.appeler(0), "appel refusé")
	_simuler(a, 10.0)
	verifier_egal(a.niveau, 1, "la cabine n'a pas bougé")
	a.retablir()
	verifier(a.appeler(0), "appel accepté après remise en service")


func test_coupe_en_route_il_finit_le_trajet_et_s_ouvre() -> void:
	var a: Ascenseur = _neuf()
	a.appeler(0)
	_simuler(a, 2.0)
	verifier_egal(a.etat, Ascenseur.Etat.TRAJET, "en route")
	a.couper()
	_simuler(a, 20.0)
	verifier_egal(a.niveau, 0, "arrivé")
	verifier_egal(a.etat, Ascenseur.Etat.OUVERT, "ouvert")


func test_un_obstacle_rouvre_les_portes_puis_la_cabine_repart() -> void:
	var a: Ascenseur = _neuf()
	a.appeler(0)
	_simuler(a, 0.5)
	a.obstacle = true
	_simuler(a, 5.0)
	verifier_egal(a.niveau, 1, "bloqué par l'obstacle")
	verifier_egal(a.portes, 1.0, "portes rouvertes")
	a.obstacle = false
	_simuler(a, 9.0)
	verifier_egal(a.niveau, 0, "reparti seul")


func test_appeler_au_niveau_present_ne_fait_rien() -> void:
	var a: Ascenseur = _neuf()
	verifier(not a.appeler(1), "déjà là")
	verifier(not a.appeler(7), "niveau inconnu")


func test_trois_niveaux_se_desservent_directement() -> void:
	var a: Ascenseur = Ascenseur.new(PackedFloat32Array([0.0, 8.0, 16.0]), REGLAGES, 0)
	verifier(a.appeler(2), "appel du dernier niveau")
	_simuler(a, 11.0)
	verifier_egal(a.niveau, 2, "arrivé sans s'arrêter en route")
	verifier_egal(a.etat, Ascenseur.Etat.OUVERT, "portes ouvertes")
	a.appeler(1)
	_simuler(a, 7.0)
	verifier_egal(a.niveau, 1, "puis au niveau du milieu")
