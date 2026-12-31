class_name Eclairage
extends Node
## Allume et éteint tout ce qui brille dans une pièce : lampes, tubes, écrans et enseignes.
## Les voyants des boutons et les panneaux des issues de secours restent visibles dans le noir. Les
## écrans CRT gèrent eux-mêmes leur courant. Les lampes de secours dépendent du groupe électrogène.

const CHAUDE: Color = Color(1.0, 0.55, 0.22)
const FROIDE: Color = Color(0.5, 0.75, 1.0)

var allume: bool = true

var _reglages: Dictionary
var _lampes: Array[Light3D] = []
var _secours: Array[LampeSecours] = []
## Objet lumineux -> sa matière allumée.
var _tubes: Dictionary[MeshInstance3D, Material] = {}
## Matière allumée -> la même, éteinte.
var _eteintes: Dictionary[Material, Material] = {}
## Texte lumineux -> sa couleur allumée.
var _textes: Dictionary[Label3D, Color] = {}
## Matière d'un tube -> la même, à la force et à la teinte réglées dans le panneau de test.
var _reglees: Dictionary[Material, Material] = {}
## Lampe -> [couleur, force] dans la scène.
var _origines: Dictionary[Light3D, Array] = {}
## Néons usés, dont la lumière varie.
var _neons: Array[Neon] = []
## Force réglée dans le panneau de test.
var _force: float = 1.0
var _sondes: Array[ReflectionProbe] = []
var _gresillement: float = 0.0
## Pièce vide : ses néons dorment, il ne reste que ses projecteurs et ses petites lampes. Quand on entre, ils se
## rallument l'un après l'autre en s'éloignant. Réglages : « mise_en_scene » de data/ambiance.json.
var _scene: Dictionary = Reglages.charger("res://data/ambiance.json")["mise_en_scene"]
var _plafonniers: Array[Neon] = []
## Néons encore éteints par la veille, dans l'ordre où ils se rallumeront.
var _endormis: Array[Neon] = []
var _absence: float = INF
var _suivant: float = 0.0
var _relais: AudioStreamPlayer3D
var _visible: bool = true


func _init(piece: Node, reglages: Dictionary) -> void:
	name = "Eclairage"
	_reglages = reglages
	_relever(piece)


func _relever(noeud: Node) -> void:
	if noeud is Interactif or noeud is PorteManuelle:
		return
	if noeud is LampeSecours:
		_secours.append(noeud)
		return
	if noeud is Neon:
		_plafonniers.append(noeud)
		if (noeud as Neon).est_use():
			_neons.append(noeud)
	if noeud is ReflectionProbe:
		_sondes.append(noeud)
	if noeud is Light3D:
		var lampe: Light3D = noeud
		_lampes.append(lampe)
		_origines[lampe] = [lampe.light_color, lampe.light_energy]
	elif noeud is MeshInstance3D:
		var tube: MeshInstance3D = noeud
		var matiere: StandardMaterial3D = tube.material_override as StandardMaterial3D
		if matiere != null and matiere.emission_enabled:
			_tubes[tube] = matiere
			if not _eteintes.has(matiere):
				var eteinte: StandardMaterial3D = matiere.duplicate()
				eteinte.emission_enabled = false
				eteinte.albedo_color = matiere.albedo_color * float(_reglages["reste_eteint"])
				_eteintes[matiere] = eteinte
	elif noeud is Label3D and not (noeud as Label3D).shaded:
		ajouter_texte(noeud)
	for enfant: Node in noeud.get_children():
		_relever(enfant)


## Rattache à la pièce un texte lumineux posé ailleurs, comme l'enseigne d'un passage.
func ajouter_texte(texte: Label3D) -> void:
	_textes[texte] = texte.modulate
	if not _visible:
		texte.modulate = _eteindre(texte.modulate)


## Les tubes grésillent un instant avant de s'éteindre ou de se rallumer.
func regler(alimente: bool, secours: bool, alerte: bool = false) -> void:
	for lampe: LampeSecours in _secours:
		lampe.allumee = secours
		lampe.alerte = alerte
	if alimente == allume:
		return
	allume = alimente
	_gresillement = _reglages["duree_gresillement"]


