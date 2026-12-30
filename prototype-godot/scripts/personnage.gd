class_name Personnage
extends Node3D
## Une personne en trois dimensions, habillée d'après son Apparence. Regarde vers -Z, les pieds à l'origine.
## Le modèle contient toutes les têtes et toutes les tenues : seules les siennes sont gardées.

const DOSSIER: String = "res://assets/personnages/"
## Du squelette au modèle : ses os sont en centimètres, X vers l'avant et Y vers le haut.
const REPERE: Basis = Basis(Vector3(0, 0, 0.01), Vector3(0, 0.01, 0), Vector3(-0.01, 0, 0))
const FONDU: float = 0.25

var apparence: Apparence
var squelette: Skeleton3D
var regard: Regard
var bras: Bras
var tete: MeshInstance3D
var corps: MeshInstance3D

var _joue: AnimationPlayer
var _regles: Dictionary = Reglages.charger(Apparence.FICHIER)
var _mesures: Dictionary = {}


func _init(voulue: Apparence = null) -> void:
	apparence = voulue if voulue != null else Apparence.decrite(_regles, _regles["joueur"])


func _ready() -> void:
	var modele: Node3D = (load("%s%s.glb" % [DOSSIER, apparence.sexe]) as PackedScene).instantiate()
	# Les modèles regardent vers +Z.
	modele.rotation.y = PI
	add_child(modele)
	scale = Vector3.ONE * apparence.taille / 100.0 / float(_regles["sexes"][apparence.sexe]["hauteur"])
	squelette = modele.find_children("*", "Skeleton3D", true, false)[0]
	_joue = modele.find_children("*", "AnimationPlayer", true, false)[0]
	_mesures = Reglages.charger("%s%s_mesures.json" % [DOSSIER, apparence.sexe])
	for maille: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		if maille.name == "tete_" + apparence.coiffure:
			tete = maille
		elif maille.name == "corps_" + ("combinaison" if apparence.tenue == "uniforme" else apparence.tenue):
			corps = maille
		else:
			maille.free()
	_peindre_tete()
	_peindre_corps()
	_former()
	if apparence.accessoire != "":
		var yeux: Vector3 = (os_au_repos("Bip01 LEye").origin + os_au_repos("Bip01 REye").origin) / 2.0
		accrocher("Bip01 Head", accessoire(apparence.accessoire), Transform3D(REPERE.inverse(), yeux))
	bras = Bras.new()
	squelette.add_child(bras)
	bras.preparer(squelette, REPERE)
	regard = Regard.new(_regles["vie"])
	squelette.add_child(regard)
	regard.preparer(squelette, REPERE)
	jouer("attente", 1.0, randf())


func _process(delta: float) -> void:
	regard.avancer(delta)


## « depart » : où commencer dans l'animation, de 0 à 1, pour que deux personnes ne bougent pas ensemble.
func jouer(nom: String, vitesse: float = 1.0, depart: float = 0.0) -> void:
	if not _joue.has_animation(nom):
		nom = "assis" if nom.begins_with("assis") else "attente"
	if _joue.current_animation == nom:
		_joue.speed_scale = vitesse
		return
	_joue.play(nom, FONDU if nom not in ["assis", "assis_detendu", "boire_assis"] else 0.6)
	_joue.speed_scale = vitesse
	if depart > 0.0:
		_joue.seek(depart * _joue.current_animation_length)


func animation() -> String:
	return _joue.current_animation


func possede(nom: String) -> bool:
	return _joue.has_animation(nom)


## Durée d'une animation en secondes, et distance parcourue pendant ce temps, en mètres.
func duree(nom: String) -> float:
	return float(_mesures.get(nom, {}).get("duree", 1.0))


## Vitesse de lecture pour que les pieds ne glissent pas à « vitesse » mètres par seconde.
func cadence(nom: String, vitesse: float) -> float:
	var mesure: Dictionary = _mesures.get(nom, {})
	return vitesse * float(mesure.get("duree", 1.0)) / maxf(0.1, float(mesure.get("avance", 1.0)) * scale.x)


## Assis, les animations reculent ou avancent le bassin : on le garde au-dessus de l'origine, et posé sur le
## siège. « part » : 0 debout, 1 assis. « siege » : hauteur de l'assise, au-dessus des pieds.
func recaler(part: float, siege: float) -> void:
	var modele: Node3D = get_child(0)
	var os: Vector3 = squelette.get_bone_global_pose(squelette.find_bone("Bip01 Pelvis")).origin
	var bassin: Vector3 = to_local(squelette.to_global(os)) - modele.position
	# Du bassin au siège : l'épaisseur de la cuisse et du tissu.
	var ecart: float = clampf(siege / scale.x + 0.1 - bassin.y, -0.02 * smoothstep(0.85, 0.7, bassin.y), 0.4)
	modele.position = Vector3(-bassin.x, ecart, -bassin.z) * part


## Place d'un objet dans cette main, « L » ou « R ».
func prise(cote: String) -> Transform3D:
	var main: Transform3D = os_au_repos("Bip01 %s Hand" % cote)
	var doigts: Vector3 = os_au_repos("Bip01 %s Finger2" % cote).origin
	return main.affine_inverse() * Transform3D(REPERE.inverse(), doigts)


## Au-dessus des pieds, debout.
func hauteur_des_yeux() -> float:
	var yeux: Vector3 = REPERE * (os_au_repos("Bip01 LEye").origin + os_au_repos("Bip01 REye").origin) / 2.0
	# La cheville est à 10 cm du sol.
	return (yeux.y - (REPERE * os_au_repos("Bip01 L Foot").origin).y + 0.1) * scale.y


