extends SceneTree
## Dessine les plaques vissées de data/signaletique.json dans assets/textures/signes, usées et tachées. Dessins à nous,
## dans l'esprit des plaques d'usine : émail, symbole, repère gravé à la fraise. À relancer si le fichier change, puis
## « --import » : godot --headless --path . --script res://tools/signaletique.gd

const DOSSIER: String = "res://assets/textures/signes/"
const TAILLE: Vector2i = Vector2i(840, 300)
## Symboles dans un carré de 100. « E » prend la couleur de l'encre.
const SYMBOLES: Dictionary[String, String] = {
	"vapeur": "<g fill='none' stroke='E' stroke-width='9' stroke-linecap='round'><path d='M26 84 C10 66 42 54 26 34 C20 26 22 20 27 14'/><path d='M50 84 C34 66 66 54 50 34 C44 26 46 20 51 14'/><path d='M74 84 C58 66 90 54 74 34 C68 26 70 20 75 14'/></g>",
	"flamme": "<path d='M52 2 C55 22 80 34 80 62 A30 29 0 0 1 20 62 C20 48 29 41 32 29 C37 39 41 41 45 40 C50 30 47 15 52 2 Z M51 84 C62 84 64 73 57 66 C55 71 51 70 50 62 C41 68 38 84 51 84 Z' fill='E' fill-rule='evenodd'/><path d='M20 94 H80 V101 H20 Z' fill='E'/>",
	"eclair": "<path d='M60 0 L20 56 H45 L36 100 L80 40 H54 Z' fill='E'/>",
	"goutte": "<path d='M50 2 C62 26 80 44 80 66 A30 30 0 0 1 20 66 C20 44 38 26 50 2 Z M34 62 C32 76 42 84 52 84 C44 80 40 74 40 62 Z' fill='E' fill-rule='evenodd'/>",
	"goutte_sale": "<path d='M50 2 C62 26 80 44 80 66 A30 30 0 0 1 20 66 C20 44 38 26 50 2 Z M40 56 A5 5 0 1 0 40.1 56 Z M58 66 A6 6 0 1 0 58.1 66 Z M44 76 A4 4 0 1 0 44.1 76 Z' fill='E' fill-rule='evenodd'/>",
	"filtre": "<path d='M50 0 C57 14 66 22 66 33 A16 16 0 0 1 34 33 C34 22 43 14 50 0 Z' fill='E'/><path d='M8 60 H92 M8 78 H92 M8 96 H92' stroke='E' stroke-width='8' stroke-dasharray='15 8' fill='none'/>",
	"cristal": "<g stroke='E' stroke-width='7' fill='none' stroke-linecap='round'><path d='M50 4 V96 M10 27 L90 73 M90 27 L10 73'/><path d='M38 12 L50 24 L62 12 M38 88 L50 76 L62 88 M12 43 L28 37 L25 20 M88 43 L72 37 L75 20 M12 57 L28 63 L25 80 M88 57 L72 63 L75 80'/></g>",
	"bulles": "<g stroke='E' stroke-width='8' fill='none'><circle cx='32' cy='66' r='26'/><circle cx='74' cy='34' r='18'/><circle cx='38' cy='16' r='10'/></g><circle cx='80' cy='82' r='9' fill='E'/>",
	"cadran": "<circle cx='50' cy='50' r='43' stroke='E' stroke-width='8' fill='none'/><g stroke='E' stroke-width='6' fill='none'><path d='M21 64 L29 60 M20 36 L29 41 M50 17 V26 M80 36 L71 41 M79 64 L71 60'/></g><path d='M46 56 L70 26 L56 62 A7 7 0 1 1 46 56 Z' fill='E'/>",
	"helice": "<g fill='E'><path id='p' d='M50 50 C36 40 34 10 54 4 C74 6 70 34 50 50 Z'/><path d='M50 50 C36 40 34 10 54 4 C74 6 70 34 50 50 Z' transform='rotate(120 50 50)'/><path d='M50 50 C36 40 34 10 54 4 C74 6 70 34 50 50 Z' transform='rotate(240 50 50)'/></g><circle cx='50' cy='50' r='9' fill='E'/>",
	"centrifugeuse": "<g stroke='E' stroke-width='7' fill='none'><path d='M8 92 V34 A11 11 0 0 1 30 34 V92 Z M39 92 V34 A11 11 0 0 1 61 34 V92 Z M70 92 V34 A11 11 0 0 1 92 34 V92 Z M19 22 V8 H81 V22 M50 22 V8'/></g>",
	"viseur": "<circle cx='50' cy='50' r='32' stroke='E' stroke-width='8' fill='none'/><path d='M50 0 V34 M50 66 V100 M0 50 H34 M66 50 H100' stroke='E' stroke-width='8'/><circle cx='50' cy='50' r='5' fill='E'/>",
	"cle": "<path d='M30 11 A19 19 0 1 1 11 30' stroke='E' stroke-width='15' fill='none'/><path d='M44 44 L86 86' stroke='E' stroke-width='19' stroke-linecap='round'/>",
	"chevrons": "<path d='M12 46 L50 10 L88 46 M12 72 L50 36 L88 72 M12 98 L50 62 L88 98' stroke='E' stroke-width='12' fill='none'/>",
	"fleches": "<path d='M28 2 L52 34 H37 V98 H19 V34 H4 Z M72 98 L96 66 H81 V2 H63 V66 H48 Z' fill='E'/>",
	"passagers": "<g fill='E'><circle cx='28' cy='16' r='12'/><path d='M12 34 H44 A6 6 0 0 1 50 40 V68 H42 V100 H30 V72 H26 V100 H14 V68 H6 V40 A6 6 0 0 1 12 34 Z'/><circle cx='76' cy='16' r='12'/><path d='M60 34 H92 A6 6 0 0 1 98 40 V68 H90 V100 H78 V72 H74 V100 H62 V68 H55 V40 A6 6 0 0 1 60 34 Z'/></g>",
	"badge": "<path d='M14 20 H86 A7 7 0 0 1 93 27 V91 A7 7 0 0 1 86 98 H14 A7 7 0 0 1 7 91 V27 A7 7 0 0 1 14 20 Z M15 28 V90 H85 V28 Z' fill='E' fill-rule='evenodd'/><path d='M38 2 H62 V14 H38 Z' fill='E'/><circle cx='34' cy='47' r='10' fill='E'/><path d='M18 82 C18 64 24 61 34 61 C44 61 50 64 50 82 Z' fill='E'/><path d='M57 44 H78 M57 58 H78 M57 72 H72' stroke='E' stroke-width='7'/>",
	"barre": "<path d='M16 40 H84 V60 H16 Z' fill='#cfc6a8'/>",
}
## Lettres d'un trait, comme gravées à la fraise, dans une boîte haute de 100.
const LETTRES: Dictionary[String, String] = {
	"A": "M0 100 L28 0 L56 100 M10 66 H46", "C": "M54 24 A27 27 0 0 0 0 27 V73 A27 27 0 0 0 54 76", "D": "M0 0 H24 A30 30 0 0 1 54 30 V70 A30 30 0 0 1 24 100 H0 Z",
	"E": "M50 0 H0 V100 H50 M0 48 H40", "F": "M50 0 H0 V100 M0 48 H40", "G": "M54 24 A27 27 0 0 0 0 27 V73 A27 27 0 0 0 54 73 V54 H32",
	"H": "M0 0 V100 M54 0 V100 M0 48 H54", "K": "M0 0 V100 M52 0 L0 60 M18 42 L54 100", "L": "M0 0 V100 H48", "M": "M0 100 V0 L30 58 L60 0 V100",
	"O": "M0 27 A27 27 0 0 1 54 27 V73 A27 27 0 0 1 0 73 Z", "P": "M0 100 V0 H28 A27 27 0 0 1 28 54 H0", "R": "M0 100 V0 H28 A26 26 0 0 1 28 52 H0 M28 52 L54 100",
	"T": "M0 0 H56 M28 0 V100", "V": "M0 0 L28 100 L56 0", "-": "M8 52 H44",
	"0": "M0 27 A27 27 0 0 1 54 27 V73 A27 27 0 0 1 0 73 Z", "1": "M8 20 L30 0 V100", "2": "M1 26 A26 26 0 1 1 48 42 L0 100 H56", "3": "M2 0 H52 L26 38 A29 31 0 1 1 1 78",
	"6": "M48 2 L6 54 M0 70 A27 29 0 1 1 54 70 A27 29 0 1 1 0 70", "8": "M27 0 A23 23 0 1 1 26.9 0 Z M27 47 A27 26 0 1 1 26.9 47 Z", " ": "",
	"4": "M40 100 V0 L0 70 H56", "7": "M0 0 H54 L18 100", "9": "M6 98 L50 46 M0 29 A27 29 0 1 1 54 29 A27 29 0 1 1 0 29",
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER))
	var regles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/signaletique.json"))
	var rang: int = 0
	for nom: String in regles["plaques"]:
		rang += 1
		var plaque: Dictionary = regles["plaques"][nom]
		var image: Image = Image.new()
		image.load_svg_from_string(_dessin(plaque, regles["fonds"]), TAILLE.x / 560.0)
		image.convert(Image.FORMAT_RGBA8)
		_user(image, rang)
		image.convert(Image.FORMAT_RGB8)
		print("%s : %s" % [nom, error_string(image.save_png(DOSSIER + nom + ".png"))])
	quit()


