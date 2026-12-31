class_name PlanStation
extends RefCounted
## Place les modules de la station les uns par rapport aux autres, sans rien afficher.
##
## Règles :
## - la colonne est un hexagone ; chaque niveau a six raccords, « haut_0 » à « haut_5 » pour le niveau « haut » ;
## - un raccord est au milieu d'un côté, et son axe -Z sort de la pièce ;
## - deux raccords branchés se touchent face à face, ce qui fixe la position du module ;
## - une pièce qui en chevauche une autre est refusée, et la raison va dans « erreurs ».

const COLONNE: String = "colonne"
const COTES_COLONNE: int = 6
## Surface commune tolérée entre deux pièces qui se touchent, en m² (arrondis de calcul).
const TOLERANCE: float = 0.05

var gabarit: Dictionary = {}
var definitions: Dictionary = {}
## Identifiant de pièce -> définition du module.
var pieces: Dictionary[String, Dictionary] = {}
## Identifiant de pièce -> position et orientation dans la station.
var poses: Dictionary[String, Transform3D] = {}
## « pièce/raccord » -> identifiant de la pièce branchée dessus.
var branchements: Dictionary[String, String] = {}
## Identifiant de pièce -> niveau de la colonne dont elle dépend. La colonne, sur tous les niveaux, n'y est pas.
var niveaux: Dictionary[String, String] = {}
## Identifiant de pièce -> type de module, et nom affiché.
var types: Dictionary[String, String] = {COLONNE: COLONNE}
var noms: Dictionary[String, String] = {}
## Identifiant de pièce -> arêtes de ses meubles, deux points par arête, relevées par Maquette.
var meubles: Dictionary[String, PackedVector3Array] = {}
var erreurs: PackedStringArray = []


func _init(modules: Dictionary, station: Dictionary) -> void:
	gabarit = modules.get("gabarit", {})
	definitions = modules.get("modules", {})
	var colonne: Dictionary = modules["colonne"].duplicate()
	colonne["forme"] = COLONNE
	pieces[COLONNE] = colonne
	poses[COLONNE] = Transform3D.IDENTITY
	noms[COLONNE] = colonne["nom"]
	for piece: Dictionary in station.get("pieces", []):
		var probleme: String = brancher(piece)
		if probleme != "":
			erreurs.append("%s : %s" % [piece.get("id", "?"), probleme])


static func depuis_fichiers() -> PlanStation:
	return PlanStation.new(
		Reglages.charger("res://data/modules.json"), Reglages.charger("res://data/station.json"))


## Chaque pièce de data/station.json, colonne comprise -> son type de module.
static func types_livres() -> Dictionary[String, String]:
	var types: Dictionary[String, String] = {COLONNE: COLONNE}
	for piece: Dictionary in Reglages.charger("res://data/station.json")["pieces"]:
		types[piece["id"]] = piece["module"]
	return types


## Branche une pièce, sous le « nom » et le « numero » donnés ou ceux de son module. Renvoie un texte vide
## si tout va bien, sinon la raison du refus.
func brancher(piece: Dictionary) -> String:
	var essai: Dictionary = essayer(piece)
	if essai["probleme"] != "":
		return essai["probleme"]
	var id: String = piece["id"]
	var hote: String = piece["sur"]
	var raccord: String = piece["raccord"]
	pieces[id] = definitions[piece["module"]].duplicate()
	for detail: String in ["nom", "numero"]:
		if piece.has(detail):
			pieces[id][detail] = piece[detail]
	types[id] = piece["module"]
	noms[id] = pieces[id]["nom"]
	poses[id] = essai["pose"]
	branchements[_cle(hote, raccord)] = id
	branchements[_cle(id, piece.get("orientation", "entree"))] = hote
	niveaux[id] = raccord.get_slice("_", 0) if hote == COLONNE else niveaux[hote]
	return ""


