extends SceneTree
## Fabrique la police peinte au pochoir de tous les marquages de la station, assets/polices/pochoir.res : lettres
## épaisses coupées par les ponts de la plaque, peinture écaillée. Dessins à nous, majuscules seulement.
## godot --headless --path . --script res://tools/police_pochoir.gd

## Hauteur de la police, comme celle d'un Label3D, et hauteur d'une majuscule.
const CORPS: int = 128
const CAPITALE: float = 92.0
const TRAIT: float = 21.0
const PONT: float = 6.5
const COLONNES: int = 10
const CASE: Vector2i = Vector2i(128, 160)

## Tracé dans une boîte haute de 100, largeur, puis les ponts : abscisses où la lettre est coupée de haut en bas, et
## rectangles pour les autres coupes.
const LETTRES: Dictionary[String, Array] = {
	"A": ["M10 106 L34 10 L58 106 M18 74 H50", 68, [34], []], "B": ["M10 10 H34 A19 19 0 0 1 34 48 H10 M34 48 A21 21 0 0 1 34 90 H10 V10", 66, [26], []],
	"C": ["M56 34 V32 A22 22 0 0 0 10 32 V68 A22 22 0 0 0 56 68 V66", 66, [33], []], "D": ["M10 10 H32 A24 24 0 0 1 56 34 V66 A24 24 0 0 1 32 90 H10 Z", 66, [26], []],
	"E": ["M56 10 H10 V90 H56 M10 50 H48", 60, [25], []], "F": ["M56 10 H10 V100 M10 50 H48", 58, [25], []],
	"G": ["M56 32 A22 22 0 0 0 10 32 V68 A22 22 0 0 0 56 68 V54 H36", 66, [30], []], "H": ["M10 0 V100 M56 0 V100 M10 50 H56", 66, [33], []],
	"I": ["M11 0 V100", 22, [], []], "J": ["M46 0 V68 A18 20 0 0 1 10 68 V62", 56, [28], []], "K": ["M10 0 V100 M58 -4 L16 56 M30 40 L60 104", 66, [24], []],
	"L": ["M10 0 V90 H54", 56, [25], []], "M": ["M10 100 V0 M70 100 V0 M12 4 L40 64 L68 4", 80, [24, 56], []], "N": ["M10 100 V0 M58 100 V0 M12 4 L56 96", 68, [24, 44], []],
	"O": ["M10 34 A23 24 0 0 1 56 34 V66 A23 24 0 0 1 10 66 Z", 66, [33], []], "P": ["M10 100 V10 H34 A22 22 0 0 1 34 56 H10", 64, [26], []],
	"Q": ["M10 34 A23 24 0 0 1 56 34 V66 A23 24 0 0 1 10 66 Z M38 72 L60 104", 68, [33], []], "R": ["M10 100 V10 H34 A21 21 0 0 1 34 53 H10 M34 53 L56 102", 66, [26], []],
	"S": ["M56 32 A22 22 0 0 0 33 10 A20 20 0 0 0 33 50 A20 20 0 0 1 33 90 A22 22 0 0 1 10 68", 66, [33], []], "T": ["M0 10 H64 M32 10 V100", 64, [], [[0, 21, 64, 6]]],
	"U": ["M10 0 V66 A23 24 0 0 0 56 66 V0", 66, [33], []], "V": ["M8 -4 L34 94 L60 -4", 68, [34], []], "W": ["M8 -4 L24 94 L44 20 L64 94 L80 -4", 88, [24, 64], []],
	"X": ["M8 -4 L58 104 M58 -4 L8 104", 66, [33], []], "Y": ["M8 -4 L33 52 L58 -4 M33 50 V100", 66, [], [[0, 52, 66, 6]]], "Z": ["M6 10 H54 L12 90 H58", 64, [32], []],
	"0": ["M10 34 A23 24 0 0 1 56 34 V66 A23 24 0 0 1 10 66 Z", 66, [33], []], "1": ["M4 24 L27 8 V100", 40, [], [[0, 30, 17, 40]]], "2": ["M10 34 A23 23 0 1 1 51 48 L14 90 H58", 66, [33], []],
	"3": ["M8 10 H52 L32 42 A24 24 0 1 1 10 70", 66, [33], []], "4": ["M44 100 V8 L8 72 H64", 68, [30], []], "5": ["M54 10 H14 L12 46 A23 23 0 1 1 10 72", 66, [33], []],
	"6": ["M50 4 L14 54 M10 66 A23 24 0 1 1 56 66 A23 24 0 1 1 10 66", 66, [33], []], "7": ["M4 10 H54 L22 102", 60, [30], []],
	"8": ["M33 10 A19 19 0 1 1 32.9 10 Z M33 49 A21 21 0 1 1 32.9 49 Z", 66, [33], []], "9": ["M16 96 L52 46 M10 34 A23 24 0 1 1 56 34 A23 24 0 1 1 10 34", 66, [33], []],
	"-": ["M4 52 H38", 42, [], []], "'": ["M10 0 V28", 20, [], []], ".": ["M10 80 V100", 20, [], []], ",": ["M10 80 V112", 20, [], []], ":": ["M10 24 V44 M10 74 V94", 20, [], []],
	"/": ["M4 104 L40 -4", 44, [], []], "+": ["M4 52 H52 M28 28 V76", 56, [], []], "%": ["M14 104 L54 -4 M12 10 V34 M56 66 V90", 68, [], []], "!": ["M10 0 V66 M10 80 V100", 20, [], []],
	"?": ["M10 30 A22 21 0 1 1 34 52 V68 M34 82 V100", 62, [33], []], "&": ["M58 100 L18 28 A15 15 0 1 1 46 26 L14 62 A18 18 0 0 0 48 80 L60 56", 70, [34], []], " ": ["", 32, [], []],
}
## Lettre accentuée -> lettre et accent.
const ACCENTS: Dictionary[String, Array] = {
	"É": ["E", "M26 -12 L42 -30"], "È": ["E", "M42 -12 L26 -30"], "Ê": ["E", "M18 -12 L33 -28 L48 -12"], "Ë": ["E", "M20 -30 V-14 M46 -30 V-14"], "À": ["A", "M42 -10 L26 -28"],
	"Â": ["A", "M19 -12 L34 -28 L49 -12"], "Ô": ["O", "M18 -12 L33 -28 L48 -12"], "Î": ["I", "M-4 -12 L11 -28 L26 -12"], "Ï": ["I", "M0 -30 V-14 M22 -30 V-14"],
	"Û": ["U", "M18 -12 L33 -28 L48 -12"], "Ù": ["U", "M42 -12 L26 -30"], "Ç": ["C", "M33 100 V122"],
}