func _dessin(plaque: Dictionary, fonds: Dictionary) -> String:
	var fond: String = fonds[plaque["fond"]]
	var encre: String = "#1b1915" if plaque["fond"] in ["jaune", "creme", "orange"] else "#d8d1b8"
	var svg: String = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 560 200' width='560' height='200'><rect width='560' height='200' fill='%s'/>" % fond
	svg += "<rect x='11' y='11' width='538' height='178' rx='14' fill='none' stroke='%s' stroke-width='5'/>" % encre
	var dedans: String = encre
	var place: Array = [60.0, 42.0, 1.16]
	match plaque.get("cadre", ""):
		"triangle":
			svg += "<path d='M118 24 L204 170 H32 Z' fill='%s' stroke='%s' stroke-width='11' stroke-linejoin='round'/>" % [fond, encre]
			place = [80.0, 84.0, 0.76]
		"losange":
			svg += "<path d='M118 16 L202 100 L118 184 L34 100 Z' fill='%s' stroke='%s' stroke-width='5' stroke-linejoin='round'/>" % [fonds["rouge"], encre]
			svg += "<path d='M118 30 L188 100 L118 170 L48 100 Z' fill='none' stroke='#e3dcc4' stroke-width='3'/>"
			dedans = "#1b1915"
			place = [75.0, 52.0, 0.86]
		"rond":
			svg += "<circle cx='118' cy='100' r='72' fill='%s'/>" % fonds["rouge"]
			place = [54.0, 36.0, 1.28]
	svg += _poser(_symbole(plaque["symbole"]), dedans, place)
	if plaque.has("numeros"):
		# La plaque orange des citernes : le danger en haut, la matière en bas.
		svg += "<rect x='246' y='28' width='284' height='144' fill='%s' stroke='#1b1915' stroke-width='7'/><path d='M246 100 H530' stroke='#1b1915' stroke-width='7'/>" % fonds["orange"]
		svg += _graver(plaque["numeros"][0], Vector2(388, 41), 46.0, "#1b1915") + _graver(plaque["numeros"][1], Vector2(388, 113), 46.0, "#1b1915")
	elif plaque.has("lignes"):
		svg += _graver(plaque["lignes"][0], Vector2(372, 36), 52.0, encre) + _graver(plaque["lignes"][1], Vector2(372, 112), 52.0, encre)
	elif plaque.has("symbole_droit"):
		svg += _poser(_symbole(plaque["symbole_droit"]), encre, [330.0, 42.0, 1.16])
	else:
		svg += _graver(plaque["code"], Vector2(378, 54), 92.0, encre)
	return svg + "</svg>"


