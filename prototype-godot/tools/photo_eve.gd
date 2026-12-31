extends SceneTree
## Tire la photo d'Ève, collée près du lit de la chambre : assets/textures/photo_eve.png. Personne de réel : c'est un
## personnage du jeu, éclairé comme en studio, puis vieilli, signé et marqué d'un baiser.
##
##     godot --path . --position -4000,-4000 --script res://tools/photo_eve.gd
##
## Il faut une fenêtre, l'image vient du rendu. Puis « --import ». Avec « -- <image> », écrit ailleurs.

const TAILLE: Vector2i = Vector2i(512, 640)
## Bord blanc : côtés, haut, bas.
const MARGES: Vector3i = Vector3i(30, 30, 110)
const FICHE: Dictionary = {
	"sexe": "femme", "taille": 168.0, "peau": "douce", "visages": {"douce": 1.0}, "coiffure": "fine",
	"sculpture": {"nez_long": -0.35, "nez_large": -0.2, "menton": -0.15, "machoire": -0.35, "joues": 0.15, "arcade": -0.4, "oreilles": -0.3},
	"teint": [0.86, 0.67, 0.55], "couleur_cheveux": [0.17, 0.10, 0.065], "couleur_yeux": [0.24, 0.14, 0.08], "fatigue": 0.0,
	"tenue": "cuir", "couleur_haut": [0.34, 0.15, 0.09], "couleur_bas": [0.3, 0.28, 0.2]
}
const SIGNATURE: String = """<svg xmlns='http://www.w3.org/2000/svg' width='512' height='640' viewBox='0 0 512 640'>
<g fill='none' stroke='#1d2f6e' stroke-width='5' stroke-linecap='round' stroke-linejoin='round' transform='rotate(-5 160 590)'>
<path d='M128 558 C104 548 78 556 80 570 C82 580 98 582 108 580 C88 582 66 594 70 610 C74 626 108 622 134 604'/>
<path d='M142 582 C148 594 150 606 152 614 C160 602 170 590 180 578'/>
<path d='M176 602 C190 602 206 594 202 584 C198 576 180 586 178 600 C176 616 198 618 220 602 C240 588 262 600 292 590' />
<path d='M184 562 L200 572'/>
<path d='M96 632 C150 620 220 618 268 624' stroke-width='3'/>
</g></svg>"""
const BAISER: String = """<svg xmlns='http://www.w3.org/2000/svg' width='512' height='640' viewBox='0 0 512 640'>
<g fill='#a8142c' transform='translate(392 548) rotate(-14) scale(1.12)'>
<path d='M-58 2 C-44 -10 -28 -28 -14 -29 C-7 -29 -3 -24 0 -22 C3 -24 7 -29 14 -29 C28 -28 44 -10 58 2 C40 0 24 -5 12 -5 C6 -5 3 -2 0 -2 C-3 -2 -6 -5 -12 -5 C-24 -5 -40 0 -58 2 Z'/>
<path d='M-54 7 C-38 6 -24 3 -12 3 C-6 3 -3 5 0 5 C3 5 6 3 12 3 C24 3 38 6 54 7 C42 22 22 34 0 34 C-22 34 -42 22 -54 7 Z'/>
</g></svg>"""

var _hasard: FastNoiseLite = FastNoiseLite.new()


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var portrait: Image = await _portrait(Apparence.decrite(Reglages.charger(Apparence.FICHIER), FICHE))
	var chemin: String = options[0] if not options.is_empty() else "res://assets/textures/photo_eve.png"
	print("%s : %s" % [chemin, error_string(_vieillir(portrait).save_png(chemin))])
	quit()


func _portrait(qui: Apparence) -> Image:
	var salle: SubViewport = SubViewport.new()
	salle.size = Vector2i(TAILLE.x - 2 * MARGES.x, TAILLE.y - MARGES.y - MARGES.z) * 2
	salle.own_world_3d = true
	salle.msaa_3d = Viewport.MSAA_4X
	salle.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(salle)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.22, 0.27, 0.27)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.75, 0.70, 0.65)
	air.environment.ambient_light_energy = 0.55
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	salle.add_child(air)
	var personne: Personnage = Personnage.new(qui)
	personne.rotation.y = 0.42
	salle.add_child(personne)
	var yeux: float = 1.52
	for l: Array in [[Vector3(-0.9, 2.15, -1.3), Color(1.0, 0.90, 0.78), 1.5], [Vector3(1.4, 1.5, -1.1), Color(0.75, 0.86, 1.0), 0.45], [Vector3(0.8, 2.1, 1.0), Color(1.0, 0.72, 0.45), 1.8]]:
		var lampe: OmniLight3D = OmniLight3D.new()
		lampe.position = l[0]
		lampe.light_color = l[1]
		lampe.light_energy = l[2]
		lampe.omni_range = 5.0
		salle.add_child(lampe)
	var appareil: Camera3D = Camera3D.new()
	appareil.fov = 18.5
	salle.add_child(appareil)
	await process_frame
	yeux = personne.hauteur_des_yeux()
	appareil.look_at_from_position(Vector3(0.06, yeux + 0.03, -1.35), Vector3(-0.005, yeux - 0.035, 0.0))
	appareil.make_current()
	personne.regard.cible = appareil.global_position
	for i: int in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = salle.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(salle.size.x / 2, salle.size.y / 2, Image.INTERPOLATE_LANCZOS)
	return image


