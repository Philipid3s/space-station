class_name Bras
extends SkeletonModifier3D
## Amène les mains d'un personnage à un endroit précis, par-dessus ses animations : prendre un plat, le porter,
## le manger. L'épaule et le coude suivent.

## Où va chaque main (0 gauche, 1 droite), dans le monde, et avec quelle force, de 0 à 1.
var cibles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var forces: Array[float] = [0.0, 0.0]
## Ce qu'on amène au but : 0 la paume, 1 le bout des doigts.
var bouts: Array[float] = [0.0, 0.0]
## Buste penché en avant, en radians.
var penche: float = 0.0
## Où sont les paumes une fois tout calculé, dans le squelette.
var paumes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

var _os: Array[PackedInt32Array] = []
var _dos: Array[int] = []
var _bas: Vector3
var _cote: Vector3
var _arriere: Vector3


## « repere » : du squelette au modèle, qui est en mètres et regarde vers +Z.
func preparer(squelette: Skeleton3D, repere: Basis) -> void:
	for cote: String in ["L", "R"]:
		_os.append(PackedInt32Array([squelette.find_bone("Bip01 %s UpperArm" % cote), squelette.find_bone("Bip01 %s Forearm" % cote),
			squelette.find_bone("Bip01 %s Hand" % cote), squelette.find_bone("Bip01 %s Finger2" % cote),
			squelette.find_bone("Bip01 %s Finger21" % cote), squelette.find_bone("Bip01 %s Finger22" % cote)]))
	_dos.assign([squelette.find_bone("Bip01 Spine1"), squelette.find_bone("Bip01 Spine2")])
	var inverse: Basis = repere.inverse()
	_bas = (inverse * Vector3.DOWN).normalized()
	_cote = (inverse * Vector3.RIGHT).normalized()
	_arriere = (inverse * Vector3.FORWARD).normalized()


func _process_modification_with_delta(_delta: float) -> void:
	var squelette: Skeleton3D = get_skeleton()
	if squelette == null:
		return
	if absf(penche) > 0.005:
		for os: int in _dos:
			var pose: Transform3D = squelette.get_bone_global_pose(os)
			pose.basis = Basis(_cote, penche / _dos.size()) * pose.basis
			squelette.set_bone_global_pose(os, pose)
	for k: int in 2:
		if forces[k] > 0.01:
			_tendre(squelette, k)
		paumes[k] = squelette.get_bone_global_pose(_os[k][2]).origin.lerp(squelette.get_bone_global_pose(_os[k][3]).origin, 0.8)


func _tendre(squelette: Skeleton3D, k: int) -> void:
	var os: PackedInt32Array = _os[k]
	var bras: Transform3D = squelette.get_bone_global_pose(os[0])
	var avant_bras: Transform3D = squelette.get_bone_global_pose(os[1])
	# C'est la paume qui arrive au but, pas le poignet.
	var paume: Vector3 = _bout(squelette, k)
	var a: float = bras.origin.distance_to(avant_bras.origin)
	var b: float = avant_bras.origin.distance_to(paume)
	var but: Vector3 = paume.lerp(squelette.global_transform.affine_inverse() * cibles[k], forces[k])
	var vers: Vector3 = but - bras.origin
	var loin: float = clampf(vers.length(), absf(a - b) + 0.5, (a + b) * 0.995)
	vers = vers.normalized()
	# Le coude tombe vers le bas, un peu en dehors.
	var pli: Vector3 = _bas + _cote * (0.45 if k == 0 else -0.45) + _arriere * 0.35
	pli = (pli - vers * pli.dot(vers)).normalized()
	var cosinus: float = clampf((a * a + loin * loin - b * b) / (2.0 * a * loin), -1.0, 1.0)
	var coude: Vector3 = bras.origin + vers * a * cosinus + pli * a * sqrt(1.0 - cosinus * cosinus)
	bras.basis = _amener(avant_bras.origin - bras.origin, coude - bras.origin) * bras.basis
	squelette.set_bone_global_pose(os[0], bras)
	avant_bras = squelette.get_bone_global_pose(os[1])
	paume = _bout(squelette, k)
	avant_bras.basis = _amener(paume - avant_bras.origin, bras.origin + vers * loin - avant_bras.origin) * avant_bras.basis
	squelette.set_bone_global_pose(os[1], avant_bras)


func _bout(squelette: Skeleton3D, k: int) -> Vector3:
	var os: PackedInt32Array = _os[k]
	var paume: Vector3 = squelette.get_bone_global_pose(os[2]).origin.lerp(squelette.get_bone_global_pose(os[3]).origin, 0.8)
	var doigt: Vector3 = squelette.get_bone_global_pose(os[5]).origin
	return paume.lerp(doigt + (doigt - squelette.get_bone_global_pose(os[4]).origin) * 0.7, bouts[k])


static func _amener(de: Vector3, vers: Vector3) -> Basis:
	var u: Vector3 = de.normalized()
	var v: Vector3 = vers.normalized()
	var axe: Vector3 = u.cross(v)
	if axe.length() < 0.0001:
		return Basis.IDENTITY
	return Basis(axe.normalized(), u.angle_to(v))
