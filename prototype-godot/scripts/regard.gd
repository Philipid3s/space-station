class_name Regard
extends SkeletonModifier3D
## Vie du visage, ajoutée par-dessus les animations : la tête et les yeux suivent quelqu'un, les paupières
## clignent, la mâchoire bouge quand la personne parle. Réglages dans data/personnages.json, « vie ».

## Point regardé, dans le monde ; INF pour regarder devant soi.
var cible: Vector3 = Vector3.INF
## Ouverture de la bouche, de 0 à 1.
var parole: float = 0.0
## Paupières fermées, de 0 à 1, en plus des clignements.
var sommeil: float = 0.0

## Milieu des lèvres une fois tout calculé, dans le squelette.
var levres: Vector3 = Vector3.ZERO

var _regles: Dictionary
var _angles: Vector2 = Vector2.ZERO
var _attente: float = 1.0
var _cligne: float = 0.0
var _tete: int = -1
var _cou: int = -1
var _machoire: int = -1
var _yeux: Array[int] = []
var _bouche: Array[int] = []
var _paupieres: Dictionary[int, float] = {}
## Directions du modèle vues du squelette : côté gauche, haut, avant. « _metre » : longueur d'un mètre.
var _cote: Vector3 = Vector3.RIGHT
var _haut: Vector3 = Vector3.UP
var _avant: Vector3 = Vector3.BACK
var _metre: float = 1.0


func _init(regles: Dictionary = {}) -> void:
	_regles = regles


## « repere » : du squelette au modèle, qui est en mètres et regarde vers +Z.
func preparer(squelette: Skeleton3D, repere: Basis) -> void:
	var inverse: Basis = repere.inverse()
	_metre = (inverse * Vector3.UP).length()
	_cote = (inverse * Vector3.RIGHT).normalized()
	_haut = (inverse * Vector3.UP).normalized()
	_avant = (inverse * Vector3.BACK).normalized()
	_tete = squelette.find_bone("Bip01 Head")
	_cou = squelette.find_bone("Bip01 Neck")
	_machoire = squelette.find_bone("Bip01 MJaw")
	_yeux.assign([squelette.find_bone("Bip01 LEye"), squelette.find_bone("Bip01 REye")])
	_bouche.assign([squelette.find_bone("Bip01 MUpperLip"), squelette.find_bone("Bip01 MBottomLip")])
	for cote: String in ["L", "R"]:
		_paupieres[squelette.find_bone("Bip01 %sEyeBlinkTop" % cote)] = -0.0095
		_paupieres[squelette.find_bone("Bip01 %sEyeBlinkBottom" % cote)] = 0.0015


## Fait avancer le clignement et le regard. « delta » en secondes.
func avancer(delta: float) -> void:
	_attente -= delta
	if _attente <= 0.0:
		_attente = randf_range(_regles["cligne"][0], _regles["cligne"][1])
		_cligne = 1.0
	_cligne = maxf(0.0, _cligne - delta / float(_regles["duree_cligne"]))
	var voulu: Vector2 = Vector2.ZERO
	var squelette: Skeleton3D = get_skeleton()
	if squelette != null and cible.is_finite():
		var tete: Vector3 = squelette.global_transform * squelette.get_bone_global_pose(_tete).origin
		var vers: Vector3 = squelette.global_transform.basis.orthonormalized().inverse() * (cible - tete)
		vers = Vector3(vers.dot(_cote), vers.dot(_haut), vers.dot(_avant))
		var lacet: float = atan2(vers.x, vers.z)
		# Dans le dos : on ne se dévisse pas la tête.
		if absf(lacet) < deg_to_rad(float(_regles["lacet"]) + 35.0):
			voulu = Vector2(clampf(lacet, -deg_to_rad(_regles["lacet"]), deg_to_rad(_regles["lacet"])),
				clampf(atan2(vers.y, Vector2(vers.x, vers.z).length()), -deg_to_rad(_regles["tangage"]), deg_to_rad(_regles["tangage"])))
	_angles = _angles.lerp(voulu, 1.0 - exp(-delta * float(_regles["vitesse_regard"])))


func _process_modification_with_delta(_delta: float) -> void:
	var squelette: Skeleton3D = get_skeleton()
	if squelette == null or _tete < 0:
		return
	_tourner(squelette, _cou, 0.35)
	_tourner(squelette, _tete, 0.45)
	for oeil: int in _yeux:
		_tourner(squelette, oeil, 0.35)
	# De combien la tête a tourné depuis la pose de repos.
	var tourne: Basis = squelette.get_bone_global_pose(_tete).basis.orthonormalized() \
		* squelette.get_bone_global_rest(_tete).basis.orthonormalized().inverse()
	var ferme: float = maxf(sin(minf(_cligne, 1.0) * PI), sommeil)
	if ferme > 0.01:
		for os: int in _paupieres:
			var pose: Transform3D = squelette.get_bone_global_pose(os)
			pose.origin += tourne * _haut * _paupieres[os] * ferme * _metre
			squelette.set_bone_global_pose(os, pose)
	if parole > 0.01:
		var pose: Transform3D = squelette.get_bone_global_pose(_machoire)
		pose.basis = Basis((tourne * _cote).normalized(), 0.16 * parole) * pose.basis
		squelette.set_bone_global_pose(_machoire, pose)
	levres = (squelette.get_bone_global_pose(_bouche[0]).origin + squelette.get_bone_global_pose(_bouche[1]).origin) / 2.0


func _tourner(squelette: Skeleton3D, os: int, part: float) -> void:
	if os < 0 or _angles.length() < 0.001:
		return
	var pose: Transform3D = squelette.get_bone_global_pose(os)
	var tour: Basis = Basis(_haut, _angles.x * part) * Basis(_cote, -_angles.y * part)
	pose.basis = tour * pose.basis
	squelette.set_bone_global_pose(os, pose)
