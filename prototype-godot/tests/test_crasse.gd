extends CasTest
## La saleté des murs et des sols, sans affichage : elle monte avec le temps et part là où passe le jet.

const REGLES: Dictionary = {"maille": 0.04, "pas_mesure": 0.24, "fini": 0.95, "restes": {"resistance": 4.0},
	"depot": {"largeur_passage": 1.3, "largeur_bord": 0.4, "sol_vide": 0.15, "mur": [0.12, 0.95]},
	"zones": {"taille": 1.0, "montee": 0.15}}

## Une pièce de 6 mètres sur 4 : un sol, et un mur au fond (z = -4).
var _crasse: Crasse = _piece()


func _piece(depot: Depot = null) -> Crasse:
	var crasse: Crasse = Crasse.new(REGLES, "Essai", 0.0, 100.0)
	crasse.etaler(["Sol", "Mur"], [Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO),
		Transform3D(Basis.IDENTITY, Vector3(0, 0, -4))] as Array[Transform3D], [Vector2(6, 4), Vector2(6, 1)] as Array[Vector2], depot)
	for pan: int in 2:
		crasse.relever(pan, func(_point: Vector3, _normale: Vector3) -> bool: return true)
	return crasse


func test_la_salete_monte_avec_le_temps() -> void:
	verifier_egal(_crasse.proprete(), 1.0, "propre au départ")
	_crasse.avancer(50.0)
	verifier(is_equal_approx(_crasse.proprete(), 0.5), "à moitié sale au bout de la moitié du temps")
	_crasse.avancer(80.0)
	verifier_egal(_crasse.proprete(), 0.0, "tout à fait sale, pas plus")


func test_elle_part_exactement_la_ou_passe_le_jet() -> void:
	_crasse.salir(1.0)
	var lave: float = _crasse.laver(Vector3(1, 0, -2), Vector3(3, 0, -2), 0.3, 1.0)
	verifier(_crasse.sale(0, Vector2(2.0, 2.0)) < 0.02, "propre sur la trace, même entre les deux points")
	verifier_egal(_crasse.sale(0, Vector2(2.0, 2.5)), 1.0, "intacte à côté")
	verifier_egal(_crasse.sale(1, Vector2(2.0, 0.5)), 1.0, "et sur le mur")
	verifier(lave > 1.1 and lave < 1.5, "environ 2 mètres sur 60 centimètres, ici %.2f m²" % lave)
	verifier(_crasse.laver(Vector3(1.2, 0, -2), Vector3(2.8, 0, -2), 0.2, 1.0) < 0.02, "il n'y a plus rien à enlever")


func test_dans_un_angle_il_lave_les_deux_cotes() -> void:
	_crasse.salir(1.0)
	_crasse.laver(Vector3(3, 0.05, -4), Vector3(3, 0.05, -4), 0.3, 1.0)
	verifier(_crasse.sale(0, Vector2(3.0, 3.9)) < 0.02 and _crasse.sale(1, Vector2(3.0, 0.1)) < 0.02, "le sol et le pied du mur")


func test_il_ne_traverse_pas_une_cloison() -> void:
	_crasse.salir(1.0)
	verifier_egal(_crasse.laver(Vector3(3, 0.5, -4.2), Vector3(3, 0.5, -4.2), 0.3, 1.0), 0.0, "touché par derrière, le mur reste sale")


func test_une_surface_presque_finie_se_termine_seule() -> void:
	_crasse.salir(1.0)
	_crasse.laver(Vector3(0, 0.5, -4), Vector3(3, 0.5, -4), 0.8, 1.0)
	verifier(_crasse.surfaces_finies().is_empty(), "à moitié lavé, rien")
	_crasse.laver(Vector3(3, 0.5, -4), Vector3(5.9, 0.5, -4), 0.8, 1.0)
	verifier_egal(_crasse.surfaces_finies(), [1] as Array[int], "le mur est fini, pas le sol")
	verifier_egal(_crasse.proprete_du_pan(1), 1.0, "et tout à fait propre")
	verifier(_crasse.surfaces_finies().is_empty(), "annoncé une seule fois")


func test_le_blob_laisse_une_gelee_qui_colle() -> void:
	_crasse.souiller(Vector3(3, 0.1, -2), 0.8)
	verifier_egal(_crasse.sale(0, Vector2(3.0, 2.0)), 1.0, "très sale au milieu, même dans une pièce propre")
	verifier_egal(_crasse.sale(0, Vector2(4.2, 2.0)), 0.0, "rien plus loin")
	verifier(_crasse.gelee_a_laver() and _crasse.proprete() < 0.98, "la pièce est moins propre")
	_crasse.laver(Vector3(3, 0, -2), Vector3(3, 0, -2), 0.3, 1.0)
	verifier(_crasse.gelee > 0.0 and _crasse.sale(0, Vector2(3.0, 2.0)) > 0.7, "un passage ne suffit pas")
	for fois: int in 3:
		_crasse.laver(Vector3(3, 0, -2), Vector3(3, 0, -2), 0.3, 1.0)
	verifier(_crasse.sale(0, Vector2(3.0, 2.0)) < 0.02, "il faut insister quatre fois plus")
	_crasse.finir(0)
	verifier(not _crasse.gelee_a_laver() and _crasse.proprete() == 1.0, "tout part au jet")


