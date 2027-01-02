extends SceneTree
## Construit toutes les scènes du projet. Relançable à volonté : chaque scène est réécrite en entier.
## Les dimensions des modules viennent de data/modules.json.

const BLANC: Color = Color(0.80, 0.92, 1.0)
const CHAUD: Color = Color(1.0, 0.70, 0.38)
const VERT: Color = Atelier.VERT_ECRAN
## Seules les images des caméras sont bleues : les écrans de texte restent verts.
const BLEU_CAMERA: Color = Color(0.5, 0.74, 1.0)
## Un néon de plafond couché contre un mur, tubes vers la pièce.
const COUCHE: Basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
## Hauteur du plafond.
const PLAFOND: float = 3.0
const POCHOIR: Color = Color(0.72, 0.70, 0.60)

# Puits de la colonne, vus de dessus (x, z). L'ascenseur des clients s'ouvre vers -Z, face au contrôle ;
# celui du personnel et l'échelle s'ouvrent derrière, vers +Z.
# Ces trous percent les dalles. Leurs bords rentrent de 5 cm dans les parois, ou s'arrêtent à 2 cm des
# façades : s'ils affleuraient une paroi, les deux surfaces clignoteraient.
const TROU_CLIENTS: Rect2 = Rect2(-1.5, -2.23, 3.0, 2.12)
const TROU_PERSONNEL: Rect2 = Rect2(-1.5, -0.09, 1.69, 2.32)
const TROU_ECHELLE_PLAFOND: Rect2 = Rect2(0.21, -0.09, 1.29, 2.39)
## En haut, l'échelle garde un palier devant sa porte.
const TROU_ECHELLE_SOL: Rect2 = Rect2(0.21, -0.09, 1.29, 1.14)
## Nombre de niveaux ouverts aux clients, depuis le bas : ils ne montent pas chez le joueur.
const NIVEAUX_CLIENTS: int = 2
## Fosses de la colonne : largeur, longueur et distance au centre.
const FOSSE_COLONNE: Vector3 = Vector3(1.3, 3.0, 3.72)
const X_PERSONNEL: float = -0.65
const X_ECHELLE: float = 0.85
## Hauteur des conduites d'eau sous le plafond, et distance de leur axe au mur.
const Y_CONDUITE: float = 2.85
const Z_CONDUITE: float = 0.08
## Image d'un écran encastré, juste devant sa vitre.
const Z_IMAGE: float = 0.014
## Finesse des écrans CRT du bureau, la même que celle du terminal.
const POINTS_PAR_METRE: float = 800.0
## Pupitre -> son clavier (tools/objets/claviers.py), et où il est sur le plan de travail : vers la droite, vers le mur.
const CLAVIERS: Dictionary[String, Array] = {"Console_terminal": ["Clavier_grand", 0.0, -0.1], "Console_regie": ["Clavier_court", -1.05, -0.08],
	"Console_drones": ["Clavier_court", 0.0, -0.09], "Console_poste": ["Clavier_encastre", 0.0, -0.02]}

var _atelier: Atelier
var _modules: Dictionary
var _bouches: Dictionary
var _echecs: int = 0


func _initialize() -> void:
	_modules = Reglages.charger("res://data/modules.json")
	_bouches = Reglages.charger("res://data/ambiance.json")["bouches"]
	_atelier = Atelier.new(_modules["gabarit"])
	_enregistrer(_bouchon(), "res://scenes/modules/bouchon.tscn")
	_enregistrer(_colonne(), "res://scenes/modules/colonne.tscn")
	_enregistrer(_culture(), "res://scenes/modules/culture.tscn")
	_enregistrer(_cuisine(), "res://scenes/modules/cuisine.tscn")
	_enregistrer(_technique(), "res://scenes/modules/technique.tscn")
	_enregistrer(_sanitaire(), "res://scenes/modules/sanitaire.tscn")
	_enregistrer(_controle(), "res://scenes/modules/controle.tscn")
	_enregistrer(_bureau(), "res://scenes/modules/bureau.tscn")
	_enregistrer(_chambre(), "res://scenes/modules/chambre.tscn")
	_enregistrer(_bras(), "res://scenes/modules/bras.tscn")
	_enregistrer(_baie(), "res://scenes/modules/baie.tscn")
	_enregistrer(_armurerie(), "res://scenes/modules/armurerie.tscn")
	_enregistrer(_sas_module(), "res://scenes/modules/sas_module.tscn")
	_enregistrer(_hangar(), "res://scenes/modules/hangar.tscn")
	_enregistrer(_energie(), "res://scenes/modules/energie.tscn")
	_enregistrer(_reserve(), "res://scenes/modules/reserve.tscn")
	_enregistrer(_traitement(), "res://scenes/modules/traitement.tscn")
	_enregistrer(_raffinerie(), "res://scenes/modules/raffinerie.tscn")
	_enregistrer(_soute(), "res://scenes/modules/soute.tscn")
	_enregistrer(_observatoire(), "res://scenes/modules/observatoire.tscn")
	_enregistrer(_quai(), "res://scenes/modules/quai.tscn")
	_enregistrer(_flammes(), "res://scenes/flammes.tscn")
	# Ce que les clients portent, voir ClientVue.
	for repas: Array in [["gobelet", "Gobelet_client"], ["barquette", "Barquette_client"]]:
		var porte: Node3D = Node3D.new()
		var forme: MeshInstance3D = _atelier.objet(porte, String(repas[0]).to_pascal_case(), repas[1], Transform3D.IDENTITY)
		porte.remove_child(forme)
		porte.free()
		_enregistrer(forme, "res://scenes/%s.tscn" % repas[0])
	_enregistrer(_gouttes(), "res://scenes/eclats.tscn")
	_enregistrer(_joueur(), "res://scenes/joueur.tscn")
	_enregistrer(_station(), "res://scenes/station.tscn")
	quit(1 if _echecs > 0 else 0)


func _enregistrer(racine: Node, chemin: String) -> void:
	_posseder(racine, racine)
	var scene: PackedScene = PackedScene.new()
	var erreur: Error = scene.pack(racine)
	if erreur == OK:
		erreur = ResourceSaver.save(scene, chemin)
		# Windows garde parfois un fichier ouvert un instant, le temps de l'analyser : on insiste.
		for essai: int in 20:
			if erreur == OK:
				break
			OS.delay_msec(150)
			erreur = ResourceSaver.save(scene, chemin)
	print("%s : %s" % [chemin, error_string(erreur)])
	if erreur != OK:
		_echecs += 1
	racine.free()


func _posseder(noeud: Node, racine: Node) -> void:
	for enfant: Node in noeud.get_children():
		enfant.owner = racine
		if enfant.scene_file_path == "":
			_posseder(enfant, racine)


func _racine(nom: String) -> Node3D:
	var racine: Node3D = Node3D.new()
	racine.name = nom
	return racine


func _pose(x: float, y: float, z: float, lacet: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(lacet)), Vector3(x, y, z))


# --- Pièces de la station ---

## Panneau qui ferme un raccord libre. Origine : le raccord, -Z vers l'extérieur.
func _bouchon() -> Node3D:
	var r: Node3D = _racine("Bouchon")
	var g: Dictionary = _modules["gabarit"]
	var l: float = g["passage_largeur"]
	var h: float = g["passage_hauteur"]
	_atelier.boite(r, "Panneau", Vector3(l, h - 0.01, 0.06), Vector3(0, (h - 0.01) / 2, 0.04), "sombre")
	_atelier.objet(r, "Tape", "Bouchon", _pose(0, 0, 0.02))
	_atelier.texte(r, "Texte", "RACCORD\nLIBRE", _pose(0, 1.45, 0.16), 0.11, POCHOIR)
	return r


func _colonne() -> Node3D:
	var r: Node3D = _racine("Colonne")
	var a: Atelier = _atelier
	a.commencer("colonne")
	var def: Dictionary = _modules["colonne"].duplicate()
	def["forme"] = PlanStation.COLONNE
	var points: PackedVector2Array = PlanStation.contour(def)
	var h: float = _modules["gabarit"]["hauteur"]
	var d: float = _modules["gabarit"]["dalle"]
	var niveaux: Array = def["niveaux"].values()
	var bas: float = niveaux[0]
	var sommet: float = float(niveaux[-1]) + h

	for n: int in niveaux.size():
		var y: float = niveaux[n]
		var trous_sol: Array[Rect2] = [TROU_PERSONNEL]
		var trous_plafond: Array[Rect2] = []
		if n > 0:
			trous_sol.append(TROU_ECHELLE_SOL)
		if n < niveaux.size() - 1:
			trous_plafond = [TROU_PERSONNEL, TROU_ECHELLE_PLAFOND]
		if n < NIVEAUX_CLIENTS:
			trous_sol.append(TROU_CLIENTS)
		if n < NIVEAUX_CLIENTS - 1:
			trous_plafond.append(TROU_CLIENTS)
		# Un caillebotis devant chacun des six passages, sur une fosse où courent les tuyaux du palier.
		var fosses: Array[Transform3D] = []
		var biais: Array[PackedVector2Array] = []
		for k: int in points.size():
			var sens: Basis = Basis(Vector3.UP, -TAU * k / points.size())
			var fosse: Transform3D = Transform3D(sens * Basis(Vector3.UP, PI / 2.0), sens * Vector3(0, 0, -FOSSE_COLONNE.z) + Vector3.UP * y)
			fosses.append(fosse)
			var coins: PackedVector2Array = []
			for coin: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var ici: Vector3 = fosse * Vector3(coin.x * FOSSE_COLONNE.x / 2.0, 0, coin.y * FOSSE_COLONNE.y / 2.0)
				coins.append(Vector2(ici.x, ici.z))
			biais.append(coins)
		a.dalle(r, "Sol_%d" % n, points, trous_sol, y, d, "sol", biais)
		for fosse: Transform3D in fosses:
			a.fosse(r.get_node("Sol_%d" % n), fosse, Vector2(FOSSE_COLONNE.x, FOSSE_COLONNE.y))
		a.dalle(r, "Plafond_%d" % n, points, trous_plafond, y + h + d, d, "plafond")
	a.boite(r, "Fond_puits", Vector3(3.2, 0.1, 4.8), Vector3(0, bas - 0.4, 0), "sombre")
	for y: float in niveaux:
		for k: int in points.size():
			a.mur(r, "Mur_%d_%d" % [roundi(y), k], points[k], points[(k + 1) % points.size()], y, true)
	a.reperes(r, def)
	for y: float in niveaux:
		for coin: Vector2 in points:
			var pied: Vector2 = coin * 0.955
			a.objet(r, "Pilier", "Pilier", _pose(pied.x, y, pied.y, rad_to_deg(-coin.angle())))

	for bouche: Array in _bouches["colonne"]:
		var appui: Node3D = _contre(points, bouche[1], bouche[2])
		appui.name = "Bouche"
		appui.position.y = niveaux[bouche[0]]
		r.add_child(appui, true)
		_bouche(appui, bouche[3])

	# Parois des puits, d'un bout à l'autre de la colonne.
	var hp: float = sommet - bas
	var yp: float = bas + hp / 2.0
	for x: float in [-1.5, 1.5]:
		a.boite(r, "Paroi", Vector3(0.1, hp, 4.7), Vector3(x, yp, 0), "mur")
	a.boite(r, "Paroi_centrale", Vector3(2.9, hp, 0.1), Vector3(0, yp, -0.1), "mur")
	a.boite(r, "Paroi_echelle", Vector3(0.1, hp, 2.4), Vector3(0.2, yp, 1.15), "mur")
	_puits_lavable(r, niveaux)
	_facade(r, "Face_clients", 0.0, 2.9, -2.3, 1.8, 2.2, niveaux.slice(0, NIVEAUX_CLIENTS), sommet)
	_facade(r, "Face_personnel", X_PERSONNEL, 1.6, 2.3, 1.0, 2.2, niveaux, sommet)
	_facade(r, "Face_echelle", X_ECHELLE, 1.2, 2.3, 0.9, 2.1, niveaux, sommet)

	var reglages: Dictionary = Reglages.charger("res://data/prototype.json")["ascenseur"]
	_ascenseur(r, "Ascenseur_clients", "ascenseur_clients", "bleu_vif", _pose(0, 0, -1.2), Vector2(2.9, 2.1), 1.8,
		def, NIVEAUX_CLIENTS, reglages["niveau_depart_clients"])
	_ascenseur(r, "Ascenseur_personnel", "ascenseur_personnel", "jaune", _pose(X_PERSONNEL, 0, 1.1, 180), Vector2(1.6, 2.3), 1.0,
		def, niveaux.size(), reglages["niveau_depart"])
	# Au fond de la cabine : le logo du groupe, au pochoir, et la plaque de charge.
	a.logo(r.get_node("Ascenseur_clients/Cabine"), _pose(0, 1.72, 0.94, 180), 0.62)
	_enseigne(r.get_node("Ascenseur_clients/Cabine"), "cabine", _pose(1.02, 1.46, 0.95, 180), 0.40)
	for n: int in niveaux.size() - 1:
		_echelle(r, n, niveaux)
	for n: int in niveaux.size():
		_issue_de_secours(r, n, _pose(X_ECHELLE + 0.45, niveaux[n], 2.3))

	for n: int in niveaux.size():
		var y: float = niveaux[n]
		a.neon(r, Vector3(0, y + 3.0, -3.7), 1.5, 6.5, true)
		a.neon(r, Vector3(3.2, y + 3.0, 0), 0.9, 5.5, false, true)
		a.neon(r, Vector3(-3.2, y + 3.0, 0), 0.9, 5.5, false, true)
		a.neon(r, Vector3(0, y + 3.0, 3.8), 1.1, 6.0, false)
		for z: float in [0.5, 0.75, 1.0]:
			a.cylindre(r, "Tuyau", 0.06, h, Vector3(-1.63, y + h / 2, z), "tuyau", false)
		# Les pochoirs tombent toujours au milieu d'une plaque de métal, voulu par Julien.
		a.texte(r, "Niveau", "NIVEAU\n%d" % n, _pose(-1.56, y + Atelier.HAUTE_HAUTEUR, -Atelier.HAUTE_ECART, -90), 0.2, POCHOIR)
		var niveau: String = def["niveaux"].keys()[n]
		# Le tableau est à droite, loin de l'eau ; la vanne est sur un tuyau de la paroi de gauche.
		_tableau(r, niveau, n, _pose(1.55, y, 0, 90))
		_vanne(r, niveau, n, _pose(-1.63, y, 1.0, -90))
		_extincteur(r, n, _pose(1.55, y, -Atelier.HAUTE_ECART, 90))
		a.logo(r, _pose(1.55, y + Atelier.HAUTE_HAUTEUR, Atelier.HAUTE_ECART, 90), 0.72)
		a.secours(r, Vector3(2.4, y + h, -3.4))
		a.secours(r, Vector3(-0.2, y + h, 3.3))
		# De l'autre côté du raccord, en face de l'ascenseur du personnel.
		var alertes: Node3D = _racine("Mur_alertes_%d" % n)
		alertes.transform = _pose(1.5, y, def["apotheme"] - _modules["gabarit"]["mur"], 180)
		r.add_child(alertes)
		_petites_alertes(alertes)
		_terminal_etage(r, n, _pose(-1.85, y, def["apotheme"] - _modules["gabarit"]["mur"], 180))
	# Au dernier niveau, le puits des clients est muré.
	a.texte(r, "Prive", "NIVEAU %d" % (niveaux.size() - 1), _pose(0, float(niveaux[-1]) + 1.62, -2.36, 180), 0.16, POCHOIR)
	_enseigne(r, "personnel_interdit", _pose(0, float(niveaux[-1]) + 1.36, -2.355, 180), 0.6)
	return r


## Petit terminal dans le mur de l'anneau, face à l'ascenseur du personnel. Origine : au sol, contre le
## mur, +Z vers l'anneau. On s'en sert debout. Deux fois moins large que celui du bureau, pour la même
## image : les yeux s'en approchent d'autant.
func _terminal_etage(r: Node3D, numero: int, pose: Transform3D) -> void:
	var a: Atelier = _atelier
	var mur: Node3D = _racine("Mur_terminal_%d" % numero)
	mur.transform = pose
	r.add_child(mur)
	_poste(mur, "Terminal_etage", "Consulter le terminal", Vector3(0, 1.55, 0), Vector2(0.7, 0.56), EcranOs.new(),
		Vector2i(1040, 800), Vector3(0, 0, 0.52))
	a.boite(mur, "Tablette", Vector3(0.54, 0.04, 0.18), Vector3(0, 1.14, 0.09), "machine", false)
	a.boite(mur, "Clavier", Vector3(0.38, 0.03, 0.12), Vector3(0, 1.175, 0.1), "sombre", false)
	a.texte(mur, "Enseigne", "TERMINAL", _pose(0, 1.94, 0.01), 0.1, POCHOIR)


## Écran de toutes les alertes. Sur pile : il sert surtout quand le courant manque. « taille » compte le
## cadre, large de « bord ».
func _ecran_alertes(mur: Node3D, nom: String, centre: Vector3, taille: Vector2, bord: float, points_par_metre: float) -> void:
	var e: EcranMoniteur = EcranMoniteur.new()
	e.name = nom
	e.sujet = Moniteur.ALERTES
	e.sur_pile = true
	e.position = centre
	mur.add_child(e)
	_cadre(e, taille, "tele", bord)
	var verre: Vector2 = taille - Vector2.ONE * 2.0 * bord
	var image: ImageAlertes = ImageAlertes.new()
	image.name = "Ecran"
	image.size = (verre * points_par_metre).round()
	_vue(e, Vector2i(image.size), image).disable_3d = true
	_verre(e, verre, {"lueur": VERT, "balayage": roundf(image.size.y / 3.0)})


## Le petit, deux fois moins large qu'un terminal d'étage : on le lit de près. Origine de « mur » : au sol.
func _petites_alertes(mur: Node3D) -> void:
	_ecran_alertes(mur, "Moniteur", Vector3(0, 1.6, 0), Vector2(0.35, 0.5), 0.03, 1241.0)


## Porte manuelle du puits de l'échelle. Origine : au sol, sur les gonds, +Z vers l'anneau.
func _issue_de_secours(r: Node3D, numero: int, pose: Transform3D) -> void:
	var a: Atelier = _atelier
	var p: PorteManuelle = PorteManuelle.new()
	p.name = "Issue_%d" % numero
	p.transform = pose
	r.add_child(p)
	var battant: AnimatableBody3D = a.mobile(p, "Battant", Vector3.ZERO)
	a.plaque(battant, "Panneau", Vector3(0.88, 2.08, 0.05), Vector3(-0.45, 1.05, 0), "machine")
	a.zone(battant, "Zone", Vector3(0.88, 2.0, 0.08), Vector3(-0.45, 1.05, 0))
	for y: float in [0.3, 1.8]:
		a.boite(battant, "Bande", Vector3(0.86, 0.1, 0.056), Vector3(-0.45, y, 0), "jaune", false)
		a.cylindre(p, "Gond", 0.03, 0.16, Vector3(0, y, 0.05), "inox", false)
	for cote: Array in [["Barre_dehors", 0.0, "TIRER"], ["Barre_dedans", 180.0, "POUSSER"]]:
		var sens: float = 1.0 if cote[1] == 0.0 else -1.0
		var commande: Interactif = a.commande(battant, cote[0], _pose(-0.45, 1.05, sens * 0.1, cote[1]), _bloc(Vector3(0.84, 0.5, 0.15)))
		var barre: Node3D = _racine("Barre")
		barre.position = Vector3(0, 0, 0.02)
		commande.add_child(barre)
		a.boite(barre, "Tige", Vector3(0.74, 0.07, 0.04), Vector3.ZERO, "couverture", false)
		for x: float in [-0.33, 0.33]:
			a.boite(commande, "Support", Vector3(0.08, 0.13, 0.06), Vector3(x, 0, -0.045), "inox", false)
		a.texte(commande, "Geste", cote[2], _pose(0, 0.2, -0.07), 0.09, POCHOIR)
	a.zone(p, "Seuil", Vector3(0.9, 2.0, 0.7), Vector3(-0.45, 1.05, 0))
	a.son(p, "Son", Vector3(-0.45, 1.05, 0.1), -4.0)
	# Panneau lumineux à pile : il reste vert sans courant.
	a.objet(p, "Boite_issue", "Boite_issue", _pose(-0.45, 2.40, 0.05))
	var plaque: MeshInstance3D = MeshInstance3D.new()
	plaque.name = "Plaque_issue"
	var image: QuadMesh = QuadMesh.new()
	image.size = Vector2(0.66, 0.66 * 118.0 / 380.0)
	plaque.mesh = image
	plaque.material_override = a.matiere("issue_secours")
	plaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plaque.position = Vector3(-0.45, 2.40, 0.12)
	p.add_child(plaque)
	# Sur batterie : elle brille encore quand tout le reste est coupé.
	_lampe(p, "Lueur_issue", Vector3(-0.45, 2.34, 0.35), 0.35, 1.6, Color(0.25, 1.0, 0.5))


## Tableau électrique d'un étage. Origine : au sol, contre la paroi, +Z vers la pièce.
func _tableau(r: Node3D, niveau: String, numero: int, pose: Transform3D) -> void:
	var a: Atelier = _atelier
	var t: TableauElectrique = TableauElectrique.new()
	t.name = "Tableau_%d" % numero
	t.niveau = niveau
	t.numero = numero
	t.transform = pose
	r.add_child(t)
	a.boite(t, "Caisson", Vector3(0.74, 1.1, 0.16), Vector3(0, 1.5, 0.08), "machine")
	a.boite(t, "Vitre", Vector3(0.64, 0.56, 0.02), Vector3(0, 1.72, 0.165), "sombre", false)
	a.boite(t, "Bande", Vector3(0.76, 0.07, 0.17), Vector3(0, 1.0, 0.09), "jaune", false)
	for x: float in [-0.2, 0.2]:
		a.cylindre(t, "Gaine", 0.035, 0.96, Vector3(x, 2.53, 0.07), "sombre", false)
	for cote: Array in [["Titres", -1.0, HORIZONTAL_ALIGNMENT_LEFT], ["Valeurs", 1.0, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var label: Label3D = a.texte(t, cote[0], "", _pose(cote[1] * 0.29, 1.97, 0.18), 0.045, VERT)
		label.shaded = false
		label.horizontal_alignment = cote[2]
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	a.texte(t, "Legende", "DISJONCTEUR", _pose(0.13, 1.33, 0.17), 0.05, POCHOIR)
	a.texte(t, "Legende_etage", "GÉNÉRAL", _pose(0.13, 1.2, 0.17), 0.05, POCHOIR)
	var commande: Interactif = a.commande(t, "Commande", _pose(-0.2, 1.24, 0.16), _bloc(Vector3(0.3, 0.34, 0.24)))
	_levier(commande, Vector3.ZERO)
	a.boite(commande, "Voyant_marche", Vector3(0.04, 0.04, 0.03), Vector3(0.11, 0.06, 0.01), "voyant_vert", false)
	a.boite(commande, "Voyant_arret", Vector3(0.04, 0.04, 0.03), Vector3(0.11, -0.06, 0.01), "voyant_rouge", false)


## Levier de marche et d'arrêt, à poser sur une face. « place » : son pied, +Z vers le joueur.
func _levier(commande: Interactif, place: Vector3) -> void:
	_atelier.boite(commande, "Socle", Vector3(0.14, 0.26, 0.04), place + Vector3(0, 0, 0.02), "sombre", false)
	var levier: Levier = Levier.new()
	levier.name = "Levier"
	levier.position = place + Vector3(0, 0, 0.03)
	commande.add_child(levier)
	_atelier.boite(levier, "Bras", Vector3(0.035, 0.035, 0.12), Vector3(0, 0, 0.06), "inox", false)
	_atelier.boite(levier, "Poignee", Vector3(0.1, 0.045, 0.045), Vector3(0, 0, 0.13), "jaune", false)


## Vanne générale d'eau d'un étage, montée sur un tuyau vertical. Origine : au sol, dans l'axe du
## tuyau, +Z vers la pièce.
func _vanne(r: Node3D, niveau: String, numero: int, pose: Transform3D) -> void:
	var a: Atelier = _atelier
	var v: VanneEau = VanneEau.new()
	v.name = "Vanne_%d" % numero
	v.niveau = niveau
	v.numero = numero
	v.transform = pose
	r.add_child(v)
	a.objet(v, "Corps", "Vanne_eau", _pose(0, 1.25, 0))
	var commande: Interactif = a.commande(v, "Commande", _pose(0, 1.25, 0.2), _bloc(Vector3(0.4, 0.4, 0.2)))
	var volant: Node3D = _racine("Volant")
	volant.position = Vector3(0, 0, 0.03)
	commande.add_child(volant)
	a.objet(volant, "Jante", "Volant", Transform3D.IDENTITY)
	a.boite(v, "Plaque", Vector3(0.5, 0.36, 0.02), Vector3(0.47, 1.25, -0.07), "sombre", false)
	a.texte(v, "Legende", "EAU", _pose(0.47, 1.35, -0.055), 0.12, POCHOIR)
	a.texte(v, "Legende_etage", "NIVEAU %d" % numero, _pose(0.47, 1.24, -0.055), 0.06, POCHOIR)
	a.texte(v, "Etat", "OUVERTE", _pose(0.47, 1.14, -0.055), 0.07, VERT)
	var alerte: Label3D = a.texte(v, "Alerte", "", _pose(0.47, 1.55, -0.055), 0.08, Color(1.0, 0.25, 0.15))
	alerte.shaded = false


## L'extérieur des puits, étage par étage : les parois, elles, vont d'un bout à l'autre de la colonne.
func _puits_lavable(r: Node3D, niveaux: Array) -> void:
	var h: float = _modules["gabarit"]["hauteur"]
	var cote: Array[Rect2] = [Rect2(0, 0, 4.7, h)]
	for n: int in niveaux.size():
		var y: float = niveaux[n]
		_atelier.lavable(r, "Paroi", Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-1.55, y, -2.35)), Vector2(4.7, h), [], cote)
		_atelier.lavable(r, "Paroi", Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(1.55, y, 2.35)), Vector2(4.7, h), [], cote)
		# Autour des portes ; au dernier niveau, le puits des clients est muré.
		var clients: Array[Rect2] = [Rect2(0, 0, 0.55, h), Rect2(2.35, 0, 0.55, h), Rect2(0.55, 2.2, 1.8, h - 2.2)]
		if n >= NIVEAUX_CLIENTS:
			clients = [Rect2(0, 0, 2.9, h)]
		_atelier.lavable(r, "Façade", Transform3D(Basis(Vector3.UP, PI), Vector3(1.45, y, -2.35)), Vector2(2.9, h), [], clients)
		var personnel: Array[Rect2] = [Rect2(0, 0, 0.3, h), Rect2(1.3, 0, 0.3, h), Rect2(0.3, 2.2, 1.0, h - 2.2),
			Rect2(1.7, 0, 0.15, h), Rect2(2.75, 0, 0.15, h), Rect2(1.85, 2.1, 0.9, h - 2.1)]
		_atelier.lavable(r, "Façade", _pose(-1.45, y, 2.35), Vector2(2.9, h), [], personnel)


