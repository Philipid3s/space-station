extends CasTest
## Canal K-M, l'écran du réfectoire. Règles expliquées dans simulation.md.

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _programmes: Dictionary = Reglages.charger("res://data/programmes.json")
var _s: Simulation = Simulation.new(_reglages, {})
var _hasard: RandomNumberGenerator = RandomNumberGenerator.new()
var _arrimage: Arrimage = Arrimage.new(_reglages["arrimage"], _s, _hasard)
var _fuites: Fuites = Fuites.new(_reglages["fuites"], _s, {"cuisine": 1}, _hasard)
var _chaine: Chaine = Chaine.new(_programmes, _s, _arrimage, _fuites, Journal.new(), _hasard)


## Passe à la prochaine séquence de ce genre.
func _attendre(genre: String) -> bool:
	for i: int in 20:
		_chaine.avancer(_chaine.duree())
		if _chaine.genre == genre:
			return true
	return false


func test_les_sequences_s_enchainent_dans_l_ordre() -> void:
	for tour: int in 2:
		for genre: String in _programmes["ordre"]:
			verifier_egal(_chaine.genre, genre, "séquence")
			_chaine.avancer(_chaine.duree() - 0.1)
			verifier_egal(_chaine.genre, genre, "elle va jusqu'au bout")
			_chaine.avancer(0.2)


func test_tout_passe_avant_de_se_repeter() -> void:
	var titres: Array[String] = []
	for i: int in _programmes["journal"].size():
		verifier(_attendre("journal"), "un journal")
		verifier(_chaine.contenu["titre"] not in titres, "pas encore vu : %s" % _chaine.contenu["titre"])
		titres.append(_chaine.contenu["titre"])


func test_un_probleme_remplace_les_affiches() -> void:
	verifier(_attendre("affiche"), "sans problème, de la propagande")
	_s.prelever("eau_propre", 1000.0)
	verifier(not _attendre("affiche"), "eau basse, plus d'affiche")
	verifier(_attendre("flash"), "mais un flash")
	verifier_egal(_chaine.contenu, _programmes["flash"]["eau"], "sur ce problème")
	for alerte: String in Terminal.ALERTES:
		verifier(alerte in _programmes["flash"], "chaque alerte a son flash : %s" % alerte)


func test_elle_donne_les_vraies_informations() -> void:
	_s.ajouter("pate", 3.0)
	_arrimage.changer_prix("pate", 1.0)
	verifier_egal(_chaine.menu()[0], {"nom": "Pâte", "prix": 5.0, "reste": 3}, "le menu, son prix et ce qui reste")
	verifier_egal(_chaine.quai(), "Aucun vaisseau à quai", "le quai")
	_arrimage.attente = 0.0
	_arrimage.avancer(0.01)
	_arrimage.accepter()
	verifier(_chaine.bandeau().begins_with(_arrimage.vaisseau), "le bandeau annonce le vaisseau à quai")


## Les textes viennent d'un fichier qu'on retouche : rien ne doit déborder de l'écran.
func test_les_textes_tiennent_et_s_ecrivent() -> void:
	for nouvelle: Dictionary in _programmes["journal"]:
		var titre: int = ImageSalle.couper(nouvelle["titre"], ImageSalle.GRAND, ImageSalle.TEXTE.size.x).size()
		var texte: int = ImageSalle.couper(nouvelle["texte"], ImageSalle.MOYEN, ImageSalle.TEXTE.size.x).size()
		var bas: float = 158.0 + 26.0 + (titre * ImageSalle.GRAND + texte * ImageSalle.MOYEN) * 1.15
		verifier(bas <= ImageSalle.CORPS.end.y, "nouvelle trop longue : %s" % nouvelle["titre"])
	for affiche: Dictionary in _programmes["affiches"]:
		var lignes: PackedStringArray = ImageSalle.couper(affiche["slogan"], ImageSalle.SLOGAN, ImageSalle.TEXTE.size.x - 50)
		verifier(lignes.size() <= 4, "slogan trop long : %s" % affiche["slogan"])
		for ligne: String in lignes:
			verifier(ImageSalle._largeur(ligne, ImageSalle.SLOGAN) <= ImageSalle.TEXTE.size.x - 50, "mot trop long : %s" % ligne)
		verifier(ImageSalle._largeur(affiche["signature"], ImageSalle.PETIT) <= 600.0, "signature trop longue : %s" % affiche["signature"])
	for film: Dictionary in _programmes["cinema"]:
		for replique: String in film["repliques"]:
			verifier(ImageSalle._largeur(replique, ImageSalle.MOYEN) <= 1060.0, "réplique trop longue : %s" % replique)
	for signe: String in FileAccess.get_file_as_string("res://data/programmes.json"):
		verifier(signe in "\n\t{}" or EcranPoste.POLICE.has_char(signe.unicode_at(0)), "signe absent de la police : %s" % signe)


func test_le_bandeau_defile_sans_vide() -> void:
	var image: ImageSalle = ImageSalle.new()
	image.chaine = _chaine
	for i: int in 60 * 60:
		image.avancer(1.0 / 60.0)
		if ImageSalle._largeur(image._depeches, ImageSalle.MOYEN) - image._decalage < ImageSalle.CORPS.size.x or image._decalage < 0.0:
			verifier(false, "un vide après %.1f secondes" % (i / 60.0))
			break
	verifier(image._depeches.length() < 1500, "les phrases passées ne s'accumulent pas")
	image.free()


## Une constante de tableaux compacts se relisait mal : l'orbite disparaissait sans erreur.
func test_le_logo_a_son_orbite() -> void:
	for i: int in LogoCompagnie.ORBITE.size():
		verifier(LogoCompagnie.ORBITE[i].size() >= 16 and LogoCompagnie.ORBITE[i][0] != 0.0, "morceau %d" % i)
