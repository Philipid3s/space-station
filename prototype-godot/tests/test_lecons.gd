extends CasTest
## Le tutoriel : quand une leçon vient, avance, s'arrête et ne revient plus.

const REGLES: Dictionary = {
	"lecture": 5.0, "fin": 2.0, "pause": 3.0,
	"lecons": [
		{"id": "feu", "nom": "Feu", "quand": "feu", "urgente": true, "tant_que": "feu", "etapes": [
			{"texte": "Prends", "fait": "outil"}, {"texte": "Éteins", "fait": "eteint"}]},
		{"id": "machine", "nom": "Machine", "quand": "vide", "etapes": [
			{"texte": "Verse", "fait": "plein"}, {"texte": "Lis"}]},
	],
}

var _vrais: Array[String] = []


func _lecons() -> Lecons:
	_vrais.clear()
	var l: Lecons = Lecons.new(REGLES)
	l.vrai = func(etat: String) -> bool: return etat in _vrais
	l.actif = true
	return l


func test_une_lecon_avance_puis_ne_revient_pas() -> void:
	var l: Lecons = _lecons()
	l.avancer(0.1)
	verifier(l.courante.is_empty(), "rien ne se passe, aucune leçon")
	_vrais.append("vide")
	l.avancer(0.1)
	verifier_egal(l.consigne()["texte"], "Verse", "la première étape s'affiche")
	_vrais.append("plein")
	l.avancer(0.1)
	verifier_egal(l.consigne()["texte"], "Lis", "l'étape faite, la suivante")
	l.avancer(4.0)
	verifier_egal(l.consigne()["texte"], "Lis", "une étape à lire reste affichée")
	l.avancer(1.1)
	verifier(l.finie and l.consigne().is_empty() and l.vues == (["machine"] as Array[String]), "puis la leçon est finie, et vue")
	l.avancer(2.1)
	verifier(l.courante.is_empty(), "elle s'efface")
	l.avancer(10.0)
	verifier(l.courante.is_empty(), "et ne revient plus")
	l.commencer("machine")
	verifier(not l.courante.is_empty(), "sauf si on la demande")


func test_une_urgence_passe_devant() -> void:
	var l: Lecons = _lecons()
	_vrais.append("vide")
	l.avancer(0.1)
	_vrais.append("feu")
	l.avancer(0.1)
	verifier_egal(l.courante["id"], "feu", "le feu interrompt la leçon de la machine")
	verifier("machine" not in l.vues, "qui n'est pas comptée comme vue")
	_vrais.erase("feu")
	l.avancer(0.1)
	verifier(l.finie, "le feu éteint autrement finit la leçon")
	l.avancer(2.1)
	l.avancer(0.1)
	verifier(l.courante.is_empty(), "un temps de pause")
	l.avancer(3.0)
	verifier_egal(l.courante["id"], "machine", "puis celle de la machine revient")


func test_pas_de_lecon_ordinaire_pendant_une_urgence_connue() -> void:
	var l: Lecons = _lecons()
	l.vues.append("feu")
	_vrais.assign(["feu", "vide"])
	l.avancer(1.0)
	verifier(l.courante.is_empty(), "le joueur sait éteindre un feu : on le laisse faire")
	_vrais.erase("feu")
	l.avancer(1.0)
	verifier_egal(l.courante["id"], "machine", "la leçon ordinaire attend la fin du feu")


func test_masquee_ou_refusee() -> void:
	var l: Lecons = _lecons()
	_vrais.append("vide")
	l.avancer(0.1)
	l.masquer()
	verifier(l.courante.is_empty() and "machine" in l.vues, "masquée, elle compte comme vue")
	l.actif = false
	_vrais.assign(["feu"])
	l.avancer(1.0)
	verifier(l.courante.is_empty(), "conseils refusés : rien ne vient seul")


func test_les_lecons_du_jeu() -> void:
	var regles: Dictionary = Reglages.charger("res://data/lecons.json")
	var effets: Array = (load("res://scripts/essais.gd") as Script).get_script_method_list().map(
		func(m: Dictionary) -> String: return m["name"])
	var noms: Array[String] = []
	var ordinaire: bool = false
	for lecon: Dictionary in regles["lecons"]:
		verifier(not (ordinaire and lecon.get("urgente", false)), "« %s » : les urgences sont en tête, sinon une leçon ordinaire les bloque" % lecon["id"])
		ordinaire = ordinaire or not lecon.get("urgente", false)
		verifier(lecon["id"] not in noms, "« %s » n'est là qu'une fois" % lecon["id"])
		noms.append(lecon["id"])
		verifier("_" + String(lecon["essai"]["effet"]) in effets, "« %s » se lance depuis F1" % lecon["id"])
		verifier((lecon["etapes"] as Array).size() <= 5, "« %s » reste courte" % lecon["id"])
		for etape: Dictionary in lecon["etapes"]:
			verifier(String(etape["texte"]).length() <= 150, "« %s » : consigne trop longue" % etape["texte"])
