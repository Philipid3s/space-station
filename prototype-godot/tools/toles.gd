extends SceneTree
## Dessine le relief des tôles de la station : assets/textures/tole_<nom>.png (couleur à multiplier) et
## tole_<nom>_relief.png (bosses et creux). Pour le métal usé (shaders/tole_usee.gdshader) : tole_<nom>_usure.png (en
## rouge les arêtes qui s'écaillent, en vert les creux qui rouillent) et rayures.png.
##
##     godot --headless --path . --script res://tools/toles.gd
##
## Puis « --import ». Chaque image couvre un carré de tôle, en mètres : voir TAILLES, repris par tools/atelier.gd. Celle
## des murs fait toute leur hauteur : en haut le plafond, en bas le sol.

const COTE: int = 1024
const TAILLES: Dictionary[String, float] = {"mur": 3.0, "plafond": 3.0, "sol": 1.5, "machine": 1.2}
## Jusqu'où l'usure s'étend autour d'une arête ou d'un joint, en mètres, et la différence de hauteur qui la rend entière.
const PORTEE: float = 0.014
const SAILLIE: float = 0.0022

var _nom: String
var _hauteurs: PackedFloat32Array
var _teintes: PackedFloat32Array


func _initialize() -> void:
	for nom: String in TAILLES:
		_nom = nom
		_hauteurs = PackedFloat32Array()
		_hauteurs.resize(COTE * COTE)
		_teintes = _hauteurs.duplicate()
		var pas: float = TAILLES[nom] / COTE
		for y: int in COTE:
			for x: int in COTE:
				var point: Vector2 = _dessiner(Vector2(x + 0.5, y + 0.5) * pas)
				_hauteurs[y * COTE + x] = point.x
				_teintes[y * COTE + x] = point.y
		var couleur: PackedByteArray = []
		var relief: PackedByteArray = []
		couleur.resize(COTE * COTE * 3)
		relief.resize(COTE * COTE * 3)
		for y: int in COTE:
			for x: int in COTE:
				var i: int = y * COTE + x
				var dx: float = _hauteurs[y * COTE + (x + 1) % COTE] - _hauteurs[y * COTE + (x + COTE - 1) % COTE]
				var dy: float = _hauteurs[((y + 1) % COTE) * COTE + x] - _hauteurs[((y + COTE - 1) % COTE) * COTE + x]
				var n: Vector3 = Vector3(-dx, dy, 2.0 * pas).normalized()
				for c: int in 3:
					relief[i * 3 + c] = roundi((n[c] * 0.5 + 0.5) * 255.0)
					couleur[i * 3 + c] = roundi(clampf(_teintes[i], 0.0, 1.0) * 255.0)
		for image: Array in [["", couleur], ["_relief", relief]]:
			var chemin: String = "res://assets/textures/tole_%s%s.png" % [nom, image[0]]
			print(chemin, " : ", error_string(Image.create_from_data(COTE, COTE, false, Image.FORMAT_RGB8, image[1]).save_png(chemin)))
		_usure(roundi(PORTEE / pas)).save_png("res://assets/textures/tole_%s_usure.png" % nom)
	_rayures().save_png("res://assets/textures/rayures.png")
	quit()


## Ce qui dépasse de son voisinage s'écaille, ce qui est en retrait garde l'eau.
func _usure(rayon: int) -> Image:
	var flou: PackedFloat32Array = _flouter(_flouter(_hauteurs, rayon, 1, COTE), rayon, COTE, 1)
	var octets: PackedByteArray = []
	octets.resize(COTE * COTE * 3)
	for i: int in COTE * COTE:
		var ecart: float = (_hauteurs[i] - flou[i]) / SAILLIE
		octets[i * 3] = roundi(clampf(ecart, 0.0, 1.0) * 255.0)
		octets[i * 3 + 1] = roundi(clampf(-ecart, 0.0, 1.0) * 255.0)
	return Image.create_from_data(COTE, COTE, false, Image.FORMAT_RGB8, octets)


## Moyenne glissante le long d'un axe, l'image se répétant d'un bord à l'autre.
func _flouter(source: PackedFloat32Array, rayon: int, pas: int, saut: int) -> PackedFloat32Array:
	var sortie: PackedFloat32Array = source.duplicate()
	for ligne: int in COTE:
		var debut: int = ligne * saut
		var somme: float = 0.0
		for k: int in range(-rayon, rayon + 1):
			somme += source[debut + posmod(k, COTE) * pas]
		for k: int in COTE:
			sortie[debut + k * pas] = somme / (2 * rayon + 1)
			somme += source[debut + ((k + rayon + 1) % COTE) * pas] - source[debut + posmod(k - rayon, COTE) * pas]
	return sortie


