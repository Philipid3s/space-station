class_name Crasse
extends RefCounted
## Saleté d'une pièce, sans affichage : une image où chaque case de quelques centimètres se souvient de quand le
## jet l'a lavée. Expliqué dans tests/simulation.md, chiffré dans « lavage » de data/simulation.json.
##
## « niveau » monte avec le temps, le même pour toute la pièce. Laver une case y note le niveau du moment ; elle est
## sale de ce qui s'est ajouté depuis, de 0 à 1. Rien à recalculer case par case quand le temps passe. Une deuxième
## image, qui ne change pas, dit où la saleté se dépose : voir Depot. Une troisième découpe la pièce en petites zones
## d'un mètre environ : chacune se salit à son tour, une fois par unité de niveau, et reste propre le reste du temps.

## Un octet de l'image vaut de 0 à 3 : c'est l'échelle de « niveau ».
const PAR_UNITE: float = 85.0
const LARGEUR_IMAGE: int = 512
## Le jet ne traverse pas les cloisons : il ne lave un pan que s'il touche devant, à cette épaisseur près.
const DERRIERE: float = 0.05
## Dépôt, sur 255, sous lequel la saleté ne se voit pas.
const DEPOT_MIN: int = 30


## Une surface plane de la pièce, dans son repère, et sa place dans l'image.
class Pan extends RefCounted:
	var nom: String
	var repere: Transform3D
	var inverse: Transform3D
	var taille: Vector2
	var place: Vector2i
	var cases: Vector2i
	## Cases que le joueur peut atteindre, une tous les « pas_mesure ».
	var temoins: Array[Vector2i] = []
	## Les mêmes, là où presque rien ne se dépose : elles ne comptent que souillées par le blob.
	var rares: Array[Vector2i] = []


## Nom affiché.
var nom: String
var niveau: float = 0.0
var pans: Array[Pan] = []
## L'image, une case par octet.
var octets: PackedByteArray = []
## Où la saleté se dépose, de 0 à 255 par case.
var depots: PackedByteArray = []
## Quand la zone de chaque case se salit, de 0 à 255 pour une unité de niveau.
var zones: PackedByteArray = []
## La gelée laissée par le blob, de 0 à 255 par case. Elle s'ajoute au reste et ne dépend pas du temps.
var restes: PackedByteArray = []
var dimensions: Vector2i
## Vrai si l'image a changé depuis le dernier affichage.
var change: bool = true
## Le même, pour la gelée.
var restes_changent: bool = true
## Vrai tant qu'il reste de la gelée à laver.
var souillee: bool = false
## Gelée enlevée au dernier passage du jet, en cases.
var gelee: float = 0.0
## Pans que le jet a touchés depuis la dernière mesure.
var touches: Array[int] = []

var _regles: Dictionary
var _maille: float
var _heures: float
## Part d'unité de niveau que met une zone à passer de propre à sale.
var _montee: float = 1.0
var _bruit: FastNoiseLite = FastNoiseLite.new()


## « heures » : temps pour passer de propre à complètement sale.
func _init(regles: Dictionary, nouveau_nom: String, depart: float, heures: float) -> void:
	_regles = regles
	_maille = regles["maille"]
	nom = nouveau_nom
	niveau = depart
	_heures = heures
	_bruit.frequency = 2.2