func _calque(svg: String) -> Image:
	var image: Image = Image.new()
	image.load_svg_from_string(svg)
	image.convert(Image.FORMAT_RGBA8)
	return image


func _bruit(x: float, y: float) -> float:
	return _hasard.get_noise_2d(x, y)


## Couleurs passées, papier jauni, plis, coin corné ; puis l'encre et le rouge à lèvres.
func _vieillir(portrait: Image) -> Image:
	_hasard.frequency = 0.02
	_hasard.fractal_octaves = 4
	var encre: Image = _calque(SIGNATURE)
	var baiser: Image = _calque(BAISER)
	var photo: Image = Image.create_empty(TAILLE.x, TAILLE.y, false, Image.FORMAT_RGBA8)
	var zone: Rect2i = Rect2i(MARGES.x, MARGES.y, portrait.get_width(), portrait.get_height())
	for y: int in TAILLE.y:
		for x: int in TAILLE.x:
			var c: Color = Color(0.86, 0.82, 0.72) * (1.0 + 0.05 * _bruit(x, y))
			var ici: Vector2i = Vector2i(x, y)
			if zone.has_point(ici):
				var p: Color = portrait.get_pixelv(ici - zone.position)
				var part: Vector2 = Vector2(ici - zone.position) / Vector2(zone.size) - Vector2(0.5, 0.5)
				var gris: float = p.get_luminance()
				p = p.lerp(Color(gris, gris, gris), 0.22)
				# Tirage d'époque : noirs délavés, dominante chaude, bords plus sombres.
				p = Color(0.085 + p.r * 0.95, 0.065 + p.g * 0.86, 0.060 + p.b * 0.72) * (1.05 - 0.75 * part.length_squared())
				c = p + Color(1, 1, 1) * (0.035 * _bruit(x * 31.0, y * 31.0))
			# Taches et bords jaunis.
			var bord: float = minf(minf(x, TAILLE.x - x), minf(y, TAILLE.y - y))
			c = c.lerp(Color(0.50, 0.38, 0.22), 0.34 * smoothstep(26.0, 0.0, bord + 14.0 * _bruit(x * 2.0, y * 2.0)))
			c = c.lerp(Color(0.55, 0.43, 0.26), (0.06 if zone.has_point(ici) else 0.20) * smoothstep(0.18, 0.42, _bruit(x * 0.6 + 400.0, y * 0.6)))
			# Deux plis où la couleur est partie.
			var pli: float = minf(absf(x + y * 0.55 - 660.0 + 6.0 * _bruit(x * 2.0, y)), absf(y - 118.0 - x * 0.16 + 5.0 * _bruit(x, 90.0)) + 1.5 * smoothstep(150.0, 260.0, float(x)))
			c = c.lerp(Color(0.88, 0.85, 0.78), 0.62 * smoothstep(1.8, 0.3, pli))
			c = c.darkened(0.16 * smoothstep(7.0, 2.0, pli) * smoothstep(0.0, 2.0, pli))
			# Le rouge à lèvres : la peau y laisse ses stries, et le bord est plus chargé.
			var b: float = baiser.get_pixelv(ici).a
			if b > 0.0:
				var angle: float = atan2(y - 548.0, x - 392.0)
				var strie: float = 0.5 + 0.5 * _bruit(angle * 900.0, 3.0 + Vector2(x - 392.0, y - 548.0).length() * 0.7)
				var voile: float = b * clampf(0.28 + 1.05 * strie + 0.5 * _bruit(x * 3.0, y * 3.0), 0.05, 0.92)
				c = c.lerp(Color(0.60, 0.045, 0.10), voile)
			var e: float = encre.get_pixelv(ici).a
			c = c.lerp(Color(0.10, 0.15, 0.38), e * (0.80 + 0.25 * _bruit(x * 4.0, y * 4.0)))
			c.a = 1.0
			# Coin du haut à droite corné : le dos de la photo, replié. Un éclat manque en bas à gauche.
			var coin: float = float(TAILLE.x - x) + float(y)
			if coin < 54.0 + 2.0 * _bruit(x * 4.0, y * 4.0):
				c.a = 0.0
			elif coin < 108.0 and float(TAILLE.x - x) < 54.0 and y < 54:
				c = Color(0.74, 0.70, 0.60) * (0.82 + 0.2 * (coin - 54.0) / 54.0)
				c.a = 1.0
			elif coin < 118.0 and float(TAILLE.x - x) < 62.0 and y < 62:
				c = c.darkened(0.45)
			if float(x) + float(TAILLE.y - y) < 17.0 + 9.0 * _bruit(x * 5.0, y * 5.0):
				c.a = 0.0
			if bord < 1.6 + 2.2 * _bruit(x * 3.0 + 80.0, y * 3.0):
				c.a = 0.0
			photo.set_pixelv(ici, c)
	return photo
