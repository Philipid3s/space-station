class_name Bras
extends SkeletonModifier3D
## Amène les mains d'un personnage à un endroit précis, par-dessus ses animations : prendre un plat, le porter,
## le manger. L'épaule et le coude suivent.

## Pli des trois phalanges d'une main qui serre un gobelet, en radians.
const PLI: Array[float] = [0.55, 0.75, 0.45]
const PLI_DU_POUCE: Array[float] = [0.35, 0.3, 0.25]

## Où va chaque main (0 gauche, 1 droite), dans le monde, et avec quelle force, de 0 à 1.
var cibles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var forces: Array[float] = [0.0, 0.0]
## Ce qu'on amène au but : 0 la paume, 1 le bout des doigts.
var bouts: Array[float] = [0.0, 0.0]
## Main refermée sur un objet, de 0 à 1 : vers où pointent les doigts, et de quel côté est l'objet, dans le monde.
var serres: Array[float] = [0.0, 0.0]
var pointes: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]
var dedans: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT]
## Pli des doigts, de l'index seul (il reste droit sur une détente) et du pouce : 1 pour un gobelet, 2 pour une poignée fine.
var plis: Array[float] = [1.0, 1.0]
var index: Array[float] = [1.0, 1.0]
var pouces: Array[float] = [1.0, 1.0]
## Le pouce passe par-dessus la poignée, vers les autres doigts : 0 non, 1 tout à fait.
var opposes: Array[float] = [0.0, 0.0]
## Doigts écartés, en radians entre deux voisins.
var ecarts: Array[float] = [0.0, 0.0]
## De combien l'épaule peut avancer, en mètres, quand le bras est trop court.
var allonge: float = 0.0
## Mains plus fortes que celles du modèle : 1 pour les garder telles quelles.
var carrure: float = 1.0
## Buste penché en avant, en radians.
var penche: float = 0.0
## Où sont les paumes une fois tout calculé, dans le squelette.
var paumes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

var _os: Array[PackedInt32Array] = []
## Pour chaque main, ses cinq doigts, pouce d'abord, trois os chacun.
var _doigts: Array[Array] = []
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
		var main: Array = []
		for doigt: int in 5:
			main.append(["", "1", "2"].map(func(bout: String) -> int: return squelette.find_bone("Bip01 %s Finger%d%s" % [cote, doigt, bout])))
		_doigts.append(main)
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
		if carrure != 1.0:
			var main: Transform3D = squelette.get_bone_global_pose(_os[k][2])
			main.basis = main.basis.scaled_local(Vector3.ONE * carrure)
			squelette.set_bone_global_pose(_os[k][2], main)
		if forces[k] > 0.01:
			var but: Vector3 = _bout(squelette, k).lerp(squelette.global_transform.affine_inverse() * cibles[k], forces[k])
			_tendre(squelette, k, but)
			if serres[k] > 0.01:
				# Tourner le poignet déplace la paume : on la ramène au but à chaque fois.
				for tour: int in 2:
					_orienter(squelette, k)
					_tendre(squelette, k, but)
				_refermer(squelette, k)
		paumes[k] = squelette.get_bone_global_pose(_os[k][2]).origin.lerp(squelette.get_bone_global_pose(_os[k][3]).origin, 0.8)


## Tourne la main pour que sa paume soit contre l'objet.
func _orienter(squelette: Skeleton3D, k: int) -> void:
	var main: Transform3D = squelette.get_bone_global_pose(_os[k][2])
	var droit: Basis = squelette.global_transform.basis.orthonormalized().inverse()
	var voulu: Basis = _reperer(droit * pointes[k], droit * dedans[k])
	var tourne: Quaternion = (voulu * _reperer(_vers_les_doigts(squelette, k), _creux(squelette, k)).inverse()).get_rotation_quaternion()
	main.basis = Basis(Quaternion.IDENTITY.slerp(tourne, serres[k])) * main.basis
	squelette.set_bone_global_pose(_os[k][2], main)


## Plie les doigts autour de l'objet.
func _refermer(squelette: Skeleton3D, k: int) -> void:
	var creux: Vector3 = _creux(squelette, k)
	var travers: Vector3 = squelette.get_bone_global_pose(_doigts[k][1][0]).origin - squelette.get_bone_global_pose(_doigts[k][4][0]).origin
	for doigt: int in range(1, 5):
		if ecarts[k] > 0.0:
			var racine: Transform3D = squelette.get_bone_global_pose(_doigts[k][doigt][0])
			racine.basis = Basis(_vers_les_doigts(squelette, k).cross(travers).normalized(), (2.5 - doigt) * ecarts[k] * serres[k]) * racine.basis
			squelette.set_bone_global_pose(_doigts[k][doigt][0], racine)
	for doigt: int in 5:
		for os: int in 3:
			var pose: Transform3D = squelette.get_bone_global_pose(_doigts[k][doigt][os])
			var bout: int = _doigts[k][doigt][mini(os + 1, 2)]
			var vers: Vector3 = _vers_les_doigts(squelette, k) if doigt > 0 or (os == 2 and opposes[k] == 0.0) \
				else (squelette.get_bone_global_pose(bout).origin - pose.origin if os < 2 else pose.origin - squelette.get_bone_global_pose(_doigts[k][0][1]).origin)
			var axe: Vector3 = vers.cross(creux if doigt > 0 else creux.lerp(_vers_les_doigts(squelette, k), opposes[k]))
			if axe.length() < 0.0001:
				continue
			var pli: float = PLI_DU_POUCE[os] * pouces[k] if doigt == 0 else PLI[os] * (index[k] if doigt == 1 else plis[k])
			pose.basis = Basis(axe.normalized(), pli * serres[k]) * pose.basis
			squelette.set_bone_global_pose(_doigts[k][doigt][os], pose)


func _vers_les_doigts(squelette: Skeleton3D, k: int) -> Vector3:
	return (squelette.get_bone_global_pose(_os[k][3]).origin - squelette.get_bone_global_pose(_os[k][2]).origin).normalized()


## Du dos de la main vers la paume.
func _creux(squelette: Skeleton3D, k: int) -> Vector3:
	var travers: Vector3 = squelette.get_bone_global_pose(_doigts[k][1][0]).origin - squelette.get_bone_global_pose(_doigts[k][4][0]).origin
	return travers.cross(_vers_les_doigts(squelette, k)).normalized() * (-1.0 if k == 0 else 1.0)


static func _reperer(doigts: Vector3, creux: Vector3) -> Basis:
	var x: Vector3 = doigts.normalized()
	var y: Vector3 = (creux - x * creux.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _tendre(squelette: Skeleton3D, k: int, but: Vector3) -> void:
	var os: PackedInt32Array = _os[k]
	var bras: Transform3D = squelette.get_bone_global_pose(os[0])
	var avant_bras: Transform3D = squelette.get_bone_global_pose(os[1])
	# C'est la paume qui arrive au but, pas le poignet.
	var paume: Vector3 = _bout(squelette, k)
	var a: float = bras.origin.distance_to(avant_bras.origin)
	var b: float = avant_bras.origin.distance_to(paume)
	var vers: Vector3 = but - bras.origin
	var manque: float = vers.length() - (a + b) * 0.94
	if manque > 0.0 and allonge > 0.0:
		bras.origin += vers.normalized() * minf(manque, allonge / squelette.global_basis.get_scale().x)
		squelette.set_bone_global_pose(os[0], bras)
		avant_bras = squelette.get_bone_global_pose(os[1])
		paume = _bout(squelette, k)
		vers = but - bras.origin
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