## À appeler une fois, avec toutes les surfaces de la pièce : nom, coin et axes, taille en mètres. Sans « depot », la
## saleté se dépose partout.
func etaler(noms: PackedStringArray, reperes: Array[Transform3D], tailles: Array[Vector2], depot: Depot = null) -> void:
	var ordre: Array = range(reperes.size())
	ordre.sort_custom(func(a: int, b: int) -> bool: return tailles[a].y > tailles[b].y)
	pans.resize(reperes.size())
	var large: int = LARGEUR_IMAGE
	for taille: Vector2 in tailles:
		large = maxi(large, ceili(taille.x / _maille) + 2)
	var coin: Vector2i = Vector2i.ONE
	var rangee: int = 0
	for i: int in ordre:
		var pan: Pan = Pan.new()
		pan.nom = noms[i]
		pan.repere = reperes[i]
		pan.inverse = reperes[i].affine_inverse()
		pan.taille = tailles[i]
		pan.cases = Vector2i((tailles[i] / _maille).ceil())
		if coin.x + pan.cases.x + 1 > large:
			coin = Vector2i(1, coin.y + rangee + 1)
			rangee = 0
		pan.place = coin
		coin.x += pan.cases.x + 1
		rangee = maxi(rangee, pan.cases.y)
		pans[i] = pan
	dimensions = Vector2i(large, coin.y + rangee + 1)
	octets.resize(dimensions.x * dimensions.y)
	restes.resize(octets.size())
	restes.fill(0)
	zones.resize(octets.size())
	zones.fill(0)
	if depot == null:
		depots.resize(octets.size())
		depots.fill(255)
		return
	var carte: Image = Image.create_empty(dimensions.x, dimensions.y, false, Image.FORMAT_L8)
	for pan: Pan in pans:
		carte.blit_rect(depot.carte(pan.repere, pan.taille, pan.cases), Rect2i(Vector2i.ZERO, pan.cases), pan.place)
	depots = carte.get_data()
	_decouper(depot.graine)


## Donne à chaque zone son tour. Les taches partent de leur milieu et s'étendent, avec des bords irréguliers.
func _decouper(graine: int) -> void:
	_montee = _regles["zones"]["montee"]
	var tours: FastNoiseLite = FastNoiseLite.new()
	tours.noise_type = FastNoiseLite.TYPE_CELLULAR
	tours.seed = graine
	tours.frequency = 1.0 / float(_regles["zones"]["taille"])
	tours.fractal_type = FastNoiseLite.FRACTAL_NONE
	tours.domain_warp_enabled = true
	tours.domain_warp_amplitude = 0.35
	tours.domain_warp_frequency = 1.3
	var milieux: FastNoiseLite = tours.duplicate()
	tours.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	milieux.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	# Une valeur pour quatre cases suffit.
	for pan: Pan in pans:
		for y: int in range(0, pan.cases.y, 2):
			for x: int in range(0, pan.cases.x, 2):
				var point: Vector3 = pan.repere * (Vector3(x + 1, y + 1, 0) * _maille)
				var tour: float = tours.get_noise_3dv(point) * 0.5 + 0.5 + clampf(milieux.get_noise_3dv(point) + 1.0, 0.0, 1.0) * 0.5 * _montee
				var octet: int = floori(fposmod(tour, 1.0) * 255.0)
				for voisin: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
					if x + voisin.x < pan.cases.x and y + voisin.y < pan.cases.y:
						zones[_indice(pan, x + voisin.x, y + voisin.y)] = octet


## Le temps passe, en heures de la station.
func avancer(heures: float) -> void:
	niveau += heures / _heures
	if niveau >= 2.98:
		_reculer()


## Tout redescend d'une unité, pour que l'image ne déborde pas et que chaque zone garde son tour. Une case jamais
## lavée reste tout à fait sale.
func _reculer() -> void:
	var cran: int = roundi(PAR_UNITE)
	niveau -= 1.0
	for i: int in octets.size():
		octets[i] = maxi(0, octets[i] - cran)
	change = true


## Saleté à cet endroit d'un pan, en mètres depuis son coin.
func sale(pan: int, point: Vector2) -> float:
	return _visible(_indice(pans[pan], floori(point.x / _maille), floori(point.y / _maille)))


func _indice(pan: Pan, x: int, y: int) -> int:
	return (pan.place.y + y) * dimensions.x + pan.place.x + x


func _sale(indice: int) -> float:
	return clampf(_cumul(niveau, indice) - _cumul(octets[indice] / PAR_UNITE, indice), 0.0, 1.0)


## Saleté tombée sur cette case quand la pièce atteint ce niveau : elle arrive au tour de sa zone, puis plus rien.
func _cumul(a_ce_niveau: float, indice: int) -> float:
	var depuis: float = a_ce_niveau - zones[indice] / 255.0
	return floorf(depuis) + minf(1.0, (depuis - floorf(depuis)) / _montee)


