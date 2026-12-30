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
var _gresillement: float = 0.0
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
		if _visible:
			tube.material_override = reglee


func _teinter(couleur: Color, teinte: float) -> Color:
	return couleur.lerp(CHAUDE if teinte > 0.0 else FROIDE, absf(teinte))


func _process(delta: float) -> void:
	if _gresillement > 0.0:
		_gresillement -= delta
		_montrer(randf() < 0.5 if _gresillement > 0.0 else allume)
	elif _visible != allume:
		_montrer(allume)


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


func _eteindre(couleur: Color) -> Color:
	return Color(couleur * float(_reglages["reste_eteint"]), 1.0)