## Regarde si une pièce irait là, sans la poser : « probleme », vide si elle tient, « pose », et « contour »
## vu de dessus. Les deux derniers manquent si la demande n'a pas de sens.
func essayer(piece: Dictionary) -> Dictionary:
	var id: String = piece.get("id", "")
	var hote: String = piece.get("sur", "")
	var raccord: String = piece.get("raccord", "")
	var orientation: String = piece.get("orientation", "entree")
	if id == "" or pieces.has(id):
		return {"probleme": "identifiant vide ou déjà pris"}
	if not definitions.has(piece.get("module", "")):
		return {"probleme": "module inconnu"}
	if not pieces.has(hote):
		return {"probleme": "pièce d'accueil absente : %s" % hote}
	var raccords_hote: Dictionary[String, Transform3D] = raccords(pieces[hote])
	if not raccords_hote.has(raccord):
		return {"probleme": "raccord absent sur %s : %s" % [hote, raccord]}
	if branchements.has(_cle(hote, raccord)):
		return {"probleme": "raccord déjà occupé : %s" % _cle(hote, raccord)}
	var definition: Dictionary = definitions[piece["module"]]
	var raccords_module: Dictionary[String, Transform3D] = raccords(definition)
	if not raccords_module.has(orientation):
		return {"probleme": "orientation inconnue : %s" % orientation}

	var demi_tour: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var pose: Transform3D = (poses[hote] * raccords_hote[raccord] * demi_tour
			* raccords_module[orientation].affine_inverse()).orthonormalized()
	var probleme: String = ""
	for autre: String in pieces:
		if probleme == "" and _se_chevauchent(definition, pose, pieces[autre], poses[autre]):
			probleme = "chevauche %s" % autre
	return {"probleme": probleme, "pose": pose, "contour": _contour_pose(definition, pose)}


## Contour d'une pièce posée, vu de dessus, en mètres dans la station.
func contour_pose(id: String) -> PackedVector2Array:
	return _contour_pose(pieces[id], poses[id])


## Numéro peint suivant : les modules achetés continuent la série de ceux de départ.
func prochain_numero() -> String:
	var dernier: int = 0
	for id: String in pieces:
		var numero: String = pieces[id].get("numero", "")
		if numero.is_valid_int():
			dernier = maxi(dernier, numero.to_int())
	return "%02d" % (dernier + 1)


## Numéro affiché de l'étage d'une pièce : 0 pour le plus bas.
func numero_niveau(id: String) -> int:
	return (pieces[COLONNE]["niveaux"] as Dictionary).keys().find(niveaux[id])


func est_libre(piece: String, raccord: String) -> bool:
	return not branchements.has(_cle(piece, raccord))


## Indique si un point de la station (en mètres) est à l'intérieur d'une pièce, et laquelle.
func piece_au_point(point: Vector3) -> String:
	for id: String in pieces:
		var local: Vector3 = poses[id].affine_inverse() * point
		var hauteurs: Vector2 = _hauteurs(pieces[id], Transform3D.IDENTITY)
		if local.y < hauteurs.x - 0.1 or local.y > hauteurs.y:
			continue
		if Geometry2D.is_point_in_polygon(Vector2(local.x, local.z), contour(pieces[id])):
			return id
	return ""


## Contour au sol, vu de dessus : x vers la droite, y pour l'axe Z. L'entrée est à l'origine
## et le module s'étend vers -Z.
static func contour(definition: Dictionary) -> PackedVector2Array:
	var points: PackedVector2Array = []
	match definition["forme"]:
		COLONNE:
			# Le côté k va du point k au point k + 1 ; le côté 0 regarde -Z.
			var rayon: float = definition["apotheme"] / cos(PI / COTES_COLONNE)
			for k: int in COTES_COLONNE:
				points.append(Vector2(0, -rayon).rotated((k - 0.5) * TAU / COTES_COLONNE))
		"eventail":
			var demi: float = definition["largeur_entree"] / 2.0
			var angle: float = deg_to_rad(definition["demi_angle"])
			var recul: float = demi / tan(angle)
			var centre: Vector2 = Vector2(0, recul)
			points.append(Vector2(-demi, 0))
			for k: int in 4:
				var a: float = lerpf(-angle, angle, k / 3.0)
				points.append(centre + Vector2(0, -(recul + definition["profondeur"])).rotated(a))
			points.append(Vector2(demi, 0))
		"eventail_droit":
			# S'ouvre comme un éventail sur « evasement » mètres, puis continue tout droit.
			var bord: float = definition["largeur_entree"] / 2.0
			var fin: float = definition["evasement"]
			var large: float = bord + fin * tan(deg_to_rad(definition["demi_angle"]))
			var fond: float = definition["profondeur"]
			points = [Vector2(-bord, 0), Vector2(-large, -fin), Vector2(-large, -fond),
				Vector2(large, -fond), Vector2(large, -fin), Vector2(bord, 0)]
		"rectangle":
			var l: float = definition["largeur"] / 2.0
			var p: float = definition["longueur"]
			points = [Vector2(-l, 0), Vector2(-l, -p), Vector2(l, -p), Vector2(l, 0)]
	return points