## Façade d'un puits, percée d'une ouverture à chaque niveau.
func _facade(r: Node3D, nom: String, x: float, largeur: float, z: float, ouverture: float,
		hauteur: float, niveaux: Array, sommet: float) -> void:
	var bas: float = niveaux[0]
	var cote: float = (largeur - ouverture) / 2.0
	var hp: float = sommet - bas
	for s: int in [-1, 1]:
		_atelier.boite(r, nom, Vector3(cote, hp, 0.1), Vector3(x + s * (ouverture + cote) / 2.0, bas + hp / 2, z), "mur")
	for n: int in niveaux.size():
		var debut: float = float(niveaux[n]) + hauteur
		# S'arrête dans l'épaisseur de la dalle, pour ne pas affleurer le sol au seuil.
		var fin: float = sommet
		if n < niveaux.size() - 1:
			fin = float(niveaux[n + 1]) - float(_modules["gabarit"]["dalle"]) / 2.0
		_atelier.boite(r, nom, Vector3(ouverture, fin - debut, 0.1), Vector3(x, (debut + fin) / 2, z), "mur")


## Un ascenseur et ses portes. « pose » : le milieu de la cabine au niveau zéro, -Z vers la sortie.
## « puits » : largeur et profondeur à l'intérieur des parois. « nombre » : niveaux desservis depuis le bas.
func _ascenseur(r: Node3D, nom: String, enseigne: String, mat: String, pose: Transform3D, puits: Vector2,
		ouverture: float, def: Dictionary, nombre: int, depart: String) -> void:
	var a: Atelier = _atelier
	var asc: AscenseurVue = AscenseurVue.new()
	asc.name = nom
	asc.transform = pose
	asc.hauteurs = PackedFloat32Array(def["niveaux"].values().slice(0, nombre))
	asc.noms = PackedStringArray(def["noms_niveaux"].values().slice(0, nombre))
	asc.niveau_depart = def["niveaux"].keys().find(depart)
	var haut: float = asc.hauteurs[asc.niveau_depart]
	r.add_child(asc)

	var l: float = puits.x - 0.06
	var p: float = puits.y - 0.06
	var cabine: AnimatableBody3D = a.mobile(asc, "Cabine", Vector3(0, haut, 0))
	a.son(cabine, "Moteur", Vector3(0, 2.0, 0), -2.0)
	a.son(cabine, "Son", Vector3(0, 2.0, 0), -2.0)
	a.plaque(cabine, "Plancher", Vector3(l, 0.1, p), Vector3(0, -0.05, 0), "inox")
	a.plaque(cabine, "Toit", Vector3(l, 0.08, p), Vector3(0, 2.44, 0), "sombre")
	for s: float in [-1.0, 1.0]:
		a.plaque(cabine, "Cote", Vector3(0.06, 2.4, p), Vector3(s * (l / 2.0 - 0.03), 1.2, 0), "machine")
	a.plaque(cabine, "Fond", Vector3(l - 0.12, 2.4, 0.06), Vector3(0, 1.2, p / 2.0 - 0.03), "machine")
	a.boite(cabine, "Lisse_fond", Vector3(l - 0.14, 0.08, 0.03), Vector3(0, 0.95, p / 2.0 - 0.07), mat, false)
	a.reglette(cabine, "Reglette", _pose(0, 2.4, 0.3), true)
	var lampe: OmniLight3D = OmniLight3D.new()
	lampe.name = "Lampe"
	lampe.position = Vector3(0, 2.1, 0.2)
	lampe.light_color = CHAUD
	lampe.light_energy = 0.8
	lampe.omni_range = 3.0
	cabine.add_child(lampe)
	for n: int in nombre:
		a.bouton(cabine, "Commande_%d" % n, _pose(l / 2.0 - 0.1, 0.95 + n * 0.37, -0.3, -90), "voyant_vert")
		a.texte(cabine, "Numero_%d" % n, str(n), _pose(l / 2.0 - 0.07, 0.95 + n * 0.37, -0.08, -90), 0.14, POCHOIR)

	var bord: float = -puits.y / 2.0
	var grille: AnimatableBody3D = a.mobile(asc, "Grille", Vector3(0, haut + 1.1, bord + 0.05))
	a.objet(grille, "Croisillons", "Grille_ascenseur" if ouverture > 1.4 else "Grille_ascenseur_etroite", _pose(0, -1.1, 0))
	a._ajouter_collision(grille, _bloc(Vector3(ouverture, 2.2, 0.04)))

	# Le panneau d'appel est à droite de la porte en la regardant, la coupure à gauche.
	var x: float = -(ouverture / 2.0 + 0.29)
	# Au milieu du pan de mur, entre la porte et l'angle, demandé par Julien.
	var coupure: float = (ouverture / 2.0 + puits.x / 2.0 + 0.1) / 2.0
	for n: int in nombre:
		var y: float = asc.hauteurs[n]
		var porte: AnimatableBody3D = a.mobile(asc, "Porte_%d" % n, Vector3(0, y + 1.1, bord - 0.05))
		a._ajouter_collision(porte, _bloc(Vector3(ouverture, 2.2, 0.06)))
		a.objet(porte, "Lames", "Porte_ascenseur" if ouverture > 1.4 else "Porte_ascenseur_etroite", _pose(0, -1.1, 0))
		a.boite(porte, "Bande", Vector3(ouverture - 0.02, 0.12, 0.07), Vector3(0, -0.2, 0), mat, false)
		a.zone(asc, "Seuil_%d" % n, Vector3(ouverture, 2.0, 0.3), Vector3(0, y + 1.1, bord))
		_enseigne(asc, enseigne, _pose(0, y + 2.45, bord - 0.10, 180), 0.72)
		var appel: Interactif = a.bouton(asc, "Appel_%d" % n, _pose(x, y + 1.2, bord - 0.14, 180), "voyant_vert")
		a.voyant(appel, Vector3(0, 0.2, 0))
		a.son(appel, "Son", Vector3.ZERO, -4.0)
		a.bouton(asc, "Coupure_%d" % n, _pose(coupure, y + 1.2, bord - 0.14, 180), "voyant_rouge")
		_treuil(asc, n, _pose(coupure, y + 0.6, bord - 0.12, 180))
		a.texte(asc, "Etat_%d" % n, "EN SERVICE", _pose(x, y + 1.62, bord - 0.11, 180), 0.07, VERT)
		# Des pictogrammes, pas de mots : monter ou descendre, et la même chose barrée.
		a._pochoir(asc, "Pictogramme_appel", "ascenseur_appel_pochoir", _pose(x, y + 0.96, bord - 0.104, 180), Vector2.ONE * 0.13)
		a._pochoir(asc, "Pictogramme_coupure", "ascenseur_coupure_pochoir", _pose(coupure, y + 0.96, bord - 0.104, 180), Vector2.ONE * 0.15)


## La trappe du treuil, sous le bouton de coupure : une manivelle à tourner pour graisser le câble.
func _treuil(asc: Node3D, n: int, pose: Transform3D) -> void:
	var a: Atelier = _atelier
	var treuil: Interactif = a.commande(asc, "Treuil_%d" % n, pose, _bloc(Vector3(0.28, 0.36, 0.12)))
	a.objet(treuil, "Trappe", "Trappe_treuil", _pose(0, 0, -0.02))
	a.voyant(treuil, Vector3(0.088, 0.128, -0.006))
	var manivelle: Node3D = _racine("Manivelle")
	manivelle.position = Vector3(0, -0.04, 0.04)
	treuil.add_child(manivelle)
	a.objet(manivelle, "Bras", "Manivelle", Transform3D.IDENTITY)
	a.son(treuil, "Son", Vector3(0, 0, 0.1), -6.0)


func _bloc(taille: Vector3) -> BoxShape3D:
	var forme: BoxShape3D = BoxShape3D.new()
	forme.size = taille
	return forme


## Échelle du niveau n au suivant. Elles se prolongent l'une l'autre dans le même puits. À un palier
## intermédiaire, viser au-dessus de la taille fait monter, viser plus bas fait descendre.
func _echelle(r: Node3D, n: int, niveaux: Array) -> void:
	var a: Atelier = _atelier
	var bas: float = niveaux[n]
	var course: float = float(niveaux[n + 1]) - bas
	var derniere: bool = n == niveaux.size() - 2
	var ech: Echelle = Echelle.new()
	ech.name = "Echelle_%d" % n
	ech.position = Vector3(X_ECHELLE, bas, 0.43)
	ech.hauteur = course
	ech.palier_haut = Vector3(0, course + 0.02, 1.15)
	if n > 0:
		ech.palier_bas = Vector3(0, 0.02, 1.15)
	r.add_child(ech)
	var total: float = course + (1.3 if derniere else 0.0)
	for x: float in [-0.25, 0.25]:
		a.boite(ech, "Montant", Vector3(0.05, total, 0.05), Vector3(x, total / 2, -0.4), "jaune", false)
	for i: int in floori(total / 0.3):
		a.boite(ech, "Barreau", Vector3(0.5, 0.035, 0.035), Vector3(0, 0.3 + i * 0.3, -0.4), "inox", false)
	for prise_haute: bool in [false, true]:
		var de: float = course / 2.0 if prise_haute else (1.0 if n > 0 else 0.0)
		var vers: float = course + (2.0 if derniere else 1.0) if prise_haute else course / 2.0
		var prise: Interactif = Interactif.new()
		prise.name = "Prise_haut" if prise_haute else "Prise"
		prise.position = Vector3(0, (de + vers) / 2.0, -0.4)
		ech.add_child(prise)
		a._ajouter_collision(prise, _bloc(Vector3(0.7, vers - de, 0.12)))
	a.zone(ech, "Puits", Vector3(1.1, course - 0.6, 0.6), Vector3(0, course / 2 + 0.2, -0.1))
	for y: float in ([2.6, 6.0, course + 2.6] if derniere else [2.6, 6.0]):
		var lampe: OmniLight3D = OmniLight3D.new()
		lampe.name = "Veilleuse"
		lampe.position = Vector3(0, y, 0.6)
		lampe.light_color = Color(1.0, 0.25, 0.12)
		lampe.light_energy = 0.7
		lampe.omni_range = 4.0
		ech.add_child(lampe, true)
		a.boite(ech, "Veilleuse_verre", Vector3(0.12, 0.08, 0.05), Vector3(0.5, y, 0.6), "voyant_rouge", false)


# --- Modules. L'entrée est à l'origine, le fond vers -Z. ---

func _module(nom: String) -> Node3D:
	var r: Node3D = _racine(nom.capitalize())
	_atelier.commencer(nom)
	_atelier.coque(r, _modules["modules"][nom])
	_atelier.projecteurs(r)
	for bouche: Array in _bouches["modules"].get(nom, []):
		_bouche(_appui(r, nom, "Bouche", bouche[0], bouche[1]), bouche[2])
	return r


## Petite bouche d'aération au pied d'un mur, voir « bouches » dans data/ambiance.json.
func _bouche(appui: Node3D, fume: bool) -> void:
	_atelier.objet(appui, "Grille", "Bouche", _pose(0, 0, 0, 90))
	if fume:
		_vapeur(appui, Vector3(0, 0.24, 0.04), Vector3(0.1, 0.25, 1.0))


## Repère pour plaquer des meubles contre un mur, même en biais : origine au sol sur la face intérieure,
## X le long du mur, +Z vers la pièce. « cote » est le numéro du côté du contour, « decalage » la
## distance au milieu du mur.
func _appui(r: Node3D, module: String, nom: String, cote: int, decalage: float) -> Node3D:
	var appui: Node3D = _contre(PlanStation.contour(_modules["modules"][module]), cote, decalage)
	appui.name = nom
	r.add_child(appui, true)
	return appui


func _contre(points: PackedVector2Array, cote: int, decalage: float) -> Node3D:
	var a: Vector2 = points[cote]
	var b: Vector2 = points[(cote + 1) % points.size()]
	var sortie: Vector2 = (b - a).normalized().rotated(-PI / 2.0)
	var milieu: Vector2 = (a + b) / 2.0
	var appui: Node3D = Node3D.new()
	appui.transform = (Transform3D(Basis.looking_at(Vector3(sortie.x, 0, sortie.y)), Vector3(milieu.x, 0, milieu.y))
		* Transform3D(Basis.IDENTITY, Vector3(decalage, 0, _modules["gabarit"]["mur"])))
	return appui


# L'eau entre dans chaque pièce par la colonne, court sous le plafond, puis descend par un tuyau à
# raccord vers ce qui s'en sert. Tout nouvel appareil à eau reçoit le sien.

## Conduite sous le plafond, le long des murs. « etapes » : [côté, distance au milieu du mur], voir _appui.
## Deux étapes de suite sont sur le même mur ou sur deux murs voisins.
func _conduite_murale(r: Node3D, module: String, etapes: Array, mat: String = "tuyau",
		y: float = Y_CONDUITE) -> void:
	var points: Array[Vector3] = []
	var repere: Transform3D
	for i: int in etapes.size():
		var appui: Node3D = _appui(r, module, "Provisoire", etapes[i][0], 0.0)
		var nouveau: Transform3D = appui.transform
		r.remove_child(appui)
		appui.free()
		var place: Vector3 = nouveau * Vector3(etapes[i][1], y, Z_CONDUITE)
		if i > 0 and etapes[i][0] != etapes[i - 1][0]:
			var coin: Vector2 = Geometry2D.line_intersects_line(
				Vector2(points[-1].x, points[-1].z), Vector2(repere.basis.x.x, repere.basis.x.z),
				Vector2(place.x, place.z), Vector2(nouveau.basis.x.x, nouveau.basis.x.z))
			points.append(Vector3(coin.x, y, coin.y))
		points.append(place)
		repere = nouveau
	_atelier.conduite(r, points, mat)


## Tuyau à raccord contre un mur, voir _appui. « appareil » : où il s'y branche, dans le même repère.
func _arrivee(r: Node3D, module: String, nom: String, cote: int, decalage: float, appareil: Array[Vector3] = []) -> Node3D:
	var appui: Node3D = _appui(r, module, nom, cote, decalage)
	_fuite(appui)
	_brancher(appui, appareil)
	return appui


## Tuyau à raccord au milieu d'une pièce, tourné vers +X (sens 1) ou -X (sens -1).
func _arrivee_libre(r: Node3D, nom: String, position: Vector3, sens: float, appareil: Vector3) -> void:
	var appui: Node3D = _racine(nom)
	appui.transform = _pose(position.x, 0, position.z, sens * 90.0)
	r.add_child(appui)
	_fuite(appui)
	_brancher(appui, [appui.transform.affine_inverse() * appareil])


## Tuyau à raccord, voir Atelier.point_fuite, et son eau : un filet qui retombe dans la flaque, des gouttes qui s'en écartent,
## ce qui dégouline le long du tuyau et ce qui rejaillit au sol.
func _fuite(appui: Node3D, flaque: Vector3 = Vector3(0, 0.006, 0.8), rayon: float = 0.75) -> void:
	var p: PointFuite = _atelier.point_fuite(appui, flaque, rayon)
	var source: Vector3 = Vector3(0, 1.2, 0.165)
	# Lancé un peu vers le haut, le filet doit tomber au milieu de la flaque.
	var montee: float = 0.7
	var chute: float = (montee + sqrt(montee * montee + 2.0 * 9.8 * (source.y - flaque.y))) / 9.8
	var elan: Vector3 = Vector3((flaque.x - source.x) / chute, montee, (flaque.z - source.z) / chute)
	var clair: Array[Color] = [Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.42)]
	var gouttes: Array[Color] = [Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.8)]
	var jet: CPUParticles3D = _filets("Jet", 64, chute, Vector2(elan.length() * 0.96, elan.length() * 1.04), 1.8,
		[Vector2(0.0, 0.009), Vector2(0.35, 0.014), Vector2(1.0, 0.019)], 7.0, 0.35, clair)
	var voile: CPUParticles3D = _filets("Voile", 120, chute * 0.95, Vector2(elan.length() * 0.75, elan.length() * 1.15), 9.0,
		[Vector2(0.0, 0.006), Vector2(0.5, 0.012), Vector2(1.0, 0.012)], 3.0, 0.0, gouttes)
	for eau: CPUParticles3D in [jet, voile]:
		eau.direction = elan.normalized()
		eau.gravity = Vector3(0, -9.8, 0)
	var suinte: CPUParticles3D = _filets("Suintement", 16, 0.72, Vector2(0.1, 0.3), 3.0,
		[Vector2(0.0, 0.008), Vector2(1.0, 0.013)], 4.0, 0.0, gouttes)
	suinte.direction = Vector3.DOWN
	suinte.gravity = Vector3(0, -3.6, 0)
	suinte.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	suinte.emission_box_extents = Vector3(0.03, 0.02, 0.004)
	suinte.position = Vector3(0, -0.11, -0.030)
	var rejaillit: CPUParticles3D = _filets("Rejaillit", 110, 0.36, Vector2(0.8, 2.3), 64.0,
		[Vector2(0.0, 0.010), Vector2(0.4, 0.019), Vector2(1.0, 0.009)], 2.6, 0.0, gouttes)
	rejaillit.direction = Vector3.UP
	rejaillit.gravity = Vector3(0, -9.8, 0)
	rejaillit.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	rejaillit.emission_sphere_radius = 0.07
	rejaillit.position = flaque - source + Vector3(0, 0.02, 0)
	p.add_child(jet)
	jet.position = source
	for eau: CPUParticles3D in [voile, suinte, rejaillit]:
		jet.add_child(eau)
	for eau: CPUParticles3D in [jet, voile, suinte, rejaillit]:
		eau.emitting = false


func _brancher(appui: Node3D, appareil: Array[Vector3]) -> void:
	for bout: Vector3 in appareil:
		_atelier.conduite(appui, [Vector3(0, bout.y, Z_CONDUITE), bout])


func _culture() -> Node3D:
	var r: Node3D = _module("culture")
	var a: Atelier = _atelier
	var places: Array[Vector2] = [Vector2(-2.4, -2.5), Vector2(-3.1, -4.3), Vector2(-3.8, -6.1),
		Vector2(2.4, -2.5), Vector2(3.1, -4.3), Vector2(3.8, -6.1)]
	for k: int in places.size():
		var p: Vector2 = places[k]
		_bac(r, k, Vector3(p.x, 0, p.y))
		var lueur: OmniLight3D = OmniLight3D.new()
		lueur.name = "Lueur"
		lueur.position = Vector3(p.x * 0.72, 1.3, p.y)
		lueur.light_color = Color(0.3, 1.0, 0.35)
		lueur.light_energy = 0.45
		lueur.omni_range = 2.8
		r.add_child(lueur, true)
	# Une conduite par rangée, et une arrivée derrière chaque bac, tournée vers l'allée.
	for s: float in [-1.0, 1.0]:
		var rangee: Vector3 = Vector3(s * 0.7, 0, -1.8).normalized()
		var conduite: Array[Vector3] = []
		for k: int in places.size():
			if signf(places[k].x) != s:
				continue
			var bac: Vector3 = Vector3(places[k].x, 0, places[k].y)
			var pied: Vector3 = bac + rangee * 0.78 - Vector3(s * 0.2, 0, 0)
			_arrivee_libre(r, "Arrivee_bac_%d" % k, pied, -s, bac + Vector3(0, 0.3, 0))
			conduite.append(pied + Vector3(-s * Z_CONDUITE, Y_CONDUITE, 0))
		conduite.push_front(conduite[0] + rangee * ((conduite[0].z + 0.1) / -rangee.z))
		a.conduite(r, conduite)
	# De chaque côté de l'entrée, un écran dans le mur : la pousse des cuves de cette rangée.
	for cote: Array in [["Ecran_gauche", 0, -2.8], ["Ecran_droite", 4, 2.8]]:
		var mur: Node3D = _appui(r, "culture", cote[0], cote[1], cote[2])
		_moniteur(mur, Moniteur.CULTURES, "jaune").numero = 1 if cote[1] == 0 else 2
	a.neon(r, Vector3(0, 3.0, -2.2), 0.9, 6.0, true, false, VERT.lerp(BLANC, 0.6))
	a.neon(r, Vector3(0, 3.0, -6.0), 0.9, 6.0, false, false, VERT.lerp(BLANC, 0.6))
	a.secours(r, Vector3(0, 3.0, -4.1))
	_camera_securite(r)
	_atelier.boitier_electrique(_appui(r, "culture", "Appui_boitier", 5, -1.45))
	return r


## Bac d'algues : elles montent dans le verre en poussant. Le voyant est tourné vers l'allée et l'entrée.
func _bac(r: Node3D, numero: int, position: Vector3) -> void:
	var a: Atelier = _atelier
	var b: BacVue = BacVue.new()
	b.name = "Bac_%d" % numero
	b.numero = numero
	b.position = position
	r.add_child(b)
	a.habiller(a.cylindre(b, "Socle", 0.62, 0.5, Vector3(0, 0.25, 0), "machine"), "Bac_socle")
	var cote: float = -signf(position.x)
	a.texte(b, "Numero", str(numero + 1), _pose(cote * 0.45, 0.25, 0.45, cote * 45.0), 0.3, BLANC)
	a.cylindre(b, "Verre", 0.52, 1.5, Vector3(0, 1.25, 0), "vitre")
	a.cylindre(b, "Crasse", 0.527, 1.48, Vector3(0, 1.25, 0), "crasse", false)
	a.habiller(a.cylindre(b, "Couvercle", 0.62, 0.2, Vector3(0, 2.1, 0), "machine"), "Bac_couvercle")
	a.cylindre(b, "Tuyau", 0.07, 0.9, Vector3(0, 2.6, 0), "tuyau", false)
	var algues: Node3D = _racine("Algues")
	algues.position = Vector3(0, 0.51, 0)
	b.add_child(algues)
	a.cylindre(algues, "Masse", 0.48, 1.46, Vector3(0, 0.73, 0), "algues", false)
	var forme: CylinderShape3D = CylinderShape3D.new()
	forme.radius = 0.6
	forme.height = 1.45
	var commande: Interactif = a.commande(b, "Commande", _pose(0, 1.25, 0), forme)
	a.voyant(commande, Vector3(-signf(position.x) * 0.45, 0.85, 0.45))
	a.son(b, "Son", Vector3(0, 2.0, 0), -6.0)


## Réfectoire : les tables à l'entrée, puis le bar, et la cuisine derrière lui, avec le passage à droite.
func _cuisine() -> Node3D:
	var r: Node3D = _module("cuisine")
	var a: Atelier = _atelier
	# Libre-service à l'entrée, à gauche : la machine d'abord, à portée de la porte. L'eau arrive par la
	# colonne, passe au-dessus d'elle et descend sur son côté.
	_machine_a_pate(_appui(r, "cuisine", "Appui_entree", 0, -4.35))
	_conduite_murale(r, "cuisine", [[0, -5.65], [0, -3.2]])
	_arrivee(r, "cuisine", "Arrivee_machine", 0, -3.2, [Vector3(-0.4, 0.4, 0.08)])
	# Tables alignées sur les murs latéraux, qui s'écartent. Le fond est vers +X à gauche, vers -X à droite.
	for cote: Array in [["Tables_gauche", 0, -2.3, 0.25], ["Tables_droite", 4, 3.5, 0.85]]:
		var mur: Node3D = _appui(r, "cuisine", cote[0], cote[1], 0.0)
		_table(mur, "Table_2", cote[2], 2)
		_table(mur, "Table_4", cote[3], 4)
		# Une petite lampe au mur au-dessus de chaque table : on y voit les visages de ceux qui mangent.
		for table: Array in [[cote[2], 0.35], [cote[3], 0.65]]:
			a.objet(mur, "Applique", "Applique", _pose(table[0], 1.95, 0))
			a.objet(mur, "Tube", "Applique_verre", _pose(table[0], 1.95, 0), "tube_chaud")
			_lampe(mur, "Lampe_table", Vector3(table[0], 1.75, float(table[1]) + 0.1), 0.55, 2.6, CHAUD)
	a.habiller(a.boite(r, "Comptoir", Vector3(8.5, 1.0, 0.6), Vector3(-1.25, 0.5, -7.9), "machine"), "Comptoir", _pose(-1.25, 0, -8.2))
	a.logo(r, _pose(-1.25, 0.53, -7.6), 0.85)
	a.habiller(a.boite(r, "Plateau", Vector3(8.6, 0.06, 0.8), Vector3(-1.25, 1.03, -7.85), "inox"))
	# À gauche, il finit contre le mur, coupé en biais. À droite, c'est le passage.
	a.habiller(a.boite(r, "Comptoir_bout", Vector3(0.34, 1.0, 0.6), Vector3(-5.72, 0.5, -7.9), "machine"))
	a.objet(r, "Bout", "Comptoir_bout", _pose(-1.25, 0, -8.2))
	a.habiller(a.boite(r, "Plateau_bout", Vector3(0.27, 0.06, 0.8), Vector3(-5.685, 1.03, -7.85), "inox"))
	# Pas de tabouret au bout gauche : la grande table est derrière, et on doit pouvoir s'y asseoir.
	for k: int in range(1, 6):
		_tabouret(r, Vector3(-4.4 + k * 1.3, 0, -6.95), 0.74, "Tabouret_bar")
	# Barre de repose-pieds, tout le long.
	a.boite(r, "Repose_pieds", Vector3(8.56, 0.045, 0.045), Vector3(-1.38, 0.27, -7.36), "inox", false)
	for x: float in [-5.2, -2.6, 0.0, 2.7]:
		a.boite(r, "Patte", Vector3(0.05, 0.03, 0.24), Vector3(x, 0.27, -7.48), "sombre", false)
	# Derrière le bar : le rangement, et l'écran face aux clients.
	var gauche: Node3D = _appui(r, "cuisine", "Appui_gauche", 1, 0.0)
	_etagere(gauche, "Rangement_haut", -1.55, 1.2, [0.1, 0.6, 1.1, 1.6, 2.1], 0)
	_etagere(gauche, "Rangement_bas", 0.55, 2.8, [0.1, 0.6, 1.1], 3)
	_ecran_salle(gauche, Vector3(0.55, 2.1, 0), Vector2(2.6, 1.55), 0.35)
	var droite: Node3D = _appui(r, "cuisine", "Appui_droite", 3, -0.4)
	_armoire_froide(droite, -0.75)
	a.habiller(a.boite(droite, "Plan_de_travail", Vector3(1.44, 0.92, 0.7), Vector3(0.78, 0.46, 0.35), "inox"), "Plan_de_travail", _pose(0.78, 0, 0))
	for y: float in [1.45, 1.95]:
		a.objet(droite, "Etagere", "Etagere_cuisine", _pose(0.78, y, 0))
		_provisions(droite, 0.78, 1.44, y + 0.02, 0.175, int(y * 10.0))
	a.retro(droite, "Micro_ondes", "Micro_ondes", _pose(1.16, 0.92, 0.22), 0.5)
	# L'enseigne pend au-dessus du comptoir, face à ceux qui entrent. Le comptoir luit de ses couleurs.
	a.objet(r, "Enseigne_neon", "Enseigne_bar", _pose(1.75, 2.36, -7.72))
	_lampe(r, "Lueur_enseigne", Vector3(2.0, 2.15, -7.25), 1.1, 4.0, Color(1.0, 0.16, 0.34))
	_lampe(r, "Lueur_enseigne", Vector3(1.2, 2.0, -7.4), 0.6, 2.6, Color(0.42, 1.0, 0.12))
	a.neon(r, Vector3(0, 3.0, -3.4), 1.3, 7.0, true)
	a.neon(r, Vector3(-1.2, 3.0, -6.8), 1.4, 7.0, true)
	a.neon(r, Vector3(0, 3.0, -9.9), 1.0, 6.5)
	a.secours(r, Vector3(0.5, 3.0, -5.0), 7.0)
	a.secours(r, Vector3(0.5, 3.0, -9.0), 6.0)
	_camera_securite(r)
	_atelier.boitier_electrique(_appui(r, "cuisine", "Appui_boitier", 5, -1.45))
	return r


