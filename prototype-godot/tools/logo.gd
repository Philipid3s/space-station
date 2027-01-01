extends SceneTree
## Fabrique les deux versions usées du logo de la compagnie, dans assets/textures : la plaque peinte et le pochoir,
## les symboles au pochoir (douche, toilettes, électricité, extincteur, appel et coupure de l'ascenseur), le mot DANGER et la plaque lumineuse des issues de secours.
## À relancer seulement si le logo change, puis « --import » : godot --headless --path . --script res://tools/logo.gd

const LARGEUR: float = 760.0
## Symboles au pochoir : une seule couleur, et des ponts entre les morceaux, comme dans une plaque découpée.
const SYMBOLES: Dictionary[String, String] = {
	"ascenseur_appel": """
		<path d="M176 160 H60 L176 44 Z M204 160 H320 L204 44 Z M176 220 H60 L176 336 Z M204 220 H320 L204 336 Z" fill="#fff"/>""",
	"ascenseur_coupure": """
		<path d="M183 164 H124 L183 105 Z M197 128 V105 L220 128 Z M183 216 V275 L160 252 Z M197 216 H256 L197 275 Z" fill="#fff"/>
		<g fill="none" stroke="#fff" stroke-width="34">
			<path d="M176 32 A158 158 0 0 0 32 176 M32 204 A158 158 0 0 0 176 348 M204 348 A158 158 0 0 0 348 204 M348 176 A158 158 0 0 0 204 32"/>
			<path d="M286 94 L94 286"/>
		</g>""",
	"douche": """
		<path d="M84 342 V132 A62 62 0 0 1 208 132 V138" fill="none" stroke="#fff" stroke-width="28"/>
		<path d="M194 152 H222 V164 A84 74 0 0 1 292 226 H124 A84 74 0 0 1 194 164 Z" fill="#fff"/>
		<g stroke="#fff" stroke-width="15" stroke-linecap="round">
			<path d="M146 252 L141 276 M208 252 V276 M270 252 L275 276"/>
			<path d="M136 298 L131 322 M208 298 V322 M280 298 L285 322"/>
			<path d="M172 276 L169 300 M244 276 L247 300 M168 322 L165 346 M248 322 L251 346"/>
		</g>""",
	"eclair": """
		<path d="M190 34 L352 322 A16 16 0 0 1 338 346 H42 A16 16 0 0 1 28 322 Z M190 88 L74 312 H306 Z" fill="#fff" fill-rule="evenodd"/>
		<path d="M206 132 L142 232 H184 L164 300 L236 204 H194 Z" fill="#fff"/>""",
	"extincteur": """
		<path d="M118 142 A46 46 0 0 1 210 142 V322 A14 14 0 0 1 196 336 H132 A14 14 0 0 1 118 322 Z" fill="#fff"/>
		<path d="M148 62 H226 V80 H182 V90 H146 Z M188 84 C240 92 250 130 246 196 L232 196 C234 142 226 112 186 104 Z" fill="#fff"/>
		<path d="M226 196 H252 L258 236 H220 Z" fill="#fff"/>
		<path d="M300 336 C262 334 254 300 276 272 C280 288 288 290 290 276 C292 258 300 246 314 236 C312 262 340 274 340 304 C340 324 324 336 300 336 Z" fill="#fff"/>""",
	"toilettes": """
		<path d="M82 52 H150 A10 10 0 0 1 160 62 V184 H72 V62 A10 10 0 0 1 82 52 Z" fill="#fff"/>
		<path d="M72 198 H304 A13 13 0 0 1 304 224 H72 Z" fill="#fff"/>
		<path d="M92 238 H306 C304 286 270 312 226 318 L240 346 H104 L116 312 C98 294 92 268 92 238 Z" fill="#fff"/>""",
}

