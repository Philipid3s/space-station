class_name Lecons
extends RefCounted
## Le tutoriel, sans affichage : quelle leçon montrer, et où elle en est. Les leçons sont dans data/lecons.json,
## les états de la station qu'elles nomment dans Tutoriel. Expliqué dans tests/simulation.md.

## Une leçon est finie, passée ou masquée : elle ne reviendra pas.
signal vue(id: String)
signal commencee(id: String)

## Répond, pour le nom d'un état de la station, s'il est vrai.
var vrai: Callable
## Faux : aucune leçon ne vient seule. On peut encore en lancer une.
var actif: bool = false
## Leçons déjà vues.
var vues: Array[String] = []
var courante: Dictionary = {}
var etape: int = 0
## Vrai pendant qu'on montre que la leçon est finie.
var finie: bool = false

var _regles: Dictionary
var _reste: float = 0.0


func _init(regles: Dictionary) -> void:
	_regles = regles


func liste() -> Array:
	return _regles["lecons"]


func trouver(id: String) -> Dictionary:
	for lecon: Dictionary in liste():
		if lecon["id"] == id:
			return lecon
	return {}


## L'étape à montrer, ou rien.
func consigne() -> Dictionary:
	return {} if courante.is_empty() or finie else courante["etapes"][etape]


func commencer(id: String) -> void:
	courante = trouver(id)
	etape = 0
	finie = false
	_reste = _regles["lecture"]
	if not courante.is_empty():
		commencee.emit(id)


## Oublie la leçon en cours sans la compter comme vue.
func arreter() -> void:
	courante = {}
	finie = false
	_reste = _regles["pause"]


## Le joueur n'en veut pas : elle compte comme vue.
func masquer() -> void:
	if courante.is_empty():
		return
	_noter()
	arreter()


func avancer(delta: float) -> void:
	_reste -= delta
	var suivante: String = _a_montrer()
	if suivante != "":
		commencer(suivante)
	if courante.is_empty():
		return
	if finie:
		if _reste <= 0.0:
			arreter()
		return
	var etapes: Array = courante["etapes"]
	while etape < etapes.size() and _faite(etapes[etape]):
		etape += 1
		_reste = _regles["lecture"]
	if etape >= etapes.size() or (courante.has("tant_que") and not vrai.call(courante["tant_que"])):
		etape = mini(etape, etapes.size() - 1)
		finie = true
		_reste = _regles["fin"]
		_noter()


func _faite(consigne_en_cours: Dictionary) -> bool:
	return vrai.call(consigne_en_cours["fait"]) if consigne_en_cours.has("fait") else _reste <= 0.0


func _noter() -> void:
	if courante["id"] not in vues:
		vues.append(courante["id"])
	vue.emit(courante["id"])


## La prochaine leçon qui vient seule. Une urgence interrompt une leçon ordinaire, qui reviendra plus tard ; tant
## qu'une urgence dure, même déjà apprise, aucune leçon ordinaire ne commence.
func _a_montrer() -> String:
	if not actif or (not courante.is_empty() and (finie or courante.get("urgente", false))):
		return ""
	var alerte: bool = false
	for lecon: Dictionary in liste():
		var urgente: bool = lecon.get("urgente", false)
		if not urgente and (alerte or not courante.is_empty() or _reste > 0.0):
			return ""
		if (urgente or lecon["id"] not in vues) and vrai.call(lecon["quand"]):
			if lecon["id"] not in vues:
				return lecon["id"]
			alerte = true
	return ""