func test_la_gelee_compte_meme_la_ou_rien_ne_se_depose() -> void:
	var crasse: Crasse = _piece()
	crasse.depots.fill(0)
	for pan: int in 2:
		crasse.relever(pan, func(_point: Vector3, _normale: Vector3) -> bool: return true)
	verifier_egal(crasse.proprete_du_pan(0), 1.0, "un endroit toujours propre")
	crasse.souiller(Vector3(3, 0, -2), 0.8)
	verifier(crasse.gelee_a_laver() and crasse.proprete_du_pan(0) < 0.5, "sauf après le blob")


func test_elle_revient_apres_le_lavage() -> void:
	_crasse.salir(1.0)
	_crasse.finir(0)
	_crasse.avancer(20.0)
	verifier(absf(_crasse.proprete_du_pan(0) - 0.8) < 0.01, "salie à 20 %")
	_crasse.finir(1)
	# Longtemps après, les comptes redescendent d'un cran sans rien changer de visible.
	var avant_cran: float = 0.0
	for heure: int in 400:
		avant_cran = _crasse.proprete_du_pan(1)
		_crasse.avancer(1.0)
		verifier(_crasse.proprete_du_pan(1) <= avant_cran + 0.01, "la saleté ne recule jamais seule")
		if heure % 60 == 0:
			_crasse.finir(1)
	verifier(_crasse.niveau < 3.0, "le compteur ne déborde pas")


func test_elle_vient_petite_zone_par_petite_zone() -> void:
	var crasse: Crasse = _piece(Depot.new(REGLES["depot"], [Vector2.ZERO, Vector2(6, 0), Vector2(6, -4), Vector2(0, -4)], [] as Array[PackedVector2Array], 5))
	crasse.depots.fill(255)
	var sales: Array[float] = [_part_sale(crasse)]
	for jour: int in 10:
		crasse.avancer(10.0)
		sales.append(_part_sale(crasse))
		verifier(sales[-1] >= sales[-2] and sales[-1] - sales[-2] < 0.35, "jour %d : un coin de plus seulement (%.2f puis %.2f)" % [jour + 1, sales[-2], sales[-1]])
	verifier(sales[3] < 0.5, "le reste est encore propre au bout d'un tiers du temps (%.2f)" % sales[3])
	verifier_egal(sales[10], 1.0, "à la fin, chaque zone a eu son tour")
	# Lavée en cours de route, une zone ne se resalit qu'à son tour suivant.
	crasse.finir(0)
	verifier_egal(crasse.sale(0, Vector2(3, 2)), 0.0, "lavée")
	crasse.avancer(100.0)
	verifier(crasse.sale(0, Vector2(3, 2)) > 0.98, "salie de nouveau un cycle plus tard")


## Part du sol nettement sale.
func _part_sale(crasse: Crasse) -> float:
	var sales: int = 0
	for x: int in 30:
		for y: int in 20:
			sales += 1 if crasse.sale(0, Vector2(x + 0.5, y + 0.5) * 0.2) > 0.5 else 0
	return sales / 600.0


func test_elle_se_depose_au_sol_et_au_pied_des_murs() -> void:
	var depot: Depot = Depot.new(REGLES["depot"], [Vector2.ZERO, Vector2(6, 0), Vector2(6, -4), Vector2(0, -4)],
		[PackedVector2Array([Vector2(3, 0), Vector2(3, -2)])], 5)
	var crasse: Crasse = _piece(depot)
	crasse.salir(1.0)
	var bas: float = 0.0
	var haut: float = 0.0
	var hauteurs: Array[float] = []
	for k: int in 28:
		var x: float = 0.1 + k * 0.2
		bas += crasse.sale(1, Vector2(x, 0.03)) / 28.0
		haut += crasse.sale(1, Vector2(x, 0.93)) / 28.0
		var y: float = 0.03
		while y < 0.95 and crasse.sale(1, Vector2(x, y)) > 0.2:
			y += 0.04
		hauteurs.append(y)
	verifier(bas > 0.5 and haut < 0.05, "le pied du mur est sale (%.2f), le haut est propre (%.2f)" % [bas, haut])
	verifier(hauteurs.max() - hauteurs.min() > 0.12, "à une hauteur irrégulière, de %.2f à %.2f m" % [hauteurs.min(), hauteurs.max()])
	var passage: float = 0.0
	var ecart: float = 0.0
	for k: int in 10:
		passage += depot.au_sol(Vector2(2.6 + k * 0.08, -1.0)) / 10.0
		ecart += depot.au_sol(Vector2(0.9 + k * 0.03, -2.9 + k * 0.1)) / 10.0
	verifier(passage > ecart, "au sol, plus là où l'on marche (%.2f) qu'à l'écart (%.2f)" % [passage, ecart])
	crasse.finir(0)
	crasse.finir(1)
	verifier_egal(crasse.proprete(), 1.0, "et tout se lave")
