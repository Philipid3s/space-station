class_name ImageSalle
extends Control
## Image de Canal K-M : la séquence en cours sous un bandeau d'en-tête, et les dépêches qui défilent en
## bas. Ne fait que dessiner ; le programme vient de Chaine.

const CLAIR: Color = EcranPoste.CLAIR
const VIF: Color = EcranPoste.CHOISI
const SOMBRE: Color = EcranPoste.SOMBRE
const FOND: Color = EcranPoste.FOND
const ROUGE: Color = EcranPoste.ROUGE
## Tailles de texte, multiples de 11 comme la police.
const PETIT: int = 33
const MOYEN: int = 44
const GRAND: int = 55
const SLOGAN: int = 66
## Zone de la séquence, entre l'en-tête et les dépêches.
const CORPS: Rect2 = Rect2(34, 90, 1072, 478)
const PHOTO: Rect2 = Rect2(40, 97, 368, 464)
## Colonne de droite, à côté d'un portrait ou d'un emblème.
const TEXTE: Rect2 = Rect2(448, 97, 652, 464)
## Largeur du texte sous un dessin de consigne.
const LARGEUR_ETAPE: float = 316.0
## Vitesse du bandeau, en points par seconde, et durée de la neige entre deux séquences.
const DEFILE: float = 120.0
const NEIGE: float = 0.3
const NOMS: Dictionary[String, String] = {"indicatif": "Votre chaîne", "station": "Votre station", "journal": "Le journal",
	"affiche": "Le mot du jour", "publicite": "Achetez", "consigne": "Votre sécurité",
	"client": "Nos clients", "classement": "Classement", "horoscope": "Horoscope orbital", "meteo": "Météo des anneaux", "cours": "Les marchés", "cinema": "Ciné-club",
	"flash": "Information"}

var chaine: Chaine

var _portrait: PortraitPoints
var _presentateurs: Dictionary[String, Apparence] = {}
var _depeches: String = ""
var _decalage: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	var fond: ColorRect = ColorRect.new()
	fond.color = FOND
	fond.size = size
	fond.show_behind_parent = true
	add_child(fond)
	_portrait = PortraitPoints.new(PHOTO)
	add_child(_portrait)


## Fait défiler le bandeau. Un nouveau texte s'ajoute avant que la fin du précédent n'apparaisse.
func avancer(delta: float) -> void:
	_decalage += delta * DEFILE
	if _largeur(_depeches, MOYEN) - _decalage < CORPS.size.x:
		# Toutes les lettres ont la même largeur : celles qui sont sorties s'en vont.
		var lettre: float = _largeur("M", MOYEN)
		var sorties: int = mini(floori(_decalage / lettre), _depeches.length())
		_depeches = _depeches.substr(sorties) + chaine.bandeau()
		_decalage -= sorties * lettre


func _draw() -> void:
	if chaine == null or _portrait == null:
		return
	_portrait.visible = chaine.genre in ["journal", "client"]
	var temps: float = chaine.temps
	match chaine.genre:
		"indicatif":
			_indicatif(temps)
		"station":
			_station()
		"journal":
			_journal(temps)
		"affiche":
			_affiche(temps)
		"publicite":
			_publicite(temps)
		"consigne":
			_consigne(temps)
		"client":
			_client(temps)
		"classement":
			_classement(temps)
		"horoscope":
			_horoscope(temps)
		"meteo":
			_meteo(temps)
		"cours":
			_cours(temps)
		"cinema":
			_cinema(temps)
		"flash":
			_flash(temps)
	if temps < NEIGE:
		_neiger()
	_entete()
	_defiler()


func _entete() -> void:
	draw_rect(Rect2(0, 0, size.x, 80), FOND)
	draw_rect(Rect2(34, 24, 1072, 50), VIF)
	_ecrire(Vector2(50, 60), "CANAL K-M", PETIT, FOND)
	_ecrire(Vector2(34, 60), NOMS[chaine.genre], PETIT, FOND, 1072, HORIZONTAL_ALIGNMENT_CENTER)
	_ecrire(Vector2(34, 60), chaine.date(), PETIT, FOND, 1056, HORIZONTAL_ALIGNMENT_RIGHT)


