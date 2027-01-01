class_name DessinsSalle
extends RefCounted
## Dessins de Canal K-M : emblèmes des affiches, produits, bonshommes des consignes et scènes de films.
## Ne fait que dessiner, dans l'image d'ImageSalle.

const CLAIR: Color = EcranPoste.CLAIR
const VIF: Color = EcranPoste.CHOISI
const SOMBRE: Color = EcranPoste.SOMBRE
const FOND: Color = EcranPoste.FOND
const ROUGE: Color = EcranPoste.ROUGE
const TRAIT: float = 16.0


## Emblème ou produit de ce nom, d'environ 360 points de côté. Le logo par défaut.
static func dessiner(toile: CanvasItem, nom: String, centre: Vector2, temps: float) -> void:
	match nom:
		"oeil":
			_oeil(toile, centre, temps)
		"engrenage":
			_engrenage(toile, centre, temps)
		"goutte":
			_goutte(toile, centre, temps)
		"bol":
			_bol(toile, centre, temps)
		"droide":
			_droide(toile, centre, temps)
		"portion":
			_portion(toile, centre, temps)
		"verre":
			_verre(toile, centre, temps)
		"boite":
			_boite(toile, centre, temps)
		"capsule":
			_capsule(toile, centre, temps, true)
		"cercueil":
			_capsule(toile, centre, temps, false)
		"flacon":
			_flacon(toile, centre, temps)
		_:
			LogoCompagnie.dessiner(toile, centre, 2.1)