func _initialize() -> void:
	var signes: PackedStringArray = PackedStringArray(LETTRES.keys() + ACCENTS.keys())
	var rangs: int = ceili(float(signes.size()) / COLONNES)
	var page: Image = Image.create(CASE.x * COLONNES, CASE.y * rangs, false, Image.FORMAT_RGBA8)
	page.fill(Color(1, 1, 1, 0))
	var echelle: float = CAPITALE / 100.0
	var police: FontFile = FontFile.new()
	var cle: Vector2i = Vector2i(CORPS, 0)
	police.fixed_size = CORPS
	police.generate_mipmaps = true
	police.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	police.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	police.set_cache_ascent(0, CORPS, 112.0)
	police.set_cache_descent(0, CORPS, 22.0)
	for k: int in signes.size():
		var signe: String = signes[k]
		var lettre: Array = LETTRES[ACCENTS[signe][0] if ACCENTS.has(signe) else signe]
		var coin: Vector2i = Vector2i(k % COLONNES, k / COLONNES) * CASE
		if lettre[0] != "":
			page.blit_rect(_peindre(lettre, ACCENTS[signe][1] if ACCENTS.has(signe) else "", k), Rect2i(Vector2i.ZERO, CASE), coin)
		for forme: String in [signe, signe.to_lower()]:
			var code: int = forme.unicode_at(0)
			if forme.length() != 1 or police.has_char(code):
				continue
			police.set_glyph_advance(0, CORPS, code, Vector2((float(lettre[1]) + 11.0) * echelle, 0))
			police.set_glyph_offset(0, cle, code, Vector2(-16, -CAPITALE - 40.0))
			police.set_glyph_size(0, cle, code, Vector2(CASE))
			police.set_glyph_uv_rect(0, cle, code, Rect2(coin, CASE))
			police.set_glyph_texture_idx(0, cle, code, 0)
	page.generate_mipmaps()
	police.set_texture_image(0, cle, 0, page)
	print(error_string(ResourceSaver.save(police, "res://assets/polices/pochoir.res", ResourceSaver.FLAG_COMPRESS)))
	if not OS.get_cmdline_user_args().is_empty():
		var noir: Image = Image.create(page.get_width(), page.get_height(), false, Image.FORMAT_RGBA8)
		noir.fill(Color(0.2, 0.22, 0.24))
		page.clear_mipmaps()
		noir.blend_rect(page, Rect2i(Vector2i.ZERO, page.get_size()), Vector2i.ZERO)
		noir.save_png(OS.get_cmdline_user_args()[0])
	quit()