## Rayures fines et droites, la plupart à plat, quelques-unes profondes. Elles se raccordent d'un bord à l'autre.
func _rayures() -> Image:
	var image: Image = Image.create_empty(COTE, COTE, false, Image.FORMAT_RGB8)
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 17
	for k: int in 620:
		var point: Vector2 = Vector2(hasard.randf(), hasard.randf()) * COTE
		var sens: Vector2 = Vector2.RIGHT.rotated(hasard.randfn(0.0, 0.35) if k % 4 > 0 else hasard.randf() * PI)
		var longueur: int = roundi(lerpf(25.0, 260.0, pow(hasard.randf(), 3.0)))
		var force: float = hasard.randf_range(0.25, 1.0)
		var courbe: float = hasard.randfn(0.0, 0.0008)
		for i: int in longueur:
			var ici: Vector2i = Vector2i(posmod(floori(point.x), COTE), posmod(floori(point.y), COTE))
			var marque: float = force * minf(1.0, minf(i, longueur - i) / 12.0)
			image.set_pixelv(ici, Color.WHITE * maxf(image.get_pixelv(ici).r, marque))
			point += sens
			sens = sens.rotated(courbe)
	return image


## Hauteur en mètres et teinte de 0 à 1, en un point de la tôle.
func _dessiner(p: Vector2) -> Vector2:
	match _nom:
		"mur":
			return _mur(p)
		"plafond":
			return _plafond(p)
		"machine":
			return _machine(p)
	return _sol(p)


## Distance signée au bord d'un rectangle : négative dedans.
func _boite(p: Vector2, r: Rect2) -> float:
	var q: Vector2 = (p - r.get_center()).abs() - r.size / 2.0
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)


## Panneau bombé sur les bords, vissé aux coins et le long des côtés.
func _panneau(p: Vector2, r: Rect2, vis: float) -> Vector2:
	var d: float = -_boite(p, r.grow(-0.006))
	var haut: float = 0.007 * smoothstep(0.0, 0.012, d)
	# Joint noir, puis arête usée plus claire.
	var teinte: float = lerpf(0.30, 1.0, smoothstep(-0.002, 0.006, d)) + 0.0
	teinte *= 0.90 + 0.10 * smoothstep(0.01, 0.05, d)
	if vis > 0.0:
		var c: Rect2 = r.grow(-0.045)
		var q: Vector2 = p.clamp(c.position, c.end)
		var nx: int = maxi(1, roundi(c.size.x / vis))
		var ny: int = maxi(1, roundi(c.size.y / vis))
		var v: Vector2 = Vector2(c.position.x + roundf((q.x - c.position.x) / c.size.x * nx) * c.size.x / nx,
			c.position.y + roundf((q.y - c.position.y) / c.size.y * ny) * c.size.y / ny)
		var bord: bool = is_equal_approx(v.x, c.position.x) or is_equal_approx(v.x, c.end.x) or is_equal_approx(v.y, c.position.y) or is_equal_approx(v.y, c.end.y)
		if bord:
			var e: float = p.distance_to(v)
			haut += 0.005 * smoothstep(0.012, 0.005, e)
			teinte *= 1.0 - 0.45 * smoothstep(0.020, 0.012, e) * smoothstep(0.007, 0.012, e)
	return Vector2(haut, teinte)


## Fentes horizontales d'aération.
func _fentes(p: Vector2, r: Rect2, pas: float) -> Vector2:
	var d: float = -_boite(p, r)
	if d < 0.0:
		return Vector2(0, 1)
	var t: float = fposmod(p.y - r.position.y, pas) / pas
	var creux: float = smoothstep(0.15, 0.3, t) * smoothstep(0.85, 0.6, t) * smoothstep(0.0, 0.012, d)
	return Vector2(-0.008 * creux, 1.0 - 0.75 * creux)