static func _oeil(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	# Il cligne de temps en temps, et son regard balaie la salle.
	var ouvert: float = 0.08 if fmod(temps, 3.0) > 2.82 else 1.0
	var forme: PackedVector2Array = []
	for k: int in 33:
		var part: float = k / 32.0
		forme.append(centre + Vector2((part * 2.0 - 1.0) * 190.0, -sin(part * PI) * 105.0 * ouvert))
	for k: int in range(1, 32):
		var part: float = 1.0 - k / 32.0
		forme.append(centre + Vector2((part * 2.0 - 1.0) * 190.0, sin(part * PI) * 105.0 * ouvert))
	toile.draw_colored_polygon(forme, CLAIR)
	if ouvert == 1.0:
		var iris: Vector2 = centre + Vector2(sin(temps * 1.1) * 46.0, 0)
		toile.draw_circle(iris, 82.0, FOND)
		toile.draw_circle(iris, 66.0, ROUGE)
		toile.draw_circle(iris, 30.0, FOND)
		toile.draw_circle(iris + Vector2(-20, -24), 12.0, CLAIR)


static func _engrenage(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	for roue: Array in [[centre + Vector2(-34, 34), 116.0, 12, 1.0, CLAIR], [centre + Vector2(104, -96), 66.0, 8, -1.5, ROUGE]]:
		var forme: PackedVector2Array = []
		var dents: int = roue[2]
		for k: int in dents * 4:
			var rayon: float = roue[1] * (1.22 if k % 4 < 2 else 1.0)
			forme.append(roue[0] + Vector2.from_angle((k + 0.5) * TAU / (dents * 4.0) + temps * 0.5 * float(roue[3])) * rayon)
		toile.draw_colored_polygon(forme, roue[4])
		toile.draw_circle(roue[0], float(roue[1]) * 0.45, FOND)


static func _goutte(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	var bas: Vector2 = centre + Vector2(0, 44)
	var forme: PackedVector2Array = [centre + Vector2(0, -180)]
	for k: int in 25:
		forme.append(bas + Vector2.from_angle(lerpf(-0.42, PI + 0.42, k / 24.0)) * 112.0)
	toile.draw_colored_polygon(forme, CLAIR)
	toile.draw_arc(bas, 78.0, 1.9, 2.9, 12, FOND, 12.0)
	for k: int in 3:
		var part: float = fmod(temps * 0.4 + k / 3.0, 1.0)
		toile.draw_arc(centre + Vector2(0, 170), 40.0 + 130.0 * part, PI + 0.2, TAU - 0.2, 20, Color(CLAIR, 1.0 - part), 4.0)


static func _bol(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	var bord: Vector2 = centre + Vector2(0, 10)
	var forme: PackedVector2Array = []
	for k: int in 25:
		forme.append(bord + Vector2(cos(PI * k / 24.0) * 160.0, sin(PI * k / 24.0) * 130.0))
	toile.draw_colored_polygon(forme, CLAIR)
	toile.draw_rect(Rect2(centre + Vector2(-60, 130), Vector2(120, 22)), CLAIR)
	toile.draw_rect(Rect2(bord + Vector2(-176, -16), Vector2(352, 22)), VIF)
	toile.draw_rect(Rect2(bord + Vector2(-120, 40), Vector2(240, 14)), ROUGE)
	# La vapeur monte en ondulant.
	for k: int in 3:
		var ligne: PackedVector2Array = []
		for p: int in 13:
			ligne.append(centre + Vector2(-80 + k * 80 + sin(p * 0.7 - temps * 3.0 + k) * 14.0, -30.0 - p * 11.0))
		toile.draw_polyline(ligne, SOMBRE, 8.0)


static func _droide(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	toile.draw_rect(Rect2(centre + Vector2(-6, -186), Vector2(12, 50)), VIF)
	toile.draw_circle(centre + Vector2(0, -186), 14.0, ROUGE if fmod(temps, 1.0) < 0.5 else SOMBRE)
	toile.draw_rect(Rect2(centre + Vector2(-110, -136), Vector2(220, 160)), CLAIR)
	for cote: float in [-1.0, 1.0]:
		toile.draw_rect(Rect2(centre + Vector2(cote * 124.0 - 14.0, -90), Vector2(28, 66)), VIF)
		# Ses yeux suivent quelqu'un dans la salle.
		var oeil: Vector2 = centre + Vector2(cote * 50.0, -76)
		toile.draw_circle(oeil, 32.0, FOND)
		toile.draw_circle(oeil + Vector2(sin(temps * 0.9) * 14.0, 0), 14.0, ROUGE)
	for k: int in 7:
		var haut: float = 8.0 + 22.0 * absf(sin(temps * 7.0 + k * 1.3))
		toile.draw_rect(Rect2(centre + Vector2(-62 + k * 18, -10 - haut / 2.0), Vector2(12, haut)), FOND)
	toile.draw_rect(Rect2(centre + Vector2(-34, 24), Vector2(68, 26)), VIF)
	toile.draw_colored_polygon([centre + Vector2(-150, 170), centre + Vector2(-110, 50), centre + Vector2(110, 50), centre + Vector2(150, 170)], CLAIR)
	LogoCompagnie.dessiner(toile, centre + Vector2(0, 112), 0.55)


## Boîte de conserve qui tourne : l'étiquette défile.
static func _boite(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	var corps: Rect2 = Rect2(centre + Vector2(-110, -130), Vector2(220, 270))
	toile.draw_rect(corps, CLAIR)
	toile.draw_rect(Rect2(corps.position + Vector2(0, 60), Vector2(220, 150)), ROUGE)
	for k: int in 3:
		var x: float = fmod(temps * 40.0 + k * 90.0, 270.0) - 25.0
		var gauche: float = clampf(x - 22.0, 0.0, 220.0)
		var droite: float = clampf(x + 22.0, 0.0, 220.0)
		toile.draw_rect(Rect2(corps.position + Vector2(gauche, 82), Vector2(droite - gauche, 106)), CLAIR)
	for y: float in [24.0, 40.0, 226.0, 242.0]:
		toile.draw_line(corps.position + Vector2(0, y), corps.position + Vector2(220, y), SOMBRE, 4.0)
	_ellipse(toile, centre + Vector2(0, -130), Vector2(110, 26), VIF)
	_ellipse(toile, centre + Vector2(0, -130), Vector2(92, 18), CLAIR)
	_ellipse(toile, centre + Vector2(0, 140), Vector2(110, 22), CLAIR)


## Une personne sous le verre. Elle ronfle si elle dort ; sinon, plus rien ne bouge.
static func _capsule(toile: CanvasItem, centre: Vector2, temps: float, dort: bool) -> void:
	_ellipse(toile, centre + Vector2(0, 20), Vector2(190, 92), VIF)
	_ellipse(toile, centre + Vector2(0, 14), Vector2(170, 72), FOND)
	toile.draw_circle(centre + Vector2(-104, 22), 26.0, CLAIR)
	toile.draw_line(centre + Vector2(-70, 34), centre + Vector2(120, 34 + (3.0 * sin(temps * 1.6) if dort else 0.0)), CLAIR, 34.0)
	toile.draw_arc(centre + Vector2(0, 14), 60.0, -2.2, -1.2, 12, SOMBRE, 6.0)
	toile.draw_rect(Rect2(centre + Vector2(-120, 106), Vector2(240, 26)), CLAIR)
	toile.draw_rect(Rect2(centre + Vector2(-150, 132), Vector2(300, 16)), VIF)
	for k: int in 3 if dort else 0:
		var part: float = fmod(temps * 0.35 + k / 3.0, 1.0)
		toile.draw_string(EcranPoste.POLICE, centre + Vector2(-90 + part * 70, -60 - part * 110), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1,
			33 + 11 * k, Color(CLAIR, 1.0 - part))


## La portion de Nutri-G sur son plateau : trois tours de pâte qui tremblent, et une coulure qui n'en finit pas.
static func _portion(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	_ellipse(toile, centre + Vector2(0, 118), Vector2(196, 44), CLAIR)
	_ellipse(toile, centre + Vector2(0, 108), Vector2(172, 34), FOND)
	# Elle sursaute toutes les deux secondes, puis se calme.
	var secousse: float = exp(-3.0 * fmod(temps, 2.0)) * sin(temps * 26.0)
	var bosses: Array[Vector3] = [Vector3(150, 46, 88), Vector3(118, 44, 34), Vector3(84, 40, -18), Vector3(46, 32, -62)]
	for k: int in bosses.size():
		var ou: Vector2 = centre + Vector2(secousse * 7.0 * k, bosses[k].z)
		_ellipse(toile, ou + Vector2(0, 7), Vector2(bosses[k].x + 4.0, bosses[k].y + 2.0), FOND)
		_ellipse(toile, ou, Vector2(bosses[k].x - secousse * 5.0, bosses[k].y), VIF)
		_ellipse(toile, ou + Vector2(-bosses[k].x * 0.42, -bosses[k].y * 0.38), Vector2(bosses[k].x * 0.24, 7.0), CLAIR)
	var goutte: float = fmod(temps * 0.35, 1.0)
	var bord: Vector2 = centre + Vector2(150, 128)
	toile.draw_line(bord, bord + Vector2(0, 74.0 * goutte), VIF, 12.0 - 7.0 * goutte)
	toile.draw_circle(bord + Vector2(0, 74.0 * goutte), 7.0 + 5.0 * goutte, VIF)


## Le verre de Flux : un liquide épais qui penche avec retard, et des bulles qui peinent à remonter.
static func _verre(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	var penche: float = 15.0 * sin(temps * 1.3)
	toile.draw_colored_polygon([centre + Vector2(-112, -160), centre + Vector2(112, -160), centre + Vector2(80, 158), centre + Vector2(-80, 158)], CLAIR)
	toile.draw_colored_polygon([centre + Vector2(-100, -152), centre + Vector2(100, -152), centre + Vector2(72, 136), centre + Vector2(-72, 136)], FOND)
	var flux: PackedVector2Array = [centre + Vector2(70, 134), centre + Vector2(-70, 134)]
	for k: int in 13:
		var x: float = -1.0 + k / 6.0
		flux.append(centre + Vector2(x * 92.0, -84.0 + x * penche + 7.0 * sin(temps * 2.1 + x * 4.0)))
	toile.draw_colored_polygon(flux, VIF)
	for k: int in 8:
		var part: float = fmod(temps * 0.16 + k * 0.37, 1.0)
		toile.draw_arc(centre + Vector2(-56 + k * 16 + 5.0 * sin(temps + k * 2.0), 118.0 - part * 176.0), 4.0 + 9.0 * part, 0.0, TAU, 18, FOND, 3.0)
	# Il a débordé une fois, et n'est jamais reparti.
	toile.draw_line(centre + Vector2(104, -160), centre + Vector2(98, -60.0 + 8.0 * sin(temps * 0.6)), VIF, 11.0)
	toile.draw_circle(centre + Vector2(98, -58.0 + 8.0 * sin(temps * 0.6)), 9.0, VIF)


static func _flacon(toile: CanvasItem, centre: Vector2, temps: float) -> void:
	toile.draw_rect(Rect2(centre + Vector2(-42, -176), Vector2(84, 46)), ROUGE)
	toile.draw_rect(Rect2(centre + Vector2(-30, -130), Vector2(60, 40)), CLAIR)
	toile.draw_colored_polygon([centre + Vector2(-30, -92), centre + Vector2(30, -92), centre + Vector2(110, -20), centre + Vector2(110, 150),
		centre + Vector2(-110, 150), centre + Vector2(-110, -20)], CLAIR)
	toile.draw_rect(Rect2(centre + Vector2(-92, 0), Vector2(184, 132)), FOND)
	for k: int in 9:
		var part: float = fmod(temps * 0.4 + k * 0.37, 1.0)
		toile.draw_circle(centre + Vector2(-72 + k * 18 + 6.0 * sin(temps * 2.0 + k), 122.0 - part * 112.0), 3.0 + 6.0 * part, VIF)


static func _ellipse(toile: CanvasItem, centre: Vector2, rayons: Vector2, couleur: Color) -> void:
	var forme: PackedVector2Array = []
	for k: int in 40:
		forme.append(centre + Vector2.from_angle(TAU * k / 40.0) * rayons)
	toile.draw_colored_polygon(forme, couleur)


## Bonhomme de consigne, d'environ 200 points de haut : debout, assis, leve, courir, couche ou payer.
static func bonhomme(toile: CanvasItem, pose: String, centre: Vector2, temps: float, couleur: Color = CLAIR) -> void:
	var tete: Vector2 = Vector2(0, -84)
	var membres: Array[PackedVector2Array] = [[Vector2(0, -44), Vector2(0, 22)]]
	match pose:
		"assis":
			toile.draw_line(centre + Vector2(-30, -20), centre + Vector2(-30, 96), SOMBRE, 10.0)
			toile.draw_line(centre + Vector2(-30, 42), centre + Vector2(40, 42), SOMBRE, 10.0)
			membres.append_array([[Vector2(0, 22), Vector2(48, 24), Vector2(48, 92)], [Vector2(0, -30), Vector2(26, 0), Vector2(52, -6)]])
		"leve":
			var geste: float = 12.0 * sin(temps * 6.0)
			membres.append_array([[Vector2(0, -34), Vector2(-40, -60), Vector2(-52 + geste, -108)], [Vector2(0, -34), Vector2(40, -60), Vector2(52 + geste, -108)],
				[Vector2(0, 22), Vector2(-26, 94)], [Vector2(0, 22), Vector2(26, 94)]])
		"courir":
			var pas: float = sin(temps * 9.0)
			tete.x = 14.0
			membres = [[Vector2(12, -44), Vector2(0, 22)], [Vector2(0, 22), Vector2(34 * pas, 54), Vector2(34 * pas - 22, 92)],
				[Vector2(0, 22), Vector2(-34 * pas, 54), Vector2(-34 * pas - 22, 92)], [Vector2(10, -34), Vector2(-32 * pas, -10), Vector2(-32 * pas + 26, 4)],
				[Vector2(10, -34), Vector2(32 * pas, -10), Vector2(32 * pas + 26, 4)]]
		"couche":
			tete = Vector2(-92, 30)
			toile.draw_line(centre + Vector2(-124, 62), centre + Vector2(124, 62), SOMBRE, 12.0)
			membres = [[Vector2(-54, 38), Vector2(20, 38 + 2.0 * sin(temps * 2.0)), Vector2(110, 38)]]
		_:
			membres.append_array([[Vector2(0, 22), Vector2(-24, 94)], [Vector2(0, 22), Vector2(24, 94)], [Vector2(0, -34), Vector2(-34, 12)]])
			if pose == "payer":
				var main: Vector2 = Vector2(56, -24)
				membres.append([Vector2(0, -34), Vector2(26, -10), main])
				toile.draw_circle(centre + main + Vector2(34, -20 - 10.0 * absf(sin(temps * 4.0))), 22.0, ROUGE)
			else:
				membres.append([Vector2(0, -34), Vector2(34, 12)])
	for membre: PackedVector2Array in membres:
		for k: int in membre.size():
			membre[k] += centre
			toile.draw_circle(membre[k], TRAIT / 2.0, couleur)
		toile.draw_polyline(membre, couleur, TRAIT)
	toile.draw_circle(centre + tete, 27.0, couleur)


## Cercle barré, par-dessus un bonhomme.
static func interdire(toile: CanvasItem, centre: Vector2) -> void:
	toile.draw_arc(centre, 118.0, 0.0, TAU, 48, ROUGE, 12.0)
	toile.draw_line(centre + Vector2(-83, 83), centre + Vector2(83, -83), ROUGE, 12.0)


static func _etoiles(toile: CanvasItem, temps: float) -> void:
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 3
	for k: int in 70:
		var x: float = fposmod(hasard.randf() * 1072.0 - temps * hasard.randf_range(2.0, 9.0), 1072.0)
		toile.draw_rect(Rect2(Vector2(34 + x, hasard.randf_range(96.0, 470.0)).snapped(Vector2(4, 4)), Vector2(4, 4)), SOMBRE if k % 3 else CLAIR)


## Un cargo passe devant une planète. « part » : avancée du film, de 0 à 1.
static func scene_cargo(toile: CanvasItem, temps: float, part: float) -> void:
	_etoiles(toile, temps)
	var astre: Vector2 = Vector2(830, 270)
	toile.draw_circle(astre, 120.0, SOMBRE)
	toile.draw_circle(astre + Vector2(34, 18), 112.0, FOND)
	var cargo: Vector2 = Vector2(-160.0 + 1200.0 * part, 330.0 + 6.0 * sin(temps * 0.7)).round()
	toile.draw_rect(Rect2(cargo, Vector2(230, 34)), VIF)
	for k: int in 4:
		toile.draw_rect(Rect2(cargo + Vector2(16 + k * 44, -26), Vector2(36, 26)), CLAIR)
	toile.draw_rect(Rect2(cargo + Vector2(200, -44), Vector2(30, 44)), VIF)
	toile.draw_rect(Rect2(cargo + Vector2(212, -36), Vector2(12, 10)), ROUGE)
	var flamme: float = 24.0 + 8.0 * (int(temps * 12.0) % 3)
	toile.draw_rect(Rect2(cargo + Vector2(-flamme, 8), Vector2(flamme, 16)), CLAIR)


## Deux personnes flottent l'une vers l'autre devant un grand hublot.
static func scene_apesanteur(toile: CanvasItem, temps: float) -> void:
	_etoiles(toile, temps)
	var hublot: Vector2 = Vector2(690, 285)
	toile.draw_circle(hublot + Vector2(40, 40), 84.0, SOMBRE)
	toile.draw_circle(hublot + Vector2(66, 26), 80.0, FOND)
	toile.draw_arc(hublot, 176.0, 0.0, TAU, 64, VIF, 18.0)
	for k: int in 12:
		toile.draw_circle(hublot + Vector2.from_angle(TAU * k / 12.0) * 176.0, 5.0, FOND)
	for cote: float in [-1.0, 1.0]:
		var ecart: float = 230.0 - 60.0 * sin(minf(temps * 0.1, PI / 2.0))
		toile.draw_set_transform(hublot + Vector2(cote * ecart, 10.0 * sin(temps * 0.8 + cote)), cote * (0.35 + 0.12 * sin(temps * 0.5)))
		bonhomme(toile, "leve" if cote > 0.0 else "debout", Vector2.ZERO, temps * 0.12, CLAIR if cote > 0.0 else VIF)
	toile.draw_set_transform(Vector2.ZERO)


## On avance dans un couloir. Quelque chose attend au bout.
static func scene_couloir(toile: CanvasItem, temps: float, part: float) -> void:
	var fuite: Vector2 = Vector2(570, 290)
	# La lumière saute par moments.
	var lumiere: Color = VIF if sin(temps * 23.0) + sin(temps * 7.0) > -1.2 else Color(SOMBRE, 0.4)
	for coin: Vector2 in [Vector2(34, 90), Vector2(1106, 90), Vector2(1106, 490), Vector2(34, 490)]:
		toile.draw_line(fuite + (coin - fuite) * 0.06, coin, lumiere, 3.0)
	for k: int in 7:
		var taille: Vector2 = Vector2(536, 200) * 0.06 * pow(1.7, k + fmod(temps * 0.7, 1.0))
		if taille.x < 536.0:
			toile.draw_rect(Rect2(fuite - taille, taille * 2.0), lumiere, false, 2.0 + k)
	var regard: float = 3.0 + 26.0 * part * part
	if fmod(temps, 2.7) < 2.5:
		for cote: float in [-1.0, 1.0]:
			_ellipse(toile, fuite + Vector2(cote * regard * 1.9, 0), Vector2(regard, regard * 0.55), ROUGE)