## Une lettre dans sa case, le haut de la majuscule à 40 points du bord.
func _peindre(lettre: Array, accent: String, graine: int) -> Image:
	var e: float = CAPITALE / 100.0
	var svg: String = "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'><defs><clipPath id='c'><rect x='-20' y='0' width='160' height='100'/></clipPath></defs><g transform='translate(16 40) scale(%.3f)'>" % [CASE.x, CASE.y, e]
	svg += "<path d='%s' fill='none' stroke='#fff' stroke-width='%.1f' stroke-linejoin='miter'/>" % [lettre[0], TRAIT]
	if accent != "":
		svg += "<path d='%s' fill='none' stroke='#fff' stroke-width='13'/>" % accent
	var image: Image = Image.new()
	image.load_svg_from_string(svg + "</g></svg>")
	image.convert(Image.FORMAT_RGBA8)
	var ecailles: FastNoiseLite = FastNoiseLite.new()
	ecailles.seed = 40 + graine
	ecailles.frequency = 0.035
	ecailles.fractal_octaves = 5
	ecailles.fractal_gain = 0.62
	var ponctuation: bool = float(lettre[1]) < 30.0 and lettre[0] != "M11 0 V100" or lettre[0].begins_with("M4 104")
	for y: int in CASE.y:
		for x: int in CASE.x:
			var ici: Vector2 = Vector2((x + 0.5 - 16.0) / e, (y + 0.5 - 40.0) / e)
			var a: float = image.get_pixel(x, y).a
			# Les jambages s'arrêtent net en haut et en bas de la ligne.
			if not ponctuation and ((ici.y < 0.0 and (accent == "" or ici.y > -10.0)) or (ici.y > 100.0 and accent != ACCENTS["Ç"][1] and lettre[0] != LETTRES["Q"][0])):
				a = 0.0
			if ici.y > -6.0 and ici.y < 104.0:
				for pont: float in lettre[2]:
					a *= smoothstep(PONT / 2.0 - 0.6, PONT / 2.0 + 0.6, absf(ici.x - pont))
				for coupe: Array in lettre[3]:
					if Rect2(coupe[0], coupe[1], coupe[2], coupe[3]).has_point(ici):
						a = 0.0
			var n: float = ecailles.get_noise_2d(x, y)
			a *= 0.55 + 0.45 * smoothstep(-0.34, -0.20, n)
			a *= smoothstep(-0.44, -0.37, n) * (0.90 + 0.25 * n)
			image.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	return image