## Les deux plaques du feu du portail : une main levée, ou quelqu'un qui marche et des chevrons. Dessins à nous.
const FEUX: Dictionary[String, String] = {
	"portail_attendre": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 380 118" width="380" height="118"><rect width="380" height="118" fill="#8f1710"/>
		<g stroke="#ffe9d8" stroke-width="12" stroke-linecap="round" fill="none"><path d="M170 62 V30 M184 58 V19 M198 58 V21 M212 62 V33 M163 82 L144 62"/></g>
		<path d="M164 60 H218 V84 C218 98 208 106 194 106 H188 C176 106 170 100 164 90 Z" fill="#ffe9d8"/>
		<path d="M30 54 H112 V64 H30 Z M268 54 H350 V64 H268 Z" fill="#ffb59c"/></svg>""",
	"portail_passer": """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 380 118" width="380" height="118"><rect width="380" height="118" fill="#0a7a3c"/>
		<g fill="#f2fbef" transform="translate(54 0)"><circle cx="150" cy="24" r="10"/><path d="M141 37 C130 36 116 40 106 50 L112 57 C119 50 127 47 133 48 L124 70 L104 84 L84 82 L83 91 L107 94 L130 79 L142 88 L140 109 H150 L153 84 L141 70 L148 54 L156 62 L172 60 L171 51 L160 53 L150 41 C148 38 145 37 141 37 Z"/></g>
		<path d="M36 40 L62 60 L36 80 M66 40 L92 60 L66 80 M258 40 L284 60 L258 80 M288 40 L314 60 L288 80 M318 40 L344 60 L318 80" stroke="#bfe8c8" stroke-width="11" fill="none"/></svg>""",
}

## Le mot DANGER, lettre par lettre, avec les ponts d'une plaque découpée. Le même mot en anglais. Un dessin à nous.
const DANGER: String = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 500 124" width="500" height="124"><g fill="#fff">
	<path transform="translate(11 12)" d="M0 0 H22 V100 H0 Z M29 0 H38 A30 30 0 0 1 68 30 V70 A30 30 0 0 1 38 100 H29 V80 H36 A10 10 0 0 0 46 70 V30 A10 10 0 0 0 36 20 H29 Z"/>
	<path transform="translate(92 13)" d="M0 100 L26 0 H35 V34 L30 58 H35 V77 H25 L20 100 Z M76 100 L50 0 H41 V34 L46 58 H41 V77 H51 L56 100 Z"/>
	<path transform="translate(182 11.5)" d="M0 0 H20 V100 H0 Z M50 0 H70 V100 H50 Z M26 4 L44 52 V96 L26 48 Z"/>
	<path transform="translate(265 12.5)" d="M31 0 V21 A9 9 0 0 0 22 30 V70 A9 9 0 0 0 31 79 V100 H30 A30 30 0 0 1 0 70 V30 A30 30 0 0 1 30 0 Z M38 0 H40 A28 28 0 0 1 68 28 V34 H46 V30 A9 9 0 0 0 38 21 Z M38 100 V79 A8 8 0 0 0 46 71 V66 H38 V47 H68 V100 H54 L50 93 A24 24 0 0 1 38 100 Z"/>
	<path transform="translate(347 11.5)" d="M0 0 H22 V100 H0 Z M29 0 H60 V20 H29 Z M29 40 H54 V59 H29 Z M29 80 H60 V100 H29 Z"/>
	<path transform="translate(420 12)" d="M0 0 H22 V100 H0 Z M29 0 H40 A28 28 0 0 1 56 51 L70 100 H47 L37 58 H29 V39 H36 A9 9 0 0 0 36 20 H29 Z"/>
</g></svg>"""

## Plaque de l'issue de secours : quelqu'un court vers une porte ouverte, et une flèche vers le bas. Un dessin à nous.
const ISSUE: String = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 380 118" width="380" height="118">
	<rect width="380" height="118" fill="#0a7a3c"/>
	<g fill="#f2fbef">
		<path d="M176 12 H238 V106 H228 V22 H186 V106 H176 Z"/>
		<path d="M190 27 L216 34 V110 L190 106 Z" fill="#cfe9d2"/>
		<circle cx="150" cy="24" r="10"/>
		<path d="M141 37 C130 36 116 40 106 50 L112 57 C119 50 127 47 133 48 L124 70 L104 84 L84 82 L83 91 L107 94 L130 79 L142 88 L140 109 H150 L153 84 L141 70 L148 54 L156 62 L172 60 L171 51 L160 53 L150 41 C148 38 145 37 141 37 Z"/>
		<path d="M292 18 H314 V62 H334 L303 100 L272 62 H292 Z"/>
		<path d="M26 34 H62 V42 H26 Z M18 54 H66 V62 H18 Z M34 74 H62 V82 H34 Z" fill="#7fc79a"/>
	</g></svg>"""


func _initialize() -> void:
	var source: String = FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + "../docs/moodboard/logo-kessler-moriyama.svg")
	_enregistrer(_user(_dessiner(source), 0.30, 21), "res://assets/textures/logo_plaque.png")
	# Le pochoir : une seule couleur, sans le fond ni les vis.
	var debut: int = source.find("<g id='plaque'>")
	var pochoir: String = source.erase(debut, source.find("</g>", debut) + 4 - debut)
	for teinte: String in ["#ddd8c4", "#b8432f", "#e3b02c"]:
		pochoir = pochoir.replace(teinte, "#ffffff")
	_enregistrer(_user(_dessiner(pochoir), 0.42, 8), "res://assets/textures/logo_pochoir.png")
	for nom: String in SYMBOLES:
		var svg: String = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 380 380' width='380' height='380'>%s</svg>" % SYMBOLES[nom]
		_enregistrer(_user(_dessiner(svg), 0.36, 5 + nom.length()), "res://assets/textures/%s_pochoir.png" % nom)
	_enregistrer(_bomber(_user(_dessiner(DANGER), 0.33, 4)), "res://assets/textures/danger_pochoir.png")
	for nom: String in FEUX:
		_eclairer(_dessiner(FEUX[nom])).save_png("res://assets/textures/%s.png" % nom)
	_eclairer(_dessiner(ISSUE)).save_png("res://assets/textures/issue_secours.png")
	quit()


func _dessiner(svg: String) -> Image:
	var image: Image = Image.new()
	image.load_svg_from_string(svg, LARGEUR / 380.0)
	image.convert(Image.FORMAT_RGBA8)
	return image


## Une plaque de plastique devant un tube : plus claire au milieu, jaunie sur les bords, de la poussière tombée au fond.
func _eclairer(image: Image) -> Image:
	var poussiere: FastNoiseLite = FastNoiseLite.new()
	poussiere.seed = 12
	poussiere.frequency = 0.006
	poussiere.fractal_octaves = 3
	for y: int in image.get_height():
		for x: int in image.get_width():
			var u: Vector2 = Vector2(float(x) / image.get_width(), float(y) / image.get_height())
			var tube: float = exp(-pow((u.y - 0.46) / 0.42, 2.0)) * smoothstep(-0.06, 0.16, u.x) * smoothstep(-0.10, 0.10, 1.0 - u.x)
			var sale: float = clampf(poussiere.get_noise_2d(x, y) * 0.7 + 0.05 + smoothstep(0.72, 1.0, u.y) * 0.9, 0.0, 1.0)
			var c: Color = image.get_pixel(x, y)
			c = Color(c.r, c.g, c.b) * (0.34 + 0.66 * tube) * (1.0 - 0.34 * sale)
			c.b *= 1.0 - 0.25 * (1.0 - tube)
			image.set_pixel(x, y, Color(c.r, c.g, c.b))
	return image


## La peinture s'écaille par endroits, et des rayures fines la traversent. « part » : ce qui manque.
func _user(image: Image, part: float, graine: int) -> Image:
	var ecailles: FastNoiseLite = FastNoiseLite.new()
	ecailles.seed = graine
	ecailles.frequency = 0.012
	ecailles.fractal_octaves = 6
	ecailles.fractal_gain = 0.65
	var rayures: FastNoiseLite = FastNoiseLite.new()
	rayures.seed = graine + 1
	rayures.frequency = 0.02
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			if c.a == 0.0:
				c = Color(1, 1, 1, 0) if part > 0.35 else c
			var reste: float = smoothstep(part * 2.0 - 1.0, part * 2.0 - 0.86, ecailles.get_noise_2d(x, y) * 1.6 + 0.42)
			var raye: float = smoothstep(0.0, 0.035, absf(rayures.get_noise_2d(x * 0.35 + y * 0.12, y * 5.0)))
			c.a *= reste * lerpf(0.45, 1.0, raye)
			image.set_pixel(x, y, c)
	return image


## Un peu de peinture passe sous la plaque : un voile autour des lettres, plus ou moins épais selon l'endroit.
func _bomber(image: Image) -> Image:
	var flou: Image = image.duplicate()
	flou.resize(image.get_width() / 24, image.get_height() / 24, Image.INTERPOLATE_LANCZOS)
	flou.resize(image.get_width(), image.get_height(), Image.INTERPOLATE_CUBIC)
	var main: FastNoiseLite = FastNoiseLite.new()
	main.seed = 31
	main.frequency = 0.004
	var grain: RandomNumberGenerator = RandomNumberGenerator.new()
	grain.seed = 7
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			var voile: float = clampf(flou.get_pixel(x, y).a, 0.0, 1.0) * clampf(0.22 + main.get_noise_2d(x, y) * 0.5, 0.0, 0.5) * grain.randf_range(0.5, 1.0)
			var couche: float = 0.90 + main.get_noise_2d(x * 2.0, y * 2.0 + 500.0) * 0.25
			image.set_pixel(x, y, Color(1, 1, 1, maxf(c.a * clampf(couche, 0.0, 1.0), voile)))
	return image


func _enregistrer(image: Image, chemin: String) -> void:
	print("%s : %s" % [chemin, error_string(image.save_png(chemin))])
