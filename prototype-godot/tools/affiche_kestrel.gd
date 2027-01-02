extends SceneTree
## Vieillit l'affiche « Kestrel 512 » du bureau : docs/moodboard/affiche-kestrel-512.jpg, fournie par Julien, donne
## assets/textures/affiche_kestrel.png. Papier jauni, plis, bords effilochés, petites déchirures. Les coins qui se
## décollent sont dans la forme, voir Atelier.affiche.
##
##     godot --headless --path . --script res://tools/affiche_kestrel.gd
##
## Puis « --import ».

const SORTIE: String = "res://assets/textures/affiche_kestrel.png"
const PAPIER: Color = Color(0.90, 0.85, 0.74)
## Déchirures : point du bord, bout de la fente, en parts de l'image, puis demi-largeur au bord en points.
const DECHIRURES: Array[Array] = [
	[Vector2(0.0, 0.70), Vector2(0.050, 0.685), 5.0],
	[Vector2(1.0, 0.30), Vector2(0.962, 0.318), 4.0],
	[Vector2(0.36, 1.0), Vector2(0.372, 0.958), 6.0],
	[Vector2(0.71, 0.0), Vector2(0.704, 0.022), 4.0],
]
## Coins mangés : coin, puis taille en points.
const COINS: Array[Array] = [[Vector2(0, 1), 26.0], [Vector2(1, 0), 15.0], [Vector2(0, 0), 7.0]]

var _hasard: FastNoiseLite = FastNoiseLite.new()


func _initialize() -> void:
	_hasard.seed = 512
	_hasard.frequency = 0.02
	_hasard.fractal_octaves = 4
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path("res://").path_join("../docs/moodboard/affiche-kestrel-512.jpg").simplify_path())
	image.convert(Image.FORMAT_RGBA8)
	print("%s : %s" % [SORTIE, error_string(_vieillir(image).save_png(SORTIE))])
	quit()


func _bruit(x: float, y: float) -> float:
	return _hasard.get_noise_2d(x, y)


func _vieillir(image: Image) -> Image:
	var taille: Vector2 = Vector2(image.get_size())
	for y: int in image.get_height():
		for x: int in image.get_width():
			var ici: Vector2 = Vector2(x, y)
			var c: Color = image.get_pixel(x, y)
			# Couleurs un peu passées, dominante jaune.
			var gris: float = c.get_luminance()
			c = c.lerp(Color(gris, gris, gris), 0.10)
			c = Color(0.03 + c.r * 0.95, 0.028 + c.g * 0.92, 0.02 + c.b * 0.84)
			var bord: float = minf(minf(x, taille.x - 1.0 - x), minf(y, taille.y - 1.0 - y))
			c = c.lerp(Color(0.47, 0.34, 0.18), 0.24 * smoothstep(46.0, 0.0, bord + 40.0 * _bruit(x * 1.3, y * 1.3)))
			c = c.lerp(Color(0.52, 0.39, 0.22), 0.09 * smoothstep(0.20, 0.48, _bruit(x * 0.45 + 700.0, y * 0.45)))
			# Plis : l'affiche a été pliée en quatre, et un coin du bas a été froissé. L'encre y est partie.
			var plis: Array[float] = [
				absf(x - taille.x * 0.5 + 3.0 * _bruit(40.0, y * 1.5)),
				absf(y - taille.y * 0.5 + 3.0 * _bruit(x * 1.5, 90.0)),
				absf((taille.x - x) + (taille.y - y) - 170.0 + 9.0 * _bruit(x * 2.0, y * 2.0)) / 1.4,
				absf((taille.x - x) * 0.7 + (taille.y - y) - 262.0 + 12.0 * _bruit(x * 2.0 + 300.0, y * 2.0)) / 1.2 + 2.2 * smoothstep(80.0, 200.0, taille.y - y),
			]
			for pli: float in plis:
				var usure: float = 0.55 + 0.9 * _bruit(x * 2.5 + 50.0, y * 2.5)
				c = c.lerp(PAPIER, clampf(0.55 * usure, 0.0, 0.7) * smoothstep(2.0, 0.4, pli))
				c = c.darkened(0.10 * smoothstep(9.0, 2.0, pli) * smoothstep(0.5, 2.0, pli))
			c.a = 1.0
			# Le tour s'effiloche : d'abord la fibre du papier, sans encre, puis le vide.
			var reste: float = bord - 1.5 - 30.0 * maxf(0.0, _bruit(x * 0.55 + 80.0, y * 0.55) - 0.12) - 9.0 * maxf(0.0, _bruit(x * 2.4 + 80.0, y * 2.4)) - 2.0 * _bruit(x * 9.0, y * 9.0)
			for d: Array in DECHIRURES:
				var a: Vector2 = d[0] * taille
				var b: Vector2 = d[1] * taille
				var t: float = clampf((ici - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				var ecart: float = ici.distance_to(a.lerp(b, t)) + 4.0 * _bruit(x * 6.0, y * 6.0)
				reste = minf(reste, ecart - float(d[2]) * (1.0 - t))
			for m: Array in COINS:
				var loin: Vector2 = (ici - m[0] * taille).abs()
				reste = minf(reste, (loin.x + loin.y - float(m[1]) - 9.0 * _bruit(x * 5.0, y * 5.0)) * 0.7)
			c = c.lerp(PAPIER, 0.75 * smoothstep(3.5, 1.0, reste))
			c.a = smoothstep(-0.5, 0.5, reste)
			image.set_pixel(x, y, c)
	return image