## Retient qu'il reste « apres » de saleté sur cette case.
func _noter(indice: int, apres: float) -> void:
	var quand: float = niveau
	if apres > 0.0:
		var cumul: float = _cumul(niveau, indice) - apres
		quand = minf(niveau, zones[indice] / 255.0 + floorf(cumul) + (cumul - floorf(cumul)) * _montee)
	octets[indice] = clampi(ceili(quand * PAR_UNITE), octets[indice], 255)


func _visible(indice: int) -> float:
	return maxf(_sale(indice) * depots[indice], restes[indice]) / 255.0


## Le jet est passé d'un point à l'autre, dans le repère de la pièce. Il lave tout ce qui est à moins de « rayon »,
## même de l'autre côté d'un angle. « force » : la saleté retirée au centre. Renvoie les mètres carrés décrassés.
func laver(de: Vector3, vers: Vector3, rayon: float, force: float) -> float:
	var total: float = 0.0
	gelee = 0.0
	for k: int in pans.size():
		var pan: Pan = pans[k]
		var a: Vector3 = pan.inverse * de
		var b: Vector3 = pan.inverse * vers
		if b.z >= rayon or b.z < -DERRIERE:
			continue
		# La surface coupe la tache du jet : plus elle en est loin, plus la trace est petite.
		var trace: float = sqrt(rayon * rayon - b.z * b.z)
		if absf(a.z - b.z) > rayon:
			a = b
		var enleve: float = _laver_pan(pan, Vector2(a.x, a.y) / _maille, Vector2(b.x, b.y) / _maille, trace / _maille, force)
		if enleve > 0.0:
			total += enleve
			change = true
			if k not in touches:
				touches.append(k)
	return total * _maille * _maille


func _laver_pan(pan: Pan, a: Vector2, b: Vector2, rayon: float, force: float) -> float:
	var zone: Rect2 = Rect2(a, Vector2.ZERO).expand(b).grow(rayon)
	var total: float = 0.0
	for y: int in range(maxi(0, floori(zone.position.y)), mini(pan.cases.y, ceili(zone.end.y))):
		for x: int in range(maxi(0, floori(zone.position.x)), mini(pan.cases.x, ceili(zone.end.x))):
			var i: int = _indice(pan, x, y)
			var avant: float = _sale(i)
			if avant <= 0.0 and restes[i] == 0:
				continue
			var centre: Vector2 = Vector2(x + 0.5, y + 0.5)
			var loin: float = centre.distance_to(Geometry2D.get_closest_point_to_segment(centre, a, b)) / rayon
			if loin >= 1.0:
				continue
			# Franc presque jusqu'au bord, pour une trace nette.
			var prise: float = force * minf(1.0, (1.0 - loin) * 4.0)
			var apres: float = maxf(0.0, avant - prise)
			_noter(i, apres)
			var parti: float = (avant - apres) * depots[i] / 255.0
			if restes[i] > 0:
				# La gelée s'accroche : il faut insister.
				var reste: int = maxi(0, restes[i] - ceili(255.0 * prise / float(_regles["restes"]["resistance"])))
				var decolle: float = (restes[i] - reste) / 255.0
				restes[i] = reste
				restes_changent = true
				gelee += decolle
				parti = maxf(parti, decolle)
			total += parti
	return total


## Le blob a éclaté ici : une flaque aux bords déchiquetés, sur tout ce qui est à moins de « rayon ».
func souiller(point: Vector3, rayon: float) -> void:
	for pan: Pan in pans:
		var ici: Vector3 = pan.inverse * point
		if ici.z >= rayon or ici.z < -DERRIERE:
			continue
		var trace: float = sqrt(rayon * rayon - ici.z * ici.z)
		var zone: Rect2 = Rect2(Vector2(ici.x, ici.y) / _maille, Vector2.ZERO).grow(trace / _maille)
		for y: int in range(maxi(0, floori(zone.position.y)), mini(pan.cases.y, ceili(zone.end.y))):
			for x: int in range(maxi(0, floori(zone.position.x)), mini(pan.cases.x, ceili(zone.end.x))):
				var centre: Vector2 = Vector2(x + 0.5, y + 0.5) * _maille
				var hasard: float = _bruit.get_noise_3dv(pan.repere * Vector3(centre.x, centre.y, 0))
				var dedans: float = 0.4 + 0.6 * clampf(hasard * 1.3 + 0.5, 0.0, 1.0) - centre.distance_to(Vector2(ici.x, ici.y)) / trace
				if dedans > 0.0:
					var i: int = _indice(pan, x, y)
					restes[i] = maxi(restes[i], roundi(lerpf(110.0, 255.0, minf(1.0, dedans * 5.0))))
	souillee = true
	restes_changent = true


