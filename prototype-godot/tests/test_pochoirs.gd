extends CasTest
## Voulu par Julien : un pochoir peint sur un mur est toujours au milieu d'une plaque de métal, jamais sur un joint.
## Les plaques sont dessinées par tools/toles.gd dans le repère de chaque pan de mur.

const MODULES: Array[String] = ["colonne", "chambre", "baie", "hangar", "sanitaire", "quai", "bureau", "controle", "cuisine", "armurerie", "observatoire"]
## Couleur de la peinture, POCHOIR dans tools/construire_scenes.gd.
const ENCRE: Color = Color(0.72, 0.70, 0.60)
## Écart admis avec le milieu, en mètres.
const ECART: float = 0.03
## Côté de l'image des plaques, en mètres, et son décalage : TOLES et _tole dans tools/atelier.gd.
const TOLE: float = 3.0
const DECALAGE: float = 0.5
## Plaques d'un pan de mur, qui se répètent tous les 3 mètres : milieu, largeur, bas et haut. Voir _mur dans tools/toles.gd.
const PLAQUES: Array[Array] = [[0.0, 1.0, 1.38, 2.44], [0.0, 1.0, 0.48, 1.38], [1.0, 1.0, 0.48, 2.44], [2.0, 1.0, 0.48, 2.44]]


func test_les_pochoirs_sont_au_milieu_des_plaques() -> void:
	var vus: int = 0
	for module: String in MODULES:
		var r: Node3D = (load("res://scenes/modules/%s.tscn" % module) as PackedScene).instantiate()
		var murs: Array = r.find_children("*", "MeshInstance3D", true, false).filter(_est_un_mur)
		for image: Node in r.find_children("*", "GeometryInstance3D", true, false):
			if not _est_un_pochoir(image):
				continue
			var ou: Transform3D = _place(image, r)
			var mur: MeshInstance3D = _derriere(ou, murs, r)
			if mur == null:
				continue
			vus += 1
			var local: Transform3D = _place(mur, r).affine_inverse() * ou
			var long: float = local.origin.x if absf(local.basis.z.z) > 0.7 else local.origin.z
			var taille: Vector2 = _taille(image)
			# L'image des plaques se cale sur le milieu du pan de mur, comme dans Atelier._tole.
			var bas: float = fposmod(local.origin.y / TOLE + DECALAGE, 1.0) * TOLE - taille.y / 2.0
			var bon: bool = PLAQUES.any(func(p: Array) -> bool:
				return absf(fposmod(long - p[0] + 1.5, 3.0) - 1.5) < ECART and taille.x < p[1] and bas > p[2] and bas + taille.y < p[3])
			verifier(bon, "%s/%s : au milieu d'une plaque (le long %.2f, large de %.2f, de %.2f à %.2f m)" % [module, r.get_path_to(image), long, taille.x, bas, bas + taille.y])
		r.free()
	verifier(vus >= 10, "%d pochoirs trouvés sur les murs" % vus)


func _est_un_mur(n: Node) -> bool:
	var image: MeshInstance3D = n as MeshInstance3D
	var mat: Material = image.material_override
	if mat == null and image.mesh != null and image.mesh.get_surface_count() > 0:
		mat = image.get_active_material(0)
	# Le métal usé garde le dessin de la tôle, voir shaders/tole_usee.gdshader.
	if mat is ShaderMaterial:
		var tole: Texture2D = (mat as ShaderMaterial).get_shader_parameter("tole") as Texture2D
		return tole != null and tole.resource_path.get_file() == "tole_mur.png"
	return image.mesh != null and mat is StandardMaterial3D and (mat as StandardMaterial3D).detail_albedo != null \
		and (mat as StandardMaterial3D).detail_albedo.resource_path.get_file() == "tole_mur.png"


func _est_un_pochoir(n: Node) -> bool:
	var nom: String = String(n.name)
	if nom.begins_with("Logo"):
		return ((n as MeshInstance3D).material_override as StandardMaterial3D).albedo_texture.resource_path.contains("pochoir")
	# La légende d'un bouton et le texte d'un panneau vissé ont leur propre plaque.
	if n is Label3D:
		return (n as Label3D).modulate.is_equal_approx(ENCRE) and not nom.begins_with("Legende") and nom not in ["Texte", "Texte_radar"]
	return nom.begins_with("Oiseau") or nom.begins_with("Symbole")


## Largeur et hauteur. Hors de l'écran, un texte n'a pas encore de dessin : on compte ses lettres.
func _taille(n: Node) -> Vector2:
	if n is Label3D:
		var lignes: PackedStringArray = (n as Label3D).text.split("\n")
		var corps: float = (n as Label3D).pixel_size * (n as Label3D).font_size
		var lettres: int = 0
		for ligne: String in lignes:
			lettres = maxi(lettres, ligne.length())
		return Vector2(lettres * 0.62, lignes.size() * 1.3) * corps
	var boite: AABB = (n as GeometryInstance3D).get_aabb()
	return Vector2(boite.size.x, boite.size.y)


func _place(n: Node, racine: Node) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	while n != racine:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Le mur sur lequel il est peint : juste derrière lui.
func _derriere(ou: Transform3D, murs: Array, r: Node) -> MeshInstance3D:
	var point: Vector3 = ou * Vector3(0, 0, -0.06)
	for mur: MeshInstance3D in murs:
		if mur.mesh.get_aabb().grow(0.005).has_point(_place(mur, r).affine_inverse() * point):
			return mur
	return null
