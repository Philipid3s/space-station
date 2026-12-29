class_name EcranIdentite
extends EcranPoste
## Image de l'écran du portail : la fiche d'identité de la personne qui se présente, son portrait balayé
## ligne par ligne, son pouls, et les deux choix du joueur. Ne fait que dessiner.

const GEANT: int = 55
const TAMPON: int = 66
## Largeur d'une lettre, pour un corps de 11 points.
const LETTRE: float = 6.0
const PHOTO: Rect2 = Rect2(40, 88, 368, 464)
## Points du portrait, agrandis quatre fois.
const POINTS: Vector2i = Vector2i(92, 116)
const FICHE: float = 456.0
const DROITE: float = 1006.0
## Secondes pour dévoiler le portrait, et lettres écrites par seconde.
const BALAYAGE: float = 1.4
const FRAPPE: float = 38.0

var _portrait: TextureRect
var _studio: SubViewport
var _trouble: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	# Derrière le dessin de l'écran, pour que le tampon passe devant le portrait.
	var fond: ColorRect = ColorRect.new()
	fond.color = FOND
	fond.size = size
	fond.show_behind_parent = true
	add_child(fond)
	# Calculé à sa vraie taille, puis agrandi : l'image est la même, pour seize fois moins de calculs.
	_studio = SubViewport.new()
	_studio.size = POINTS
	_studio.disable_3d = true
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	var modele: ColorRect = ColorRect.new()
	modele.size = POINTS
	_trouble.shader = load("res://shaders/portrait.gdshader")
	_trouble.set_shader_parameter("points", Vector2(POINTS))
	modele.material = _trouble
	_studio.add_child(modele)
	_portrait = TextureRect.new()
	_portrait.texture = _studio.get_texture()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.position = PHOTO.position
	_portrait.size = PHOTO.size
	_portrait.show_behind_parent = true
	add_child(_portrait)


func periode() -> float:
	return 0.08


func _draw() -> void:
	if logique == null or _portrait == null:
		return
	var pupitre: PupitreVisiteurs = logique
	var personne: Visiteur = pupitre.visiteur()
	_portrait.visible = personne != null
	for x: float in range(40, int(size.x), 40):
		draw_line(Vector2(x, 66), Vector2(x, size.y - 40), Color(SOMBRE, 0.07), 1.0)
	for y: float in range(80, int(size.y) - 40, 40):
		draw_line(Vector2(34, y), Vector2(DROITE, y), Color(SOMBRE, 0.07), 1.0)
	_bandeau(pupitre)
	_mire()
	if personne == null:
		_attente(pupitre)
	else:
		_fiche(pupitre, personne)
		_choix(pupitre)
	_ecrire(34, size.y - 14, aide if assis else "En veille", PETIT, SOMBRE)
	_ecrire(34, size.y - 14, "PORTAIL " + ("OUVERT" if pupitre.portail.ouvert else "VERROUILLÉ"), PETIT,
		CLAIR if pupitre.portail.ouvert else SOMBRE, DROITE - 34, HORIZONTAL_ALIGNMENT_RIGHT)


func _bandeau(pupitre: PupitreVisiteurs) -> void:
	draw_rect(Rect2(34, 20, DROITE - 34, 42), CHOISI)
	_ecrire(48, 50, pupitre.systeme()[0], PETIT, FOND)
	_ecrire(34, 52, pupitre.titre(), GRAND, FOND, DROITE - 34, HORIZONTAL_ALIGNMENT_CENTER)
	_ecrire(34, 50, pupitre.systeme()[1], PETIT, FOND, DROITE - 48, HORIZONTAL_ALIGNMENT_RIGHT)


## Coins et graduations autour du portrait.
func _mire() -> void:
	for coin: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var place: Vector2 = PHOTO.position + PHOTO.size * coin + (coin * 2.0 - Vector2.ONE) * 6.0
		var sens: Vector2 = Vector2.ONE - coin * 2.0
		draw_line(place, place + Vector2(sens.x * 40, 0), CLAIR, 3.0)
		draw_line(place, place + Vector2(0, sens.y * 40), CLAIR, 3.0)
	for k: int in range(1, 24):
		var long: float = 14.0 if k % 4 == 0 else 6.0
		draw_line(Vector2(PHOTO.end.x + 6, PHOTO.position.y + k * PHOTO.size.y / 24.0),
			Vector2(PHOTO.end.x + 6 + long, PHOTO.position.y + k * PHOTO.size.y / 24.0), SOMBRE, 2.0)


