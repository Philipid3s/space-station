extends SceneTree
## Fabrique les deux versions usées du logo de la compagnie, dans assets/textures : la plaque peinte et le pochoir.
## À relancer seulement si le logo change, puis « --import » : godot --headless --path . --script res://tools/logo.gd

const LARGEUR: float = 760.0


func _initialize() -> void:
	var source: String = FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + "../docs/moodboard/logo-kessler-moriyama.svg")
	_enregistrer(_user(_dessiner(source), 0.30, 21), "res://assets/textures/logo_plaque.png")
	# Le pochoir : une seule couleur, sans le fond ni les vis.
	var debut: int = source.find("<g id='plaque'>")
	var pochoir: String = source.erase(debut, source.find("</g>", debut) + 4 - debut)
	for teinte: String in ["#ddd8c4", "#b8432f", "#e3b02c"]:
		pochoir = pochoir.replace(teinte, "#ffffff")
	_enregistrer(_user(_dessiner(pochoir), 0.42, 8), "res://assets/textures/logo_pochoir.png")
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
