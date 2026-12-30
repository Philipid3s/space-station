class_name PupitreVisiteurs
extends Poste
## Contenu de l'écran du portail, sans affichage : la fiche de la personne qui se présente, et deux choix,
## l'autoriser à entrer ou la refuser. L'image est dans EcranIdentite.

var arrimage: Arrimage
var portail: Portail
## Personne qui vient d'être jugée : sa fiche reste affichée avec la décision, le temps qu'elle passe.
var juge: Visiteur = null
var accorde: bool = false
## Secondes depuis que cette fiche est affichée.
var depuis: float = 0.0

var _duree_verdict: float
var _duree_passage: float
var _reste: float = 0.0
var _affiche: Visiteur = null


func _init(quai: Arrimage, portail_garde: Portail, duree_verdict: float, duree_passage: float = 0.0) -> void:
	arrimage = quai
	portail = portail_garde
	_duree_verdict = duree_verdict
	_duree_passage = duree_passage


## Fait passer le temps, en secondes réelles.
func avancer(delta: float) -> void:
	depuis += delta
	if juge != null:
		_reste -= delta
		if _reste <= 0.0 and not portail.ouvert:
			juge = null
			message = ""
	if visiteur() != _affiche:
		_affiche = visiteur()
		depuis = 0.0


## La fiche à l'écran, ou rien.
func visiteur() -> Visiteur:
	if juge != null:
		return juge
	return null if arrimage.visiteurs.is_empty() or not arrimage.visiteurs[0].present else arrimage.visiteurs[0]


func systeme() -> PackedStringArray:
	return ["KM-SEC 4", "AU PORTAIL %d" % arrimage.visiteurs.size()]


func titre() -> String:
	return "CONTRÔLE DES ENTRÉES"


func lignes() -> Array[Dictionary]:
	if juge != null or visiteur() == null:
		return []
	return [_ligne("AUTORISER", "", "autoriser"), _ligne("REFUSER", "", "refuser")]


func gestes() -> Dictionary[String, String]:
	var choix: bool = not lignes().is_empty()
	return {"cotes": "choisir" if choix else "", "lignes": "", "valider": "valider" if choix else "", "echap": "quitter"}


func changer(sens: int) -> void:
	choisir(sens)


func valider() -> bool:
	if rang() < 0:
		return false
	var personne: Visiteur = visiteur()
	var entre: bool = _choix == "autoriser"
	if entre and not portail.autoriser(_duree_passage):
		return _repondre(false, "", "Le portail n'est pas prêt")
	if entre:
		arrimage.laisser_entrer()
	else:
		arrimage.refouler()
	juge = personne
	accorde = entre
	_reste = _duree_verdict
	# Le choix suivant repart toujours du même côté.
	_choix = "autoriser"
	return _repondre(true, "%s : %s" % [personne.nom_complet(), "accès accordé" if entre else "accès refusé"])
