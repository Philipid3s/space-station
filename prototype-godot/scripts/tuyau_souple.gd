class_name TuyauSouple
extends MeshInstance3D
## Gros tuyau de caoutchouc annelé entre deux raccords. Il garde sa longueur : trop long, il pend et traîne au sol.

const ANNEAUX: int = 64
const COTES: int = 10

@export var rayon: float = 0.034
@export var longueur: float = 1.75
## Force avec laquelle il repart droit de chaque raccord, en mètres.
@export var raideur: float = 0.42

var _points: PackedVector3Array = []


## Tend le tuyau entre deux points, dans ce repère. « sens » : vers où il sort de chaque raccord.
func tendre(a: Vector3, sens_a: Vector3, b: Vector3, sens_b: Vector3) -> void:
	# Plus il pend, plus il est long : on cherche la bonne flèche.
	var haut: float = 0.0
	var bas: float = 3.0
	for essai: int in 14:
		var fleche: float = (haut + bas) / 2.0
		_courber(a, sens_a, b, sens_b, fleche)
		if mesure() < longueur:
			haut = fleche
		else:
			bas = fleche
	_dessiner()


func mesure() -> float:
	var total: float = 0.0
	for i: int in range(1, _points.size()):
		total += _points[i].distance_to(_points[i - 1])
	return total


func _courber(a: Vector3, sens_a: Vector3, b: Vector3, sens_b: Vector3, fleche: float) -> void:
	var p1: Vector3 = a + sens_a * raideur + Vector3.DOWN * fleche
	var p2: Vector3 = b + sens_b * raideur + Vector3.DOWN * fleche
	_points.resize(ANNEAUX + 1)
	for i: int in ANNEAUX + 1:
		var p: Vector3 = a.bezier_interpolate(p1, p2, b, float(i) / ANNEAUX)
		p.y = maxf(p.y, rayon + 0.005)
		_points[i] = p


func _dessiner() -> void:
	var sommets: PackedVector3Array = []
	var normales: PackedVector3Array = []
	var ordre: PackedInt32Array = []
	var cote: Vector3 = Vector3.FORWARD
	for i: int in ANNEAUX + 1:
		var sens: Vector3 = _points[mini(i + 1, ANNEAUX)] - _points[maxi(i - 1, 0)]
		sens = sens.normalized() if sens.length() > 0.0001 else Vector3.UP
		cote = cote.slide(sens)
		cote = cote.normalized() if cote.length() > 0.01 else sens.cross(Vector3.UP if absf(sens.y) < 0.9 else Vector3.RIGHT).normalized()
		var autre: Vector3 = sens.cross(cote)
		for k: int in COTES:
			var normale: Vector3 = cote * cos(TAU * k / COTES) + autre * sin(TAU * k / COTES)
			sommets.append(_points[i] + normale * rayon * (1.0 if i % 2 == 0 else 0.9))
			normales.append(normale)
			if i < ANNEAUX:
				var ici: int = i * COTES + k
				var apres: int = i * COTES + (k + 1) % COTES
				ordre.append_array([ici, ici + COTES, apres, apres, ici + COTES, apres + COTES])
	var tableaux: Array = []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_NORMAL] = normales
	tableaux[Mesh.ARRAY_INDEX] = ordre
	var forme: ArrayMesh = mesh as ArrayMesh
	if forme == null:
		forme = ArrayMesh.new()
		mesh = forme
	forme.clear_surfaces()
	forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
