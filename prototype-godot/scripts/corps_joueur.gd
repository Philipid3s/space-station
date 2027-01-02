class_name CorpsJoueur
extends Node3D
## Le corps du joueur, en uniforme de la compagnie. Les caméras de sécurité le voient en entier ; lui-même en voit
## les bras et les jambes, jamais la tête. Il marche, s'arrête, s'assoit et grimpe comme le joueur.

## Couche de rendu que seule la caméra du joueur ignore.
const CACHE: int = 1 << 10

var personnage: Personnage

var _joueur: Joueur
var _reglages: Dictionary
var _assis: float = 0.0
var _siege: float = 0.5
var _phase: float = 0.0
## Secondes restantes du geste vers un bouton, et l'endroit touché.
var _geste: float = 0.0
var _touche: Vector3
## Ce qu'il tient à deux mains pendant un geste : les deux prises, où pointent les doigts, le milieu de l'objet.
var _prises: Array[Vector3] = []
var _tient: float = 0.0
var _mains: Array[Vector3] = [Vector3(-0.2, 0.9, 0), Vector3(0.2, 0.9, 0)]


func _init(joueur: Joueur, reglages: Dictionary) -> void:
	_joueur = joueur
	_reglages = reglages
	name = "Corps"
	top_level = true


func _ready() -> void:
	personnage = Personnage.new()
	add_child(personnage)
	personnage.tete.layers = CACHE
	personnage.bras.allonge = _reglages["allonge"]
	personnage.bras.carrure = _reglages["carrure"]
	(personnage.corps.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("travail", _reglages["travail"])


## Tend la main vers ce que le joueur vient d'actionner.
func toucher(point: Vector3) -> void:
	_touche = point
	_geste = _reglages["duree_geste"]


## Tient un objet à deux mains, à ces endroits. À appeler à chaque instant du geste.
func saisir(gauche: Vector3, droite: Vector3, doigts: Vector3, milieu: Vector3) -> void:
	_prises = [gauche, droite, doigts, milieu]
	_tient = 0.15


func _process(delta: float) -> void:
	var j: Joueur = _joueur
	var assis: bool = false
	if j.terminal != null:
		var yeux: Vector3 = j.terminal.assise.global_position
		var haut: float = yeux.y - j.global_position.y
		# Devant un écran bas, il s'assoit ; devant un écran haut, il reste debout.
		assis = haut < 1.45
		var vers: Vector3 = j.terminal.global_position - yeux
		rotation = Vector3(0, atan2(-vers.x, -vers.z), 0)
		global_position = Vector3(yeux.x, j.global_position.y, yeux.z) + global_basis.z * _reglages["recul"]
		_siege = haut - float(_reglages["yeux_assis"])
		personnage.jouer("assis" if assis else "attente")
	elif j.siege != null:
		assis = true
		rotation = Vector3(0, j.siege.global_rotation.y, 0)
		global_position = j.siege.global_position + global_basis.z * _reglages["recul"]
		_siege = 1.18 - float(_reglages["yeux_assis"])
		personnage.jouer("assis")
	else:
		rotation = j.rotation
		global_position = j.global_position + j.global_basis.z * _reglages["recul"]
		_marcher()
	_assis = move_toward(_assis, 1.0 if assis else 0.0, delta / 0.6)
	personnage.recaler(_assis, _siege)
	_placer_les_mains(delta)


func _marcher() -> void:
	var j: Joueur = _joueur
	var vitesse: Vector3 = j.velocity * Vector3(1, 0, 1)
	if j.evanoui:
		rotation.x = PI / 2.0
		personnage.jouer("attente", 0.0)
	elif j.echelle != null:
		personnage.jouer("marche", 0.8 if absf(Input.get_axis("reculer", "avancer")) > 0.1 else 0.0)
	elif vitesse.length() > 0.3:
		# À reculons, les pas aussi.
		var sens: float = -1.0 if vitesse.normalized().dot(j.global_basis.z) > 0.5 else 1.0
		personnage.jouer("marche", clampf(personnage.cadence("marche", vitesse.length()), 0.5, 2.4) * sens)
	else:
		personnage.jouer("attente")


func _placer_les_mains(delta: float) -> void:
	var j: Joueur = _joueur
	var camera: Transform3D = j.camera().global_transform
	var buts: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var forces: Array[float] = [0.0, 0.0]
	## Mains refermées sur une poignée.
	var tenues: Array[float] = [0.0, 0.0]
	_geste = maxf(0.0, _geste - delta)
	_tient = maxf(0.0, _tient - delta)
	if j.terminal != null:
		# Sur le clavier.
		_phase += delta
		for k: int in 2:
			var cote: float = -0.16 if k == 0 else 0.16
			buts[k] = to_global(Vector3(cote + 0.02 * sin(_phase * (5.0 + k)), j.terminal.assise.global_position.y - global_position.y - 0.33 + 0.012 * sin(_phase * (9.0 + k)), -0.5))
			forces[k] = 0.9
	elif _tient > 0.0:
		for k: int in 2:
			buts[k] = _prises[k]
			forces[k] = 1.0
			personnage.bras.pointes[k] = _prises[2]
			personnage.bras.dedans[k] = (_prises[3] - _prises[k]).slide(_prises[2]).normalized()
			personnage.bras.plis[k] = 1.0
			personnage.bras.index[k] = 1.0
			personnage.bras.pouces[k] = 1.0
			personnage.bras.opposes[k] = 0.0
			personnage.bras.ecarts[k] = 0.0
			tenues[k] = 1.0
	elif j.echelle != null:
		var pas: float = fposmod(j.global_position.y / 0.6, 1.0)
		for k: int in 2:
			var haut: float = absf(fposmod(pas + 0.5 * k, 1.0) - 0.5) * 2.0
			buts[k] = to_global(Vector3(-0.19 if k == 0 else 0.19, 1.45 + 0.35 * haut, -0.42))
			forces[k] = 1.0
	else:
		if j.mains.objet != "":
			for k: int in 2:
				if _empoigner(k, buts):
					forces[k] = 1.0
					tenues[k] = 1.0
		if _geste > 0.0:
			# La main libre va au bouton et revient.
			var main: int = 0 if forces[1] > 0.0 else 1
			var portee: Vector3 = _touche - camera.origin
			buts[main] = camera.origin + portee.limit_length(0.62) + camera.basis.y * -0.02
			tenues[main] = 0.0
			forces[main] = 1.0 if _geste > float(_reglages["duree_geste"]) * 0.45 else 0.0
	personnage.bras.penche = move_toward(personnage.bras.penche, 0.22 if _tient > 0.0 else 0.0, delta * 0.8)
	for k: int in 2:
		var bras: Bras = personnage.bras
		bras.serres[k] = move_toward(bras.serres[k], tenues[k], delta * 4.0)
		bras.forces[k] = move_toward(bras.forces[k], forces[k], delta * 5.0)
		if forces[k] > 0.0:
			_mains[k] = to_local(buts[k]) if bras.forces[k] < 0.1 else _mains[k].lerp(to_local(buts[k]), 1.0 - exp(-delta * 30.0))
			if bras.serres[k] > 0.95 and _tient <= 0.0:
				# La poignée est en main : plus aucun retard sur l'objet.
				_mains[k] = to_local(buts[k])
		bras.cibles[k] = to_global(_mains[k])


## Referme cette main sur la poignée de l'objet porté, d'après « prises » dans data/prototype.json. Faux si elle reste libre.
func _empoigner(k: int, buts: Array[Vector3]) -> bool:
	var prise: Dictionary = _reglages["prises"][_joueur.mains.objet].get("gauche" if k == 0 else "droite", {})
	if prise.is_empty():
		return false
	var objet: Transform3D = _joueur.porte(_joueur.mains.objet).global_transform
	# Le long de la poignée, du petit doigt vers l'index ; et de la paume vers la poignée.
	var vers_l_index: Vector3 = (objet.basis * _vecteur(prise["axe"])).normalized()
	var creux: Vector3 = (objet.basis * _vecteur(prise["paume"])).slide(vers_l_index).normalized()
	buts[k] = objet * _vecteur(prise["place"]) - creux * (float(prise["rayon"]) + float(_reglages["epaisseur_de_main"]))
	var bras: Bras = personnage.bras
	bras.pointes[k] = vers_l_index.cross(creux) if k == 0 else creux.cross(vers_l_index)
	bras.dedans[k] = creux
	bras.plis[k] = prise["pli"]
	bras.pouces[k] = prise["pouce"]
	bras.opposes[k] = prise.get("oppose", 0.0)
	bras.ecarts[k] = prise.get("ecart", 0.0)
	var tire: bool = prise.has("detente") and _joueur.appuie_sur_la_detente()
	bras.index[k] = lerpf(bras.index[k], float(prise["detente"] if tire else prise.get("index", prise["pli"])), 0.35)
	return true


static func _vecteur(valeurs: Array) -> Vector3:
	return Vector3(valeurs[0], valeurs[1], valeurs[2])