func _fiche(pupitre: PupitreVisiteurs, personne: Visiteur) -> void:
	var temps: float = pupitre.depuis
	for reglage: String in personne.visage:
		_trouble.set_shader_parameter(reglage, personne.visage[reglage])
	_trouble.set_shader_parameter("devoile", temps / BALAYAGE)
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	_trouble.set_shader_parameter("lacet", 0.62 * sin(temps * 0.55 + 0.45))
	_code_barres(Rect2(PHOTO.position.x, 572, PHOTO.size.x, 34), personne.matricule)
	_ecrire(PHOTO.position.x, 632, personne.matricule, PETIT, CLAIR, PHOTO.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_ecrire(FICHE, 102, "SUJET", PETIT, SOMBRE)
	_ecrire(FICHE, 154, _tape(personne.nom.to_upper(), temps), GEANT, CLAIR)
	_ecrire(FICHE, 192, _tape(personne.prenom, temps - 0.2), GRAND, CLAIR)
	draw_line(Vector2(FICHE, 208), Vector2(DROITE, 208), CLAIR, 3.0)
	var moitie: float = FICHE + (DROITE - FICHE) / 2.0
	var rubriques: Array[Array] = [
		[FICHE, 0, "ORIGINE", personne.origine], [moitie, 0, "ÂGE", "%d ans" % personne.age],
		[FICHE, 1, "PROFESSION", personne.profession], [moitie, 1, "VAISSEAU", pupitre.arrimage.vaisseau],
		[FICHE, 2, "TAILLE", "%d cm" % personne.taille], [moitie, 2, "SANG", personne.sang],
		[FICHE, 3, "MOTIF DE LA VISITE", personne.motif], [FICHE, 4, "CASIER", personne.casier]]
	for i: int in rubriques.size():
		var y: float = 234.0 + int(rubriques[i][1]) * 62.0
		var grave: bool = rubriques[i][2] == "CASIER" and personne.signale()
		_ecrire(rubriques[i][0], y, rubriques[i][2], PETIT, SOMBRE)
		if grave and temps > BALAYAGE:
			draw_rect(Rect2(FICHE - 8, y + 5, DROITE - FICHE + 8, 34), ROUGE, false, 3.0)
		_ecrire(rubriques[i][0], y + 32, _tape(rubriques[i][3], temps - 0.3 - i * 0.12), GRAND,
			ROUGE if grave else CLAIR)
	_pouls(Rect2(FICHE, 546, DROITE - FICHE, 86), personne.pouls, temps)
	if pupitre.juge != null:
		_tamponner(pupitre.accorde)


## Le texte s'écrit lettre par lettre.
func _tape(texte: String, temps: float) -> String:
	return texte.left(maxi(0, int(temps * FRAPPE)))


func _code_barres(place: Rect2, matricule: String) -> void:
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = hash(matricule)
	var x: float = place.position.x
	while x < place.end.x - 8.0:
		var trait_large: float = 2.0 * hasard.randi_range(1, 4)
		draw_rect(Rect2(x, place.position.y, trait_large, place.size.y), CHOISI)
		x += trait_large + 2.0 * hasard.randi_range(1, 3)


## Tracé du cœur, qui défile comme sur un moniteur.
func _pouls(place: Rect2, battements: int, temps: float) -> void:
	draw_rect(place, SOMBRE, false, 2.0)
	_ecrire(place.position.x + 12, place.position.y + 26, "POULS", PETIT, SOMBRE)
	_ecrire(place.position.x + 12, place.position.y + 66, "%d" % battements, GRAND, CLAIR)
	var points: PackedVector2Array = []
	var debut: float = place.position.x + 96.0
	var largeur: float = place.end.x - 10.0 - debut
	for k: int in 111:
		var part: float = k / 110.0
		var phase: float = fmod((temps + part * 3.0) * battements / 60.0, 1.0)
		var haut: float = 0.12 * exp(-pow((phase - 0.2) / 0.05, 2.0)) - 0.2 * exp(-pow((phase - 0.36) / 0.02, 2.0)) \
			+ exp(-pow((phase - 0.41) / 0.022, 2.0)) - 0.3 * exp(-pow((phase - 0.47) / 0.025, 2.0)) \
			+ 0.22 * exp(-pow((phase - 0.68) / 0.06, 2.0))
		points.append(Vector2(debut + part * largeur, place.position.y + 58.0 - haut * 46.0))
	draw_polyline(points, CLAIR, 3.0)


func _tamponner(accorde: bool) -> void:
	var texte: String = "ACCORDÉ" if accorde else "REFUSÉ"
	var couleur: Color = CLAIR if accorde else ROUGE
	var largeur: float = texte.length() * LETTRE * TAMPON / 11.0 + 36.0
	draw_set_transform(PHOTO.get_center() + Vector2(0, 90), deg_to_rad(-11.0))
	draw_rect(Rect2(-largeur / 2.0, -46, largeur, 92), FOND)
	draw_rect(Rect2(-largeur / 2.0, -46, largeur, 92), couleur, false, 6.0)
	_ecrire(-largeur / 2.0, 24, texte, TAMPON, couleur, largeur, HORIZONTAL_ALIGNMENT_CENTER)
	draw_set_transform(Vector2.ZERO)


## Les deux choix, côte à côte. Pendant le passage, la décision les remplace.
func _choix(pupitre: PupitreVisiteurs) -> void:
	var lignes: Array[Dictionary] = pupitre.lignes()
	if lignes.is_empty():
		var couleur: Color = CLAIR if pupitre.accorde else ROUGE
		draw_rect(Rect2(34, 650, DROITE - 34, 74), couleur, false, 3.0)
		_ecrire(34, 698, pupitre.message, GRAND, couleur, DROITE - 34, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var largeur: float = (DROITE - 34 - 24) / 2.0
	for i: int in lignes.size():
		var bouton: Rect2 = Rect2(34 + i * (largeur + 24), 650, largeur, 74)
		var couleur: Color = CHOISI if i == 0 else ROUGE
		var choisi: bool = assis and i == pupitre.rang()
		draw_rect(bouton, couleur, choisi, -1.0 if choisi else 3.0)
		_ecrire(bouton.position.x, 702, "> %s <" % lignes[i]["titre"] if choisi else lignes[i]["titre"], 44,
			FOND if choisi else couleur, largeur, HORIZONTAL_ALIGNMENT_CENTER)


## Personne au portail : une mire de veille.
func _attente(pupitre: PupitreVisiteurs) -> void:
	var centre: Vector2 = PHOTO.get_center()
	for rayon: float in [50.0, 100.0, 150.0]:
		draw_arc(centre, rayon, 0.0, TAU, 48, SOMBRE, 2.0)
	draw_line(centre - Vector2(170, 0), centre + Vector2(170, 0), SOMBRE, 2.0)
	draw_line(centre - Vector2(0, 200), centre + Vector2(0, 200), SOMBRE, 2.0)
	draw_line(centre, centre + Vector2.from_angle(pupitre.depuis * 1.5) * 150.0, CLAIR, 3.0)
	_ecrire(FICHE, 250, "AUCUN", GEANT, CLAIR)
	_ecrire(FICHE, 310, "VISITEUR", GEANT, CLAIR)
	draw_line(Vector2(FICHE, 336), Vector2(DROITE, 336), CLAIR, 3.0)
	match pupitre.arrimage.etat:
		Arrimage.Etat.APPEL:
			_ecrire(FICHE, 386, "Un vaisseau appelle :", GRAND, ROUGE)
			_ecrire(FICHE, 426, "répondez au bureau.", GRAND, ROUGE)
		Arrimage.Etat.A_QUAI:
			_ecrire(FICHE, 386, "%s à quai," % pupitre.arrimage.vaisseau, GRAND, SOMBRE)
			_ecrire(FICHE, 426, "contrôle terminé.", GRAND, SOMBRE)
		_:
			_ecrire(FICHE, 386, "Quai libre.", GRAND, SOMBRE)