func _mur(p: Vector2) -> Vector2:
	var x: float = fposmod(p.x, 3.0)
	var ici: Vector2 = Vector2(x, p.y)
	# De haut en bas : un bandeau, les grands panneaux, une plinthe nervurée.
	if p.y < 0.56:
		var colonne: int = int(x / 1.5)
		var haut: Vector2 = _panneau(ici, Rect2(colonne * 1.5, 0.0, 1.5, 0.56), 0.35)
		var fente: Vector2 = _fentes(ici, Rect2(colonne * 1.5 + 0.45, 0.16, 0.6, 0.24), 0.04)
		return Vector2(haut.x + fente.x, haut.y * fente.y)
	if p.y > 2.52:
		var bas: Vector2 = _panneau(ici, Rect2(floorf(x / 1.5) * 1.5, 2.52, 1.5, 0.48), 0.0)
		var onde: float = 0.5 + 0.5 * sin(p.y * TAU / 0.08)
		return Vector2(bas.x + 0.006 * smoothstep(0.3, 0.7, onde), bas.y * (0.82 + 0.18 * onde))
	var rang: int = int(x)
	if rang == 1:
		var coupe: float = 1.62
		var r: Rect2 = Rect2(1.0, 0.56, 1.0, coupe - 0.56) if p.y < coupe else Rect2(1.0, coupe, 1.0, 2.52 - coupe)
		var plein: Vector2 = _panneau(ici, r, 0.33)
		# Un second panneau, en creux.
		var d: float = -_boite(ici, r.grow(-0.13))
		return Vector2(plein.x - 0.006 * smoothstep(0.0, 0.010, d), plein.y * (1.0 - 0.35 * smoothstep(-0.004, 0.002, d) * smoothstep(0.012, 0.004, d)))
	return _panneau(ici, Rect2(rang, 0.56, 1.0, 1.96), 0.33)


func _plafond(p: Vector2) -> Vector2:
	# Des poutrelles tous les 1,5 m, et des caissons entre elles.
	var t: float = absf(fposmod(p.y + 0.75, 1.5) - 0.75)
	if t < 0.09:
		return Vector2(0.03 * smoothstep(0.09, 0.075, t), 0.75 - 0.35 * smoothstep(0.03, 0.02, t))
	var r: Rect2 = Rect2(floorf(p.x / 0.75) * 0.75, floorf(p.y / 1.5) * 1.5 + 0.09, 0.75, 1.32)
	var caisson: Vector2 = _panneau(p, r, 0.4)
	if int(p.x / 0.75) % 2 == 1:
		var fente: Vector2 = _fentes(p, Rect2(r.position + Vector2(0.14, 0.3), Vector2(0.47, 0.72)), 0.06)
		return Vector2(caisson.x + fente.x, caisson.y * fente.y)
	return caisson


## Capotages des meubles et des machines. Le milieu de l'image tombe au milieu de la pièce : pas de joint en travers.
func _machine(p: Vector2) -> Vector2:
	var r: Rect2 = Rect2(0.15, 0.0, 0.9, 1.2)
	if p.x < 0.15 or p.x > 1.05:
		var bande: Rect2 = Rect2(-0.15 if p.x < 0.15 else 1.05, 0.0, 0.3, 1.2)
		return _panneau(p, bande, 0.0)
	if p.y < 0.2 or p.y > 1.0:
		return _panneau(p, Rect2(0.15, -0.2 if p.y < 0.2 else 1.0, 0.9, 0.4), 0.0)
	r = Rect2(0.15, 0.2, 0.9, 0.8)
	return _panneau(p, r, 0.4)


func _sol(p: Vector2) -> Vector2:
	# Deux plaques par carré, à larmes antidérapantes, un bord lisse autour.
	var moitie: int = int(p.x / 0.75)
	var r: Rect2 = Rect2(moitie * 0.75, 0.0, 0.75, 1.5)
	var plaque: Vector2 = _panneau(p, r, 0.7)
	if -_boite(p, r) < 0.075:
		return plaque
	var pas: float = 0.0375
	var k: Vector2 = Vector2(floorf(p.x / pas), floorf(p.y / pas))
	var c: Vector2 = p - (k + Vector2(0.5, 0.5)) * pas
	c = c.rotated(PI / 4.0 if int(k.x + k.y) % 2 == 0 else -PI / 4.0)
	var larme: float = smoothstep(1.0, 0.55, Vector2(c.x / 0.0155, c.y / 0.0050).length())
	return Vector2(plaque.x + 0.0022 * larme, plaque.y * (0.86 + 0.14 * larme))