## Creux de cette main, bras tendus compris.
func paume(cote: String) -> Vector3:
	return squelette.global_transform * bras.paumes[0 if cote == "L" else 1]


## Milieu des lèvres, là où elles sont vraiment, tête tournée comprise.
func bouche() -> Vector3:
	return squelette.global_transform * regard.levres


func tenir(cote: String, objet: Node3D) -> void:
	var attache: BoneAttachment3D = BoneAttachment3D.new()
	attache.bone_name = "Bip01 %s Hand" % cote
	squelette.add_child(attache)
	attache.add_child(objet)
	objet.transform = prise(cote)


func os_au_repos(os: String) -> Transform3D:
	return squelette.get_bone_global_rest(squelette.find_bone(os))


## Pose un objet sur un os. « place » : dans le squelette au repos ; REPERE.inverse() pour l'orientation du modèle.
func accrocher(os: String, objet: Node3D, place: Transform3D) -> BoneAttachment3D:
	var attache: BoneAttachment3D = BoneAttachment3D.new()
	attache.bone_name = os
	squelette.add_child(attache)
	attache.add_child(objet)
	objet.transform = os_au_repos(os).affine_inverse() * place
	return attache


## Copie d'un objet de accessoires.glb.
static func accessoire(nom: String) -> MeshInstance3D:
	var tous: Node = (load(DOSSIER + "accessoires.glb") as PackedScene).instantiate()
	var objet: MeshInstance3D = tous.get_node(nom)
	tous.remove_child(objet)
	objet.owner = null
	tous.free()
	return objet


## Montre la personne sur ces couches de rendu seulement.
func mettre_sur(couches: int) -> void:
	for maille: Node in find_children("*", "VisualInstance3D", true, false):
		(maille as VisualInstance3D).layers = couches


func _image(chemin: String) -> Texture2D:
	return load(DOSSIER + chemin)


func _peindre_tete() -> void:
	var a: Apparence = apparence
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/personnage_tete.gdshader")
	m.set_shader_parameter("peau", _image("%s/peau_%s.jpg" % [a.sexe, a.peau]))
	m.set_shader_parameter("relief", _image("%s/relief_%s.jpg" % [a.sexe, a.peau]))
	m.set_shader_parameter("cheveux", _image("%s/cheveux_%s.jpg" % [a.sexe, a.coiffure]))
	m.set_shader_parameter("relief_cheveux", _image("%s/relief_cheveux_%s.jpg" % [a.sexe, a.coiffure]))
	m.set_shader_parameter("barbe", _image("commun/barbe_%s.jpg" % a.texture_barbe))
	for nom: String in ["barbe_zones", "cicatrices_1", "cicatrices_2", "taches"]:
		m.set_shader_parameter(nom, _image("commun/%s.jpg" % nom))
	for nom: String in ["teint", "couleur_cheveux", "couleur_barbe", "couleur_yeux", "couleur_tissu"]:
		m.set_shader_parameter(nom, _rvb(a.get(nom)))
	for nom: String in ["gris", "calvitie", "coupe", "barbe_forme", "barbe_longueur", "marques", "fatigue", "suie"]:
		m.set_shader_parameter(nom, a.get(nom))
	m.set_shader_parameter("tissu", 1.0 if a.chapeau else 0.0)
	m.set_shader_parameter("cicatrice_1", Vector3(a.cicatrices[0], a.cicatrices[1], a.cicatrices[2]))
	m.set_shader_parameter("cicatrice_2", Vector3(a.cicatrices[3], a.cicatrices[4], a.cicatrices[5]))
	tete.set_surface_override_material(0, m)
	if tete.mesh.get_surface_count() > 1:
		var meches: ShaderMaterial = ShaderMaterial.new()
		meches.shader = load("res://shaders/personnage_meches.gdshader")
		meches.set_shader_parameter("meches", _image("%s/meches_%s.webp" % [a.sexe, a.coiffure]))
		meches.set_shader_parameter("couleur_cheveux", _rvb(a.couleur_cheveux))
		meches.set_shader_parameter("gris", a.gris)
		tete.set_surface_override_material(1, meches)


func _peindre_corps() -> void:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/personnage_corps.gdshader")
	for nom: String in ["couleur", "masque", "relief"]:
		m.set_shader_parameter(nom, _image("%s/%s_%s.jpg" % [apparence.sexe, nom, apparence.tenue]))
	for nom: String in ["teint", "couleur_haut", "couleur_bas"]:
		m.set_shader_parameter(nom, _rvb(apparence.get(nom)))
	corps.set_surface_override_material(0, m)


## Les couleurs des shaders restent telles quelles, sans conversion.
func _rvb(couleur: Color) -> Vector3:
	return Vector3(couleur.r, couleur.g, couleur.b)


func _former() -> void:
	for nom: String in apparence.visages:
		_deformer(tete, "visage_" + nom, apparence.visages[nom])
	for nom: String in apparence.sculpture:
		_deformer(tete, nom, apparence.sculpture[nom])
	_deformer(tete, "barbe", apparence.barbe_longueur * 0.8 if apparence.barbe_forme.y > 0.5 else 0.0)
	for nom: String in apparence.corpulence:
		_deformer(corps, nom, apparence.corpulence[nom])


func _deformer(maille: MeshInstance3D, forme: String, valeur: float) -> void:
	var rang: int = maille.find_blend_shape_by_name(forme)
	if rang >= 0:
		maille.set_blend_shape_value(rang, valeur)
