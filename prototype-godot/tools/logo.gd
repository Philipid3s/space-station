extends SceneTree
## Fabrique les deux versions usées du logo de la compagnie, dans assets/textures : la plaque peinte et le pochoir,
## et les symboles au pochoir de la douche et des toilettes.
## À relancer seulement si le logo change, puis « --import » : godot --headless --path . --script res://tools/logo.gd

const LARGEUR: float = 760.0
## Symboles au pochoir : une seule couleur, et des ponts entre les morceaux, comme dans une plaque découpée.
const SYMBOLES: Dictionary[String, String] = {
	"douche": """
		<path d="M84 342 V132 A62 62 0 0 1 208 132 V138" fill="none" stroke="#fff" stroke-width="28"/>
		<path d="M194 152 H222 V164 A84 74 0 0 1 292 226 H124 A84 74 0 0 1 194 164 Z" fill="#fff"/>
		<g stroke="#fff" stroke-width="15" stroke-linecap="round">
			<path d="M146 252 L141 276 M208 252 V276 M270 252 L275 276"/>
			<path d="M136 298 L131 322 M208 298 V322 M280 298 L285 322"/>
			<path d="M172 276 L169 300 M244 276 L247 300 M168 322 L165 346 M248 322 L251 346"/>
		</g>""",
	"toilettes": """
		<path d="M82 52 H150 A10 10 0 0 1 160 62 V184 H72 V62 A10 10 0 0 1 82 52 Z" fill="#fff"/>
		<path d="M72 198 H304 A13 13 0 0 1 304 224 H72 Z" fill="#fff"/>
		<path d="M92 238 H306 C304 286 270 312 226 318 L240 346 H104 L116 312 C98 294 92 268 92 238 Z" fill="#fff"/>""",
}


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
	quit()


func _dessiner(svg: String) -> Image:
	var image: Image = Image.new()
	image.load_svg_from_string(svg, LARGEUR / 380.0)
	image.convert(Image.FORMAT_RGBA8)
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


func _enregistrer(image: Image, chemin: String) -> void:
	print("%s : %s" % [chemin, error_string(image.save_png(chemin))])
