class_name Eclairage
extends Node
## Allume et éteint tout ce qui brille dans une pièce : lampes, tubes, écrans et enseignes.
## Les voyants des boutons et les panneaux des issues de secours restent visibles dans le noir. Les
## écrans CRT gèrent eux-mêmes leur courant. Les lampes de secours dépendent du groupe électrogène.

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
		_lampes.append(noeud)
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
		tube.material_override = _tubes[tube] if clair else _eteintes[_tubes[tube]]
	for texte: Label3D in _textes:
		texte.modulate = _textes[texte] if clair else _eteindre(_textes[texte])


func _eteindre(couleur: Color) -> Color:
	return Color(couleur * float(_reglages["reste_eteint"]), 1.0)