## Étagère de rangement contre un mur. « x » : son milieu. « planches » : leurs hauteurs.
func _etagere(mur: Node3D, nom: String, x: float, largeur: float, planches: Array, suite: int) -> void:
	var a: Atelier = _atelier
	var haut: float = planches[-1]
	# Fond et planches tiennent entre les montants, sans face commune : elle clignoterait.
	var dedans: float = largeur - 0.06
	a.habiller(a.boite(mur, nom, Vector3(dedans, haut, 0.04), Vector3(x, haut / 2.0, 0.02), "sombre"),
		"Rayonnage_haut" if haut > 1.5 else "Rayonnage_bas", _pose(x, 0, 0))
	for cote: float in [-0.5, 0.5]:
		a.habiller(a.boite(mur, "Montant", Vector3(0.05, haut, 0.45), Vector3(x + cote * largeur, haut / 2.0, 0.225), "machine"))
	for i: int in planches.size():
		a.habiller(a.boite(mur, "Planche", Vector3(dedans, 0.04, 0.39), Vector3(x, planches[i], 0.24), "inox"))
		if i < planches.size() - 1:
			_provisions(mur, x, largeur - 0.2, planches[i] + 0.02, 0.24, suite + i)


## Rangée de bidons, de caisses et de boîtes posée sur une planche. « suite » change leur ordre.
func _provisions(mur: Node3D, x: float, largeur: float, y: float, z: float, suite: int) -> void:
	var places: int = floori(largeur / 0.34)
	for k: int in places:
		var place: Vector3 = Vector3(x + (k - (places - 1) / 2.0) * 0.34, y, z)
		var modele: String = {0: "Caisse", 1: "Bidon", 2: "Boites", 3: "Bonbonne", 4: "Caisse", 6: "Boites"}.get((k * 2 + suite * 3) % 7, "")
		if modele != "":
			_atelier.objet(mur, "Provision", modele, _pose(place.x, place.y, place.z, ((k * 7 + suite * 5) % 5 - 2) * 4.0))


## Écran de Canal K-M, la chaîne du conglomérat, voir EcranSalle. « taille » compte le cadre.
func _ecran_salle(mur: Node3D, centre: Vector3, taille: Vector2, lueur: float) -> void:
	var e: EcranSalle = EcranSalle.new()
	e.name = "Ecran_salle"
	e.position = centre
	mur.add_child(e)
	_cadre(e, taille, "tele_boutons")
	var image: ImageSalle = ImageSalle.new()
	image.name = "Ecran"
	image.size = Vector2(1140, 660)
	_vue(e, Vector2i(1140, 660), image).disable_3d = true
	_verre(e, taille - Vector2(0.1, 0.1), {"lueur": VERT, "balayage": 220.0})
	_lampe(e, "Lueur", Vector3(0, 0, 0.7), lueur, 3.5, VERT)


## Machine à pâte et à jus, de gauche à droite : la trémie, puis l'écran, un bouton par recette et le
## plateau de sortie.
func _machine_a_pate(appui: Node3D) -> void:
	var a: Atelier = _atelier
	var m: MachineVue = MachineVue.new()
	m.name = "Machine_a_pate"
	appui.add_child(m)
	a.habiller(a.boite(m, "Caisson", Vector3(1.6, 1.9, 0.9), Vector3(0, 0.95, 0.45), "machine"), "Distributeur")
	var tremie: Interactif = a.commande(m, "Tremie", _pose(-0.45, 1.3, 1.0), _bloc(Vector3(0.56, 0.5, 0.3)))
	a.boite(tremie, "Bac", Vector3(0.5, 0.4, 0.22), Vector3.ZERO, "inox", false)
	a.boite(tremie, "Ouverture", Vector3(0.42, 0.02, 0.14), Vector3(0, 0.2, 0.01), "sombre", false)
	# Pas de nom : « IN », une flèche, et ce qui a débordé disent assez que la matière entre par là.
	a.objet(tremie, "Habit", "Tremie", Transform3D.IDENTITY)
	a.texte(m, "Legende_tremie", "IN", _pose(-0.53, 1.265, 1.122), 0.2, POCHOIR)
	var image: ImageMachine = ImageMachine.new()
	image.name = "Ecran"
	image.size = Vector2(396, 264)
	_vue(m, Vector2i(396, 264), image).disable_3d = true
	_verre(m, Vector2(0.6, 0.4), {"lueur": VERT, "balayage": 88.0})
	_encastrer(m, Vector3(0.36, 1.61, 0.9), Vector2(0.7, 0.5), "jaune")
	for recette: Array in [[Mains.PATE, "NUTRI-G", 0.1], [Mains.JUS, "FLUX", 0.5]]:
		var commande: Interactif = a.bouton(m, "Commande_" + recette[0], _pose(recette[2], 1.2, 0.94), "jaune")
		a.voyant(commande, Vector3(0.16, 0, 0))
		a.texte(commande, "Legende", recette[1], _pose(0, -0.095, 0.045), 0.055 if recette[0] == Mains.JUS else 0.042, POCHOIR)
	var sortie: Interactif = a.commande(m, "Sortie", _pose(0.3, 0.86, 1.12), _bloc(Vector3(0.94, 0.24, 0.46)))
	# Un plateau large sous les deux boutons : la pâte sort sous le sien, le jus aussi.
	a.boite(sortie, "Plateau", Vector3(0.92, 0.04, 0.44), Vector3(0, -0.105, 0), "inox", false)
	a.boite(sortie, "Rebord", Vector3(0.92, 0.04, 0.02), Vector3(0, -0.065, 0.2), "inox", false)
	for cote: float in [-0.4, 0.4]:
		a.boite(sortie, "Equerre", Vector3(0.04, 0.16, 0.3), Vector3(cote, -0.205, -0.07), "sombre", false)
	a.objet(m, "Coulures", "Coulures_becs", _pose(0.3, 1.085, 0.902))
	a.portion(sortie, Mains.PATE, Vector3(-0.2, -0.084, 0))
	a.verre(sortie, Mains.JUS, Vector3(0.2, -0.084, 0))
	# Les filtres se nettoient par une trappe, sous la trémie.
	var trappe: Interactif = a.commande(m, "Trappe", _pose(-0.46, 0.5, 0.92), _bloc(Vector3(0.6, 0.62, 0.2)))
	a.objet(trappe, "Porte", "Trappe_filtres", _pose(0, 0, -0.02))
	a.texte(trappe, "Legende", "FILTRES", _pose(-0.02, 0.185, 0.010), 0.085, POCHOIR)
	_enseigne(trappe, "filtres", _pose(-0.02, 0.105, 0.006), 0.19)
	a.voyant(trappe, Vector3(0.19, -0.18, 0.045))
	_vapeur(m, Vector3(0, 2.72, 0.5), Vector3(0, 0.35, 1.0), true)
	a.logo(m, _pose(-0.46, 1.72, 0.9), 0.3, true)
	a.son(m, "Son", Vector3(0, 1.5, 1.0), 0.0)
	a.son(m, "Moteur", Vector3(0, 1.0, 1.0), -10.0)


## Armoire réfrigérée contre un mur, à l'ouverture du bar : les pâtes en bas, les jus en haut.
func _armoire_froide(mur: Node3D, x: float) -> void:
	var a: Atelier = _atelier
	var f: ArmoireFroide = ArmoireFroide.new()
	f.name = "Armoire_froide"
	f.position = Vector3(x, 0, 0)
	mur.add_child(f)
	a.habiller(a.boite(f, "Socle", Vector3(1.46, 0.9, 0.75), Vector3(0, 0.45, 0.375), "inox"), "Armoire_froide")
	a.habiller(a.boite(f, "Fond", Vector3(1.36, 1.06, 0.05), Vector3(0, 1.43, 0.025), "faience"))
	a.habiller(a.boite(f, "Bandeau", Vector3(1.36, 0.14, 0.72), Vector3(0, 2.03, 0.36), "machine"))
	for cote: float in [-0.705, 0.705]:
		a.habiller(a.boite(f, "Cote", Vector3(0.05, 1.2, 0.75), Vector3(cote, 1.5, 0.375), "inox"))
	a.objet(f, "Tube", "Tube", _pose(0, 1.94, 0.62), "tube_blanc")
	_lampe(f, "Lumiere", Vector3(0, 1.75, 0.68), 0.5, 2.6)
	a.texte(f, "Texte", "NUTRI-G ET FLUX", _pose(0, 2.045, 0.77), 0.09, POCHOIR)
	_passe_plat(f, "Passe_pate", Mains.PATE, "la portion de Nutri-G", Vector3(0, 0.9, 0.4))
	_passe_plat(f, "Passe_jus", Mains.JUS, "le verre de Flux", Vector3(0, 1.435, 0.4))
	for porte: Array in [["Porte_gauche", -1.0], ["Porte_droite", 1.0]]:
		var battant: Node3D = _racine(porte[0])
		battant.position = Vector3(porte[1] * 0.73, 1.43, 0.77)
		f.add_child(battant)
		a.boite(battant, "Vitre", Vector3(0.71, 1.04, 0.015), Vector3(porte[1] * -0.36, 0, 0), "vitre", false)
		a.boite(battant, "Poignee", Vector3(0.03, 0.4, 0.04), Vector3(porte[1] * -0.66, 0, 0.03), "sombre", false)
	a.commande(f, "Commande", _pose(0, 1.43, 0.8), _bloc(Vector3(1.46, 1.1, 0.06))).libelle = "Ouvrir l'armoire froide"
	a.son(f, "Son", Vector3(0, 1.4, 0.8), -6.0)
	# Plus large que la portée du joueur, pour ne pas se refermer pendant qu'il s'en sert.
	a.zone(f, "Devant", Vector3(4.0, 2.0, 2.6), Vector3(0, 1.0, 2.05))


## Étage de l'armoire froide pour un plat. Huit au plus sont montrés ; le texte donne le vrai compte.
func _passe_plat(r: Node3D, nom: String, plat: String, designation: String, position: Vector3) -> void:
	var a: Atelier = _atelier
	var p: PassePlat = PassePlat.new()
	p.name = nom
	p.plat = plat
	p.designation = designation
	p.position = position
	r.add_child(p)
	a.boite(p, "Tapis", Vector3(1.3, 0.012, 0.62), Vector3(0, 0.006, 0), "sombre", false)
	a.commande(p, "Commande", _pose(0, 0.1, 0), _bloc(Vector3(1.3, 0.2, 0.7)))
	var portions: Node3D = _racine("Portions")
	portions.position = Vector3(0, 0.013, 0)
	p.add_child(portions)
	for k: int in 8:
		var place: Vector3 = Vector3(-0.45 + 0.3 * (k % 4), 0, 0.15 - 0.3 * floori(k / 4.0))
		if plat == Mains.JUS:
			a.verre(portions, "Verre", place)
		else:
			a.portion(portions, "Portion", place)


## Pharmacie murale. Origine : au sol, contre la paroi, +Z vers la pièce.
func _pharmacie(mur: Node3D) -> void:
	var a: Atelier = _atelier
	a.objet(mur, "Coffret", "Pharmacie", Transform3D.IDENTITY)
	a.boite(mur, "Bandeau", Vector3(0.58, 0.11, 0.01), Vector3(0, 1.87, 0.186), "vert_soin", false)
	a.texte(mur, "Enseigne", "PHARMACIE", _pose(0, 1.87, 0.194), 0.06, Color.WHITE)
	var p: PassePlat = PassePlat.new()
	p.name = "Kits"
	p.plat = Mains.KIT
	p.designation = "le kit médical"
	p.meuble = "la pharmacie"
	mur.add_child(p)
	a.commande(p, "Commande", _pose(0, 1.45, 0.1), _bloc(Vector3(0.62, 0.66, 0.2)))
	var kits: Node3D = _sur(p, "Portions", Vector3.ZERO)
	for k: int in 4:
		_forme_kit(_sur(kits, "Kit", Vector3(-0.145 + 0.29 * (k % 2), 1.2 + 0.32 * floori(k / 2.0), 0.1)))


## Kit médical : une boîte blanche à croix verte.
func _forme_kit(p: Node3D) -> void:
	var a: Atelier = _atelier
	a.objet(p, "Boite", "Kit_medical", Transform3D.IDENTITY)
	a.boite(p, "Croix", Vector3(0.08, 0.026, 0.006), Vector3(0, 0, 0.052), "vert_soin", false)
	a.boite(p, "Croix", Vector3(0.026, 0.08, 0.007), Vector3(0, 0, 0.052), "vert_soin", false)


func _sur(parent: Node3D, nom: String, place: Vector3) -> Node3D:
	var n: Node3D = _racine(nom)
	n.position = place
	parent.add_child(n, true)
	return n


## Petite table de réfectoire, un bout contre le mur du repère « mur » (voir _appui).
## « places » : 2 (face à face) ou 4 (deux de chaque côté).
func _table(mur: Node3D, nom: String, decalage: float, places: int) -> void:
	var a: Atelier = _atelier
	var longueur: float = 0.7 if places == 2 else 1.3
	a.habiller(a.boite(mur, nom, Vector3(0.75, 0.05, longueur), Vector3(decalage, 0.75, longueur / 2.0), "inox"),
		"Table_deux" if places == 2 else "Table_quatre", _pose(decalage, 0, 0))
	a.habiller(a.cylindre(mur, "Pied_table", 0.06, 0.72, Vector3(decalage, 0.36, longueur / 2.0), "sombre"))
	for s: int in [-1, 1]:
		for z: float in ([0.35] if places == 2 else [0.35, 0.95]):
			_tabouret(mur, Vector3(decalage + s * 0.62, 0, z), 0.46, "Siege", -90.0 * s)


## « hauteur » : milieu de l'assise.
func _tabouret(parent: Node3D, position: Vector3, hauteur: float, modele: String, lacet: float = 0.0) -> void:
	_atelier.habiller(_atelier.cylindre(parent, "Tabouret", 0.19, 0.08, position + Vector3(0, hauteur, 0), "tuyau"), modele,
		_pose(position.x, position.y, position.z, lacet))


## Une allée au milieu. À gauche le courant : pupitre, réacteur, générateur de secours. À droite l'eau
## et l'oxygène, dans l'ordre où l'eau passe : cuve, filtration, électrolyseur.
func _technique() -> Node3D:
	var r: Node3D = _module("technique")
	var a: Atelier = _atelier
	# Une zone par mur : l'électricité à gauche, l'eau à droite, l'oxygène au fond, face à l'entrée.
	_marquer_zone(r, -1.0, "jaune", "ÉLECTRICITÉ")
	_marquer_zone(r, 1.0, "bleu_vif", "EAU")
	a.boite(r, "Bande_oxygene", Vector3(7.7, 0.012, 0.1), Vector3(0, 0.006, -9.6), "faience", false)
	a.texte(r, "Zone", "OXYGÈNE ET HYDROGÈNE", Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.013, -9.35)), 0.2, POCHOIR)
	a.habiller(a.cylindre(r, "Reacteur", 0.95, 2.4, Vector3(-2.85, 1.2, -5.9), "machine"), "Reacteur", _pose(-2.85, 0, -5.9))
	# Le cœur éclaire le sol et le mur entre ses barreaux.
	_lampe(r, "Lueur_reacteur", Vector3(-1.75, 1.3, -6.9), 0.9, 4.5, Color(1.0, 0.42, 0.12))
	_enseigne(r, "reacteur", _pose(-2.2, 2.6, -4.7, 35), 0.8, true)
	# Sur le réacteur, face à l'allée : l'uranium qui lui reste.
	_boitier(r, "Reserve_uranium", "uranium", _pose(-2.17, 1.35, -4.93, 35), "jaune")
	_refroidissement(r, _pose(-1.9, 1.05, -5.9, 90))
	# La vapeur de ce circuit suit un gros conduit et sort plus loin, par une grille à volets.
	_grille(_appui(r, "technique", "Appui_grille", 1, 1.97))
	# Le courant part du réacteur vers la colonne, par un chemin de câbles au plafond.
	a.boite(r, "Cable", Vector3(0.1, 0.45, 0.1), Vector3(-2.85, 2.62, -5.9), "sombre", false)
	a.boite(r, "Cable", Vector3(0.95, 0.08, 0.1), Vector3(-2.33, 2.89, -5.9), "sombre", false)
	a.boite(r, "Chemin_cables", Vector3(0.3, 0.06, 5.85), Vector3(-1.8, 2.89, -3.125), "machine", false)
	var secours: Node3D = _appui(r, "technique", "Appui_secours", 1, 0.55)
	# Il allume les lampes de secours quand le réacteur s'arrête.
	a.habiller(a.boite(secours, "Groupe_electrogene", Vector3(1.4, 0.95, 0.7), Vector3(0, 0.475, 0.35), "machine"), "Groupe_electrogene")
	a.cylindre(secours, "Echappement", 0.06, 2.1, Vector3(-0.5, 1.95, 0.2), "tuyau", false)
	_enseigne(secours, "generateur", _pose(0, 1.75, 0.29))
	var cuve: Node3D = _appui(r, "technique", "Appui_cuve", 3, 2.95)
	a.habiller(a.cylindre(cuve, "Cuve_eau_propre", 0.6, 2.2, Vector3(0, 1.1, 0.75), "inox"), "Cuve_eau", _pose(0, 0, 0.75))
	_enseigne(cuve, "cuve_eau", _pose(0, 2.5, 0.9), 0.66, true)
	_conduite_murale(r, "technique", [[4, 1.9], [4, 1.35]])
	# Le tuyau longe les murs sous l'écran jusqu'à la cuve.
	_arrivee(r, "technique", "Arrivee_cuve", 4, 1.35)
	_conduite_murale(r, "technique", [[4, 1.35], [3, 2.95]], "tuyau", 0.4)
	var eau: Node3D = _appui(r, "technique", "Appui_filtration", 3, 0.95)
	a.habiller(a.boite(eau, "Filtration", Vector3(1.6, 0.9, 0.7), Vector3(0, 0.45, 0.35), "machine"), "Filtration")
	for x: float in [-0.5, 0.0, 0.5]:
		a.habiller(a.cylindre(eau, "Filtre", 0.17, 0.75, Vector3(x, 1.27, 0.35), "bleu"))
	a.conduite(eau, [Vector3(0.75, 0.4, 0.3), Vector3(1.85, 0.4, 0.3)])
	var filtration: FiltrationVue = FiltrationVue.new()
	filtration.name = "Recyclage"
	eau.add_child(filtration)
	a.boite(filtration, "Vitre", Vector3(1.0, 0.3, 0.02), Vector3(-0.1, 0.62, 0.71), "sombre", false)
	a.texte(filtration, "Etat", "", _pose(-0.1, 0.62, 0.725), 0.09, VERT).shaded = false
	var zone: BoxShape3D = BoxShape3D.new()
	zone.size = Vector3(1.6, 1.7, 0.74)
	a.voyant(a.commande(filtration, "Commande", _pose(0, 0.85, 0.35), zone), Vector3(0.6, -0.23, 0.36))
	a.son(filtration, "Son", Vector3(0, 1.0, 0.35), -6.0)
	a.son(filtration, "Moteur", Vector3(0, 0.5, 0.35), -16.0)
	_enseigne(eau, "filtration", _pose(0, 2.1, 0.0))
	# La glace fond ici, et l'eau passe dans les filtres voisins.
	var glace: Node3D = _appui(r, "technique", "Appui_fondoir", 3, -1.0)
	a.habiller(a.boite(glace, "Fondoir", Vector3(1.3, 0.9, 0.7), Vector3(0, 0.45, 0.35), "machine"), "Fondoir")
	a.conduite(glace, [Vector3(0.6, 0.4, 0.3), Vector3(1.25, 0.4, 0.3)])
	var fondoir: FondoirVue = FondoirVue.new()
	fondoir.name = "Fonte"
	glace.add_child(fondoir)
	var blocs: Node3D = _racine("Glace")
	fondoir.add_child(blocs)
	for bloc: Array in [[-0.18, 0.15, 0.32], [0.13, 0.17, 0.4], [0.44, 0.15, 0.3], [0.0, 0.4, 0.38], [0.32, 0.41, 0.36]]:
		a.boite(blocs, "Bloc", Vector3(0.28, 0.24, 0.3), Vector3(bloc[0], 0.9 + bloc[1], bloc[2]), "faience", false)
	a.boite(fondoir, "Tremie", Vector3(1.0, 0.6, 0.6), Vector3(0.13, 1.21, 0.35), "vitre", false)
	_tableau_de_bord(fondoir, Vector3(1.3, 1.5, 0.74), 0.55, 0.71, Vector3(0.52, 0.55, 0.0))
	_enseigne(glace, "fondoir", _pose(0, 2.1, 0.0))
	var oxygene: Node3D = _appui(r, "technique", "Appui_electrolyseur", 2, 3.05)
	a.habiller(a.boite(oxygene, "Electrolyseur", Vector3(1.25, 1.7, 0.7), Vector3(0, 0.85, 0.35), "machine"), "Electrolyseur")
	var electrolyseur: ElectrolyseurVue = ElectrolyseurVue.new()
	electrolyseur.name = "Electrolyse"
	oxygene.add_child(electrolyseur)
	_commande_machine(electrolyseur, Vector3(1.25, 1.7, 0.74), 0.71, Vector3(0.45, 0.6, 0.0))
	var image: ImageElectrolyseur = ImageElectrolyseur.new()
	image.name = "Ecran"
	image.size = Vector2(760, 600)
	_vue(electrolyseur, Vector2i(760, 600), image).disable_3d = true
	_verre(electrolyseur, Vector2(0.95, 0.75), {"lueur": VERT, "balayage": 200.0})
	_encastrer(electrolyseur, Vector3(0, 1.2, 0.7), Vector2(1.05, 0.85), "faience")
	_enseigne(oxygene, "electrolyseur", _pose(0, 1.87, 0.62))
	# L'eau monte du fondoir et redescend dans l'électrolyseur.
	_conduite_murale(r, "technique", [[3, -1.55], [2, 3.45]])
	a.conduite(glace, [Vector3(-0.55, Y_CONDUITE, Z_CONDUITE), Vector3(-0.55, 0.8, Z_CONDUITE)])
	a.conduite(oxygene, [Vector3(0.4, Y_CONDUITE, Z_CONDUITE), Vector3(0.4, 1.6, Z_CONDUITE)])
	_oxygene(r, oxygene)
	# Lumière froide du côté de l'eau, chaude du côté du courant.
	a.neon(r, Vector3(2.3, 3.0, -6.6), 0.6, 5.0, false, true)
	a.neon(r, Vector3(0, 3.0, -9.4), 0.6, 5.0)
	# Écran de l'électricité dans le mur de gauche.
	_moniteur(_appui(r, "technique", "Mur_electricite", 0, -1.5), Moniteur.ELECTRICITE, "jaune").sur_pile = true
	# À côté, le poste qui regroupe toutes les commandes. Sur pile : le réacteur ne se relance que d'ici.
	var poste: Node3D = _appui(r, "technique", "Appui_poste", 0, -0.35)
	_console(poste, "Console_poste", Vector3(1.3, 0.85, 0.45))
	_poste(poste, "Poste_commande", "S'asseoir au poste de commande", Vector3(0, 1.5, 0), Vector2(1.4, 1.1),
		EcranTechnique.new(), Vector2i(1040, 800), Vector3(0, 0, 1.05)).sur_pile = true
	_enseigne(poste, "pupitre", _pose(0, 2.3, 0.0))
	_armoire_a_bandes(_appui(r, "technique", "Bandes_technique", 0, 0.75))
	# En face, l'écran de l'eau et de l'oxygène.
	_moniteur(_appui(r, "technique", "Mur_eau", 4, 0.0), Moniteur.EAU, "bleu_vif").sur_pile = true
	a.neon(r, Vector3(0, 3.0, -2.2), 0.9, 6.0, true)
	a.neon(r, Vector3(-1.2, 3.0, -6.4), 1.0, 6.5, false, true, Color(1.0, 0.45, 0.2))
	a.secours(r, Vector3(0, 3.0, -3.6))
	a.secours(r, Vector3(0, 3.0, -8.4))
	_camera_securite(r)
	_atelier.boitier_electrique(_appui(r, "technique", "Appui_boitier", 5, -1.45))
	return r