func _poser(dessin: String, encre: String, place: Array) -> String:
	return "<g transform='translate(%.1f %.1f) scale(%.3f)'>%s</g>" % [place[0], place[1], place[2], dessin.replace("'E'", "'%s'" % encre)]


func _symbole(nom: String) -> String:
	if nom != "radiation":
		return SYMBOLES[nom]
	# Trois secteurs de 60 degrés autour d'un disque.
	var svg: String = "<circle cx='50' cy='56' r='9' fill='E'/>"
	for k: int in 3:
		var p: Array[Vector2] = []
		for cas: Array in [[14.0, -30.0], [48.0, -30.0], [48.0, 30.0], [14.0, 30.0]]:
			p.append(Vector2(50, 56) + Vector2.DOWN.rotated(deg_to_rad(float(cas[1]) + 120.0 * k)) * float(cas[0]))
		svg += "<path d='M%.1f %.1f L%.1f %.1f A48 48 0 0 1 %.1f %.1f L%.1f %.1f A14 14 0 0 0 %.1f %.1f Z' fill='E'/>" % [p[0].x, p[0].y, p[1].x, p[1].y, p[2].x, p[2].y, p[3].x, p[3].y, p[0].x, p[0].y]
	return svg


## Lettres gravées, centrées sur ce point haut. Un chiffre qui suit une lettre est en indice : H2, CH4.
func _graver(texte: String, haut: Vector2, corps: float, encre: String) -> String:
	var morceaux: Array[Array] = []
	var x: float = 0.0
	var formule: bool = not texte.contains("-") and not texte.contains(" ") and not texte.is_valid_int()
	for c: String in texte:
		var petit: float = 0.62 if formule and c.is_valid_int() else 1.0
		morceaux.append([c, x, petit])
		x += (82.0 if c != "M" else 88.0) * petit
	x -= 27.0
	var svg: String = ""
	for m: Array in morceaux:
		var e: float = corps / 100.0
		svg += "<path transform='translate(%.1f %.1f) scale(%.3f)' d='%s' fill='none' stroke='%s' stroke-width='%.1f' stroke-linecap='round' stroke-linejoin='round'/>" % [
			haut.x + (float(m[1]) - x / 2.0) * e, haut.y + (corps * 0.58 if m[2] < 1.0 else 0.0), e * float(m[2]), LETTRES[m[0]], encre, 14.0 / float(m[2])]
	return svg