func _defiler() -> void:
	draw_rect(Rect2(0, 574, size.x, size.y - 574), FOND)
	draw_rect(Rect2(34, 580, 1072, 56), VIF, false, 3.0)
	_ecrire(Vector2(46 - snappedf(_decalage, 4.0), 624), _depeches, MOYEN, CLAIR, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
	# Le texte sort sous les bords.
	draw_rect(Rect2(0, 574, 34, 70), FOND)
	draw_rect(Rect2(1107, 574, size.x - 1107, 70), FOND)


## Le logo se dessine, puis le nom.
func _indicatif(temps: float) -> void:
	_rayonner(CORPS.get_center() - Vector2(0, 60), temps)
	LogoCompagnie.dessiner(self, CORPS.get_center() - Vector2(0, 70), 1.9, temps / 1.6)
	_ecrire(Vector2(34, 500), "KESSLER-MORIYAMA".left(int(temps * 14.0)), SLOGAN, CLAIR, 1072, HORIZONTAL_ALIGNMENT_CENTER)
	if temps > 1.8:
		_ecrire(Vector2(34, 548), "vous nourrit, vous loge, vous regarde", PETIT, SOMBRE, 1072, HORIZONTAL_ALIGNMENT_CENTER)


## Le menu et ses prix, le vaisseau à quai et l'air.
func _station() -> void:
	_ecrire(Vector2(60, 146), "Au menu", MOYEN, SOMBRE)
	var y: float = 214.0
	for plat: Dictionary in chaine.menu():
		var reste: int = plat["reste"]
		_ecrire(Vector2(60, y), plat["nom"], GRAND, CLAIR)
		_ecrire(Vector2(60, y), "%d cr" % int(plat["prix"]), GRAND, CLAIR, 660, HORIZONTAL_ALIGNMENT_RIGHT)
		_ecrire(Vector2(60, y), "reste %d" % reste if reste > 0 else "ÉPUISÉ", GRAND,
			VIF if reste > 0 else ROUGE, 1020, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 74.0
	draw_line(Vector2(60, 330), Vector2(1080, 330), CLAIR, 3.0)
	_ecrire(Vector2(60, 386), "À quai", MOYEN, SOMBRE)
	_ecrire(Vector2(60, 442), chaine.quai(), GRAND, CLAIR)
	_ecrire(Vector2(60, 530), chaine.air(), MOYEN, VIF)


## Le même visage à chaque journal.
func _presentateur() -> Apparence:
	var nom: String = chaine.presentateur["nom"]
	if not _presentateurs.has(nom):
		_presentateurs[nom] = Apparence.decrite(Reglages.charger(Apparence.FICHIER), chaine.presentateur["apparence"])
	return _presentateurs[nom]


func _journal(temps: float) -> void:
	# La bouche suit les mots tant que le texte s'écrit.
	var ecrit: int = int((temps - 0.8) * 22.0)
	var parle: bool = ecrit > 0 and ecrit < tr(chaine.contenu["texte"]).length()
	_portrait.montrer(_presentateur(), temps / 0.7, 0.18 * sin(temps * 0.9) - 0.1,
		absf(sin(temps * 9.0) * sin(temps * 3.7)) if parle else 0.0)
	draw_rect(PHOTO.grow(4.0), VIF, false, 3.0)
	draw_rect(Rect2(PHOTO.position.x, PHOTO.end.y - 50, PHOTO.size.x, 50), VIF)
	_ecrire(Vector2(PHOTO.position.x, PHOTO.end.y - 14), chaine.presentateur["nom"], PETIT, FOND, PHOTO.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if fmod(temps, 1.0) < 0.6:
		draw_rect(Rect2(TEXTE.position.x, 108, 24, 24), ROUGE)
	_ecrire(Vector2(TEXTE.position.x + 38, 132), "EN DIRECT", PETIT, ROUGE)
	var bas: float = _paragraphe(Vector2(TEXTE.position.x, 158), chaine.contenu["titre"], GRAND, CLAIR, TEXTE.size.x)
	draw_line(Vector2(TEXTE.position.x, bas + 8), Vector2(TEXTE.end.x, bas + 8), CLAIR, 3.0)
	_paragraphe(Vector2(TEXTE.position.x, bas + 26), chaine.contenu["texte"], MOYEN, VIF, TEXTE.size.x, ecrit)


## Affiche de propagande : un emblème devant des rayons, et un slogan.
func _affiche(temps: float) -> void:
	var centre: Vector2 = Vector2(256, 330)
	_rayonner(centre, temps)
	DessinsSalle.dessiner(self, chaine.contenu["embleme"], centre, temps)
	var slogan: String = tr(chaine.contenu["slogan"])
	var haut: float = EcranPoste.POLICE.get_multiline_string_size(slogan, HORIZONTAL_ALIGNMENT_LEFT, TEXTE.size.x - 50, SLOGAN).y
	_paragraphe(Vector2(500, 300 - haut / 2.0), slogan, SLOGAN, CLAIR, TEXTE.size.x - 50, int(temps * 20.0))
	if temps > 1.8:
		draw_rect(Rect2(490, 486, 616, 52), FOND)
		_ecrire(Vector2(500, 524), chaine.contenu["signature"], PETIT, ROUGE)


## Publicité : le produit, son argument, son prix, et ce qu'on lit trop tard.
func _publicite(temps: float) -> void:
	var produit: Dictionary = chaine.contenu
	var centre: Vector2 = Vector2(250, 300)
	_rayonner(centre, -temps * 2.0)
	DessinsSalle.dessiner(self, produit["objet"], centre, temps)
	var bas: float = _paragraphe(Vector2(500, 110), produit["nom"], GRAND, CLAIR, 600)
	_paragraphe(Vector2(500, bas + 14), produit["texte"], MOYEN, VIF, 600, int((temps - 0.5) * 26.0))
	if temps > 2.6:
		var large: float = _largeur(tr(produit["prix"]), MOYEN) + 40.0
		draw_rect(Rect2(500, 440, large, 62), ROUGE if fmod(temps, 1.0) < 0.75 else CLAIR)
		_ecrire(Vector2(520, 487), produit["prix"], MOYEN, FOND)
	if temps > 5.0:
		draw_rect(Rect2(34, 520, 1072, 48), FOND)
		_ecrire(Vector2(34, 554), "* " + String(produit["mention"]), PETIT, SOMBRE, 1072, HORIZONTAL_ALIGNMENT_CENTER)


## Consigne de sécurité en trois dessins, qui apparaissent l'un après l'autre.
func _consigne(temps: float) -> void:
	_ecrire(Vector2(34, 136), chaine.contenu["titre"], MOYEN, CLAIR, 1072, HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in 3:
		if temps < 0.6 + i * 2.2:
			return
		var etape: Dictionary = chaine.contenu["etapes"][i]
		var case: Rect2 = Rect2(44 + i * 356, 160, 340, 400)
		draw_rect(case, SOMBRE, false, 3.0)
		draw_rect(Rect2(case.position, Vector2(46, 46)), VIF)
		_ecrire(case.position + Vector2(14, 34), str(i + 1), PETIT, FOND)
		var centre: Vector2 = Vector2(case.get_center().x, 294)
		DessinsSalle.bonhomme(self, etape["pose"], centre, temps)
		if etape.get("interdit", false):
			DessinsSalle.interdire(self, centre)
		_paragraphe(Vector2(case.position.x + 14, 424), etape["texte"], PETIT, CLAIR, LARGEUR_ETAPE)


## La dernière personne admise, ou un avis de recherche.
func _client(temps: float) -> void:
	var personne: Visiteur = chaine.contenu["visiteur"]
	var recherche: bool = chaine.contenu["prime"] != ""
	var couleur: Color = ROUGE if recherche else VIF
	_portrait.montrer(personne.apparence, temps / 0.9, 0.5 * sin(temps * 0.6 + 0.4))
	draw_rect(PHOTO.grow(4.0), couleur, false, 3.0)
	draw_rect(Rect2(TEXTE.position.x, 104, TEXTE.size.x, 56), couleur)
	_ecrire(Vector2(TEXTE.position.x, 148), "AVIS DE RECHERCHE" if recherche else "CLIENT DU JOUR", MOYEN, FOND, TEXTE.size.x,
		HORIZONTAL_ALIGNMENT_CENTER)
	_ecrire(Vector2(TEXTE.position.x, 222), personne.nom_complet(), MOYEN, CLAIR)
	_ecrire(Vector2(TEXTE.position.x, 266), "%s, %s" % [personne.profession, personne.origine], PETIT, SOMBRE)
	draw_line(Vector2(TEXTE.position.x, 284), Vector2(TEXTE.end.x, 284), couleur, 3.0)
	_paragraphe(Vector2(TEXTE.position.x, 298), chaine.contenu["texte"], MOYEN, VIF, TEXTE.size.x, int((temps - 0.9) * 26.0))
	if recherche and temps > 3.4:
		_ecrire(Vector2(TEXTE.position.x, 552), "Prime : %s" % chaine.contenu["prime"], GRAND, ROUGE)


## Les stations du conglomérat, de la plus riche à la plus pauvre, et l'avis du siège.
func _classement(temps: float) -> void:
	var stations: Array = chaine.contenu["stations"]
	var riche: float = maxf(1.0, stations[0]["credits"])
	for i: int in stations.size():
		if temps < 0.15 * i:
			return
		var y: float = 104.0 + i * 54.0
		var ici: bool = i == chaine.contenu["rang"]
		var credits: float = stations[i]["credits"]
		if ici:
			draw_rect(Rect2(44, y, 1052, 48), VIF)
		var couleur: Color = FOND if ici else VIF
		_ecrire(Vector2(56, y + 38), "%d" % (i + 1), MOYEN, couleur)
		_ecrire(Vector2(110, y + 38), stations[i]["nom"], MOYEN, couleur)
		# Une racine : les plus pauvres gardent une barre visible.
		draw_rect(Rect2(570, y + 14, 330.0 * sqrt(maxf(credits, 0.0) / riche) * minf(temps, 1.0), 22), couleur)
		_ecrire(Vector2(56, y + 38), "%d cr" % int(credits), MOYEN, couleur, 1028, HORIZONTAL_ALIGNMENT_RIGHT)
	if temps > 1.6:
		_ecrire(Vector2(34, 538), chaine.contenu["commentaire"], PETIT, ROUGE if chaine.contenu["rang"] > 2 else CLAIR, 1072,
			HORIZONTAL_ALIGNMENT_CENTER)


## Un signe et sa constellation, tracée étoile par étoile, toujours la même pour ce signe.
func _horoscope(temps: float) -> void:
	var signe: String = chaine.contenu["signe"]
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = hash(signe)
	for k: int in 40:
		draw_rect(Rect2(Vector2(hasard.randf_range(44, 440), hasard.randf_range(100, 556)).snapped(Vector2(4, 4)), Vector2(4, 4)), SOMBRE)
	var etoiles: PackedVector2Array = []
	for k: int in 7:
		etoiles.append(Vector2(242, 328) + Vector2.from_angle(k * 2.4 + hasard.randf_range(-0.4, 0.4)) * hasard.randf_range(70, 180))
	var vues: float = temps * 3.0
	for k: int in mini(int(vues) + 1, etoiles.size()):
		if k > 0:
			draw_line(etoiles[k - 1], etoiles[k - 1].lerp(etoiles[k], clampf(vues - k + 1.0, 0.0, 1.0)), VIF, 3.0)
		draw_circle(etoiles[k], 9.0 + 2.0 * sin(temps * 3.0 + k), CLAIR)
	var bas: float = _paragraphe(Vector2(500, 130), signe, GRAND, CLAIR, 600)
	draw_line(Vector2(500, bas + 8), Vector2(1100, bas + 8), CLAIR, 3.0)
	_paragraphe(Vector2(500, bas + 26), chaine.contenu["texte"], MOYEN, VIF, 600, int((temps - 0.8) * 24.0))


func _rayonner(centre: Vector2, temps: float) -> void:
	for k: int in 12:
		var angle: float = temps * 0.12 + k * TAU / 12.0
		var rayon: PackedVector2Array = [centre, centre + Vector2.from_angle(angle) * 1300.0,
			centre + Vector2.from_angle(angle + TAU / 24.0) * 1300.0]
		for morceau: PackedVector2Array in Geometry2D.intersect_polygons(rayon, _contour(CORPS)):
			draw_colored_polygon(morceau, Color(SOMBRE, 0.22))


## La géante gazeuse et ses anneaux, avec la station au bord, ce qui y circule, et la force du danger
## dans chaque zone.
func _meteo(temps: float) -> void:
	var centre: Vector2 = Vector2(250, 330)
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 5
	for moitie: int in 2:
		# Le fond des anneaux, la planète, puis leur avant.
		for anneau: int in 3:
			var grand: float = 128.0 + anneau * 36.0
			var arc: PackedVector2Array = []
			for k: int in 33:
				arc.append(_orbite(centre, grand, PI * (k / 32.0 + 1 - moitie)))
			draw_polyline(arc, SOMBRE, 3.0)
			for k: int in int(chaine.contenu[anneau]["force"]) * 9:
				var angle: float = fmod(hasard.randf() * TAU + temps * (0.5 - anneau * 0.12), TAU)
				var place: Vector2 = _orbite(centre, grand + hasard.randf_range(-13.0, 13.0), angle)
				if (angle >= PI) == (moitie == 0):
					draw_rect(Rect2(place.snapped(Vector2(4, 4)), Vector2(6, 6)), CLAIR)
			hasard.seed = 5 + anneau
		if moitie == 0:
			draw_circle(centre, 96.0, FOND)
			for k: int in 12:
				var y: float = -88.0 + k * 16.0
				var demi: float = sqrt(96.0 * 96.0 - y * y)
				draw_line(centre + Vector2(-demi, y), centre + Vector2(demi * (0.2 + 0.05 * (k % 3)), y), VIF, 8.0)
			draw_arc(centre, 96.0, 0.0, TAU, 48, CLAIR, 3.0)
	var station: Vector2 = _orbite(centre, 230.0, 2.6)
	draw_rect(Rect2(station - Vector2(9, 9), Vector2(18, 18)), CLAIR, fmod(temps, 1.0) < 0.6, -1.0 if fmod(temps, 1.0) < 0.6 else 3.0)
	_ecrire(station + Vector2(-18, 44), "Vous êtes ici", PETIT, CLAIR)
	_ecrire(Vector2(50, 520), chaine.lieu()["geante"], MOYEN, CLAIR)
	_ecrire(Vector2(50, 556), chaine.lieu()["systeme"], PETIT, SOMBRE)
	for i: int in 3:
		var y: float = 146.0 + i * 150.0
		var zone: Dictionary = chaine.contenu[i]
		var force: int = zone["force"]
		_ecrire(Vector2(500, y), zone["lieu"], PETIT, SOMBRE)
		_ecrire(Vector2(500, y + 48), zone["temps"], MOYEN, ROUGE if force >= 5 else CLAIR)
		for k: int in 5:
			draw_rect(Rect2(500 + k * 58, y + 62, 46, 20), ROUGE if force >= 5 else VIF, k < force, -1.0 if k < force else 2.0)


func _orbite(centre: Vector2, rayon: float, angle: float) -> Vector2:
	return centre + Vector2(cos(angle) * rayon, sin(angle) * rayon * 0.3).rotated(-0.3)


## Le cours de la compagnie, qui ne sait que monter, et quelques valeurs.
func _cours(temps: float) -> void:
	var liste: Array = chaine.contenu
	var cadre: Rect2 = Rect2(50, 120, 420, 420)
	for k: int in 6:
		draw_line(cadre.position + Vector2(0, k * 84), cadre.position + Vector2(cadre.size.x, k * 84), Color(SOMBRE, 0.5), 2.0)
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = hash(liste)
	var points: PackedVector2Array = []
	for k: int in 29:
		var part: float = k / 28.0
		points.append(cadre.position + Vector2(part * cadre.size.x, cadre.size.y * (0.92 - 0.8 * pow(part, 1.6)) + hasard.randf_range(-24.0, 24.0)))
	var vus: int = clampi(int(temps * 16.0), 2, points.size())
	draw_polyline(points.slice(0, vus), CLAIR, 6.0)
	draw_circle(points[vus - 1], 10.0, ROUGE)
	for i: int in liste.size():
		var y: float = 160.0 + i * 86.0
		var variation: float = liste[i]["variation"]
		_ecrire(Vector2(510, y), liste[i]["nom"], PETIT, CLAIR if i == 0 else VIF)
		_ecrire(Vector2(510, y), ("%+.1f %%" % variation).replace(".", ",") if variation != 0.0 else "suspendu", PETIT,
			ROUGE if variation <= 0.0 else CLAIR, 580, HORIZONTAL_ALIGNMENT_RIGHT)
		draw_line(Vector2(510, y + 24), Vector2(1090, y + 24), SOMBRE, 2.0)


## Un vieux film et ses sous-titres.
func _cinema(temps: float) -> void:
	match String(chaine.contenu["scene"]):
		"apesanteur":
			DessinsSalle.scene_apesanteur(self, temps)
		"couloir":
			DessinsSalle.scene_couloir(self, temps, temps / chaine.duree())
		_:
			DessinsSalle.scene_cargo(self, temps, temps / chaine.duree())
	draw_rect(Rect2(0, 480, size.x, 94), FOND)
	draw_rect(Rect2(44, 98, _largeur(tr(chaine.contenu["titre"]), PETIT) + 28.0, 46), FOND)
	_ecrire(Vector2(58, 134), chaine.contenu["titre"], PETIT, SOMBRE)
	_ecrire(Vector2(34, 536), chaine.replique(), MOYEN, CLAIR, 1072, HORIZONTAL_ALIGNMENT_CENTER)


## La station a un problème : le Conglomérat rassure les clients.
func _flash(temps: float) -> void:
	draw_rect(Rect2(CORPS.position + Vector2(6, 12), CORPS.size - Vector2(12, 24)), ROUGE, false, 8.0 if fmod(temps, 1.0) < 0.5 else 3.0)
	draw_rect(Rect2(CORPS.position + Vector2(6, 12), Vector2(CORPS.size.x - 12, 92)), ROUGE)
	_ecrire(Vector2(34, 172), "TOUT VA BIEN", SLOGAN, FOND, 1072, HORIZONTAL_ALIGNMENT_CENTER)
	_paragraphe(Vector2(90, 246), chaine.contenu, GRAND, CLAIR, 960, int(temps * 30.0))


## Neige d'un changement de séquence.
func _neiger() -> void:
	for k: int in 90:
		draw_rect(Rect2(Vector2(randf_range(34.0, 1000.0), randf_range(90.0, 560.0)).snapped(Vector2(4, 4)), Vector2(randf_range(20.0, 160.0), 4)),
			CLAIR if k % 2 else FOND)


## La langue vient de changer : le bandeau en cours repart dans la nouvelle.
func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_TRANSLATION_CHANGED:
		_depeches = ""
		_decalage = 0.0


func _ecrire(place: Vector2, texte: String, corps: int, couleur: Color, largeur: float = -1.0,
		cote: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, traduit: bool = false) -> void:
	draw_string(EcranPoste.POLICE, place, texte if traduit else tr(texte), cote, largeur, corps, couleur)


## Texte sur plusieurs lignes, « place » en haut à gauche, dont on voit les « vues » premières lettres.
## Renvoie le bas du texte entier.
func _paragraphe(place: Vector2, texte: String, corps: int, couleur: Color, largeur: float, vues: int = 9999) -> float:
	var y: float = place.y
	for ligne: String in couper(tr(texte), corps, largeur):
		y += corps * 1.15
		_ecrire(Vector2(place.x, y - corps * 0.3), ligne.left(maxi(vues, 0)), corps, couleur, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		vues -= ligne.length() + 1
	return y


## Coupe un texte entre ses mots, pour qu'il tienne dans cette largeur.
static func couper(texte: String, corps: int, largeur: float) -> PackedStringArray:
	var lignes: PackedStringArray = [""]
	var mots: PackedStringArray = []
	for mot: String in texte.split(" "):
		# Un « ? » ou un « : » reste avec le mot qui le précède.
		if mot in ["?", "!", ":", ";", "»", "%"] and not mots.is_empty():
			mots[-1] += " " + mot
		else:
			mots.append(mot)
	for mot: String in mots:
		var essai: String = mot if lignes[-1] == "" else lignes[-1] + " " + mot
		if lignes[-1] != "" and _largeur(essai, corps) > largeur:
			lignes.append(mot)
		else:
			lignes[-1] = essai
	return lignes


static func _largeur(texte: String, corps: int) -> float:
	return EcranPoste.POLICE.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x


static func _contour(zone: Rect2) -> PackedVector2Array:
	return [zone.position, Vector2(zone.end.x, zone.position.y), zone.end, Vector2(zone.position.x, zone.end.y)]