## Volant de purge du circuit de refroidissement, sur le réacteur. +Z vers le joueur.
func _refroidissement(r: Node3D, pose: Transform3D) -> void:
	var a: Atelier = _atelier
	var v: RefroidissementVue = RefroidissementVue.new()
	v.name = "Refroidissement"
	v.transform = pose
	r.add_child(v)
	a.objet(v, "Caisson", "Purge", Transform3D.IDENTITY)
	a.texte(v, "Unite", "PRESSION", _pose(0, 0.245, 0.0825), 0.019, Color(0.1, 0.1, 0.09))
	var aiguille: Node3D = _racine("Aiguille")
	aiguille.position = Vector3(0, 0.29, 0.088)
	v.add_child(aiguille)
	a.objet(aiguille, "Fleche", "Aiguille", Transform3D.IDENTITY)
	var commande: Interactif = a.commande(v, "Commande", _pose(0, 0, 0.1), _bloc(Vector3(0.62, 0.9, 0.2)))
	a.voyant(commande, Vector3(0.17, -0.27, -0.01))
	var volant: Node3D = _racine("Volant")
	volant.position = Vector3(0, -0.06, 0.05)
	commande.add_child(volant)
	a.objet(volant, "Roue", "Volant", Transform3D.IDENTITY)
	_vapeur(v, Vector3(-0.285, 0.55, 0.08), Vector3(0.25, 1.0, 0.35))
	a.texte(v, "Legende", "PURGE", _pose(0, 0.113, 0.0735), 0.042, POCHOIR)
	a.son(v, "Son", Vector3(0, 0, 0.2), -4.0)


## Grille d'échappement à quatre volets, au bout du conduit de vapeur du réacteur : voir GrilleVue. Modèles et mesures
## dans tools/objets/grilles.py.
func _grille(mur: Node3D) -> void:
	var a: Atelier = _atelier
	var v: GrilleVue = GrilleVue.new()
	v.name = "Grille"
	v.position = Vector3(0, 1.42, 0)
	mur.add_child(v)
	for piece: Array in [["Cadre", "Grille_cadre", Vector3.ZERO, ""], ["Maille", "Grille_maille", Vector3.ZERO, "grillage"], ["Conduit", "Grille_conduit", Vector3.ZERO, ""]]:
		a.objet(v, piece[0], piece[1], Transform3D(Basis.IDENTITY, piece[2]), piece[3]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k: int in 4:
		a.objet(v, "Volet_%d" % k, "Grille_volet", _pose(0, 0.218 - 0.112 * k, 0.228)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	a.commande(v, "Commande", _pose(0, 0, 0.15), _bloc(Vector3(0.64, 0.64, 0.30)))
	# Des filets rapides entre les volets, puis un nuage lent qui monte et s'étale.
	var jet: CPUParticles3D = _volutes("Jet", 64, 0.8, Vector2(1.0, 2.0), 13.0, [Vector2(0.0, 0.10), Vector2(0.4, 0.34), Vector2(1.0, 0.75)], 1.7, 0.26)
	jet.emission_box_extents = Vector3(0.18, 0.18, 0.005)
	jet.damping_min = 2.0
	jet.damping_max = 4.0
	jet.gravity = Vector3(0, 0.7, 0)
	var nuage: CPUParticles3D = _volutes("Nuage", 36, 3.8, Vector2(0.5, 1.0), 26.0, [Vector2(0.0, 0.16), Vector2(0.25, 0.75), Vector2(1.0, 1.75)], 1.0, 0.15)
	nuage.emission_box_extents = Vector3(0.16, 0.16, 0.005)
	nuage.damping_min = 0.9
	nuage.damping_max = 1.7
	nuage.gravity = Vector3(0, 0.34, 0)
	for couche: CPUParticles3D in [nuage, jet]:
		var m: ShaderMaterial = (couche.mesh as QuadMesh).material
		m.set_shader_parameter("clair", Color(0.90, 0.92, 0.93))
		m.set_shader_parameter("creux", Color(0.58, 0.62, 0.65))
		m.set_shader_parameter("fondu", 0.08 if couche == jet else 0.35)
		m.set_shader_parameter("dechirure", 0.95 if couche == jet else 0.75)
		couche.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		couche.position = Vector3(0, -0.02, 0.27)
		couche.direction = Vector3(0, -0.08, 1)
		couche.local_coords = false
		v.add_child(couche)
	a.son(v, "Son", Vector3(0, 0, 0.3), -6.0)
	a.son(v, "Claquement", Vector3(0, 0, 0.26), -8.0)
	(v.get_node("Claquement") as AudioStreamPlayer3D).max_polyphony = 6
	_enseigne(mur, "echappement", _pose(0, 0.93, 0.012), 0.44)
	# Une applique à côté : sans elle, ni la crasse ni la vapeur ne se verraient dans ce coin.
	a.objet(mur, "Applique", "Applique", _pose(-0.50, 1.86, 0))
	a.objet(mur, "Tube", "Applique_verre", _pose(-0.50, 1.86, 0), "tube_chaud")
	_lampe(mur, "Lampe_grille", Vector3(-0.50, 1.80, 0.45), 0.75, 3.2, Color(1.0, 0.90, 0.74))
	_coulures(mur, Vector3(0, 0.68, 0.0), Vector2(0.78, 1.15))


## Ce qui a suinté sous un appareil, le long du mur : rouille et graisse, en filets inégaux.
func _coulures(mur: Node3D, milieu: Vector3, taille: Vector2) -> void:
	var hasard: FastNoiseLite = FastNoiseLite.new()
	hasard.seed = 88
	hasard.frequency = 0.055
	hasard.fractal_octaves = 3
	var image: Image = Image.create_empty(96, 144, true, Image.FORMAT_RGBA8)
	for x: int in 96:
		# Chaque filet descend plus ou moins bas.
		var bord: float = 1.0 - absf(x / 47.5 - 1.0)
		var filet: float = hasard.get_noise_1d(x * 2.6)
		var longueur: float = clampf(0.42 + filet * 1.25, 0.06, 1.0)
		for y: int in 144:
			var bas: float = y / 143.0
			var force: float = clampf((longueur - bas) / 0.35, 0.0, 1.0) * smoothstep(0.0, 0.25, bord) * smoothstep(0.0, 0.04, bas)
			force *= 0.55 + 0.9 * hasard.get_noise_2d(x * 1.4, y * 0.35)
			var teinte: Color = Color(0.20, 0.105, 0.05).lerp(Color(0.05, 0.04, 0.03), clampf(0.5 + hasard.get_noise_2d(x * 0.8 + 300.0, y * 0.3) * 1.4, 0.0, 1.0))
			image.set_pixel(x, y, Color(teinte, clampf(force, 0.0, 0.85)))
	image.generate_mipmaps()
	var tache: Decal = Decal.new()
	tache.name = "Coulures"
	tache.texture_albedo = ImageTexture.create_from_image(image)
	tache.size = Vector3(taille.x, 0.16, taille.y)
	# Un décalque regarde vers le bas de son repère : on le couche contre le mur.
	tache.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), milieu)
	mur.add_child(tache)


## Bandes au sol autour d'une moitié de la pièce, de l'allée jusqu'aux murs, avec son nom lisible de
## l'entrée. « cote » : -1 à gauche, 1 à droite.
## Écran CRT étroit, à hauteur des yeux, qui ne montre que l'essentiel.
func _moniteur(mur: Node3D, sujet: String, mat: String) -> EcranMoniteur:
	var e: EcranMoniteur = EcranMoniteur.new()
	e.name = "Moniteur"
	e.sujet = sujet
	e.position = Vector3(0, 1.5, 0)
	mur.add_child(e)
	_cadre(e, Vector2(0.7, 1.1), mat)
	var image: ImageMoniteur = ImageMoniteur.new()
	image.name = "Ecran"
	image.size = Vector2(480, 800)
	_vue(e, Vector2i(480, 800), image).disable_3d = true
	_verre(e, Vector2(0.6, 1.0), {"lueur": VERT, "balayage": 266.0})
	return e


## Le réservoir d'oxygène comprimé, le diffuseur qui y puise et l'écran qui trace l'air. Les conduites
## d'oxygène sont en inox : de l'électrolyseur au réservoir, puis du réservoir au diffuseur.
func _oxygene(r: Node3D, electrolyseur: Node3D) -> void:
	var a: Atelier = _atelier
	var fond: Node3D = _appui(r, "technique", "Appui_reservoir", 2, 1.65)
	_reservoir(fond, "Reservoir", "oxygene", "OXYGÈNE", "faience", "bleu_vif")
	# Dans l'autre coin : près de l'électrolyseur, la cuve d'hydrogène cacherait son écran.
	_reservoir(_appui(r, "technique", "Appui_hydrogene", 2, -3.4), "Reservoir_hydrogene", "hydrogene", "HYDROGÈNE", "inox", "rouge")
	# Sa conduite passe devant et sous celles de l'oxygène, au-dessus de la porte.
	a.conduite(electrolyseur, [Vector3(0, 1.6, 0.2), Vector3(0, 2.68, 0.2), Vector3(-6.45, 2.68, 0.2),
		Vector3(-6.45, 2.68, 0.47), Vector3(-6.45, 2.0, 0.47)], "rouge")

	var mur: Node3D = _appui(r, "technique", "Appui_diffuseur", 2, -2.15)
	a.habiller(a.boite(mur, "Diffuseur", Vector3(1.2, 1.0, 0.6), Vector3(0, 0.5, 0.3), "machine"), "Diffuseur")
	var diffuseur: DiffuseurVue = DiffuseurVue.new()
	diffuseur.name = "Diffusion"
	mur.add_child(diffuseur)
	# Un levier et deux voyants : les chiffres sont sur l'écran au-dessus.
	a.boite(diffuseur, "Platine", Vector3(0.8, 0.4, 0.02), Vector3(0, 0.72, 0.61), "sombre", false)
	var commande: Interactif = a.commande(diffuseur, "Commande", _pose(0, 0.5, 0.32), _bloc(Vector3(1.2, 1.0, 0.64)))
	_levier(commande, Vector3(-0.22, 0.22, 0.3))
	for voyant: Array in [["Voyant_marche", "MARCHE", 0.08, "voyant_vert"], ["Voyant_arret", "ARRÊT", -0.08, "voyant_rouge"]]:
		a.boite(commande, "Douille", Vector3(0.09, 0.09, 0.02), Vector3(0.02, 0.22 + voyant[2], 0.305), "machine", false)
		a.boite(commande, voyant[0], Vector3(0.06, 0.06, 0.04), Vector3(0.02, 0.22 + voyant[2], 0.318), voyant[3], false)
		a.texte(diffuseur, "Legende", voyant[1], _pose(0.23, 0.72 + voyant[2], 0.625), 0.06, POCHOIR)
	_sons_machine(diffuseur)
	_enseigne(mur, "diffuseur", _pose(0, 2.45, 0.0))
	_ecran_air(mur, Vector3(0, 1.7, 0), "faience")

	# Une seule conduite au plafond, au-dessus du raccord du fond.
	_conduite_murale(r, "technique", [[2, 2.65], [2, -1.22]], "inox")
	a.conduite(electrolyseur, [Vector3(-0.4, Y_CONDUITE, Z_CONDUITE), Vector3(-0.4, 1.6, Z_CONDUITE)], "inox")
	a.conduite(fond, [Vector3(0, Y_CONDUITE, Z_CONDUITE), Vector3(0, Y_CONDUITE, 0.47), Vector3(0, 2.0, 0.47)], "inox")
	a.conduite(mur, [Vector3(0.93, Y_CONDUITE, Z_CONDUITE), Vector3(0.93, 0.6, Z_CONDUITE), Vector3(0.93, 0.6, 0.3),
		Vector3(0.55, 0.6, 0.3)], "inox")


## Réservoir de gaz debout contre un mur, avec son écran devant, voir ReservoirGaz. « mat » : la cuve ;
## « bandes » : la couleur du gaz.
func _reservoir(appui: Node3D, nom: String, gaz: String, enseigne: String, mat: String, bandes: String) -> void:
	var a: Atelier = _atelier
	var cuve: CapsuleMesh = CapsuleMesh.new()
	cuve.radius = 0.42
	cuve.height = 2.0
	var bloc: CylinderShape3D = CylinderShape3D.new()
	bloc.radius = 0.42
	bloc.height = 2.0
	a._piece(appui, "Cuve_" + gaz, cuve, bloc, Vector3(0, 1.08, 0.47), mat)
	for y: float in [0.5, 1.66]:
		a.cylindre(appui, "Cerclage", 0.435, 0.07, Vector3(0, y, 0.47), bandes, false)
	a.cylindre(appui, "Socle", 0.34, 0.16, Vector3(0, 0.08, 0.47), "sombre", false)
	_enseigne(appui, gaz, _pose(0, 2.38, 0.9), 0.66, true)
	_boitier(appui, nom, gaz, _pose(0, 1.08, 0.94), "faience")


## Jauge dans un boîtier, qui s'enfonce dans la cuve qu'il surveille : elle est ronde.
func _boitier(parent: Node3D, nom: String, reserve: String, pose: Transform3D, mat: String) -> void:
	_atelier.boite(_jauge(parent, nom, reserve, pose, mat), "Boitier", Vector3(0.58, 0.98, 0.24), Vector3(0, 0, -0.12), "machine", false)


## Écran qui montre le niveau d'une réserve, voir ReservoirGaz.
func _jauge(parent: Node3D, nom: String, reserve: String, pose: Transform3D, mat: String) -> Node3D:
	var jauge: ReservoirGaz = ReservoirGaz.new()
	jauge.name = nom
	jauge.gaz = reserve
	jauge.transform = pose
	parent.add_child(jauge)
	_cadre(jauge, Vector2(0.6, 1.0), mat)
	var niveau: ImageReservoir = ImageReservoir.new()
	niveau.name = "Ecran"
	niveau.size = Vector2(400, 720)
	_vue(jauge, Vector2i(400, 720), niveau).disable_3d = true
	_verre(jauge, Vector2(0.5, 0.9), {"lueur": VERT, "balayage": 240.0})
	return jauge


## Écran, voyant, sons et zone d'interaction d'une machine murale, voir AppareilVue. « y » et « z » :
## place de l'écran sur la face avant.
func _tableau_de_bord(machine: AppareilVue, taille: Vector3, y: float, z: float, voyant: Vector3) -> void:
	var a: Atelier = _atelier
	a.boite(machine, "Vitre", Vector3(1.0, 0.44, 0.02), Vector3(-0.08, y, z), "sombre", false)
	a.texte(machine, "Etat", "", _pose(-0.08, y, z + 0.015), 0.075, VERT).shaded = false
	_commande_machine(machine, taille, z, voyant)


## Voyant, sons et zone d'interaction d'une machine murale : on la vise n'importe où.
func _commande_machine(machine: AppareilVue, taille: Vector3, z: float, voyant: Vector3) -> void:
	var a: Atelier = _atelier
	var zone: BoxShape3D = BoxShape3D.new()
	zone.size = taille
	var centre: Vector3 = Vector3(0, taille.y / 2.0, taille.z / 2.0)
	a.voyant(a.commande(machine, "Commande", _pose(centre.x, centre.y, centre.z), zone),
		Vector3(voyant.x, voyant.y - centre.y, z + 0.01 - centre.z))
	_sons_machine(machine)


func _sons_machine(machine: AppareilVue) -> void:
	_atelier.son(machine, "Son", Vector3(0, 1.0, 0.35), -6.0)
	_atelier.son(machine, "Moteur", Vector3(0, 0.5, 0.35), -16.0)


func _marquer_zone(r: Node3D, cote: float, mat: String, nom: String) -> void:
	_atelier.boite(r, "Bande_allee", Vector3(0.1, 0.012, 8.1), Vector3(cote * 1.6, 0.006, -5.5), mat, false)
	_atelier.boite(r, "Bande_avant", Vector3(1.1, 0.012, 0.1), Vector3(cote * 2.2, 0.006, -1.45), mat, false)
	var plat: Transform3D = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(cote * 1.65, 0.013, -1.15))
	_atelier.texte(r, "Zone", nom, plat, 0.2, POCHOIR)


## Plaque vissée d'un appareil : un symbole et un repère, jamais de phrase. « plaque » : son nom dans
## data/signaletique.json. « pose » : contre ce qui la porte, +Z vers la pièce.
func _enseigne(parent: Node3D, plaque: String, pose: Transform3D, largeur: float = 0.66, suspendue: bool = false) -> void:
	_atelier.signe(parent, plaque, pose, largeur)
	if suspendue:
		# Rien derrière elle : deux tiges la tiennent au plafond.
		var haut: float = PLAFOND - pose.origin.y
		for cote: float in [-0.36, 0.36]:
			var tige: Vector3 = pose * Vector3(largeur * cote, haut / 2.0, -0.012)
			_atelier.cylindre(parent, "Tige", 0.011, haut + 0.14, tige, "sombre", false)


## Lavabo et miroir au fond, douche à gauche, toilettes fermées à droite.
func _sanitaire() -> Node3D:
	var r: Node3D = _module("sanitaire")
	var a: Atelier = _atelier
	# Face intérieure du mur du fond.
	var z: float = _cote_module("sanitaire", "fond").origin.z + float(_modules["gabarit"]["mur"])

	a.habiller(a.boite(r, "Lavabo", Vector3(0.62, 0.16, 0.46), Vector3(0, 0.82, z + 0.23), "faience"), "Lavabo", _pose(0, 0, z))
	a.objet(r, "Arche_miroir", "Arche_miroir", _pose(0, 1.65, z))
	a.boite(r, "Miroir", Vector3(0.64, 0.84, 0.03), Vector3(0, 1.65, z + 0.025), "miroir", false)
	a.reglette(r, "Etanche", Transform3D(COUCHE, Vector3(0, 2.24, z)), true)
	_lampe(r, "Lampe_miroir", Vector3(0, 2.1, z + 0.45), 0.7, 3.0)
	a.boite(r, "Tuyau_plafond", Vector3(5.0, 0.1, 0.1), Vector3(0, 2.72, z + 0.7), "tuyau", false)
	a.goutte(r, Vector3(0, 1.07, z + 0.19), 0.17)
	a.goutte(r, Vector3(0.95, 2.66, z + 0.7), 2.66, true)
	# L'eau vient de l'entrée par le tuyau du plafond, puis descend à côté du lavabo.
	a.conduite(r, [Vector3(1.4, 2.72, -0.1), Vector3(1.4, 2.72, z + 0.7)])
	_arrivee(r, "sanitaire", "Arrivee_lavabo", 2, 0.55, [Vector3(-0.55, 0.55, 0.14), Vector3(0, 2.72, 0.7)])
	_conduite_murale(r, "sanitaire", [[0, -2.15], [0, -1.3]])
	_arrivee(r, "sanitaire", "Arrivee_entree", 0, -1.3)
	a.neon(r, Vector3(0, 3.0, -1.9), 0.9, 6.0, true)

	_douche(_cabine(r, "Douche", "gauche"), 1.0)
	_toilettes(_cabine(r, "Toilettes", "droite"), -1.0)
	a.secours(r, Vector3(-1.05, 3.0, -2.2))
	_atelier.boitier_electrique(_appui(r, "sanitaire", "Appui_boitier", 5, -1.45))
	_pharmacie(_appui(r, "sanitaire", "Appui_pharmacie", 5, 1.45))
	return r


## Pose d'un côté d'un module, qu'il porte un raccord ou non : x le long du mur, -Z vers l'extérieur.
func _cote_module(module: String, cote: String) -> Transform3D:
	var def: Dictionary = _modules["modules"][module].duplicate()
	def["raccords"] = [cote]
	return PlanStation.raccords(def)[cote]


## Cabine dans l'angle du fond, fermée par le mur latéral, le mur du fond, deux cloisons et une porte à boutons.
## Repère rendu : origine sur le mur latéral, à la cloison d'entrée ; +Z vers l'allée. Le fond de la
## pièce est vers +X à gauche et vers -X à droite.
func _cabine(r: Node3D, nom: String, cote: String) -> Node3D:
	var a: Atelier = _atelier
	var sens: float = 1.0 if cote == "gauche" else -1.0
	var c: Node3D = _racine(nom)
	c.transform = _cote_module("sanitaire", cote) * Transform3D(Basis.IDENTITY, Vector3(sens * 0.055, 0, 0))
	r.add_child(c)
	a.boite(c, "Cloison_entree", Vector3(0.08, 2.4, 1.5), Vector3(0, 1.2, 0.85), "mur")
	# Façade : ouverture de 0,8 m, puis cloison qui se perd dans le mur du fond.
	a.boite(c, "Jambage", Vector3(0.14, 2.4, 0.08), Vector3(sens * 0.03, 1.2, 1.6), "mur")
	a.boite(c, "Facade", Vector3(1.0, 2.4, 0.08), Vector3(sens * 1.4, 1.2, 1.6), "mur")
	a.boite(c, "Linteau", Vector3(0.8, 0.3, 0.08), Vector3(sens * 0.5, 2.25, 1.6), "mur")
	var porte: Porte = _porte(c, "Porte", Vector3(sens * 0.5, 0, 1.6), 0.8,
		"la douche" if nom == "Douche" else "les toilettes")
	a.bouton(porte, "Bouton_salle", _pose(sens * 0.55, 1.2, 0.08), "voyant_vert")
	a.bouton(porte, "Bouton_cabine", _pose(sens * 0.55, 1.2, -0.08, 180), "voyant_vert")
	a.symbole(c, nom.to_lower(), _pose(sens * 1.4, 1.62, 1.64), 0.5)
	return c


## Tuyau à raccord dans une cabine, contre le mur latéral. « x » : distance à la cloison d'entrée.
func _arrivee_cabine(c: Node3D, x: float, flaque: Vector3, rayon: float, appareil: Array[Vector3] = []) -> void:
	var appui: Node3D = _racine("Arrivee")
	appui.position = Vector3(x, 0, _modules["gabarit"]["mur"])
	c.add_child(appui)
	_fuite(appui, flaque, rayon)
	_brancher(appui, appareil)


func _douche(c: Node3D, sens: float) -> void:
	var a: Atelier = _atelier
	a.objet(c, "Colonne", "Douche", _pose(sens * 1.35, 0, 0.12))
	a.goutte(c, Vector3(sens * 1.35, 2.125, 0.55), 2.09)
	# À côté de la colonne de douche ; l'eau tombe dans le receveur.
	_arrivee_cabine(c, sens * 1.0, Vector3(sens * 0.35, 0.036, 0.71), 0.42, [Vector3(sens * 0.35, 1.05, 0.05)])
	_lampe(c, "Lampe", Vector3(sens * 1.0, 2.3, 0.8), 0.45, 2.2)


func _toilettes(c: Node3D, sens: float) -> void:
	var a: Atelier = _atelier
	a.habiller(a.boite(c, "Cuvette", Vector3(0.38, 0.42, 0.5), Vector3(sens * 1.35, 0.21, 0.56), "faience"), "Toilettes", _pose(sens * 1.35, 0, 0.12))
	a.habiller(a.boite(c, "Reservoir", Vector3(0.42, 0.4, 0.17), Vector3(sens * 1.35, 0.75, 0.235), "faience"))
	# Le tuyau qui remplit le réservoir : c'est lui qui peut fuir.
	_arrivee_cabine(c, sens * 1.35, Vector3(-sens * 0.35, 0.006, 0.75), 0.6)
	a.reglette(c, "Etanche", Transform3D(COUCHE, Vector3(sens * 0.7, 2.2, 0.15)), true)
	_lampe(c, "Lampe", Vector3(sens * 0.8, 2.1, 0.7), 0.5, 2.2)


## Porte coulissante de 2,1 m de haut, sans ses boutons.
func _porte(parent: Node3D, nom: String, position: Vector3, largeur: float, designation: String) -> Porte:
	var porte: Porte = Porte.new()
	porte.name = nom
	porte.position = position
	porte.course = 2.15
	porte.designation = designation
	parent.add_child(porte)
	var panneau: AnimatableBody3D = _atelier.mobile(porte, "Panneau", Vector3(0, 1.05, 0))
	_atelier._ajouter_collision(panneau, _bloc(Vector3(largeur, 2.1, 0.1)))
	_atelier.objet(panneau, "Lames", "Porte_lames_portail" if largeur > 1.0 else "Porte_lames_etroite", _pose(0, -1.05, 0))
	_coffre_de_porte(porte, largeur, 2.1)
	_atelier.zone(porte, "Seuil", Vector3(largeur, 2.0, 0.5), Vector3(0, 1.1, 0))
	return porte


## Le caisson où la porte remonte, au-dessus du passage.
func _coffre_de_porte(porte: Node3D, largeur: float, bas: float) -> void:
	var h: float = _modules["gabarit"]["hauteur"]
	_atelier.boite(porte, "Coffre", Vector3(largeur + 0.2, h - bas - 0.01, 0.24), Vector3(0, (h + bas) / 2.0, 0), "machine", false)
	for z: float in [-0.122, 0.122]:
		_atelier.boite(porte, "Bande_coffre", Vector3(largeur + 0.2, 0.06, 0.012), Vector3(0, bas + 0.06, z), "jaune", false)


## Petite lampe d'appoint, sans ombre.
func _lampe(parent: Node3D, nom: String, position: Vector3, force: float, portee: float,
		couleur: Color = BLANC) -> void:
	var lampe: OmniLight3D = OmniLight3D.new()
	lampe.name = nom
	lampe.position = position
	lampe.light_color = couleur
	lampe.light_energy = force
	lampe.omni_range = portee
	parent.add_child(lampe, true)