## L'émail saute sur les bords et autour des vis, la tôle rouille dessous et coule ; le reste est terni et taché.
func _user(image: Image, graine: int) -> void:
	var eclats: FastNoiseLite = _bruit(graine, 0.013, 5)
	var taches: FastNoiseLite = _bruit(graine + 50, 0.005, 4)
	var rayures: FastNoiseLite = _bruit(graine + 90, 0.02, 1)
	var l: float = image.get_width()
	var h: float = image.get_height()
	var nus: PackedFloat32Array = []
	nus.resize(int(l) * int(h))
	for y: int in int(h):
		for x: int in int(l):
			var bord: float = minf(minf(x, l - x), minf(y, h - y))
			var vis: float = Vector2(minf(x, l - x), minf(y, h - y)).distance_to(Vector2(39, 39))
			nus[y * int(l) + x] = eclats.get_noise_2d(x, y) * 1.5 + 0.55 * exp(-bord / 9.0) + 0.50 * exp(-maxf(0.0, vis - 15.0) / 12.0) - 0.64
	for y: int in int(h):
		for x: int in int(l):
			var i: int = y * int(l) + x
			var c: Color = image.get_pixel(x, y)
			c = c * (0.90 + 0.22 * taches.get_noise_2d(x, y))
			c = c.lerp(Color(0.30, 0.22, 0.12), clampf(taches.get_noise_2d(x * 1.7 + 400.0, y * 0.7) * 0.8 - 0.08, 0.0, 0.34))
			c = c.lerp(Color(0.72, 0.70, 0.62), 0.30 * (1.0 - smoothstep(0.0, 0.03, absf(rayures.get_noise_2d(x * 0.25 + y * 0.10, y * 3.0)))))
			# Coulure de rouille sous un éclat.
			var coule: float = 0.0
			for k: int in range(1, 9):
				if y - k * 6 >= 0 and nus[i - k * 6 * int(l)] > 0.02:
					coule = maxf(coule, 0.42 * (1.0 - k / 9.0))
			c = c.lerp(Color(0.34, 0.16, 0.06), coule)
			if nus[i] > 0.0:
				c = Color(0.20, 0.11, 0.06).lerp(Color(0.34, 0.20, 0.11), clampf(taches.get_noise_2d(x * 5.0, y * 5.0) + 0.5, 0.0, 1.0))
			elif nus[i] > -0.035:
				c = c.lerp(Color(0.80, 0.77, 0.68), 0.55)
			image.set_pixel(x, y, Color(c.r, c.g, c.b))


func _bruit(graine: int, pas: float, octaves: int) -> FastNoiseLite:
	var bruit: FastNoiseLite = FastNoiseLite.new()
	bruit.seed = graine
	bruit.frequency = pas
	bruit.fractal_octaves = octaves
	return bruit
