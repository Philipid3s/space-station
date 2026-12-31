extends CasTest
## Le sac à dos et la barre rapide, avec les vrais réglages. Voir simulation.md.

var _mains: Mains = Mains.new()


## Prend un objet et le range aussitôt.
func _ranger(objet: String) -> Mains.Paquet:
	verifier(_mains.prendre(objet), "%s entre dans le sac" % objet)
	var paquet: Mains.Paquet = _mains.tenu
	_mains.tenir(paquet)
	return paquet


func test_le_sac_est_vite_plein() -> void:
	for objet: String in [Mains.LANCE_FLAMMES, Mains.EXTINCTEUR, Mains.POSTE_A_SOUDER]:
		_ranger(objet)
	verifier_egal(_mains.remplies(), 18, "8 + 6 + 4 cases")
	verifier_egal(_mains.refus(Mains.TROUSSE), "Sac à dos plein", "plus de place pour la trousse")
	verifier(not _mains.prendre(Mains.TROUSSE), "elle reste au mur")
	verifier_egal(_mains.refus(Mains.PATE), "", "une portion de pâte tient encore")


func test_deux_objets_ne_se_chevauchent_jamais() -> void:
	for objet: String in [Mains.POSTE_A_SOUDER, Mains.KIT, Mains.ALGUES, Mains.PATE, Mains.JUS, Mains.EXTINCTEUR]:
		if _mains.refus(objet) == "":
			_ranger(objet)
	for a: Mains.Paquet in _mains.sac:
		verifier(Rect2i(Vector2i.ZERO, _mains.dimensions()).encloses(a.cases()), "%s est dans le sac" % a.objet)
		for b: Mains.Paquet in _mains.sac:
			verifier(a == b or not a.cases().intersects(b.cases()), "%s et %s" % [a.objet, b.objet])


func test_on_ne_prend_que_les_mains_libres() -> void:
	_mains.prendre(Mains.POSTE_A_SOUDER)
	verifier(_mains.refus(Mains.PATE).begins_with("Mains prises"), "un objet en main à la fois")
	verifier("touche 1" in _mains.mains_prises(), "le viseur dit quelle touche le range")
	_mains.basculer(0)
	verifier(_mains.libres() and _mains.sac.size() == 1, "rangé, il reste dans le sac")
	_mains.basculer(0)
	verifier_egal(_mains.objet, Mains.POSTE_A_SOUDER, "la même touche le reprend")
	_mains.basculer(3)
	verifier_egal(_mains.objet, Mains.POSTE_A_SOUDER, "une touche vide ne fait rien")


func test_deplacer_et_coucher() -> void:
	var arme: Mains.Paquet = _ranger(Mains.LANCE_FLAMMES)
	var kit: Mains.Paquet = _ranger(Mains.KIT)
	verifier(not _mains.deplacer(kit, Rect2i(0, 0, 2, 1)), "place prise")
	verifier(not _mains.deplacer(arme, Rect2i(3, 3, 4, 2)), "hors du sac")
	verifier(_mains.deplacer(arme, Rect2i(2, 0, 2, 4)), "couchée, l'arme prend toute la hauteur")
	verifier(_mains.deplacer(kit, Rect2i(4, 2, 1, 2)), "un kit debout dans un coin")
	verifier(_mains.deplacer(kit, Rect2i(4, 1, 1, 2)), "un objet peut glisser sur ses propres cases")


func test_barre_rapide() -> void:
	var a: Mains.Paquet = _ranger(Mains.POSTE_A_SOUDER)
	var b: Mains.Paquet = _ranger(Mains.KIT)
	verifier_egal(_mains.barre.size(), 6, "six touches")
	_mains.affecter(a, 1)
	verifier(_mains.barre[1] == a and _mains.barre[0] == b, "deux objets s'échangent")
	_mains.affecter(a, 5)
	verifier(_mains.barre[5] == a and _mains.barre[1] == null, "un objet n'est que sur une touche")
	_mains.liberer(5)
	verifier(a not in _mains.barre and a in _mains.sac, "retiré de la barre, il reste dans le sac")
	_mains.rendre(b)
	verifier(_mains.barre[0] == null, "rendu, il quitte aussi la barre")


func test_un_extincteur_revient_a_sa_place() -> void:
	var mur: RefCounted = RefCounted.new()
	var autre: RefCounted = RefCounted.new()
	_mains.prendre(Mains.EXTINCTEUR, mur)
	verifier(_mains.trouver(Mains.EXTINCTEUR, mur) != null and _mains.trouver(Mains.EXTINCTEUR, autre) == null, "il sait d'où il vient")
