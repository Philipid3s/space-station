class_name Depot
extends RefCounted
## Où la saleté se dépose dans une pièce, de 0 à 1 : au sol, là où l'on marche et au pied des murs ; sur un mur, des
## éclaboussures près du sol, à hauteur irrégulière. Sans affichage. Chiffré dans « lavage » de data/simulation.json.

## Écart entre deux points calculés, en mètres : le reste est adouci entre eux.
const PAS: float = 0.12

var graine: int

var _regles: Dictionary
var _contour: PackedVector2Array
## Là où l'on marche : des segments, vus de dessus.
var _passages: Array[PackedVector2Array]
var _bruit: FastNoiseLite = FastNoiseLite.new()


## « nouvelle_graine » : deux pièces de même forme ne se salissent pas pareil.
func _init(regles: Dictionary, contour: PackedVector2Array, passages: Array[PackedVector2Array], nouvelle_graine: int) -> void:
	graine = nouvelle_graine
	_regles = regles
	_contour = contour
	_passages = passages
	_bruit.seed = graine
	_bruit.frequency = 0.45
	_bruit.fractal_octaves = 3


## Les chemins d'une pièce : de chaque passage au milieu, ou le tour des ascenseurs dans la colonne.
static func passages_de(definition: Dictionary) -> Array[PackedVector2Array]:
	var liste: Array[PackedVector2Array] = []
	var contour: PackedVector2Array = PlanStation.contour(definition)
	var milieu: Vector2 = Vector2.ZERO
	for coin: Vector2 in contour:
		milieu += coin / contour.size()
	var colonne: bool = definition["forme"] == PlanStation.COLONNE
	if colonne:
		for k: int in contour.size():
			liste.append(PackedVector2Array([contour[k] * 0.68, contour[(k + 1) % contour.size()] * 0.68]))
		return liste
	var raccords: Dictionary[String, Transform3D] = PlanStation.raccords(definition)
	for nom: String in raccords:
		liste.append(PackedVector2Array([Vector2(raccords[nom].origin.x, raccords[nom].origin.z), milieu]))
	return liste


## La carte d'une surface, une case par « maille ». « repere » : son coin et ses axes, dans la pièce.
func carte(repere: Transform3D, taille: Vector2, cases: Vector2i) -> Image:
	var petite: Image = Image.create_empty(maxi(2, ceili(taille.x / PAS)), maxi(2, ceili(taille.y / PAS)), false, Image.FORMAT_L8)
	var sol: bool = repere.basis.z.y > 0.7
	for x: int in petite.get_width():
		for y: int in petite.get_height():
			var p: Vector2 = Vector2((x + 0.5) / petite.get_width(), (y + 0.5) / petite.get_height()) * taille
			var ici: Vector3 = repere * Vector3(p.x, p.y, 0)
			var part: float = au_sol(Vector2(ici.x, ici.z), ici.y) if sol else au_mur(ici, p.y)
			petite.set_pixel(x, y, Color(part, part, part))
	petite.resize(cases.x, cases.y, Image.INTERPOLATE_BILINEAR)
	return petite


func au_sol(ici: Vector2, etage: float = 0.0) -> float:
	var pres: float = INF
	for chemin: PackedVector2Array in _passages:
		pres = minf(pres, ici.distance_to(Geometry2D.get_closest_point_to_segment(ici, chemin[0], chemin[1])))
	var bord: float = INF
	for k: int in _contour.size():
		bord = minf(bord, ici.distance_to(Geometry2D.get_closest_point_to_segment(ici, _contour[k], _contour[(k + 1) % _contour.size()])))
	var large: float = _regles["largeur_passage"]
	var foule: float = exp(-pres * pres / (large * large))
	var coin: float = exp(-bord / float(_regles["largeur_bord"]))
	return clampf((float(_regles["sol_vide"]) + 0.6 * foule + 0.5 * coin) * (0.35 + 1.3 * _hasard(Vector3(ici.x, etage, ici.y))), 0.0, 1.0)


func au_mur(ici: Vector3, haut: float) -> float:
	# La hauteur atteinte change le long du mur.
	var sommet: float = lerpf(_regles["mur"][0], _regles["mur"][1], _hasard(Vector3(ici.x * 1.6, ici.y - haut + 40.0, ici.z * 1.6)))
	return (1.0 - smoothstep(sommet * 0.25, sommet, haut)) * (0.55 + 0.45 * _hasard(ici * 2.0))


func _hasard(ici: Vector3) -> float:
	return clampf(_bruit.get_noise_3dv(ici) * 1.1 + 0.5, 0.0, 1.0)
