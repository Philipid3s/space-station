extends CasTest


func _simuler(p: Portail, secondes: float, occupe: bool = false) -> void:
	for i: int in roundi(secondes * 60.0):
		p.avancer(1.0 / 60.0, occupe)


func test_il_reste_verrouille_sans_autorisation() -> void:
	var p: Portail = Portail.new(5.0)
	_simuler(p, 10.0)
	verifier(not p.ouvert, "verrouillé au départ")
	_simuler(p, 1.0, true)
	verifier(not p.ouvert, "se présenter ne suffit pas")


func test_une_autorisation_laisse_passer_une_seule_personne() -> void:
	var p: Portail = Portail.new(5.0)
	verifier(p.autoriser(), "autorisation acceptée")
	verifier(not p.autoriser(), "pas de deuxième autorisation d'avance")
	_simuler(p, 1.0)
	_simuler(p, 1.0, true)
	verifier(p.ouvert, "ouvert pendant le passage")
	_simuler(p, 0.1)
	verifier(not p.ouvert, "verrouillé derrière la personne")
	verifier_egal(p.passages, 1, "un passage compté")


func test_il_se_verrouille_si_personne_ne_passe() -> void:
	var p: Portail = Portail.new(5.0)
	p.autoriser()
	_simuler(p, 4.5)
	verifier(p.ouvert, "encore ouvert avant le délai")
	_simuler(p, 1.0)
	verifier(not p.ouvert, "verrouillé après le délai")
	verifier_egal(p.passages, 0, "aucun passage compté")
	verifier(p.autoriser(), "on peut autoriser de nouveau")


func test_il_ne_se_ferme_pas_sur_quelqu_un() -> void:
	var p: Portail = Portail.new(2.0)
	p.autoriser()
	_simuler(p, 10.0, true)
	verifier(p.ouvert, "le délai ne compte pas pendant le passage")


func test_sans_courant_il_reste_verrouille() -> void:
	var p: Portail = Portail.new(5.0)
	p.autoriser()
	p.alimente = false
	_simuler(p, 0.1)
	verifier(not p.ouvert, "il se verrouille à la coupure")
	verifier(not p.autoriser(), "autorisation refusée")
	p.alimente = true
	verifier(p.autoriser(), "il repart avec le courant")


func test_un_visiteur_passe_puis_le_portail_se_verrouille() -> void:
	var p: Portail = Portail.new(5.0)
	p.autoriser(2.0)
	_simuler(p, 1.5)
	verifier(p.ouvert and p.passages == 0, "il est en train de passer")
	_simuler(p, 0.6)
	verifier(not p.ouvert and p.passages == 1, "verrouillé derrière lui")