## Enlève toute la gelée, sans laver le reste. Pour les essais.
func essuyer() -> void:
	restes.fill(0)
	souillee = false
	restes_changent = true


## Vrai s'il reste de la gelée là où le joueur peut l'atteindre.
func gelee_a_laver() -> bool:
	for pan: Pan in pans:
		for t: Vector2i in pan.temoins + pan.rares:
			if restes[_indice(pan, t.x, t.y)] > DEPOT_MIN:
				return true
	return false


## Lave une surface entière.
func finir(pan: int) -> void:
	var lave: int = clampi(ceili(niveau * PAR_UNITE), 0, 255)
	var p: Pan = pans[pan]
	for y: int in p.cases.y:
		for x: int in p.cases.x:
			octets[_indice(p, x, y)] = lave
			restes[_indice(p, x, y)] = 0
	change = true
	restes_changent = true


## Salit toute la pièce, à ce niveau. Pour les essais.
func salir(part: float) -> void:
	octets.fill(0)
	niveau = part
	change = true


# --- Propreté ---

## Retient ce que le joueur peut laver sur une surface : ce qui est derrière un meuble ne compte pas. « atteint »
## reçoit un point de la surface, dans la pièce, et sa normale. Là où presque rien ne se dépose, il n'y a rien à laver.
func relever(pan: int, atteint: Callable) -> void:
	var p: Pan = pans[pan]
	var pas: float = _regles["pas_mesure"]
	p.temoins.clear()
	p.rares.clear()
	for x: int in ceili(p.taille.x / pas):
		for y: int in ceili(p.taille.y / pas):
			var point: Vector2 = (Vector2(x, y) + Vector2.ONE * 0.5) * pas
			var case: Vector2i = Vector2i((point / _maille).floor())
			if case.x < p.cases.x and case.y < p.cases.y and atteint.call(p.repere * Vector3(point.x, point.y, 0), p.repere.basis.z):
				(p.temoins if depots[_indice(p, case.x, case.y)] > DEPOT_MIN else p.rares).append(case)


## Part propre d'une surface, de 0 à 1. Seul compte ce que le joueur peut atteindre ; 1 s'il n'atteint rien.
func proprete_du_pan(pan: int) -> float:
	var p: Pan = pans[pan]
	var total: float = 0.0
	var au_plus: float = 0.0
	for t: Vector2i in p.temoins + p.rares:
		var i: int = _indice(p, t.x, t.y)
		if depots[i] > DEPOT_MIN or restes[i] > 0:
			total += maxf(_sale(i) * depots[i], restes[i])
			au_plus += maxi(depots[i], restes[i])
	return 1.0 - total / maxf(1.0, au_plus)


## Part propre de la pièce, de 0 à 1.
func proprete() -> float:
	var total: float = 0.0
	var nombre: int = 0
	for k: int in pans.size():
		total += proprete_du_pan(k) * pans[k].temoins.size()
		nombre += pans[k].temoins.size()
	return total / nombre if nombre > 0 else 1.0 - clampf(niveau, 0.0, 1.0)


## Les surfaces que le jet vient de finir : le peu qui reste part tout seul, pour ne pas chercher la dernière tache.
## À appeler de temps en temps.
func surfaces_finies() -> Array[int]:
	var finies: Array[int] = []
	for k: int in touches:
		if not pans[k].temoins.is_empty() and proprete_du_pan(k) >= float(_regles["fini"]):
			finir(k)
			finies.append(k)
	touches.clear()
	return finies