## Contrôle des visiteurs. Ils arrivent par le fond et attendent ; une cloison les sépare de la
## station. Au milieu le portail ; à droite une vitre pour voir qui se présente, puis le pupitre du
## joueur ; à gauche la porte du personnel.
func _controle() -> Node3D:
	var r: Node3D = _module("controle")
	var a: Atelier = _atelier
	var h: float = _modules["gabarit"]["hauteur"]
	var z: float = -3.6
	# Cloison, de gauche à droite : [début, fin, bas, haut].
	for bout: Array in [
			[-3.9, -2.4, 0.0, h], [-2.4, -1.5, 2.1, h], [-1.5, -0.6, 0.0, h], [-0.6, 0.6, 2.1, h],
			[0.6, 0.8, 0.0, h], [0.8, 2.0, 0.0, 1.0], [0.8, 2.0, 2.2, h], [2.0, 3.9, 0.0, h]]:
		a.boite(r, "Cloison", Vector3(bout[1] - bout[0], bout[3] - bout[2], 0.12),
			Vector3((bout[0] + bout[1]) / 2.0, (bout[2] + bout[3]) / 2.0, z), "mur")
	a.boite(r, "Vitre", Vector3(1.2, 1.2, 0.03), Vector3(1.4, 1.6, z), "vitre")
	for s: int in [-1, 1]:
		a.boite(r, "Montant", Vector3(0.12, 2.14, 0.2), Vector3(s * 0.65, 1.07, z), "jaune", false)
	a.boite(r, "Traverse", Vector3(1.42, 0.12, 0.2), Vector3(0, 2.2, z), "jaune", false)

	var personnel: Porte = _porte(r, "Porte_personnel", Vector3(-1.95, 0, z), 0.9, "la porte du personnel")
	a.bouton(personnel, "Bouton_station", _pose(0.75, 1.2, 0.1), "voyant_vert")
	a.bouton(personnel, "Bouton_visiteurs", _pose(0.75, 1.2, -0.1, 180), "voyant_vert")
	_enseigne(r, "personnel", _pose(-1.95, 2.45, z + 0.12))
	_enseigne(r, "personnel_interdit", _pose(-1.95, 2.45, z - 0.12, 180))

	# Pupitre du joueur : dans la cloison, la fiche de la personne qui se présente. La vitre est à sa gauche.
	var garde: Node3D = _racine("Mur_portail")
	garde.position = Vector3(2.72, 0, z + 0.06)
	r.add_child(garde)
	_console(garde, "Console_poste", Vector3(1.3, 0.85, 0.45))
	_poste(garde, "Pupitre_portail", "Contrôler les visiteurs", Vector3(0, 1.5, 0), Vector2(1.24, 0.94),
		EcranIdentite.new(), Vector2i(1040, 768), Vector3(0, 0, 0.75))
	var portail: PortailVue = PortailVue.new()
	portail.name = "Portail"
	r.add_child(portail)
	_porte(portail, "Porte", Vector3(0, 0, z), 1.2, "le portail")
	# Vu par les visiteurs : un bloc lumineux, une main levée puis quelqu'un qui marche.
	a.objet(portail, "Boite_feu", "Boite_issue", _pose(0, 2.52, z - 0.12, 180))
	for cote: Array in [["Attendre", "portail_attendre", Color(1.0, 0.22, 0.12)], ["Passer", "portail_passer", Color(0.25, 1.0, 0.5)]]:
		var feu: Node3D = _racine(cote[0])
		portail.add_child(feu)
		var image: MeshInstance3D = MeshInstance3D.new()
		image.name = "Image"
		var carre: QuadMesh = QuadMesh.new()
		carre.size = Vector2(0.66, 0.66 * 118.0 / 380.0)
		image.mesh = carre
		image.material_override = a.matiere(cote[1])
		image.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		image.transform = _pose(0, 2.52, z - 0.19, 180)
		feu.add_child(image)
		_lampe(feu, "Lueur", Vector3(0, 2.1, z - 0.8), 0.25, 1.7, cote[2])
		(feu.get_node("Lueur") as OmniLight3D).light_volumetric_fog_energy = 0.0
		(feu.get_node("Lueur") as OmniLight3D).light_specular = 0.0

	var archives: Node3D = _appui(r, "controle", "Bandes_portail", 0, -3.0)
	for x: float in [-0.32, 0.32]:
		_armoire_a_bandes(archives, x)
	# À droite du pupitre, l'écran qui dit quel vaisseau est amarré.
	_moniteur(_appui(r, "controle", "Mur_arrimage", 4, 1.9), Moniteur.ARRIMAGE, "jaune")
	_radar(_appui(r, "controle", "Mur_radar", 4, 2.68), Vector3(0, 1.62, 0))

	# L'eau traverse la pièce vers le bras d'arrimage.
	_conduite_murale(r, "controle", [[0, -3.65], [1, 0.0], [2, -1.22]])
	_arrivee(r, "controle", "Arrivee_passage", 0, -2.2)

	# Bancs des visiteurs, le long des murs.
	for cote: Array in [["Appui_gauche", 0, 1.9], ["Appui_droite", 4, -1.9]]:
		var appui: Node3D = _appui(r, "controle", cote[0], cote[1], cote[2])
		a.habiller(a.boite(appui, "Banc", Vector3(2.6, 0.45, 0.5), Vector3(0, 0.225, 0.25), "machine"), "Banc")
	a.boite(r, "Ligne_attente", Vector3(2.0, 0.006, 0.12), Vector3(0, 0.004, z - 1.1), "jaune", false)
	a.neon(r, Vector3(0.4, 3.0, -1.9), 1.3, 5.5, true)
	a.neon(r, Vector3(0, 3.0, -5.7), 2.0, 7.0, true)
	a.secours(r, Vector3(-0.8, 3.0, -2.6), 5.0)
	a.secours(r, Vector3(1.4, 3.0, -4.9))
	_camera_securite(r)
	_atelier.boitier_electrique(_appui(r, "controle", "Appui_boitier", 5, -1.45))
	return r


## Radar d'approche, encastré : sa façade affleure le mur, voir RadarVue.
func _radar(mur: Node3D, centre: Vector3) -> void:
	var v: RadarVue = RadarVue.new()
	v.name = "Radar"
	v.position = centre
	mur.add_child(v)
	_atelier.objet(v, "Boitier", "Radar", Transform3D.IDENTITY)
	# Un vrai verre bombé, au fond de sa lunette.
	var ecran: MeshInstance3D = _atelier.objet(v, "Ecran", "Radar_verre", Transform3D.IDENTITY)
	var image: ShaderMaterial = ShaderMaterial.new()
	image.shader = load("res://shaders/radar.gdshader")
	ecran.material_override = image
	_lampe(v, "Lueur", Vector3(0, 0, 0.22), 0.3, 1.1, Color(0.35, 1.0, 0.45))
	_atelier.texte(v, "Texte_radar", "APPROCHE", _pose(0.14, -0.283, 0.0155), 0.021, POCHOIR)


## Bureau du joueur : trois consoles sur le mur du fond, en arc, et leurs écrans de suivi.
func _bureau() -> Node3D:
	var r: Node3D = _module("bureau")
	var a: Atelier = _atelier
	var gauche: Node3D = _appui(r, "bureau", "Appui_gauche", 1, 0.0)
	var fond: Node3D = _appui(r, "bureau", "Appui_fond", 2, 0.0)
	var droite: Node3D = _appui(r, "bureau", "Appui_droite", 3, 0.0)
	_console(gauche, "Console_fenetre", Vector3(2.9, 0.85, 0.7))
	_console(fond, "Console_terminal", Vector3(2.9, 0.85, 0.7))
	_console(droite, "Console_regie", Vector3(2.9, 0.85, 0.7))
	# À gauche, la console est sous la baie vitrée (« fenetre » dans data/modules.json). Au centre, le seul écran pour agir. Autour, on ne fait que surveiller.
	_poste(fond, "Terminal", "S'asseoir au terminal", Vector3(0, 1.5, 0), Vector2(1.4, 1.1), EcranOs.new(),
		Vector2i(1040, 800), Vector3(0, 0, 0.68)).secouru = true
	# Assis, le terminal remplit la vue : les écrans d'à côté sont assez loin pour ne plus s'y voir.
	_ecran_suivi(fond, "Courant", Vector3(-1.26, 1.78, 0), Vector2(0.68, 0.5), "courant")
	_ecran_suivi(fond, "Eau_propre", Vector3(-1.26, 1.22, 0), Vector2(0.68, 0.5), "eau_propre")
	_ecran_suivi(fond, "Oxygene", Vector3(1.26, 1.78, 0), Vector2(0.68, 0.5), "oxygene")
	_ecran_alertes(fond, "Alertes", Vector3(1.26, 1.22, 0), Vector2(0.68, 0.5), 0.05, POINTS_PAR_METRE)
	for k: int in 4:
		_ecran_camera(droite, k + 1, Vector3(-0.17 + 1.05 * (k % 2), 2.05 - 0.7 * floori(k / 2.0), 0))
	# Petit écran qui choisit ce que montrent les quatre autres. Assis, on voit les cinq.
	_poste(droite, "Regie", "Choisir les caméras", Vector3(-1.08, 1.4, 0), Vector2(0.72, 0.62), EcranPoste.new(),
		Vector2i(600, 504), Vector3(0.75, 0.28, 1.15))
	# Sur le mur de gauche, deux des trois améliorations à acheter, cachées au départ (« apparait » dans
	# data/simulation.json). D'abord le même suivi de l'air qu'au local technique.
	_ecran_air(_appui(r, "bureau", "Mur_air", 0, 0.9), Vector3(0, 1.6, 0), "machine")
	# À sa gauche, la station en fil de fer, à la même taille.
	_ecran_plan(_appui(r, "bureau", "Mur_plan", 0, -0.45), Vector3(0, 1.6, 0), "machine")
	# Sur le mur de droite, le terminal des drones, à acheter aussi : le même que celui du hangar.
	var drones: Node3D = _appui(r, "bureau", "Mur_drones", 4, -1.0)
	_console(drones, "Console_drones", Vector3(1.6, 0.85, 0.6))
	_poste(drones, "Pupitre_drone", "S'asseoir au terminal des drones", Vector3(0, 1.5, 0), Vector2(1.2, 0.95),
		EcranPoste.new(), Vector2i(980, 758), Vector3(0, 0, 0.95))
	_conduite_murale(r, "bureau", [[4, 2.9], [4, 1.5]])
	a.radiateur(_arrivee(r, "bureau", "Arrivee_radiateur", 4, 1.5, [Vector3(-0.4, 0.24, 0.1)]), -0.7)
	# Une vieille réclame au-dessus du radiateur, entre le terminal des drones et le tuyau.
	a.affiche(_appui(r, "bureau", "Mur_affiche", 4, 0.62), _pose(0, 1.62, 0) * Transform3D(Basis(Vector3.BACK, 0.012), Vector3.ZERO), 0.5)
	# Fauteuil, et un peu de désordre.
	a.habiller(a.boite(r, "Assise", Vector3(0.55, 0.1, 0.55), Vector3(0, 0.5, -4.7), "couverture"), "Fauteuil", _pose(0, 0, -4.7, 180))
	a.habiller(a.boite(r, "Dossier", Vector3(0.55, 0.65, 0.09), Vector3(0, 0.88, -4.42), "couverture"))
	_armoire_a_bandes(_appui(r, "bureau", "Bandes_bureau", 5, -1.5))
	# Une lampe sur la console de la baie vitrée : sans elle, ce côté du bureau reste noir.
	a.objet(gauche, "Lampe_bureau", "Lampe_bureau", _pose(-1.22, 0.85, 0.3, 200))
	# Une autre au-dessus du clavier, pour qu'on voie ses touches crème malgré le vert de l'écran.
	a.objet(fond, "Lampe_clavier", "Lampe_bureau", _pose(0.82, 0.85, 0.2, 215))
	_lampe(fond, "Lampe_terminal", Vector3(0.5, 1.26, 0.5), 0.7, 1.8, CHAUD)
	_lampe(gauche, "Lampe_console", Vector3(-1.0, 1.3, 0.55), 0.8, 3.4, CHAUD)
	a.objet(fond, "Tasse", "Tasse", _pose(-0.42, 0.838, 0.58, 40))
	a.objet(gauche, "Papiers", "Papiers", _pose(1.27, 0.843, 0.45, -14))
	# Le casque de l'opérateur, dans la pente du pupitre, branché à côté des curseurs.
	a.objet(fond, "Casque", "Casque", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(3.4)), Vector3(-0.90, 0.851, 0.42)))
	a.objet(droite, "Cassettes", "Cassettes", _pose(1.25, 0.846, 0.42, -20))
	a.neon(r, Vector3(0, 3.0, -2.0), 0.7, 6.0, true)
	_lampe(r, "Lueur_ecrans", Vector3(0, 1.7, -5.0), 0.45, 4.0, VERT)
	a.secours(r, Vector3(0, 3.0, -3.4))
	_camera_securite(r)
	return r


## Pupitre contre un mur, voir tools/objets/mobilier.py. « taille » : son volume solide.
func _console(mur: Node3D, modele: String, taille: Vector3) -> void:
	_atelier.habiller(_atelier.boite(mur, "Console", taille, Vector3(0, taille.y / 2.0, taille.z / 2.0), "machine"), modele)
	if not CLAVIERS.has(modele):
		return
	# Le plan de travail monte de 3 cm vers le mur : même calcul que « console » dans mobilier.py.
	var place: Array = CLAVIERS[modele]
	var plan: Transform3D = Transform3D(Basis(Vector3.RIGHT, atan2(0.03, taille.z - 0.195)), Vector3(0, 0.85, (taille.z + 0.145) / 2.0))
	_atelier.objet(mur, "Clavier", place[0], plan * Transform3D(Basis.IDENTITY, Vector3(place[1], 0, -place[2])))


## Armoire à bandes contre un mur, voir BandesVue.
func _armoire_a_bandes(mur: Node3D, x: float = 0.0) -> void:
	var a: Atelier = _atelier
	a.habiller(a.boite(mur, "Armoire", Vector3(0.62, 1.9, 0.49), Vector3(x, 0.95, 0.245), "machine"), "Armoire_bandes", _pose(x, 0, 0))
	var b: BandesVue = BandesVue.new()
	b.name = "Bandes"
	b.position = Vector3(x, 1.61, 0.478)
	mur.add_child(b, true)
	a.objet(b, "Bobine_pleine", "Bobine_pleine", _pose(-0.13, 0, 0))
	a.objet(b, "Bobine_vide", "Bobine_vide", _pose(0.13, 0, 0))


## Terminal du bureau, encastré comme les autres écrans. Le joueur s'y assoit : ses yeux vont à « Assise ».
func _poste(mur: Node3D, nom: String, invitation: String, centre: Vector3, taille: Vector2, ecran: EcranPoste,
		points: Vector2i, yeux: Vector3) -> PosteVue:
	var a: Atelier = _atelier
	var t: PosteVue = PosteVue.new()
	t.name = nom
	t.invitation = invitation
	t.position = centre
	mur.add_child(t)
	_cadre(t, taille, "jaune")
	ecran.name = "Ecran"
	ecran.size = points
	_vue(t, points, ecran).disable_3d = true
	# Une ligne de balayage par carré de la police.
	_verre(t, taille - Vector2(0.1, 0.1), {"lueur": VERT, "balayage": points.y / 3.0})
	var zone: BoxShape3D = BoxShape3D.new()
	zone.size = Vector3(taille.x, taille.y, 0.1)
	a.commande(t, "Commande", _pose(0, 0, 0.05), zone)
	var assise: Marker3D = Marker3D.new()
	assise.name = "Assise"
	assise.position = yeux
	t.add_child(assise)
	a.son(t, "Son", Vector3(0, 0, 0.1), -10.0)
	return t


## Écran de suivi du bureau, encastré dans un mur. « parent » est un appui de mur, voir _appui ; « taille »
## compte le cadre. Le contenu vient de Suivi.
func _ecran_suivi(parent: Node3D, nom: String, centre: Vector3, taille: Vector2, sujet: String) -> void:
	var e: EcranSuivi = EcranSuivi.new()
	e.name = nom
	e.position = centre
	e.sujet = sujet
	parent.add_child(e)
	_cadre(e, taille, "tele")
	var verre: Vector2 = taille - Vector2(0.1, 0.1)
	var image: ImageSuivi = ImageSuivi.new()
	image.name = "Ecran"
	image.size = (verre * POINTS_PAR_METRE).round()
	_vue(e, Vector2i(image.size), image).disable_3d = true
	_verre(e, verre, {"lueur": VERT, "balayage": roundf(image.size.y / 3.0)})


## Image d'un écran, hors de la scène, avec ce qu'elle montre.
func _vue(ecran: Node3D, taille: Vector2i, contenu: Node) -> SubViewport:
	var vue: SubViewport = SubViewport.new()
	vue.name = "Vue"
	vue.size = taille
	vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ecran.add_child(vue)
	vue.add_child(contenu)
	return vue


## Verre bombé d'un écran, qui montre sa « Vue ». Les réglages sont ceux de shaders/ecran_crt.gdshader.
func _verre(ecran: Node3D, taille: Vector2, reglages: Dictionary) -> void:
	var matiere: ShaderMaterial = ShaderMaterial.new()
	matiere.shader = load("res://shaders/ecran_crt.gdshader")
	for nom: String in reglages:
		matiere.set_shader_parameter(nom, reglages[nom])
	var image: MeshInstance3D = MeshInstance3D.new()
	image.name = "Image"
	var forme: QuadMesh = QuadMesh.new()
	forme.size = taille
	image.mesh = forme
	image.material_override = matiere
	image.position = Vector3(0, 0, Z_IMAGE)
	ecran.add_child(image)


## Encastre dans la face avant d'une machine l'écran qu'elle porte déjà, voir _verre. « taille » compte le
## cadre.
func _encastrer(machine: Node3D, centre: Vector3, taille: Vector2, mat: String) -> void:
	var facade: Node3D = _racine("Facade")
	facade.position = centre
	machine.add_child(facade)
	_cadre(facade, taille, mat)
	(machine.get_node("Image") as Node3D).position += centre


## Écran qui trace l'air de la station sur 24 heures, voir EcranAir.
func _ecran_air(mur: Node3D, centre: Vector3, mat: String) -> void:
	var ecran: EcranAir = EcranAir.new()
	ecran.name = "Suivi_air"
	ecran.position = centre
	mur.add_child(ecran)
	_cadre(ecran, Vector2(1.25, 1.0), mat)
	var courbes: EcranCourbes = EcranCourbes.new()
	courbes.name = "Ecran"
	courbes.size = Vector2(920, 720)
	_vue(ecran, Vector2i(920, 720), courbes).disable_3d = true
	_verre(ecran, Vector2(1.15, 0.9), {"lueur": VERT, "balayage": 240.0})


## Plan mural de la station en fil de fer, voir EcranPlan. Même taille que l'écran de l'air.
func _ecran_plan(mur: Node3D, centre: Vector3, mat: String) -> void:
	var ecran: EcranPlan = EcranPlan.new()
	ecran.name = "Plan_mural"
	ecran.position = centre
	mur.add_child(ecran)
	_cadre(ecran, Vector2(1.25, 1.0), mat)
	var image: ImagePlan = ImagePlan.new()
	image.name = "Ecran"
	image.size = Vector2(920, 720)
	_vue(ecran, Vector2i(920, 720), image).disable_3d = true
	_verre(ecran, Vector2(1.15, 0.9), {"lueur": VERT, "balayage": 240.0})


## Écran de surveillance : l'image en direct d'une caméra de la station.
func _ecran_camera(parent: Node3D, numero: int, centre: Vector3) -> void:
	var e: EcranCamera = EcranCamera.new()
	e.name = "Camera_%d" % numero
	e.numero = numero
	e.position = centre
	parent.add_child(e)
	_cadre(e, Vector2(1.0, 0.66), "tele")
	# Une caméra éclaircit l'image, et ne montre ni brouillard ni halo.
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.45
	var oeil: Camera3D = Camera3D.new()
	oeil.name = "Oeil"
	oeil.environment = env
	oeil.fov = 70.0
	oeil.far = 40.0
	_vue(e, Vector2i(440, 260), oeil)
	_verre(e, Vector2(0.9, 0.56), {"lueur": BLEU_CAMERA, "balayage": 90.0, "monochrome": 1.0})
	var nom: Label3D = _atelier.texte(e, "Nom", "", _pose(-0.41, -0.23, Z_IMAGE + 0.004), 0.05, BLEU_CAMERA)
	nom.shaded = false
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nom.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


## Caméra de sécurité au-dessus de l'entrée d'un module, tournée vers le fond.
func _camera_securite(r: Node3D, place: Vector3 = Vector3(0, 2.8, -0.55), lacet: float = 0.0) -> void:
	var camera: CameraSecurite = CameraSecurite.new()
	camera.name = "Camera_securite"
	camera.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(lacet)) * Basis(Vector3.RIGHT, deg_to_rad(-22.0)), place)
	r.add_child(camera)
	# Le modèle regarde vers -Z, le capot juste derrière l'œil. La tête suit l'inclinaison, le bras reste droit jusqu'au mur.
	var pied: Vector3 = Vector3(0, -0.07, 0.29)
	_atelier.retro(camera, "Tete", "Camera_tete", _pose(pied.x, pied.y, pied.z, 180), 0.85)
	var mur: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(lacet)), camera.transform * pied)
	var bras: MeshInstance3D = _atelier.retro(r, "Bras_camera", "Camera_bras", mur * _pose(0, 0, 0, 180), 0.85)
	bras.basis = bras.basis * Basis.from_scale(Vector3(1, 1, -mur.origin.z / (0.243 * 0.85)))


## Vitre et cadre d'un écran encastré. « mat » : la couleur du liseré, ou « tele » et « tele_boutons » pour l'encadrement du
## téléviseur choisi par Julien.
func _cadre(e: Node3D, taille: Vector2, mat: String, bord: float = 0.05) -> void:
	_atelier.boite(e, "Vitre", Vector3(taille.x - 2.0 * bord, taille.y - 2.0 * bord, 0.02), Vector3.ZERO, "sombre", false)
	if mat.begins_with("tele"):
		_atelier.cadre_tele(e, taille - Vector2.ONE * 2.0 * bord, bord + 0.01, mat == "tele_boutons")
		return
	_atelier.cadre_ecran(e, taille - Vector2.ONE * 2.0 * bord, mat)


## Chambre du joueur : lit à gauche, casiers à droite, petite table au fond, et Canal K-M
## à droite des casiers, pour le voir depuis l'oreiller.
func _chambre() -> Node3D:
	var r: Node3D = _module("chambre")
	var a: Atelier = _atelier
	var gauche: Node3D = _appui(r, "chambre", "Appui_gauche", 0, 1.05)
	a.habiller(a.boite(gauche, "Lit", Vector3(2.05, 0.38, 0.95), Vector3(0, 0.19, 0.475), "machine"), "Lit")
	a.objet(gauche, "Etagere", "Etagere_chambre", _pose(0.2, 1.55, 0))
	a.objet(gauche, "Livres", "Livres", _pose(-0.1, 1.57, 0.02))
	a.retro(gauche, "Radiocassette", "Boombox", _pose(0.56, 1.57, 0.09, 6), 0.7)
	a.objet(gauche, "Cassettes", "Cassettes", _pose(0.26, 1.57, 0.14, 15))
	# Une photo d'Ève au-dessus de l'oreiller, sous la petite lampe de lecture vissée à l'étagère.
	a.photo(gauche, _pose(0.64, 1.19, 0) * Transform3D(Basis(Vector3.BACK, -0.11), Vector3.ZERO), 0.19)
	a.boite(gauche, "Applique", Vector3(0.36, 0.028, 0.06), Vector3(0.64, 1.515, 0.16), "inox", false)
	a.boite(gauche, "Tube_applique", Vector3(0.32, 0.012, 0.034), Vector3(0.64, 1.497, 0.16), "neon_chaud", false)
	_lampe(gauche, "Lampe_chevet", Vector3(0.62, 1.40, 0.24), 0.55, 1.9, CHAUD)
	# L'oiseau, à côté de la tête du lit.
	a.oiseau(_appui(r, "chambre", "Mur_chevet", 1, 0.0))
	_conduite_murale(r, "chambre", [[0, -2.4], [0, -1.2]])
	a.radiateur(_arrivee(r, "chambre", "Arrivee_radiateur", 0, -1.2, [Vector3(0.4, 0.24, 0.1)]), 0.7)
	var droite: Node3D = _appui(r, "chambre", "Appui_droite", 4, -1.1)
	for k: int in 3:
		a.habiller(a.boite(droite, "Casier", Vector3(0.58, 1.95, 0.5), Vector3(-0.6 + k * 0.6, 0.975, 0.25), "machine"), "Casier_%d" % (k + 1), _pose(-0.6 + k * 0.6, 0, 0))
	var fond: Node3D = _appui(r, "chambre", "Appui_fond", 2, 0.0)
	a.habiller(a.boite(fond, "Table", Vector3(1.3, 0.05, 0.55), Vector3(0, 0.75, 0.275), "inox"), "Table_chambre")
	for x: float in [-0.6, 0.6]:
		a.habiller(a.boite(fond, "Pied_table", Vector3(0.05, 0.72, 0.5), Vector3(x, 0.36, 0.275), "sombre"))
	a.objet(fond, "Lampe_bureau", "Lampe_bureau", _pose(0.46, 0.775, 0.14))
	a.objet(fond, "Tasse", "Tasse", _pose(0.2, 0.775, 0.36, 200))
	a.retro(fond, "Lecteur_cassettes", "Lecteur_cassettes", Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.3, 0.775, 0.28)))
	_lampe(fond, "Lampe_table", Vector3(0.4, 1.25, 0.45), 0.8, 3.5, CHAUD)
	_ecran_salle(_appui(r, "chambre", "Appui_ecran", 4, 1.1), Vector3(0, 1.6, 0), Vector2(1.7, 1.03), 0.25)
	# Demandé par Julien : sur le mur de la porte, à sa droite vue de l'intérieur.
	_petites_alertes(_appui(r, "chambre", "Mur_alertes", 5, 1.5))
	_tabouret(r, Vector3(0, 0, -4.1), 0.46, "Tabouret_bas")
	a.neon(r, Vector3(0, 3.0, -2.4), 0.9, 5.5, true)
	a.secours(r, Vector3(0.9, 3.0, -3.3))
	_atelier.boitier_electrique(_appui(r, "chambre", "Appui_boitier", 5, -1.45))
	return r


