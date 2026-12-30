extends CasTest
## Visiteurs au portail : leur identité et l'écran qui les juge. Règles expliquées dans simulation.md.

const VERDICT: float = 1.0
const PASSAGE: float = 2.0

var _reglages: Dictionary = Reglages.charger("res://data/simulation.json")
var _identites: Dictionary = Reglages.charger("res://data/visiteurs.json")
var _arrimage: Arrimage = Arrimage.new(_reglages["arrimage"], Simulation.new(_reglages, {}), RandomNumberGenerator.new())
var _portail: Portail = Portail.new(5.0)
var _pupitre: PupitreVisiteurs = PupitreVisiteurs.new(_arrimage, _portail, VERDICT, PASSAGE)


func _amarrer(clients: int) -> void:
	_arrimage.attente = 0.0
	_arrimage.avancer(0.01)
	_arrimage.clients = clients
	_arrimage.accepter()


func _passer(secondes: float) -> void:
	for i: int in roundi(secondes * 60.0):
		_portail.avancer(1.0 / 60.0, false)
		_pupitre.avancer(1.0 / 60.0)


func test_la_meme_graine_donne_la_meme_personne() -> void:
	var a: Visiteur = Visiteur.au_hasard(_identites, 12)
	var b: Visiteur = Visiteur.au_hasard(_identites, 12)
	verifier(a.nom_complet() == b.nom_complet() and a.matricule == b.matricule and a.apparence.signature() == b.apparence.signature(), "identique")
	verifier(a.matricule != Visiteur.au_hasard(_identites, 13).matricule, "une autre graine, une autre personne")


func test_chaque_fiche_est_complete_et_tient_a_l_ecran() -> void:
	var signales: int = 0
	for graine: int in 200:
		var v: Visiteur = Visiteur.au_hasard(_identites, graine)
		for texte: String in [v.nom, v.prenom, v.origine, v.profession, v.motif, v.sang, v.casier, v.matricule]:
			verifier(texte != "", "rubrique remplie")
		verifier(v.nom.length() <= 18 and v.origine.length() <= 14 and v.profession.length() <= 14, "tient dans sa colonne : %s" % v.nom_complet())
		verifier(v.motif.length() <= 28 and v.casier.length() <= 28, "tient dans la fiche")
		verifier(v.age >= 22 and v.age <= 68, "âge dans les bornes")
		signales += int(v.signale())
	verifier(signales > 25 and signales < 80, "un casier chargé sur quatre environ, ici %d sur 200" % signales)


func test_personne_ne_se_presente_sans_vaisseau() -> void:
	verifier(_pupitre.visiteur() == null and _pupitre.lignes().is_empty(), "aucune fiche")
	verifier(not _pupitre.valider(), "rien à valider")


func test_autoriser_ouvre_le_portail_a_une_personne() -> void:
	_amarrer(2)
	var premier: Visiteur = _pupitre.visiteur()
	verifier_egal(_pupitre.lignes().size(), 2, "deux choix")
	verifier(_pupitre.valider() and _portail.ouvert, "autorisé, le portail s'ouvre")
	verifier(_pupitre.visiteur() == premier and _pupitre.lignes().is_empty(), "sa fiche reste, sans nouveau choix, le temps qu'il passe")
	_passer(PASSAGE + 0.2)
	verifier(not _portail.ouvert and _portail.passages == 1, "le portail se verrouille derrière lui")
	verifier(_pupitre.visiteur() == _arrimage.visiteurs[0] and _pupitre.visiteur() != premier, "au suivant")


func test_refuser_garde_le_portail_verrouille() -> void:
	_amarrer(2)
	_pupitre.changer(1)
	verifier(_pupitre.valider(), "refusé")
	verifier(not _portail.ouvert and not _pupitre.accorde, "le portail reste verrouillé")
	verifier(_arrimage.envies.is_empty() and _arrimage.visiteurs.size() == 1, "il n'achètera rien")
	_passer(VERDICT + 0.1)
	verifier_egal(_pupitre.lignes()[_pupitre.rang()]["action"], "autoriser", "le choix repart du même côté pour le suivant")
	_pupitre.changer(1)
	_pupitre.valider()
	_passer(VERDICT + 0.1)
	verifier(_pupitre.visiteur() == null, "plus personne")


func test_sans_courant_personne_n_entre() -> void:
	_amarrer(1)
	_portail.alimente = false
	verifier(not _pupitre.valider(), "le portail ne répond pas")
	verifier(_arrimage.visiteurs.size() == 1 and _pupitre.message != "", "la personne attend toujours")