## Règle la lumière de la pièce par rapport à la scène : voir Ajustements.
func ajuster(valeurs: Dictionary) -> void:
	_force = valeurs["force"]
	for lampe: Light3D in _lampes:
		lampe.light_color = _teinter(_origines[lampe][0], valeurs["teinte"])
		lampe.light_energy = float(_origines[lampe][1]) * float(valeurs["force"])
	for tube: MeshInstance3D in _tubes:
		if not String(tube.name).begins_with("Tube"):
			continue
		var origine: StandardMaterial3D = _tubes[tube]
		if not _reglees.has(origine):
			_reglees[origine] = origine.duplicate()
		var reglee: StandardMaterial3D = _reglees[origine]
		reglee.emission = _teinter(origine.emission, valeurs["teinte"])
		reglee.emission_energy_multiplier = origine.emission_energy_multiplier * float(valeurs["force"])
		if _visible and not tube.get_parent() in _endormis:
			tube.material_override = reglee


## Quelqu'un est-il dans la pièce ? À appeler sans cesse.
func veiller(occupee: bool, delta: float) -> void:
	if not _scene["veille"]:
		return
	if not occupee:
		_absence += delta
		if _absence >= float(_scene["delai"]) and _endormis.size() < _plafonniers.size():
			_endormis = _plafonniers.duplicate()
			_appliquer_la_veille()
		return
	if _absence > 0.0 and dort():
		_ranger()
	_absence = 0.0
	if _endormis.is_empty():
		return
	_suivant -= delta
	if _suivant <= 0.0:
		var neon: Neon = _endormis.pop_front()
		_suivant = minf(_scene["pas"], float(_scene["duree"]) / _plafonniers.size())
		_appliquer_la_veille()
		if _visible and is_inside_tree():
			_claquer(neon.global_position)
		if _endormis.is_empty():
			_suivant = 0.0
			# Le métal reflète la pièce telle qu'elle est maintenant : une nouvelle image, prise une fois.
			for sonde: ReflectionProbe in _sondes:
				sonde.max_distance = 25.0 if sonde.max_distance > 25.0 else 25.01


## Le plus proche de celui qui entre d'abord.
func _ranger() -> void:
	if not is_inside_tree() or get_viewport().get_camera_3d() == null:
		return
	var ici: Vector3 = get_viewport().get_camera_3d().global_position
	_endormis.sort_custom(func(a: Neon, b: Neon) -> bool: return a.global_position.distance_to(ici) < b.global_position.distance_to(ici))


func dort() -> bool:
	return not _endormis.is_empty()


func _appliquer_la_veille() -> void:
	for neon: Neon in _plafonniers:
		_eclairer_neon(neon, _visible and neon not in _endormis)
	_regler_les_reflets()


func _eclairer_neon(neon: Neon, clair: bool) -> void:
	(neon.get_node("Lampe") as Light3D).visible = clair
	for enfant: Node in neon.get_children():
		if enfant is MeshInstance3D and _tubes.has(enfant as MeshInstance3D):
			var tube: MeshInstance3D = enfant
			tube.material_override = _reglees.get(_tubes[tube], _tubes[tube]) if clair else _eteintes[_tubes[tube]]


## Le relais du néon qui s'allume.
func _claquer(place: Vector3) -> void:
	if _relais == null:
		_relais = AudioStreamPlayer3D.new()
		_relais.stream = Sons.relais()
		_relais.volume_db = _scene["volume"]
		_relais.unit_size = 3.0
		add_child(_relais)
	_relais.global_position = place
	_relais.pitch_scale = randf_range(0.7, 0.85)
	_relais.play()


## Sans courant, le métal ne reflète plus une pièce éclairée ; en veille, il en reste la moitié.
func _regler_les_reflets() -> void:
	for sonde: ReflectionProbe in _sondes:
		sonde.intensity = float(_reglages["reste_eteint"]) * 0.3 if not _visible else (0.5 if dort() else 1.0)


func _teinter(couleur: Color, teinte: float) -> Color:
	return couleur.lerp(CHAUDE if teinte > 0.0 else FROIDE, absf(teinte))


func _process(delta: float) -> void:
	if _gresillement > 0.0:
		_gresillement -= delta
		_montrer(randf() < 0.5 if _gresillement > 0.0 else allume)
	elif _visible != allume:
		_montrer(allume)
	if _visible and _gresillement <= 0.0:
		for neon: Neon in _neons:
			neon.vivre(delta, _force)


func _montrer(clair: bool) -> void:
	if clair == _visible:
		return
	_visible = clair
	for lampe: Light3D in _lampes:
		lampe.visible = clair
	for tube: MeshInstance3D in _tubes:
		tube.material_override = _reglees.get(_tubes[tube], _tubes[tube]) if clair else _eteintes[_tubes[tube]]
	for texte: Label3D in _textes:
		texte.modulate = _textes[texte] if clair else _eteindre(_textes[texte])
	_appliquer_la_veille()


func _eteindre(couleur: Color) -> Color:
	return Color(couleur * float(_reglages["reste_eteint"]), 1.0)
