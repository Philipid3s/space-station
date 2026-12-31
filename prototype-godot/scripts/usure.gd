class_name Usure
extends RefCounted
## Encrassement d'une machine, sans affichage. Il monte quand elle sert, puis son rendement baisse, et un geste
## du joueur la remet à neuf. Expliqué dans tests/simulation.md, chiffré dans « usure » de chaque machine.

## Nom affiché, et pièce où elle se trouve.
var nom: String
var piece: String
## 0 : propre, 1 : complètement encrassée.
var part: float = 0.0
## Avancement du nettoyage, de 0 à 1.
var nettoyage: float = 0.0

var _regles: Dictionary


## Une machine sans réglages d'usure ne s'encrasse jamais. « rang » : la quantième de sa sorte.
func _init(regles: Dictionary, simulation: Simulation, nouveau_nom: String, dans: String, rang: int = 0) -> void:
	_regles = regles
	nom = nouveau_nom
	piece = dans
	if _regles.is_empty():
		return
	var departs: Array = _regles["departs"]
	part = departs[rang % departs.size()]
	simulation.usures.append(self)


## La machine a servi, dans l'unité de « vie » : des heures, des plats, des litres ou des kilowattheures.
func user(quantite: float) -> void:
	if not _regles.is_empty():
		part = minf(1.0, part + quantite / float(_regles["vie"]))


func a_nettoyer() -> bool:
	return not _regles.is_empty() and part >= float(_regles["seuil"])


## Complètement encrassée.
func bouchee() -> bool:
	return part >= 1.0 - Simulation.ARRONDI


## Entier jusqu'au seuil, puis de moins en moins bon, jusqu'à « rendement_mini ».
func rendement() -> float:
	if not a_nettoyer():
		return 1.0
	return lerpf(1.0, _regles["rendement_mini"], (part - float(_regles["seuil"])) / (1.0 - float(_regles["seuil"])))


## Nettoie pendant ce temps, en secondes réelles. Renvoie vrai quand c'est fini. Interrompu, l'avancement reste.
func nettoyer(delta: float) -> bool:
	if not a_nettoyer():
		return false
	nettoyage += delta / float(_regles["duree"])
	if nettoyage < 1.0 - Simulation.ARRONDI:
		return false
	remettre_a_neuf()
	return true


func remettre_a_neuf() -> void:
	part = 0.0
	nettoyage = 0.0


## Ce que propose le viseur pendant le geste.
func geste() -> String:
	return "%s (maintenir)" % _regles["geste"]


## Vrai quand elle commence à se faire sentir, bien avant de demander un nettoyage. Les machines le disent avec des
## mots, une aiguille ou un voyant, jamais avec un pourcentage.
func se_sent() -> bool:
	return not _regles.is_empty() and part >= float(_regles["seuil"]) * 0.5


## Ce que disent les écrans d'alertes quand la machine est bouchée.
func alerte() -> String:
	return "%s : %s" % [nom, _regles["alerte"]]
