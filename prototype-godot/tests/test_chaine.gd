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


## La station est autour de VX-967, dans le système Halden 3, pas chez nous.
func test_rien_ne_situe_la_station_dans_le_systeme_solaire() -> void:
	verifier_egal(_chaine.lieu()["geante"], "VX-967", "la géante gazeuse")
	var interdits: RegEx = RegEx.create_from_string("(?i)\\b(saturne|jupiter|neptune|uranus|pluton|mars|v[ée]nus|titan|callisto|ganym[èe]de|triton|encelade|phobos|luna|la lune|c[ée]r[èe]s|vesta|pallas|hygie)\\b")
	for fichier: String in ["programmes", "visiteurs", "annonces"]:
		var trouve: RegExMatch = interdits.search(FileAccess.get_file_as_string("res://data/%s.json" % fichier))
		verifier(trouve == null, "%s.json cite %s" % [fichier, trouve.get_string() if trouve != null else ""])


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
	verifier(_chaine.contenu in _programmes["flash"]["eau"], "sur ce problème")
	for alerte: String in Terminal.ALERTES:
		verifier(alerte in _programmes["flash"], "chaque alerte a son flash : %s" % alerte)


func test_elle_donne_les_vraies_informations() -> void:
	_s.ajouter("pate", 3.0)
	_arrimage.changer_prix("pate", 1.0)
	verifier_egal(_chaine.menu()[0], {"nom": "Nutri-G", "prix": 5.0, "reste": 3}, "le menu, son prix et ce qui reste")
	verifier_egal(_chaine.quai(), "Aucun vaisseau à quai", "le quai")
	_arrimage.attente = 0.0
	_arrimage.avancer(0.01)
	_arrimage.accepter()
	verifier(_chaine.bandeau().begins_with(_arrimage.vaisseau), "le bandeau annonce le vaisseau à quai")


func test_la_derniere_personne_admise_passe_a_l_antenne() -> void:
	verifier(_attendre("client"), "sans client,")
	verifier(_chaine.contenu["prime"] != "" and _chaine.frequentation() == "", "un avis de recherche")
	_arrimage.attente = 0.0
	_arrimage.avancer(0.01)
	_arrimage.clients = 2
	_arrimage.accepter()
	var personne: Visiteur = _arrimage.visiteurs[0]
	_arrimage.laisser_entrer()
	_arrimage.refouler()
	verifier(_attendre("client"), "puis,")
	verifier(_chaine.contenu["visiteur"] == personne and _chaine.contenu["prime"] == "", "la personne admise est remerciée")
	verifier_egal(_chaine.frequentation(), "Visiteurs admis à bord : 1, refusés : 1", "et le compte est tenu")


func test_la_station_monte_au_classement_avec_ses_credits() -> void:
	var rangs: Array[int] = []
	for argent: float in [0.0, 200.0, 100000.0]:
		_s.reserves["argent"] = argent
		verifier(_attendre("classement"), "classement")
		rangs.append(_chaine.contenu["rang"])
		verifier_egal(_chaine.contenu["stations"][rangs[-1]]["nom"], "Votre station", "à sa place")
	verifier(rangs[0] == _programmes["classement"].size() and rangs[1] < rangs[0] and rangs[2] == 0, "de la dernière place à la première : %s" % [rangs])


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
	for produit: Dictionary in _programmes["publicites"]:
		var titre: int = ImageSalle.couper(produit["nom"], ImageSalle.GRAND, 600).size()
		var texte: int = ImageSalle.couper(produit["texte"], ImageSalle.MOYEN, 600).size()
		verifier(110.0 + 14.0 + (titre * ImageSalle.GRAND + texte * ImageSalle.MOYEN) * 1.15 <= 436.0, "argument trop long : %s" % produit["nom"])
		verifier(ImageSalle._largeur(produit["mention"], ImageSalle.PETIT) <= 1020.0, "mention trop longue : %s" % produit["nom"])
		verifier(ImageSalle._largeur(produit["prix"], ImageSalle.MOYEN) <= 560.0, "prix trop long : %s" % produit["nom"])
	for consigne: Dictionary in _programmes["consignes"]:
		verifier_egal(consigne["etapes"].size(), 3, "trois dessins : %s" % consigne["titre"])
		for etape: Dictionary in consigne["etapes"]:
			verifier(ImageSalle.couper(etape["texte"], ImageSalle.PETIT, ImageSalle.LARGEUR_ETAPE).size() <= 3, "étape trop longue : %s" % etape["texte"])
	for signe: Dictionary in _programmes["horoscope"]:
		verifier(ImageSalle.couper(signe["texte"], ImageSalle.MOYEN, 600).size() <= 6, "horoscope trop long : %s" % signe["signe"])
	for avis: Dictionary in _programmes["avis"]:
		verifier(ImageSalle.couper(avis["texte"], ImageSalle.MOYEN, ImageSalle.TEXTE.size.x).size() <= 4, "avis trop long : %s" % avis["texte"])
	for texte: String in _programmes["clients"]:
		verifier(ImageSalle.couper(texte, ImageSalle.MOYEN, ImageSalle.TEXTE.size.x).size() <= 5, "trop long : %s" % texte)
	for texte: String in _programmes["commentaires"]:
		verifier(ImageSalle._largeur(texte, ImageSalle.PETIT) <= 1060.0, "commentaire trop long : %s" % texte)
	for souci: String in _programmes["flash"]:
		for texte: String in _programmes["flash"][souci]:
			verifier(ImageSalle.couper(texte, ImageSalle.GRAND, 960).size() <= 4, "flash trop long : %s" % texte)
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


func test_la_ponctuation_ne_commence_pas_une_ligne() -> void:
	for largeur: float in [120.0, 200.0, 310.0, 600.0]:
		for ligne: String in ImageSalle.couper("Un problème ? Deux gouttes. Prime : 94 % des dormeurs", ImageSalle.MOYEN, largeur):
			verifier(ligne[0] not in "?:%", "« %s » à %d points" % [ligne, largeur])