## Là où l'on peut marcher : le contour, moins la « doublure » des couloirs, ces parois techniques posées devant les murs
## de gauche et de droite.
static func interieur(definition: Dictionary) -> PackedVector2Array:
	if not definition.has("doublure"):
		return contour(definition)
	var reduit: Dictionary = definition.duplicate()
	reduit["largeur"] = float(definition["largeur"]) - 2.0 * float(definition["doublure"])
	return contour(reduit)


## Nom du raccord -> numéro du côté du contour qui le porte.
static func cotes_raccords(definition: Dictionary) -> Dictionary[String, int]:
	var cotes: Dictionary[String, int] = {}
	if definition["forme"] == COLONNE:
		for niveau: String in definition["niveaux"]:
			for k: int in COTES_COLONNE:
				cotes["%s_%d" % [niveau, k]] = k
		return cotes
	var connus: Dictionary = {"entree": 5, "gauche": 0, "fond": 2, "droite": 4}
	if definition["forme"] == "rectangle":
		connus = {"entree": 3, "gauche": 0, "fond": 1, "droite": 2}
	for nom: String in definition["raccords"]:
		cotes[nom] = connus[nom]
	return cotes


## Nom du raccord -> sa position dans la pièce, l'axe -Z vers l'extérieur.
static func raccords(definition: Dictionary) -> Dictionary[String, Transform3D]:
	var resultat: Dictionary[String, Transform3D] = {}
	var points: PackedVector2Array = contour(definition)
	var cotes: Dictionary[String, int] = cotes_raccords(definition)
	for nom: String in cotes:
		var a: Vector2 = points[cotes[nom]]
		var b: Vector2 = points[(cotes[nom] + 1) % points.size()]
		var milieu: Vector2 = (a + b) / 2.0
		var sortie: Vector2 = (b - a).normalized().rotated(-PI / 2.0)
		var y: float = 0.0
		if definition["forme"] == COLONNE:
			y = definition["niveaux"][nom.get_slice("_", 0)]
		resultat[nom] = Transform3D(
			Basis.looking_at(Vector3(sortie.x, 0, sortie.y)), Vector3(milieu.x, y, milieu.y))
	return resultat


func _se_chevauchent(def_a: Dictionary, pose_a: Transform3D, def_b: Dictionary, pose_b: Transform3D) -> bool:
	var ha: Vector2 = _hauteurs(def_a, pose_a)
	var hb: Vector2 = _hauteurs(def_b, pose_b)
	if ha.y <= hb.x or hb.y <= ha.x:
		return false
	var surface: float = 0.0
	for commun: PackedVector2Array in Geometry2D.intersect_polygons(
			_contour_pose(def_a, pose_a), _contour_pose(def_b, pose_b)):
		surface += _aire(commun)
	return surface > TOLERANCE


func _hauteurs(definition: Dictionary, pose: Transform3D) -> Vector2:
	var bas: float = pose.origin.y
	var haut: float = bas + gabarit["hauteur"]
	if definition["forme"] == COLONNE:
		haut += definition["niveaux"].values().max()
	return Vector2(bas, haut)


static func _contour_pose(definition: Dictionary, pose: Transform3D) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for p: Vector2 in contour(definition):
		var monde: Vector3 = pose * Vector3(p.x, 0, p.y)
		points.append(Vector2(monde.x, monde.z))
	return points


static func _aire(points: PackedVector2Array) -> float:
	var somme: float = 0.0
	for i: int in points.size():
		somme += points[i].cross(points[(i + 1) % points.size()])
	return absf(somme) / 2.0


static func _cle(piece: String, raccord: String) -> String:
	return "%s/%s" % [piece, raccord]