## Salle d'armes et outils, présente dès le départ : un râtelier simple pour le lance-flammes à gauche, un autre
## pour les outils à droite. Le fond reste libre, pour l'atelier d'amélioration.
func _armurerie() -> Node3D:
	var r: Node3D = _module("armurerie")
	var a: Atelier = _atelier
	var armes: Node3D = _appui(r, "armurerie", "Ratelier_armes", 0, 0.0)
	_ratelier(armes, "ARMES", 3, [1])
	var prise: RatelierVue = _emplacement(armes, "Place_lance_flammes", Mains.LANCE_FLAMMES, "le lance-flammes", Vector3(0, 1.38, 0.2), Vector3(1.0, 0.5, 0.34), [Vector2(-0.18, -0.13), Vector2(0.34, -0.052)])
	_forme_lance_flammes(prise.get_node("Objet"))
	(prise.get_node("Objet") as Node3D).transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.05, 0.02, 0.02))
	# Le plein se fait au râtelier, par un tuyau qui vient de la cuve d'hydrogène.
	a.cylindre(armes, "Tuyau_hydrogene", 0.03, 1.5, Vector3(1.32, 2.25, 0.08), "bleu_vif", false)
	a.boite(armes, "Borne_plein", Vector3(0.2, 0.32, 0.14), Vector3(1.32, 1.4, 0.07), "machine", false)
	a.cylindre(armes, "Manometre", 0.06, 0.02, Vector3(1.32, 1.46, 0.15), "ecran", false).rotation.x = PI / 2.0
	a.texte(armes, "Texte_plein", "H2", _pose(1.32, 1.33, 0.145), 0.09, POCHOIR)
	var outils: Node3D = _appui(r, "armurerie", "Ratelier_outils", 4, 0.0)
	_ratelier(outils, "OUTILS", 3, [0, 1, 2])
	var soudeuse: RatelierVue = _emplacement(outils, "Place_poste_a_souder", Mains.POSTE_A_SOUDER, "le poste à souder", Vector3(0, 1.38, 0.2), Vector3(0.6, 0.5, 0.34))
	_forme_poste_a_souder(soudeuse.get_node("Objet"))
	# Posé sur son étagère, l'électrode le long du mur. La trousse a la sienne, au-dessus.
	(soudeuse.get_node("Objet") as Node3D).transform = Transform3D(Basis(Vector3.UP, deg_to_rad(72.0)), Vector3(0.04, 0.0, 0.0))
	a.objet(outils, "Tablette_souder", "Tablette_outils", _pose(0, 1.295, 0.05))
	a.objet(outils, "Tablette_trousse", "Tablette_outils", _pose(0, 1.805, 0.05))
	var trousse: RatelierVue = _emplacement(outils, "Place_trousse", Mains.TROUSSE, "la trousse d'électricien", Vector3(0, 1.9, 0.2), Vector3(0.6, 0.36, 0.34))
	_forme_trousse(trousse.get_node("Objet"))
	var laveur: RatelierVue = _emplacement(outils, "Place_nettoyeur", Mains.NETTOYEUR, "le nettoyeur haute pression", Vector3(0, 0.9, 0.2), Vector3(1.1, 0.36, 0.34), [Vector2(-0.2, -0.014), Vector2(0.15, -0.045)])
	_forme_nettoyeur(laveur.get_node("Objet"))
	(laveur.get_node("Objet") as Node3D).transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.1, 0.0, 0.02))
	a.boite(r, "Marquage", Vector3(1.6, 0.006, 0.12), Vector3(0, 0.004, -0.5), "jaune", false)
	a.neon(r, Vector3(0, 3.0, -2.6), 1.5, 7.0, true)
	for mur: Node3D in [armes, outils]:
		a.reglette(mur, "Rampe", _pose(0, 3.0, 0.4))
		_lampe(mur, "Lampe_ratelier", Vector3(0, 2.5, 0.7), 1.1, 3.2, CHAUD)
	a.secours(r, Vector3(0.9, 3.0, -3.8))
	return r


## Panneau perforé contre un mur, avec des crochets et des silhouettes peintes pour ce qui viendra plus tard.
## « occupes » : rangs qui portent déjà un objet, du haut vers le bas.
func _ratelier(mur: Node3D, titre: String, rangs: int, occupes: Array[int]) -> void:
	var a: Atelier = _atelier
	a.habiller(a.boite(mur, "Tablette", Vector3(2.2, 0.06, 0.36), Vector3(0, 0.62, 0.18), "machine"), "Ratelier")
	for x: float in [-1.0, 1.0]:
		a.habiller(a.boite(mur, "Montant", Vector3(0.06, 0.59, 0.34), Vector3(x, 0.295, 0.17), "machine"))
	for k: int in rangs:
		var y: float = 1.9 - k * 0.5
		if k in occupes:
			continue
		a.boite(mur, "Silhouette", Vector3(1.3, 0.22, 0.004), Vector3(0, y, 0.053), "machine", false)
		for x: float in [-0.45, 0.45]:
			a.boite(mur, "Crochet", Vector3(0.03, 0.05, 0.14), Vector3(x, y - 0.14, 0.11), "inox", false)
	_enseigne(mur, titre.to_lower(), _pose(0, 2.45, 0.0))


## « appuis » : où l'objet repose, le long du mur et en hauteur, chacun sur un bras. Vide : posé sur autre chose.
func _emplacement(mur: Node3D, nom: String, objet: String, designation: String, position: Vector3, taille: Vector3, appuis: Array[Vector2] = []) -> RatelierVue:
	var place: RatelierVue = RatelierVue.new()
	place.name = nom
	place.objet = objet
	place.designation = designation
	place.position = position
	mur.add_child(place)
	var forme: BoxShape3D = BoxShape3D.new()
	forme.size = taille
	_atelier.commande(place, "Prise", Transform3D.IDENTITY, forme)
	place.add_child(_racine("Objet"))
	for appui: Vector2 in appuis:
		_atelier.objet(place, "Berceau", "Berceau", _pose(appui.x, appui.y, 0.02))
	return place


## Lance-flammes, la bouche vers -Z. L'aiguille de son cadran dit ce qu'il reste : voir LanceFlammesVue.regler_cadran.
func _forme_lance_flammes(p: Node3D) -> void:
	_atelier.objet(p, "Arme", "Lance_flammes", Transform3D.IDENTITY)
	var cadran: Node3D = _racine("Cadran")
	cadran.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-42.0)), Vector3(0, 0.085, 0.177))
	p.add_child(cadran)
	var aiguille: Node3D = _racine("Aiguille")
	cadran.add_child(aiguille)
	_atelier.objet(aiguille, "Fleche", "Aiguille_charge", Transform3D.IDENTITY)


## Poste à souder portable, l'électrode vers -Z.
func _forme_poste_a_souder(p: Node3D) -> void:
	var a: Atelier = _atelier
	a.objet(p, "Poste", "Poste_a_souder", Transform3D.IDENTITY)

## Trousse d'électricien : une mallette jaune, et une pince isolée dessus.
func _forme_trousse(p: Node3D) -> void:
	var a: Atelier = _atelier
	a.objet(p, "Mallette", "Trousse", Transform3D.IDENTITY)

## Nettoyeur haute pression, la buse vers -Z : un pistolet jaune, une longue lance et sa buse plate.
func _forme_nettoyeur(p: Node3D) -> void:
	var a: Atelier = _atelier
	a.objet(p, "Pistolet", "Nettoyeur", Transform3D.IDENTITY)

## Extincteur debout, l'embout vers -Z.
func _forme_extincteur(p: Node3D, modele: String = "Extincteur") -> void:
	var a: Atelier = _atelier
	a.objet(p, "Bouteille", modele, Transform3D.IDENTITY)


## Extincteur accroché dans la colonne, un par niveau. Origine : au sol, contre la paroi, +Z vers l'anneau.
func _extincteur(r: Node3D, numero: int, pose: Transform3D) -> void:
	var a: Atelier = _atelier
	var mur: Node3D = _racine("Mur_extincteur_%d" % numero)
	mur.transform = pose
	r.add_child(mur)
	a.objet(mur, "Niche", "Panneau_extincteur", _pose(0, 1.2, 0))
	a.symbole(mur, "extincteur", _pose(0, 1.63, 0.0255), 0.16)
	# Le boîtier d'alarme se tire : voir AlarmeIncendie.
	var alarme: Interactif = a.commande(mur, "Alarme_feu", _pose(0.34, 1.45, 0.0), _bloc(Vector3(0.24, 0.28, 0.16)))
	a.retro(alarme, "Boitier", "Alarme_feu", Transform3D.IDENTITY, 1.35)
	a.son(alarme, "Son", Vector3(0, 0, 0.1), -2.0)
	var place: RatelierVue = _emplacement(mur, "Extincteur", Mains.EXTINCTEUR, "l'extincteur", Vector3(0, 1.2, 0.122), Vector3(0.36, 0.7, 0.26))
	place.plusieurs = true
	a.objet(mur, "Socle", "Socle_extincteur", _pose(0, 0.96, 0.012))
	_forme_extincteur(place.get_node("Objet"))
	(place.get_node("Objet") as Node3D).rotation.y = PI / 2.0


