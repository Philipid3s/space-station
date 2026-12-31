@tool
class_name Biseau
extends PrimitiveMesh
## Une boîte dont les arêtes sont cassées : elles accrochent la lumière, comme sur un vrai coffrage de métal.
## Les faces plates gardent leur place : on peut y coller un texte ou un écran.

@export var taille: Vector3 = Vector3.ONE:
	set(valeur):
		taille = valeur
		request_update()
@export var biseau: float = 0.008:
	set(valeur):
		biseau = valeur
		request_update()

var _points: PackedVector3Array
var _normales: PackedVector3Array
var _tangentes: PackedFloat32Array
var _uv: PackedVector2Array
var _ordre: PackedInt32Array


## Largeur du biseau d'une boîte : fin, et jamais plus qu'une part de son plus petit côté.
static func largeur(cotes: Vector3) -> float:
	return minf(0.009, minf(cotes.x, minf(cotes.y, cotes.z)) * 0.22)


func _create_mesh_array() -> Array:
	_points = []
	_normales = []
	_tangentes = []
	_uv = []
	_ordre = []
	var d: Vector3 = taille / 2.0
	for axe: int in 3:
		var u: int = (axe + 1) % 3
		var v: int = (axe + 2) % 3
		for s: float in [-1.0, 1.0]:
			# La face, en retrait du biseau sur ses quatre côtés.
			var face: PackedVector3Array = []
			for coin: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p: Vector3 = Vector3.ZERO
				p[axe] = s * d[axe]
				p[u] = coin.x * (d[u] - biseau)
				p[v] = coin.y * (d[v] - biseau)
				face.append(p)
			var n: Vector3 = Vector3.ZERO
			n[axe] = s
			_facette(face, n)
			# Les arêtes suivant v, entre cette face et ses voisines des côtés u.
			for t: float in [-1.0, 1.0]:
				var arete: PackedVector3Array = []
				for bout: Array in [[0.0, -1.0], [1.0, -1.0], [1.0, 1.0], [0.0, 1.0]]:
					var p: Vector3 = Vector3.ZERO
					p[axe] = s * (d[axe] - biseau * float(bout[0]))
					p[u] = t * (d[u] - biseau * (1.0 - float(bout[0])))
					p[v] = float(bout[1]) * (d[v] - biseau)
					arete.append(p)
				var biais: Vector3 = Vector3.ZERO
				biais[axe] = s
				biais[u] = t
				_facette(arete, biais.normalized())
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var sens: Vector3 = Vector3(x, y, z)
				var dedans: Vector3 = d - Vector3.ONE * biseau
				_facette([sens * Vector3(d.x, dedans.y, dedans.z), sens * Vector3(dedans.x, d.y, dedans.z), sens * Vector3(dedans.x, dedans.y, d.z)], sens.normalized())
	var tableau: Array = []
	tableau.resize(Mesh.ARRAY_MAX)
	tableau[Mesh.ARRAY_VERTEX] = _points
	tableau[Mesh.ARRAY_NORMAL] = _normales
	tableau[Mesh.ARRAY_TANGENT] = _tangentes
	tableau[Mesh.ARRAY_TEX_UV] = _uv
	tableau[Mesh.ARRAY_INDEX] = _ordre
	return tableau


## Une facette plate, tournée vers « normale » quel que soit l'ordre des points.
func _facette(points: PackedVector3Array, normale: Vector3) -> void:
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(normale) > 0.0:
		points.reverse()
	var debut: int = _points.size()
	var travers: Vector3 = (points[1] - points[0]).normalized()
	for i: int in points.size():
		_points.append(points[i])
		_normales.append(normale)
		_tangentes.append_array([travers.x, travers.y, travers.z, 1.0])
		_uv.append([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][i])
	for i: int in range(1, points.size() - 1):
		_ordre.append_array([debut, debut + i, debut + i + 1])