## Un foyer d'incendie, en couches : une nappe qui court au ras du sol, de hautes langues qui s'effilent, des braises
## qui s'envolent, la fumée qui monte au plafond, et le sol noirci dessous. FeuVue en pose un par foyer.
func _flammes() -> Node3D:
	var foyer: Node3D = _racine("Foyer")
	# Trois nappes qui se croisent, à des vitesses différentes : aucune ne se répète aux mêmes instants que l'autre.
	for nappe: Array in [[Vector3(0, 0, 0), Vector2(1.05, 1.55), 0.0, 1.0], [Vector3(-0.24, 0, 0.14), Vector2(0.80, 1.05), 0.37, 1.25], [Vector3(0.22, 0, -0.16), Vector2(0.72, 1.25), 0.71, 1.12]]:
		foyer.add_child(_nappe(nappe[0], nappe[1], nappe[2], nappe[3]), true)
	# Des lambeaux de flamme qui s'arrachent et montent.
	var hautes: CPUParticles3D = _langues("Lambeaux", 5, 0.8, Vector2(1.3, 2.1), 12.0, [Vector2(0.0, 0.10), Vector2(0.3, 0.30), Vector2(1.0, 0.10)], 2.2, 0.0, 1.1)
	hautes.emission_sphere_radius = 0.24
	hautes.position.y = 0.45
	hautes.gravity = Vector3(0, 1.0, 0)
	((hautes.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("coeur", Vector3(1.0, 0.52, 0.06))
	var braises: CPUParticles3D = _braises()
	braises.amount = 12
	braises.lifetime = 1.9
	braises.spread = 24.0
	braises.emission_sphere_radius = 0.3
	braises.gravity = Vector3(0, 0.5, 0)
	braises.initial_velocity_min = 0.7
	braises.initial_velocity_max = 1.9
	braises.damping_min = 0.2
	braises.damping_max = 0.8
	# Elles tournoient dans l'air chaud.
	braises.tangential_accel_min = -1.6
	braises.tangential_accel_max = 1.6
	# Une fumée grasse, modelée par la lumière du feu : orange dessous, noire au plafond.
	var fumee: CPUParticles3D = _volutes("Fumee", 14, 3.0, Vector2(0.55, 0.95), 11.0, [Vector2(0.0, 0.22), Vector2(0.35, 0.62), Vector2(1.0, 1.0)], 1.0, 0.62)
	fumee.scale_amount_min = 1.0
	fumee.scale_amount_max = 1.6
	fumee.position.y = 0.9
	fumee.emission_sphere_radius = 0.16
	fumee.gravity = Vector3(0, 0.12, 0)
	var suie: ShaderMaterial = (fumee.mesh as QuadMesh).material
	suie.set_shader_parameter("clair", Color(0.20, 0.175, 0.155))
	suie.set_shader_parameter("creux", Color(0.055, 0.048, 0.043))
	suie.set_shader_parameter("fondu", 0.5)
	for couche: CPUParticles3D in [fumee, hautes, braises]:
		couche.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		couche.direction = Vector3.UP
		couche.preprocess = couche.lifetime
		foyer.add_child(couche)
	foyer.add_child(_sol_noirci())
	return foyer


## Une nappe de flammes, le pied à cet endroit, dessinée par shaders/incendie.gdshader.
func _nappe(pied: Vector3, taille: Vector2, graine: float, allure: float) -> MeshInstance3D:
	var hasard: FastNoiseLite = FastNoiseLite.new()
	hasard.seed = 23
	hasard.frequency = 0.022
	hasard.fractal_octaves = 4
	var bruit: NoiseTexture2D = NoiseTexture2D.new()
	bruit.width = 256
	bruit.height = 256
	bruit.seamless = true
	bruit.generate_mipmaps = true
	bruit.noise = hasard
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/incendie.gdshader")
	m.set_shader_parameter("bruit", bruit)
	m.set_shader_parameter("graine", graine)
	m.set_shader_parameter("allure", allure)
	var image: QuadMesh = QuadMesh.new()
	image.size = taille
	image.center_offset = Vector3(0, taille.y / 2.0, 0)
	image.material = m
	var nappe: MeshInstance3D = MeshInstance3D.new()
	nappe.name = "Nappe"
	nappe.mesh = image
	nappe.position = pied
	nappe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Elle se tourne vers l'œil : sa boîte doit la contenir dans tous les sens.
	nappe.custom_aabb = AABB(Vector3(-taille.x, -0.1, -taille.x), Vector3(taille.x * 2.0, taille.y + 0.3, taille.x * 2.0))
	return nappe


## La suie et les braises au pied d'un foyer, projetées sur ce qui brûle, sol ou meuble.
func _sol_noirci() -> Decal:
	var image: Image = Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	var ardent: Image = Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	var hasard: FastNoiseLite = FastNoiseLite.new()
	hasard.seed = 9
	hasard.frequency = 0.035
	hasard.fractal_octaves = 4
	for y: int in 128:
		for x: int in 128:
			var loin: float = Vector2(x - 63.5, y - 63.5).length() / 63.5 + 0.45 * hasard.get_noise_2d(x, y)
			var suie: float = smoothstep(0.92, 0.35, loin)
			# Des veines rougeoyantes, au milieu seulement.
			var veine: float = 0.8 * smoothstep(0.10, 0.0, absf(hasard.get_noise_2d(x * 1.1 + 500.0, y * 1.1))) * smoothstep(0.62, 0.15, loin)
			image.set_pixel(x, y, Color(0.012, 0.010, 0.009, suie * 0.94))
			ardent.set_pixel(x, y, Color(veine, veine * 0.24, veine * 0.02, 1.0))
	var tache: Decal = Decal.new()
	tache.name = "Suie"
	tache.size = Vector3(2.3, 0.5, 2.3)
	tache.texture_albedo = ImageTexture.create_from_image(image)
	tache.texture_emission = ImageTexture.create_from_image(ardent)
	tache.emission_energy = 1.1
	tache.normal_fade = 0.5
	return tache


## Bouffées rondes et floues, tournées vers le joueur, qui passent par ces teintes. « lumineux » : elles
## s'ajoutent à l'image, comme une flamme.
func _bouffees(nom: String, teintes: Array[Color], lumineux: bool) -> CPUParticles3D:
	var jet: CPUParticles3D = CPUParticles3D.new()
	jet.name = nom
	jet.angle_min = 0.0
	jet.angle_max = 360.0
	var degrade: Gradient = Gradient.new()
	degrade.offsets = PackedFloat32Array([0.0, 0.15, 0.5, 1.0])
	degrade.colors = PackedColorArray(teintes)
	jet.color_ramp = degrade
	var bouffee: QuadMesh = QuadMesh.new()
	bouffee.size = Vector2(0.7, 0.7)
	var rond: GradientTexture2D = GradientTexture2D.new()
	rond.width = 64
	rond.height = 64
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(0.5, 0.0)
	var fondu: Gradient = Gradient.new()
	fondu.offsets = PackedFloat32Array([0.0, 1.0])
	fondu.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	rond.gradient = fondu
	var matiere: StandardMaterial3D = StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if lumineux:
		matiere.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	matiere.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	matiere.vertex_color_use_as_albedo = true
	matiere.albedo_texture = rond
	bouffee.material = matiere
	jet.mesh = bouffee
	return jet


## Vapeur d'une machine, voir VapeurVue.
func _vapeur(machine: Node3D, position: Vector3, direction: Vector3, continue_: bool = false) -> void:
	var v: VapeurVue = VapeurVue.new()
	v.name = "Vapeur"
	v.position = position
	v.continue_ = continue_
	machine.add_child(v)
	var jet: CPUParticles3D = _bouffees("Jet", [Color(0.62, 0.66, 0.66, 0.0), Color(0.62, 0.66, 0.66, 0.13), Color(0.55, 0.59, 0.6, 0.07), Color(0.5, 0.54, 0.55, 0.0)], false)
	_garder_la_taille(jet)
	jet.emitting = false
	jet.amount = 30 if continue_ else 26
	jet.lifetime = 2.2 if continue_ else 1.5
	jet.local_coords = false
	jet.direction = direction
	jet.spread = 22.0 if continue_ else 12.0
	jet.gravity = Vector3(0, 0.03 if continue_ else 0.35, 0)
	jet.initial_velocity_min = 0.35 if continue_ else 0.8
	jet.initial_velocity_max = 0.7 if continue_ else 1.3
	jet.damping_min = 0.5
	jet.damping_max = 0.9
	var taille: Curve = Curve.new()
	taille.add_point(Vector2(0.0, 0.12))
	taille.add_point(Vector2(1.0, 0.6 if continue_ else 0.85))
	jet.scale_amount_curve = taille
	var brume: StandardMaterial3D = (jet.mesh as QuadMesh).material
	brume.billboard_keep_scale = true
	# Elle s'estompe contre le plafond et les murs, au lieu d'y être coupée net.
	brume.proximity_fade_enabled = true
	brume.proximity_fade_distance = 0.3
	v.add_child(jet)
	_atelier.son(v, "Son", Vector3.ZERO, -16.0)


## Le jet de l'extincteur, en couches, dessinées par shaders/poudre.gdshader : un souffle serré qui sort de l'embout, des
## volutes qui freinent et s'étalent, un nuage qui retombe et traîne, et la poudre qui roule sur ce qu'elle frappe.
func _poudre(arme: LanceFlammesVue) -> void:
	arme.mousse = true
	var embout: Vector3 = Vector3(0.257, 0.22, -0.205)
	var souffle: CPUParticles3D = _volutes("Flamme", 80, 0.45, Vector2(13.0, 16.5), 2.8, [Vector2(0.0, 0.06), Vector2(0.4, 0.30), Vector2(1.0, 0.75)], 2.8, 0.70)
	souffle.damping_min = 6.0
	souffle.damping_max = 10.0
	var volutes: CPUParticles3D = _volutes("Volutes", 72, 1.4, Vector2(9.0, 13.5), 7.0, [Vector2(0.0, 0.10), Vector2(0.25, 0.65), Vector2(1.0, 1.6)], 1.0, 0.52)
	volutes.damping_min = 7.0
	volutes.damping_max = 11.0
	volutes.gravity = Vector3(0, -0.25, 0)
	var nuage: CPUParticles3D = _volutes("Nuage", 36, 3.8, Vector2(6.5, 11.0), 11.0, [Vector2(0.0, 0.10), Vector2(0.2, 1.0), Vector2(1.0, 2.6)], 1.0, 0.26)
	nuage.damping_min = 5.5
	nuage.damping_max = 8.0
	nuage.gravity = Vector3(0, -0.14, 0)
	var eclat: CPUParticles3D = _volutes("Eclat", 34, 1.5, Vector2(0.9, 2.6), 84.0, [Vector2(0.0, 0.2), Vector2(0.3, 0.7), Vector2(1.0, 1.35)], 1.0, 0.34)
	eclat.damping_min = 1.0
	eclat.damping_max = 2.2
	eclat.gravity = Vector3(0, -0.35, 0)
	eclat.top_level = true
	eclat.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	eclat.emission_sphere_radius = 0.18
	for jet: CPUParticles3D in [nuage, volutes, souffle, eclat]:
		jet.position = embout
		jet.direction = Vector3.UP if jet == eclat else Vector3.FORWARD
		jet.emitting = false
		jet.local_coords = false
		arme.add_child(jet)
	var lueur: OmniLight3D = OmniLight3D.new()
	lueur.name = "Lueur"
	lueur.visible = false
	arme.add_child(lueur)
	_atelier.son(arme, "Son", Vector3(0, 0, -0.6), 0.0)


func _volutes(nom: String, nombre: int, duree: float, allure: Vector2, ouverture: float, tailles: Array[Vector2], etirement: float, densite: float) -> CPUParticles3D:
	var jet: CPUParticles3D = _langues(nom, nombre, duree, allure, ouverture, tailles, etirement, 0.0, 0.0)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/poudre.gdshader")
	m.set_shader_parameter("bruit", ((jet.mesh as QuadMesh).material as ShaderMaterial).get_shader_parameter("bruit"))
	m.set_shader_parameter("etirement", etirement)
	m.set_shader_parameter("densite", densite)
	(jet.mesh as QuadMesh).material = m
	return jet


## Le jet d'eau : fin, droit et rapide, presque un trait.
func _eau(arme: LanceFlammesVue) -> void:
	arme.eau = true
	var buse: Vector3 = Vector3(0, 0, -0.62)
	var filet: CPUParticles3D = _filets("Flamme", 90, 0.2, Vector2(20.0, 23.0), 1.3, [Vector2(0.0, 0.018), Vector2(0.4, 0.045), Vector2(1.0, 0.11)], 11.0, 1.0,
		[Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.26)])
	var gouttes: CPUParticles3D = _filets("Gouttes", 60, 0.32, Vector2(13.0, 19.0), 4.0, [Vector2(0.0, 0.012), Vector2(1.0, 0.022)], 3.5, 0.0,
		[Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.5)])
	gouttes.gravity = Vector3(0, -9.0, 0)
	# Une brume très légère enveloppe le jet.
	var brume: CPUParticles3D = _bouffees("Brume", [Color(0.8, 0.86, 0.9, 0.0), Color(0.8, 0.86, 0.9, 0.035), Color(0.8, 0.86, 0.9, 0.03), Color(0.8, 0.86, 0.9, 0.0)], false)
	_garder_la_taille(brume)
	((brume.mesh as QuadMesh).material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	brume.amount = 24
	brume.lifetime = 0.45
	brume.spread = 4.0
	brume.gravity = Vector3.ZERO
	brume.initial_velocity_min = 7.0
	brume.initial_velocity_max = 10.0
	var taille: Curve = Curve.new()
	taille.add_point(Vector2(0.0, 0.08))
	taille.add_point(Vector2(1.0, 0.7))
	brume.scale_amount_curve = taille
	for jet: CPUParticles3D in [brume, filet, gouttes]:
		jet.position = buse
		jet.direction = Vector3.FORWARD
		jet.emitting = false
		jet.local_coords = false
		arme.add_child(jet)
	var lueur: OmniLight3D = OmniLight3D.new()
	lueur.name = "Lueur"
	lueur.visible = false
	arme.add_child(lueur)
	_atelier.son(arme, "Son", Vector3(0, 0, -0.6), 0.0)


## Filets et gouttes dessinés par shaders/eau.gdshader. « tailles » : âge, puis mètres.
func _filets(nom: String, nombre: int, duree: float, allure: Vector2, ouverture: float, tailles: Array[Vector2], etirement: float, brins: float, teintes: Array[Color]) -> CPUParticles3D:
	var jet: CPUParticles3D = _langues(nom, nombre, duree, allure, ouverture, tailles, etirement, 0.0, 0.0)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/eau.gdshader")
	m.set_shader_parameter("bruit", ((jet.mesh as QuadMesh).material as ShaderMaterial).get_shader_parameter("bruit"))
	m.set_shader_parameter("etirement", etirement)
	m.set_shader_parameter("brins", brins)
	(jet.mesh as QuadMesh).material = m
	jet.color_ramp.colors = PackedColorArray(teintes)
	return jet


## Sans cela, Godot dessine chaque bouffée à sa taille d'origine, quelle que soit celle de la particule.
func _garder_la_taille(jet: CPUParticles3D) -> void:
	((jet.mesh as QuadMesh).material as StandardMaterial3D).billboard_keep_scale = true


## Là où le jet frappe : des gouttes et un peu de brume. Lavage le déplace et le teinte de crasse.
func _gouttes() -> Node3D:
	var gouttes: CPUParticles3D = _filets("Eclats", 90, 0.42, Vector2(0.8, 3.6), 72.0, [Vector2(0.0, 0.012), Vector2(0.3, 0.022), Vector2(1.0, 0.010)], 4.5, 0.0,
		[Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.30)])
	gouttes.emitting = false
	gouttes.local_coords = false
	gouttes.gravity = Vector3(0, -8.5, 0)
	gouttes.scale_amount_min = 0.4
	gouttes.scale_amount_max = 1.6
	var brume: CPUParticles3D = _bouffees("Brume", [Color(0.8, 0.86, 0.9, 0.16), Color(0.8, 0.86, 0.9, 0.13), Color(0.8, 0.86, 0.9, 0.06), Color(0.8, 0.86, 0.9, 0.0)], false)
	_garder_la_taille(brume)
	((brume.mesh as QuadMesh).material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	brume.emitting = false
	brume.amount = 14
	brume.lifetime = 0.7
	brume.local_coords = false
	brume.direction = Vector3.UP
	brume.spread = 80.0
	brume.gravity = Vector3(0, -0.4, 0)
	brume.initial_velocity_min = 0.2
	brume.initial_velocity_max = 0.8
	brume.scale_amount_min = 0.35
	brume.scale_amount_max = 0.8
	gouttes.add_child(brume)
	return gouttes


## Le feu du lance-flammes, en couches : un cœur blanc qui file droit, des langues qui s'ouvrent, des braises, de la
## fumée au bout, et l'éclat des flammes qui s'écrasent sur ce qu'elles touchent (voir LanceFlammesVue).
func _feu_projete(arme: LanceFlammesVue) -> void:
	var bouche: Vector3 = Vector3(0, 0.01, -0.56)
	var coeur: CPUParticles3D = _langues("Coeur", 26, 0.20, Vector2(14.0, 16.0), 1.6, [Vector2(0.0, 0.05), Vector2(0.5, 0.11), Vector2(1.0, 0.2)], 4.5, 0.85, 1.7)
	var langues: CPUParticles3D = _langues("Flamme", 64, 0.52, Vector2(10.0, 13.0), 4.5, [Vector2(0.0, 0.08), Vector2(0.3, 0.32), Vector2(0.7, 0.85), Vector2(1.0, 1.15)], 2.6, 0.18, 1.0)
	langues.damping_min = 3.0
	langues.damping_max = 7.0
	langues.gravity = Vector3(0, 1.8, 0)
	var eclat: CPUParticles3D = _langues("Eclat", 26, 0.55, Vector2(1.2, 3.4), 78.0, [Vector2(0.0, 0.25), Vector2(0.4, 0.7), Vector2(1.0, 0.9)], 1.7, 0.06, 0.85)
	eclat.gravity = Vector3(0, 3.0, 0)
	eclat.top_level = true
	eclat.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	eclat.emission_sphere_radius = 0.16
	var fumee: CPUParticles3D = _bouffees("Fumee", [Color(0.05, 0.045, 0.04, 0.0), Color(0.05, 0.045, 0.04, 0.0), Color(0.05, 0.045, 0.04, 0.07), Color(0.04, 0.04, 0.04, 0.0)], false)
	_garder_la_taille(fumee)
	fumee.amount = 12
	fumee.lifetime = 1.3
	fumee.spread = 6.0
	fumee.gravity = Vector3(0, 1.4, 0)
	fumee.initial_velocity_min = 6.0
	fumee.initial_velocity_max = 8.0
	fumee.damping_min = 5.0
	fumee.damping_max = 6.0
	fumee.scale_amount_min = 0.9
	fumee.scale_amount_max = 1.7
	var braises: CPUParticles3D = _braises()
	for feu: CPUParticles3D in [fumee, langues, coeur, braises, eclat]:
		feu.position = bouche
		feu.direction = Vector3.UP if feu == eclat else Vector3.FORWARD
		feu.emitting = false
		feu.local_coords = false
		arme.add_child(feu)
	var lueur: OmniLight3D = OmniLight3D.new()
	lueur.name = "Lueur"
	lueur.position = Vector3(0, 0.2, -2.0)
	lueur.light_color = Color(1.0, 0.50, 0.17)
	lueur.omni_range = 7.5
	lueur.visible = false
	arme.add_child(lueur)
	_atelier.son(arme, "Son", Vector3(0, 0, -0.6), 0.0)


## Particules dessinées par shaders/flamme.gdshader. « allure » en mètres par seconde ; « tailles » : âge, puis mètres.
func _langues(nom: String, nombre: int, duree: float, allure: Vector2, ouverture: float, tailles: Array[Vector2], etirement: float, ardeur: float, eclat: float) -> CPUParticles3D:
	var feu: CPUParticles3D = CPUParticles3D.new()
	feu.name = nom
	feu.amount = nombre
	feu.lifetime = duree
	feu.particle_flag_align_y = true
	feu.spread = ouverture
	feu.gravity = Vector3.ZERO
	feu.initial_velocity_min = allure.x
	feu.initial_velocity_max = allure.y
	feu.scale_amount_min = 0.75
	feu.scale_amount_max = 1.25
	var taille: Curve = Curve.new()
	for point: Vector2 in tailles:
		taille.add_point(point)
	feu.scale_amount_curve = taille
	var age: Gradient = Gradient.new()
	age.offsets = PackedFloat32Array([0.0, 1.0])
	age.colors = PackedColorArray([Color(0, 0, 0), Color(1, 0, 0)])
	feu.color_ramp = age
	var hasard: FastNoiseLite = FastNoiseLite.new()
	hasard.seed = 5
	hasard.frequency = 0.03
	hasard.fractal_octaves = 3
	var bruit: NoiseTexture2D = NoiseTexture2D.new()
	bruit.width = 128
	bruit.height = 128
	bruit.seamless = true
	bruit.noise = hasard
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/flamme.gdshader")
	m.set_shader_parameter("bruit", bruit)
	m.set_shader_parameter("etirement", etirement)
	m.set_shader_parameter("ardeur", ardeur)
	m.set_shader_parameter("eclat", eclat)
	var image: QuadMesh = QuadMesh.new()
	image.material = m
	feu.mesh = image
	return feu


func _braises() -> CPUParticles3D:
	var feu: CPUParticles3D = _bouffees("Braises", [Color(1.0, 0.85, 0.5), Color(1.0, 0.6, 0.15), Color(1.0, 0.25, 0.03), Color(0.4, 0.03, 0.0, 0.0)], true)
	(feu.mesh as QuadMesh).size = Vector2(0.022, 0.022)
	feu.amount = 26
	feu.lifetime = 1.1
	feu.spread = 9.0
	feu.gravity = Vector3(0, -3.5, 0)
	feu.initial_velocity_min = 5.0
	feu.initial_velocity_max = 11.0
	feu.damping_min = 2.0
	feu.damping_max = 5.0
	feu.scale_amount_min = 0.5
	feu.scale_amount_max = 1.2
	return feu


## Panneau entre deux modules. Origine : le raccord. Relevé, il se cache dans la cloison.
func _sas_module() -> Node3D:
	var s: SasModule = SasModule.new()
	s.name = "Sas_module"
	var l: float = _modules["gabarit"]["passage_largeur"]
	var h: float = _modules["gabarit"]["passage_hauteur"]
	var panneau: AnimatableBody3D = _atelier.mobile(s, "Panneau", Vector3.ZERO)
	_atelier._ajouter_collision(panneau, _bloc(Vector3(l, h, 0.1)), Vector3(0, h / 2.0, 0))
	_atelier.objet(panneau, "Lames", "Porte_lames", Transform3D.IDENTITY)
	for cote: float in [0.0, 180.0]:
		_atelier.texte(panneau, "Texte", "SAS FERMÉ", Transform3D(Basis(Vector3.UP, deg_to_rad(cote)), Vector3(0, 1.66, 0.056 if cote == 0.0 else -0.056)), 0.17, Color(0.08, 0.07, 0.05))
	_atelier.son(s, "Son", Vector3(0, 1.5, 0), -6.0)
	return s


## Module d'énergie, à acheter : une génératrice à gauche, des batteries à droite.
func _energie() -> Node3D:
	var r: Node3D = _module("energie")
	var a: Atelier = _atelier
	var gauche: Node3D = _appui(r, "energie", "Generatrice", 0, -0.2)
	a.boite(gauche, "Bloc", Vector3(2.6, 1.2, 1.1), Vector3(0, 0.6, 0.65), "machine")
	a.boite(gauche, "Capot", Vector3(1.5, 0.5, 0.8), Vector3(0.3, 1.45, 0.65), "jaune")
	a.cylindre(gauche, "Echappement", 0.14, 1.75, Vector3(-0.9, 2.075, 0.5), "inox")
	for x: float in [-0.9, -0.3, 0.3]:
		a.boite(gauche, "Grille", Vector3(0.4, 0.6, 0.02), Vector3(x, 0.65, 1.205), "sombre", false)
	a.boite(gauche, "Voyant", Vector3(0.3, 0.06, 0.02), Vector3(0.95, 0.95, 1.205), "voyant_vert", false)
	_enseigne(gauche, "generatrice", _pose(0.3, 1.5, 1.055), 0.8)
	var droite: Node3D = _appui(r, "energie", "Batteries", 4, 0.3)
	for k: int in 3:
		var x: float = -0.95 + k * 0.95
		a.habiller(a.boite(droite, "Batterie", Vector3(0.85, 1.9, 0.6), Vector3(x, 0.95, 0.35), "machine"), "Batterie", _pose(x, 0, 0.05))
		a.boite(droite, "Bandeau", Vector3(0.65, 0.1, 0.02), Vector3(x, 1.6, 0.655), "ecran", false)
		a.boite(droite, "Etiquette", Vector3(0.65, 0.16, 0.02), Vector3(x, 0.3, 0.655), "jaune", false)
	a.conduite(droite, [Vector3(-0.95, 2.05, 0.35), Vector3(0.95, 2.05, 0.35)] as Array[Vector3], "inox")
	_moniteur(_appui(r, "energie", "Suivi", 1, 0.0), Moniteur.ELECTRICITE, "jaune")
	# L'eau refroidit la génératrice.
	_conduite_murale(r, "energie", [[0, -2.9], [0, 2.0]])
	_arrivee(r, "energie", "Arrivee_froid", 0, 2.0, [Vector3(-0.9, 0.4, 0.4)])
	a.neon(r, Vector3(0, 3.0, -1.8), 0.9, 6.0, true)
	a.neon(r, Vector3(0, 3.0, -5.0), 0.8, 5.5)
	a.secours(r, Vector3(0, 3.0, -3.4))
	_camera_securite(r)
	return r


## Réserve d'eau, à acheter : quatre grandes cuves le long des murs.
func _reserve() -> Node3D:
	var r: Node3D = _module("reserve")
	var a: Atelier = _atelier
	for cote: Array in [["Cuves_gauche", 0, 1.0, "bleu", "eau_propre"], ["Cuves_droite", 4, -1.0, "tuyau", "eau_usee"]]:
		var mur: Node3D = _appui(r, "reserve", cote[0], cote[1], 0.0)
		for x: float in [-1.5, 0.35]:
			var place: Vector3 = Vector3(cote[2] * x, 1.2, 0.95)
			a.cylindre(mur, "Cuve", 0.8, 2.4, place, "machine")
			for y: float in [0.5, 1.9]:
				a.cylindre(mur, "Cerclage", 0.82, 0.12, Vector3(place.x, y, place.z), cote[3], false)
			_enseigne(mur, cote[4], _pose(place.x, 1.3, 1.76))
		_conduite_murale(r, "reserve", [[cote[1], cote[2] * -3.1], [cote[1], cote[2] * 1.75]])
		_arrivee(r, "reserve", "Arrivee_" + String(cote[0]).to_lower(), cote[1], cote[2] * 1.75, [Vector3(cote[2] * -0.8, 0.35, 0.5)])
	_moniteur(_appui(r, "reserve", "Suivi", 1, 0.0), Moniteur.EAU, "jaune")
	a.neon(r, Vector3(0, 3.0, -2.0), 0.9, 6.0, true)
	a.neon(r, Vector3(0, 3.0, -5.4), 0.8, 5.5)
	a.secours(r, Vector3(0, 3.0, -3.7))
	_camera_securite(r)
	return r


## Traitement de l'uranium, à acheter : la piscine des déchets à gauche, les centrifugeuses à droite.
func _traitement() -> Node3D:
	var r: Node3D = _module("traitement")
	var a: Atelier = _atelier
	var bassin: Node3D = _appui(r, "traitement", "Piscine", 0, 0.2)
	a.boite(bassin, "Bassin", Vector3(3.2, 0.9, 1.5), Vector3(0, 0.45, 0.8), "faience")
	a.boite(bassin, "Eau", Vector3(3.0, 0.5, 1.3), Vector3(0, 0.95, 0.8), "eau", false)
	for bord: Array in [[Vector3(3.2, 0.36, 0.08), Vector3(0, 1.08, 1.51)], [Vector3(3.2, 0.36, 0.08), Vector3(0, 1.08, 0.09)],
			[Vector3(0.08, 0.36, 1.34), Vector3(-1.56, 1.08, 0.8)], [Vector3(0.08, 0.36, 1.34), Vector3(1.56, 1.08, 0.8)]]:
		a.boite(bassin, "Vitre_bassin", bord[0], bord[1], "vitre")
	a.boite(bassin, "Bande", Vector3(3.22, 0.1, 0.02), Vector3(0, 0.8, 1.555), "jaune", false)
	_enseigne(bassin, "dechets", _pose(0, 2.2, 0.0), 0.9)
	# Les barres usées luisent en bleu dans l'eau.
	var lueur: OmniLight3D = OmniLight3D.new()
	lueur.name = "Lueur"
	lueur.position = Vector3(0, 1.5, 0.8)
	lueur.light_color = Color(0.25, 0.55, 1.0)
	lueur.light_energy = 0.7
	lueur.omni_range = 3.0
	bassin.add_child(lueur)

	var droite: Node3D = _appui(r, "traitement", "Centrifugeuses", 4, -0.2)
	for k: int in 3:
		var x: float = -1.45 + k * 0.8
		a.cylindre(droite, "Centrifugeuse", 0.33, 1.9, Vector3(x, 0.95, 0.5), "inox")
		a.cylindre(droite, "Cerclage", 0.35, 0.1, Vector3(x, 1.5, 0.5), "jaune", false)
	a.habiller(a.boite(droite, "Bloc", Vector3(1.3, 1.5, 0.7), Vector3(1.1, 0.75, 0.35), "machine"), "Bloc_haut", _pose(1.1, 0, 0))
	a.conduite(droite, [Vector3(-1.45, 2.05, 0.5), Vector3(0.95, 2.05, 0.5), Vector3(0.95, 1.4, 0.5)], "inox")
	var traitement: TraitementVue = TraitementVue.new()
	traitement.name = "Enrichissement"
	traitement.position = Vector3(1.1, 0, 0)
	droite.add_child(traitement)
	_tableau_de_bord(traitement, Vector3(1.3, 1.5, 0.74), 1.1, 0.71, Vector3(0.52, 1.1, 0.0))
	_enseigne(droite, "enrichissement", _pose(-0.65, 2.45, 0.0))
	var barres: Node3D = _racine("Barres")
	traitement.add_child(barres)
	# Dans le repère de la piscine, ramenées dans celui de la machine.
	barres.transform = (droite.transform * traitement.transform).affine_inverse() * bassin.transform
	for k: int in 10:
		a.boite(barres, "Barre", Vector3(0.09, 0.34, 0.8), Vector3(-1.26 + k * 0.28, 0.98, 0.8), "cherenkov", false)
	_jauge(_appui(r, "traitement", "Suivi_uranium", 1, 0.0), "Reserve_uranium", "uranium", _pose(0, 1.5, 0), "jaune")
	_jauge(_appui(r, "traitement", "Suivi_dechets", 3, 0.0), "Cuve_dechets", "dechets", _pose(0, 1.5, 0), "rouge")
	# La piscine prend son eau au tuyau du mur.
	_conduite_murale(r, "traitement", [[0, -3.1], [0, 2.2]])
	_arrivee(r, "traitement", "Arrivee_piscine", 0, 2.2, [Vector3(-0.4, 0.5, 0.4)])
	a.neon(r, Vector3(0, 3.0, -2.0), 1.1, 6.5, true)
	a.neon(r, Vector3(0, 3.0, -5.4), 1.0, 6.0)
	a.secours(r, Vector3(0, 3.0, -3.7))
	_camera_securite(r)
	return r


## Raffinerie, à acheter : le méthane et l'eau à gauche, les colonnes et la machine à droite, le carburant
## au fond.
func _raffinerie() -> Node3D:
	var r: Node3D = _module("raffinerie")
	var a: Atelier = _atelier
	var gauche: Node3D = _appui(r, "raffinerie", "Matieres", 0, 0.0)
	# Le méthane gelé des drones se vide dans une trémie, fermée par une grille.
	a.boite(gauche, "Tremie", Vector3(1.7, 1.0, 1.1), Vector3(-0.9, 0.5, 0.55), "machine")
	a.boite(gauche, "Glace_methane", Vector3(1.4, 0.16, 0.8), Vector3(-0.9, 1.0, 0.55), "faience", false)
	a.boite(gauche, "Bande", Vector3(1.72, 0.1, 0.02), Vector3(-0.9, 0.8, 1.11), "jaune", false)
	_enseigne(gauche, "methane", _pose(-0.9, 2.3, 0.0))
	a.boite(gauche, "Electrolyse", Vector3(1.2, 1.7, 0.8), Vector3(1.3, 0.85, 0.4), "inox")
	for k: int in 4:
		a.boite(gauche, "Ailette", Vector3(1.0, 0.05, 0.06), Vector3(1.3, 0.35 + k * 0.32, 0.82), "sombre", false)
	_enseigne(gauche, "electrolyse", _pose(1.3, 2.3, 0.0))

	var droite: Node3D = _appui(r, "raffinerie", "Colonnes", 4, 0.0)
	a.habiller(a.boite(droite, "Bloc", Vector3(1.3, 1.5, 0.7), Vector3(1.5, 0.75, 0.35), "machine"), "Bloc_haut", _pose(1.5, 0, 0))
	var machine: RaffinerieVue = RaffinerieVue.new()
	machine.name = "Raffinage"
	machine.position = Vector3(1.5, 0, 0)
	droite.add_child(machine)
	_tableau_de_bord(machine, Vector3(1.3, 1.5, 0.74), 1.1, 0.71, Vector3(0.52, 1.1, 0.0))
	_enseigne(droite, "raffinerie", _pose(1.5, 2.3, 0.0), 0.8)
	_colonne_raffinage(droite, 0.45)
	for rang: int in [2, 3]:
		var ajout: Node3D = _racine("Niveau_%d" % rang)
		machine.add_child(ajout)
		_colonne_raffinage(ajout, 0.45 - 1.5 - (rang - 1) * 0.85)

	_jauge(_appui(r, "raffinerie", "Suivi_methane", 1, 0.0), "Reserve_methane", "methane", _pose(0, 1.5, 0), "bleu_vif")
	_jauge(_appui(r, "raffinerie", "Suivi_carburant", 3, 0.0), "Cuve_carburant", "carburant", _pose(0, 1.5, 0), "jaune")
	_conduite_murale(r, "raffinerie", [[0, -3.1], [0, 2.3]])
	_arrivee(r, "raffinerie", "Arrivee_electrolyse", 0, 2.3, [Vector3(-0.45, 0.5, 0.4)])
	a.neon(r, Vector3(0, 3.0, -2.0), 1.1, 6.5, true)
	a.neon(r, Vector3(0, 3.0, -5.4), 1.0, 6.0)
	a.secours(r, Vector3(0, 3.0, -3.7))
	_camera_securite(r)
	return r


func _colonne_raffinage(parent: Node3D, x: float) -> void:
	var a: Atelier = _atelier
	a.cylindre(parent, "Colonne", 0.33, 2.4, Vector3(x, 1.2, 0.5), "inox")
	for y: float in [0.4, 1.1, 1.8]:
		a.cylindre(parent, "Cerclage", 0.36, 0.08, Vector3(x, y, 0.5), "jaune", false)
	a.cylindre(parent, "Collecteur", 0.09, 0.4, Vector3(x, 2.6, 0.5), "tuyau", false)
	if parent.find_children("*", "VapeurVue", false, false).is_empty():
		_vapeur(parent, Vector3(x + 0.2, 2.42, 0.6), Vector3(0.2, 1.0, 0.4))


## Soute à carburant, à acheter : quatre cuves.
func _soute() -> Node3D:
	var r: Node3D = _module("soute")
	var a: Atelier = _atelier
	for cote: Array in [["Cuves_gauche", 0, 1.0], ["Cuves_droite", 4, -1.0]]:
		var mur: Node3D = _appui(r, "soute", cote[0], cote[1], 0.0)
		for x: float in [-1.5, 0.35]:
			var place: Vector3 = Vector3(cote[2] * x, 1.2, 0.95)
			a.cylindre(mur, "Cuve", 0.8, 2.4, place, "inox")
			for y: float in [0.4, 0.6, 1.9]:
				a.cylindre(mur, "Cerclage", 0.82, 0.1, Vector3(place.x, y, place.z), "jaune", false)
			_enseigne(mur, "carburant", _pose(place.x, 1.3, 1.76), 0.8)
	_jauge(_appui(r, "soute", "Suivi", 1, 0.0), "Cuve_carburant", "carburant", _pose(0, 1.5, 0), "jaune")
	_conduite_murale(r, "soute", [[0, -3.1], [0, 1.75]])
	a.radiateur(_arrivee(r, "soute", "Arrivee_radiateur", 0, 1.75, [Vector3(0.4, 0.24, 0.1)]), 0.7)
	a.neon(r, Vector3(0, 3.0, -2.0), 0.9, 6.0, true)
	a.neon(r, Vector3(0, 3.0, -5.4), 0.8, 5.5)
	a.secours(r, Vector3(0, 3.0, -3.7))
	_camera_securite(r)
	return r


## Observatoire, à acheter : une baie sur tout le mur du fond, deux bancs, et presque pas de lumière pour mieux voir dehors.
func _observatoire() -> Node3D:
	var r: Node3D = _module("observatoire")
	var a: Atelier = _atelier
	for s: int in [-1, 1]:
		a.habiller(a.boite(r, "Banc", Vector3(2.6, 0.45, 0.5), Vector3(s * 1.65, 0.225, -3.55), "machine"), "Banc", _pose(s * 1.65, 0, -3.3, 180))
		var banc: BancVue = BancVue.new()
		banc.name = "Place_gauche" if s < 0 else "Place_droite"
		banc.libelle = "S'asseoir face à la baie"
		banc.position = Vector3(s * 1.65, 0.45, -3.55)
		r.add_child(banc)
		var forme: CollisionShape3D = CollisionShape3D.new()
		forme.shape = _bloc(Vector3(2.66, 0.96, 0.6))
		banc.add_child(forme)
		var place: Node3D = _racine("Place")
		place.position = Vector3(0, -0.45, -0.05)
		banc.add_child(place)
		# Une veilleuse chaude sous chaque banc suffit à trouver son chemin.
		_lampe(r, "Veilleuse", Vector3(s * 1.65, 0.16, -3.05), 0.5, 2.2, CHAUD)
	a.oiseau(_appui(r, "observatoire", "Mur_oiseau", 2, 0.0))
	_conduite_murale(r, "observatoire", [[3, 1.22], [0, 1.4]])
	a.radiateur(_arrivee(r, "observatoire", "Arrivee_radiateur", 0, 1.4, [Vector3(-0.4, 0.24, 0.1)]), 0.7)
	a.neon(r, Vector3(0, 3.0, -1.2), 0.35, 3.5)
	a.secours(r, Vector3(0, 3.0, -2.4))
	_camera_securite(r)
	return r


## Quai des cargos, à acheter : sa porte ne s'ouvre pas, les cargos n'ont pas d'équipage. Sa pompe se
## branche sur la prise, à côté.
func _quai() -> Node3D:
	var r: Node3D = _module("quai")
	var a: Atelier = _atelier
	a.boite(r, "Porte_exterieure", Vector3(3.4, 2.5, 0.12), Vector3(-0.9, 1.25, -6.78), "inox")
	for y: float in [0.5, 1.9]:
		a.boite(r, "Bande_exterieure", Vector3(3.4, 0.16, 0.02), Vector3(-0.9, y, -6.71), "jaune", false)
	for x: float in [-2.75, 0.95]:
		a.boite(r, "Montant", Vector3(0.24, 2.8, 0.3), Vector3(x, 1.4, -6.7), "machine")
	a.texte(r, "Texte_cargo", "AUCUN CARGO", _pose(-0.9, 1.2, -6.7), 0.24, POCHOIR)
	_pompe(r, _pose(2.6, 0, -6.85), -1.0)
	for caisse: Array in [[Vector3(1.2, 1.0, 1.2), Vector3(-2.6, 0.5, -2.2)], [Vector3(0.9, 0.7, 0.9), Vector3(-2.7, 1.35, -2.3)],
			[Vector3(1.0, 0.8, 1.0), Vector3(-2.7, 0.4, -3.6)]]:
		_caisse(r, caisse[0], caisse[1])
	a.boite(r, "Marquage", Vector3(5.0, 0.006, 0.18), Vector3(0, 0.004, -5.4), "jaune", false)
	_conduite_murale(r, "quai", [[3, 1.22], [0, 0.6]])
	a.radiateur(_arrivee(r, "quai", "Arrivee_radiateur", 0, 0.6, [Vector3(0.4, 0.24, 0.1)]), 0.7)
	a.neon(r, Vector3(0, 3.0, -2.0), 1.2, 7.0, true)
	a.neon(r, Vector3(0, 3.0, -5.2), 1.0, 6.0)
	a.secours(r, Vector3(0, 3.0, -3.7))
	_camera_securite(r)
	return r


## Caisse de fret. « centre » : son milieu.
func _caisse(r: Node3D, taille: Vector3, centre: Vector3) -> void:
	_atelier.habiller(_atelier.boite(r, "Caisse", taille, centre, "tuyau"), "Fret",
		Transform3D(Basis.from_scale(taille), centre - Vector3(0, taille.y / 2.0, 0)))


## Pompe à carburant contre un mur, voir PompeVue. « cote » : de quel côté est la prise du vaisseau.
func _pompe(r: Node3D, pose: Transform3D, cote: float) -> void:
	var a: Atelier = _atelier
	var p: PompeVue = PompeVue.new()
	p.name = "Pompe"
	p.transform = pose
	r.add_child(p)
	a.boite(p, "Bloc", Vector3(0.9, 1.4, 0.5), Vector3(0, 0.7, 0.25), "machine")
	a.boite(p, "Bande", Vector3(0.92, 0.1, 0.02), Vector3(0, 0.55, 0.51), "jaune", false)
	a.boite(p, "Vitre", Vector3(0.8, 0.4, 0.02), Vector3(0, 1.1, 0.505), "sombre", false)
	a.texte(p, "Etat", "", _pose(0, 1.1, 0.52), 0.06, VERT).shaded = false
	_enseigne(p, "carburant", _pose(0, 2.0, 0.0), 0.8)
	var prise: Vector3 = Vector3(cote * 0.95, 1.0, 0.0)
	a.habiller(a.boite(p, "Prise", Vector3(0.44, 0.44, 0.1), prise + Vector3(0, 0, 0.05), "rouge"), "Prise_carburant", _pose(prise.x, prise.y, 0))
	# Toute la face, prise comprise, se vise.
	var zone: BoxShape3D = BoxShape3D.new()
	zone.size = Vector3(1.7, 1.5, 0.6)
	var commande: Interactif = a.commande(p, "Commande", _pose(cote * 0.4, 0.75, 0.3), zone)
	a.voyant(commande, Vector3(-cote * 0.4 - cote * 0.3, 0.02, 0.23))
	# Le raccord dort la bouche en bas dans son étui, sur le flanc ; PompeVue l'amène à la prise et visse sa bague.
	var flanc: float = 0.0 if cote > 0.0 else 180.0
	a.objet(p, "Etui", "Etui_carburant", _pose(cote * 0.55, 0.86, 0.36, flanc))
	a.objet(p, "Depart", "Depart_carburant", _pose(cote * 0.45, 0.3, 0.25, flanc))
	var raccord: Node3D = _racine("Raccord")
	p.add_child(raccord)
	a.objet(raccord, "Corps", "Raccord_carburant", Transform3D.IDENTITY)
	a.objet(raccord, "Bague", "Bague_carburant", Transform3D.IDENTITY)
	p.etui = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(cote * 0.55, 0.974, 0.36))
	p.prise = prise
	p.depart = Vector3(cote * 0.546, 0.3, 0.25)
	var tuyau: TuyauSouple = TuyauSouple.new()
	tuyau.name = "Tuyau"
	tuyau.material_override = a.matiere("gomme")
	p.add_child(tuyau)
	# De quoi voir ses mains pendant qu'on visse.
	_lampe(p, "Lampe_prise", Vector3(cote * 0.7, 2.2, 1.0), 0.9, 2.8)
	a.son(p, "Son", Vector3(0, 1.0, 0.4), -6.0)
	a.son(p, "Moteur", Vector3(0, 0.5, 0.4), -14.0)


func _bras() -> Node3D:
	var r: Node3D = _module("bras")
	var a: Atelier = _atelier
	for z: float in [-2.0, -6.0, -10.0]:
		a.neon(r, Vector3(0, 3.0, z), 0.65, 5.0, z == -6.0)
	var bord: float = float(_modules["modules"]["bras"]["largeur"]) / 2.0 - float(_modules["modules"]["bras"]["doublure"]) - float(_modules["gabarit"]["mur"])
	# Deux travées de part et d'autre des raccords du milieu, chacune entre deux arches.
	for z: float in [-0.36, -4.9, -7.1, -11.64]:
		a.objet(r, "Portique", "Portique", _pose(0, 0, z))
		var pieds: StaticBody3D = StaticBody3D.new()
		pieds.name = "Mur_portique"
		pieds.collision_mask = 0
		pieds.position = Vector3(0, 1.1, z)
		r.add_child(pieds, true)
		for s: float in [-1.0, 1.0]:
			a._ajouter_collision(pieds, _bloc(Vector3(0.26, 2.2, 0.44)), Vector3(s * (bord - 0.12), 0, 0))
	for cote: Array in [[-1, -0.15, -4.9, -3.2], [1, -0.15, -4.9, -2.1], [-1, -7.1, -11.85, -8.8], [1, -7.1, -11.85, -9.9]]:
		_doublure(r, cote[0], bord, cote[1], cote[2], cote[3])
	_paroi(r, "Panneau", bord, -1, -10.86)
	_paroi(r, "Panneau", bord, 1, -7.86)
	_paroi(r, "Bouche", bord, -1, -10.86)
	_paroi(r, "Bouche", bord, 1, -4.15)
	# Le circuit d'air souffle un peu de vapeur au ras du sol, de temps en temps.
	_vapeur(r, Vector3(-bord + 0.04, 0.24, -10.86), Vector3(1.0, 0.25, 0.1))
	_vapeur(r, Vector3(bord - 0.04, 0.24, -4.15), Vector3(-1.0, 0.25, 0.1))
	# Le tuyau à raccord descend de la conduite, sur la paroi de gauche.
	var arrivee: Node3D = _racine("Arrivee_passage")
	arrivee.transform = _pose(-bord, 0, -1.15, 90)
	r.add_child(arrivee)
	_fuite(arrivee)
	for ou: Array in [[1.235, -3.05], [-1.235, -9.2]]:
		a.goutte(r, Vector3(ou[0], 2.18, ou[1]), 2.18, true)
	a.logo(r, _pose(bord, 1.6, -4.15, -90), 0.95, true)
	for travee: float in [-2.63, -9.37]:
		for x: float in [-0.42, 0.42]:
			a.objet(r, "Poutre", "Poutre", _pose(x, 0, travee))
		a.objet(r, "Cables", "Cables", _pose(0, 0, travee, 0.0 if travee > -6.0 else 180.0))
	for z: float in [-4.0, -8.0]:
		a.secours(r, Vector3(0, 3.0, z), 5.0)
	# De côté, pour ne pas cacher le nom peint sur l'arche.
	_camera_securite(r, Vector3(0.62, 2.7, -0.78), 8.0)
	return r


## Pièce de paroi du kit des couloirs, contre la paroi de droite (sens 1) ou de gauche (sens -1).
func _paroi(r: Node3D, modele: String, bord: float, sens: int, z: float) -> MeshInstance3D:
	return _atelier.objet(r, modele, modele, _pose(sens * bord, 0, z, 0.0 if sens > 0 else 180.0))


## Paroi technique d'un couloir, de « debut » à « fin » : pleine, sauf une niche de 3 m centrée sur « niche », avec son
## coffre et ses machines devant un claustra éclairé.
func _doublure(r: Node3D, sens: int, bord: float, debut: float, fin: float, niche: float) -> void:
	var a: Atelier = _atelier
	var h: float = _modules["gabarit"]["hauteur"]
	var e: float = _modules["modules"]["bras"]["doublure"]
	var x: float = sens * (bord + e / 2.0)
	var formes: Array = []
	# « Mur » : c'est une paroi, pas un meuble.
	var paroi: Node3D = _racine("Mur_technique")
	r.add_child(paroi, true)
	for pan: Array in [[debut, niche + 1.5, 0.0, h], [niche + 1.5, niche - 1.5, 0.0, 0.52], [niche + 1.5, niche - 1.5, 2.34, h], [niche - 1.5, fin, 0.0, h]]:
		var corps: Node3D = a.boite(paroi, "Doublure", Vector3(e, pan[3] - pan[2], pan[0] - pan[1]), Vector3(x, (pan[2] + pan[3]) / 2.0, (pan[0] + pan[1]) / 2.0), "mur")
		if pan[2] == 0.0:
			formes.append(corps.get_node("Forme"))
	var coin: float = debut if sens < 0 else fin
	a.lavable(paroi, "Mur", _pose(sens * bord, 0, coin, -sens * 90.0), Vector2(debut - fin, h), formes)
	_paroi(r, "Niche", bord, sens, niche)
	_paroi(r, "Coffre", bord, sens, niche + 0.68)
	_paroi(r, "Mecanique", bord, sens, niche - 0.75)
	# On ne passe ni dans la niche, ni à travers ce qui en dépasse.
	var garde: StaticBody3D = StaticBody3D.new()
	garde.name = "Garde_niche"
	garde.collision_mask = 0
	garde.position = Vector3(sens * (bord + 0.32), 1.43, niche)
	paroi.add_child(garde, true)
	var plein: BoxShape3D = BoxShape3D.new()
	plein.size = Vector3(0.86, 1.82, 3.0)
	a._ajouter_collision(garde, plein)
	# Tôle inclinée, tuyau et câbles, avec un groupe de tubes froids par travée.
	var travee: float = (debut + fin) / 2.0
	for k: int in 4:
		var z: float = travee + 1.55 - 1.035 * k
		var pose: Transform3D = _pose(sens * bord, 0, z, 0.0 if sens > 0 else 180.0) * Transform3D(Basis.from_scale(Vector3(1, 1, 1.035)), Vector3.ZERO)
		a.objet(r, "Gorge", "Gorge", pose)
		if absf(z - niche) < 0.7:
			a.objet(r, "Gorge_tubes", "Gorge_tubes", pose)
			a.objet(r, "Tubes", "Gorge_lumiere", pose, "tube_froid")
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["couloirs"]
	for lueur: Array in [["claustra", Vector3(sens * (bord - 0.05), 1.75, niche - 0.1)], ["tubes", Vector3(sens * (bord - 0.55), 2.45, niche)]]:
		var v: Array = regles[lueur[0]]
		_lampe(r, "Lueur_" + String(lueur[0]), lueur[1], v[3], v[4], Color(v[0], v[1], v[2]))


func _baie() -> Node3D:
	var r: Node3D = _module("baie")
	var a: Atelier = _atelier
	var h: float = _modules["gabarit"]["hauteur"]
	# Sas de 3 m sur 3 m au fond, séparé de la salle d'attente.
	var z_sas: float = -5.85
	for s: int in [-1, 1]:
		a.boite(r, "Cloison", Vector3(0.12, h, 3.0), Vector3(s * 1.56, h / 2, -7.35), "mur")
		a.boite(r, "Facade", Vector3(0.75, h, 0.12), Vector3(s * 1.245, h / 2, z_sas), "mur")
		a.habiller(a.boite(r, "Banc", Vector3(0.5, 0.45, 2.6), Vector3(s * 3.4, 0.225, -3.0), "machine"), "Banc", _pose(s * 3.65, 0, -3.0, -90.0 * s))
	_caisse(r, Vector3(1.1, 0.9, 1.1), Vector3(-2.9, 0.45, -7.9))
	_pompe(r, _pose(3.25, 0, -8.85), -1.0)
	a.logo(r, _pose(-2.9, 0.45, -7.35), 0.75)
	a.logo(_appui(r, "baie", "Mur_logo", 0, 0.0), _pose(0, Atelier.PLAQUE_HAUTEUR, 0), 0.72)
	a.oiseau(_appui(r, "baie", "Mur_oiseau", 2, 0.0))
	a.boite(r, "Linteau", Vector3(1.74, h - 2.2, 0.12), Vector3(0, (h + 2.2) / 2, z_sas), "mur")
	var porte: Porte = Porte.new()
	porte.name = "Porte_sas"
	porte.position = Vector3(0, 0, z_sas)
	porte.course = 2.25
	r.add_child(porte)
	var panneau: AnimatableBody3D = a.mobile(porte, "Panneau", Vector3(0, 1.1, 0))
	a._ajouter_collision(panneau, _bloc(Vector3(1.74, 2.2, 0.1)))
	a.objet(panneau, "Lames", "Porte_lames_sas", _pose(0, -1.1, 0))
	_coffre_de_porte(porte, 1.74, 2.28)
	# Un peu plus étroites que la façade, et pas égales : au même nu, leurs faces scintilleraient.
	for cote: Array in [[-0.06, 0.0, 1.730, 2.192], [0.06, 180.0, 1.722, 2.186]]:
		a.objet(r, "Arche_sas", "Cadre_porte", _pose(0, 0, z_sas + cote[0], cote[1]) * Transform3D(Basis.from_scale(Vector3(cote[2] / 1.6, cote[3] / 2.3, 1.0)), Vector3.ZERO))
	a.zone(porte, "Seuil", Vector3(1.7, 2.0, 0.5), Vector3(0, 1.1, 0))
	a.bouton(porte, "Bouton_salle", _pose(1.25, 1.2, 0.1), "voyant_vert")
	a.bouton(porte, "Bouton_sas", _pose(1.25, 1.2, -0.1, 180), "voyant_vert")
	_conduite_murale(r, "baie", [[3, 1.22], [0, 0.6]])
	a.radiateur(_arrivee(r, "baie", "Arrivee_radiateur", 0, 0.6, [Vector3(0.4, 0.24, 0.1)]), 0.7)
	# Porte extérieure, fermée tant qu'aucun vaisseau n'est amarré (étape 6).
	a.boite(r, "Porte_exterieure", Vector3(1.9, 2.3, 0.08), Vector3(0, 1.15, -8.8), "sombre")
	a.objet(r, "Lames_exterieures", "Porte_lames_exterieure", _pose(0, 0, -8.8))
	a.objet(r, "Arche_exterieure", "Cadre_porte", _pose(0, 0, -8.86) * Transform3D(Basis.from_scale(Vector3(1.9 / 1.6, 1.0, 1.0)), Vector3.ZERO))
	a.boite(r, "Voyant_exterieur", Vector3(0.3, 0.1, 0.05), Vector3(0, 2.68, -8.83), "voyant_rouge", false)
	a.texte(r, "Texte_exterieur", "AUCUN VAISSEAU", _pose(0, 1.41, -8.735), 0.15, Color(0.08, 0.07, 0.05))
	a.texte(r, "Texte_sas", "SAS A1", _pose(0, 2.72, z_sas + 0.13), 0.24, POCHOIR)
	a.neon(r, Vector3(0, 3.0, -2.4), 2.1, 7.5, true)
	a.neon(r, Vector3(-2.8, 3.0, -7.2), 0.9, 4.5)
	# Côté pompe, une lumière chaude tombe sur l'avertissement.
	_lampe(r, "Lampe_pompe", Vector3(2.7, 2.2, -5.6), 1.0, 4.0, CHAUD)
	a.neon(r, Vector3(0, 3.0, -7.4), 0.9, 3.5, false, false, Color(1.0, 0.4, 0.25))
	a.secours(r, Vector3(1.6, 3.0, -3.6))
	a.secours(r, Vector3(0.9, 3.0, -7.4), 4.0)
	_camera_securite(r)
	return r


# --- Joueur et scène principale ---

func _joueur() -> Node3D:
	var j: Joueur = Joueur.new()
	j.name = "Joueur"
	j.collision_layer = Atelier.JOUEUR
	j.collision_mask = 1
	j.floor_snap_length = 0.3
	var forme: CapsuleShape3D = CapsuleShape3D.new()
	forme.radius = 0.3
	forme.height = 1.75
	_atelier._ajouter_collision(j, forme, Vector3(0, 0.875, 0))
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.position = Vector3(0, 1.62, 0)
	camera.near = 0.05
	j.add_child(camera)
	# Objet porté, en bas à droite de la vue. Chaque enfant a le nom d'un objet de Mains.
	var main: Node3D = _racine("Main")
	main.position = Vector3(0.3, -0.32, -0.6)
	camera.add_child(main)
	var algues: Node3D = _racine(Mains.ALGUES)
	main.add_child(algues)
	_atelier.objet(algues, "Panier", "Panier_algues", Transform3D.IDENTITY)
	_atelier.portion(main, Mains.PATE, Vector3.ZERO)
	_atelier.verre(main, Mains.JUS, Vector3(0, -0.02, 0))
	var arme: LanceFlammesVue = LanceFlammesVue.new()
	arme.name = Mains.LANCE_FLAMMES
	arme.position = Vector3(-0.08, 0, 0.1)
	main.add_child(arme)
	_forme_lance_flammes(arme)
	_feu_projete(arme)
	var poste: Node3D = _racine(Mains.POSTE_A_SOUDER)
	main.add_child(poste)
	_forme_poste_a_souder(poste)
	var trousse: Node3D = _racine(Mains.TROUSSE)
	main.add_child(trousse)
	_forme_trousse(trousse)
	_forme_kit(_sur(main, Mains.KIT, Vector3.ZERO))
	var extincteur: LanceFlammesVue = LanceFlammesVue.new()
	extincteur.name = Mains.EXTINCTEUR
	extincteur.position = Vector3(-0.06, -0.06, 0)
	main.add_child(extincteur)
	_forme_extincteur(extincteur, "Extincteur_en_main")
	_poudre(extincteur)
	var laveur: LanceFlammesVue = LanceFlammesVue.new()
	laveur.name = Mains.NETTOYEUR
	laveur.position = Vector3(-0.08, 0, 0.1)
	main.add_child(laveur)
	_forme_nettoyeur(laveur)
	_eau(laveur)
	var visee: RayCast3D = RayCast3D.new()
	visee.name = "Visee"
	visee.collision_mask = 1 | Interactif.COUCHE
	camera.add_child(visee)
	var interface: CanvasLayer = CanvasLayer.new()
	interface.name = "Interface"
	j.add_child(interface)
	var viseur: Viseur = Viseur.new()
	viseur.name = "Viseur"
	viseur.set_anchors_preset(Control.PRESET_FULL_RECT)
	viseur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var voile: Voile = Voile.new()
	voile.name = "Voile"
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Sous les textes, qui restent nets.
	var flou: ColorRect = ColorRect.new()
	flou.name = "Flou"
	flou.set_anchors_preset(Control.PRESET_FULL_RECT)
	flou.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flou.visible = false
	var trouble: ShaderMaterial = ShaderMaterial.new()
	trouble.shader = load("res://shaders/vertige.gdshader")
	flou.material = trouble
	# Sous toute l'interface : la barre et les textes restent nets.
	var fond: CanvasLayer = CanvasLayer.new()
	fond.name = "Pellicule"
	fond.layer = -1
	j.add_child(fond)
	var pellicule: ColorRect = ColorRect.new()
	pellicule.name = "Image"
	pellicule.set_anchors_preset(Control.PRESET_FULL_RECT)
	pellicule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var film: ShaderMaterial = ShaderMaterial.new()
	film.shader = load("res://shaders/pellicule.gdshader")
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["image"]
	for effet: String in ["halo", "contraste", "saturation", "grain", "vignette", "frange"]:
		film.set_shader_parameter(effet, float(regles[effet]))
	for teinte: String in ["ombres", "clartes"]:
		film.set_shader_parameter(teinte, Vector3(regles[teinte][0], regles[teinte][1], regles[teinte][2]))
	pellicule.material = film
	fond.add_child(pellicule)
	interface.add_child(flou)
	interface.add_child(voile)
	interface.add_child(viseur)
	return j


## Menu ouvert par Échap : il arrête le temps.
func _menu() -> Menu:
	var m: Menu = Menu.new()
	m.name = "Menu"
	return m


func _station() -> Node3D:
	var s: Station = Station.new()
	s.name = "Station"
	s.add_child(_environnement())
	s.add_child(_espace())
	var alarme: AudioStreamPlayer = AudioStreamPlayer.new()
	alarme.name = "Alarme"
	alarme.volume_db = -8.0
	s.add_child(alarme)
	var appel: AudioStreamPlayer = AudioStreamPlayer.new()
	appel.name = "Appel"
	appel.volume_db = -14.0
	s.add_child(appel)
	var voix: VoixStation = VoixStation.new()
	voix.name = "Voix"
	s.add_child(voix)
	var calque: CanvasLayer = CanvasLayer.new()
	calque.name = "Bandeau"
	# Au-dessus de la vue du joueur, pour rester net quand elle se trouble.
	calque.layer = 2
	voix.add_child(calque)
	var bandeau: Label = Label.new()
	bandeau.name = "Texte"
	bandeau.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bandeau.offset_top = 46.0
	bandeau.offset_left = 360.0
	bandeau.offset_right = -360.0
	bandeau.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bandeau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bandeau.add_theme_font_size_override("font_size", 34)
	bandeau.add_theme_color_override("font_color", Color(1.0, 0.45, 0.25))
	bandeau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(bandeau)
	s.add_child(_menu())
	var joueur: Node3D = (load("res://scenes/joueur.tscn") as PackedScene).instantiate()
	joueur.position = Vector3(0, float(_modules["colonne"]["niveaux"]["haut"]) + 0.05, -3.2)
	s.add_child(joueur)
	return s


## Ce qu'on voit par les vitres et les sas ouverts : une grande sphère peinte, voir shaders/espace.gdshader.
func _espace() -> MeshInstance3D:
	var forme: SphereMesh = SphereMesh.new()
	# Plus loin que les derniers blocs de glace, plus près que la limite de la vue.
	forme.radius = 3600.0
	forme.height = 7200.0
	forme.radial_segments = 24
	forme.rings = 12
	var matiere: ShaderMaterial = ShaderMaterial.new()
	matiere.shader = load("res://shaders/espace.gdshader")
	var espace: MeshInstance3D = MeshInstance3D.new()
	espace.name = "Espace"
	espace.mesh = forme
	espace.material_override = matiere
	espace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return espace


func _environnement() -> WorldEnvironment:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.65, 0.7)
	env.ambient_light_energy = 0.12
	var regles: Dictionary = Reglages.charger("res://data/ambiance.json")["image"]
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = regles["exposition"]
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.6
	env.ssao_power = 1.7
	# La lumière qui rebondit d'une surface à l'autre : l'orange d'une fosse remonte sur les murs.
	env.ssil_enabled = true
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.2
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(0, 0.4)
	env.set_glow_level(1, 0.8)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.8)
	env.set_glow_level(5, 0.5)
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = regles["brume"]
	# Vers une lampe, la brume s'éclaire ; dos à elle, elle s'efface.
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_albedo = Color(0.92, 0.96, 1.0)
	var monde: WorldEnvironment = WorldEnvironment.new()
	monde.name = "Environnement"
	monde.environment = env
	return monde


## Module d'entrée de gamme : un rack de trois drones, un sas de lancement, et l'écran qui les gère.
func _hangar() -> Node3D:
	var r: Node3D = _module("hangar")
	var a: Atelier = _atelier
	_rack(r)
	var mur: Node3D = _appui(r, "hangar", "Appui_pupitre", 4, 1.0)
	_console(mur, "Console_drones", Vector3(1.6, 0.85, 0.6))
	_poste(mur, "Pupitre_drone", "S'asseoir à l'écran des drones", Vector3(0, 1.5, 0), Vector2(1.2, 0.95),
		EcranPoste.new(), Vector2i(980, 758), Vector3(0, 0, 0.95))
	var gauche: Node3D = _appui(r, "hangar", "Appui_outils", 0, 1.0)
	a.habiller(a.boite(gauche, "Etabli", Vector3(1.8, 0.85, 0.6), Vector3(0, 0.425, 0.3), "machine"), "Etabli")
	a.objet(gauche, "Caisse_outils", "Caisse_outils", _pose(-0.25, 0.85, 0.32, 8))
	a.retro(gauche, "Multimetre", "Multimetre", _pose(-0.66, 0.85, 0.33, 12), 1.1)
	a.oiseau(_appui(r, "hangar", "Mur_oiseau", 0, 0.0))
	var fond: Node3D = _appui(r, "hangar", "Appui_rack", 4, -1.9)
	a.boite(fond, "Rack_pieces", Vector3(0.94, 1.9, 0.6), Vector3(0, 0.95, 0.32), "machine").visible = false
	a.retro(fond, "Rack_use", "Rack_use", _pose(0, 0, 0.32))
	for i: int in 3:
		_provisions(fond, 0.0, 0.8, 0.435 + i * 0.49, 0.32, i + 1)
	a.objet(gauche, "Propulseur_rechange", "Propulseur_rechange", _pose(0.5, 0.85, 0.3, 20))
	_conduite_murale(r, "hangar", [[0, -2.9], [0, -2.4]])
	a.radiateur(_arrivee(r, "hangar", "Arrivee_radiateur", 0, -2.4, [Vector3(0.4, 0.24, 0.1)]), 0.7)
	a.neon(r, Vector3(0, 3.0, -1.5), 0.8, 6.0, true)
	a.neon(r, Vector3(0, 3.0, -5.3), 0.8, 5.0)
	a.secours(r, Vector3(0, 3.0, -2.4))
	_camera_securite(r)
	_atelier.boitier_electrique(_appui(r, "hangar", "Appui_boitier", 5, -1.45))
	return r


## Rack, drones et sas, voir HangarVue. Les drones descendent sur une table, puis reculent dans le sas.
func _rack(r: Node3D) -> void:
	var a: Atelier = _atelier
	var h: float = _modules["gabarit"]["hauteur"]
	var z_rack: float = -3.55
	var z_porte: float = -4.45
	var v: HangarVue = HangarVue.new()
	v.name = "Rack"
	v.z_sas = -5.35
	v.z_dehors = -11.0
	r.add_child(v)
	a.boite(v, "Table", Vector3(3.9, 0.3, 1.43), Vector3(0, 0.15, -3.665), "machine")
	a.boite(v, "Bande_table", Vector3(3.92, 0.08, 0.04), Vector3(0, 0.24, -2.95), "jaune", false)
	for k: int in 4:
		a.boite(v, "Guide", Vector3(0.06, h - 0.3, 0.06), Vector3(-1.875 + k * 1.25, (h + 0.3) / 2.0, -4.0), "inox", false)
	a.boite(v, "Poutre", Vector3(3.9, 0.12, 0.16), Vector3(0, 2.8, -4.0), "machine", false)
	for k: int in 3:
		_place_drone(v, k + 1, Vector3((k - 1) * 1.25, 0, z_rack))
	# Le sas : une vitre au-dessus d'une porte vitrée qui rentre dans le sol, deux parois, un plancher.
	a.boite(v, "Plancher_sas", Vector3(3.9, 0.3, 1.64), Vector3(0, 0.15, -5.34), "sombre")
	a.boite(v, "Vitre_sas", Vector3(3.9, h - 1.66, 0.05), Vector3(0, (h + 1.66) / 2.0, z_porte), "vitre")
	a.boite(v, "Traverse_sas", Vector3(3.9, 0.12, 0.12), Vector3(0, 1.6, z_porte), "jaune", false)
	for s: float in [-1.0, 1.0]:
		a.boite(v, "Paroi_sas", Vector3(0.1, h, 1.8), Vector3(s * 2.0, h / 2.0, -5.28), "mur")
		a.boite(v, "Montant_sas", Vector3(0.3, h + 0.04, 0.2), Vector3(s * 2.12, h / 2.0, -4.3), "machine")
	var interieure: AnimatableBody3D = a.mobile(v, "Porte_interieure", Vector3(0, 0.92, z_porte))
	a.plaque(interieure, "Vitre", Vector3(3.88, 1.2, 0.04), Vector3.ZERO, "vitre")
	for y: float in [-0.57, 0.57]:
		a.boite(interieure, "Cadre", Vector3(3.86, 0.07, 0.07), Vector3(0, y, 0), "inox", false)
	var fond: Node3D = _appui(r, "hangar", "Appui_fond", 2, 0.0)
	var exterieure: AnimatableBody3D = a.mobile(v, "Porte_exterieure", fond.position + Vector3(0, 1.2, -0.21))
	a.plaque(exterieure, "Plaque", Vector3(1.9, 2.4, 0.08), Vector3.ZERO, "inox")
	a.boite(exterieure, "Bande", Vector3(1.88, 0.14, 0.1), Vector3(0, 0.1, 0), "jaune", false)
	_enseigne(v, "lancement", _pose(0, 2.8, -3.9), 0.8)
	var zone: BoxShape3D = BoxShape3D.new()
	zone.size = Vector3(0.24, 0.34, 0.08)
	var panneau: Interactif = a.commande(v, "Commande_sas", _pose(2.1, 1.35, -4.17), zone)
	a.boite(panneau, "Plaque", Vector3(0.24, 0.34, 0.05), Vector3(0, 0, 0.0), "sombre", false)
	a.voyant(panneau, Vector3(0, 0, 0.05))
	a.son(v, "Moteur", Vector3(0, 1.0, -3.8), -16.0)
	a.son(v, "Son", Vector3(0, 1.0, -4.6), -8.0)


## Une place du rack : son chariot, son drone et sa plaque.
func _place_drone(v: Node3D, numero: int, position: Vector3) -> void:
	var a: Atelier = _atelier
	var place: Node3D = _racine("Place_%d" % numero)
	place.position = position
	v.add_child(place)
	var chariot: Node3D = _racine("Chariot")
	place.add_child(chariot)
	a.boite(chariot, "Plateau", Vector3(0.7, 0.03, 0.8), Vector3(0, 0.33, 0), "inox", false)
	a.boite(chariot, "Traverse", Vector3(1.3, 0.08, 0.05), Vector3(0, 0.36, -0.52), "jaune", false)
	var drone: Node3D = _racine("Appareil")
	place.add_child(drone)
	a.objet(drone, "Coque", "Drone", Transform3D.IDENTITY).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var zone: BoxShape3D = BoxShape3D.new()
	zone.size = Vector3(1.2, 2.6, 1.2)
	a.voyant(a.commande(place, "Commande", _pose(0, 1.6, 0), zone), Vector3(0.45, -1.45, 0.64))
	a.texte(place, "Numero", "%d" % numero, _pose(-0.45, 0.14, 0.632), 0.18, POCHOIR)
