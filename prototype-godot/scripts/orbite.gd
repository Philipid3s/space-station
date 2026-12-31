class_name Orbite
extends RefCounted
## Où sont le soleil et la planète vus de la station, sans affichage. Expliqué dans tests/simulation.md, chiffré
## dans data/espace.json.
##
## La station tourne autour de la planète en lui montrant toujours le même côté, comme la Lune à la Terre : par
## les vitres la planète ne bouge pas, et c'est le soleil qui fait le tour du ciel. La planète tourne elle-même
## autour du soleil : au fil des jours, il passe au-dessus puis en dessous des anneaux.

## Heures de la station depuis le début de la partie.
var heures: float = 0.0
## Vers la planète.
var planete: Vector3
## Axe de la planète, perpendiculaire aux anneaux.
var axe: Vector3

var _regles: Dictionary
## Avance de la station sur son orbite, en degrés. Pour les essais.
var _avance: float = 0.0


func _init(regles: Dictionary) -> void:
	_regles = regles
	var fiche: Dictionary = regles["planete"]
	planete = Vector3(fiche["vers"][0], fiche["vers"][1], fiche["vers"][2]).normalized()
	axe = Vector3.UP.slide(planete).normalized().rotated(planete, deg_to_rad(fiche["penchee"]))
	axe = (axe - planete * float(fiche["au_dessus"])).normalized()


func avancer(duree: float) -> void:
	heures += duree


## Écart entre le soleil et la planète le long de l'orbite, de -180 à 180 degrés. À 0, il est derrière elle.
func phase() -> float:
	return wrapf(float(_regles["orbite"]["depart"]) + _avance - 360.0 * heures / float(_regles["orbite"]["heures"]), -180.0, 180.0)


## Hauteur du soleil au-dessus des anneaux, en degrés. Elle change avec les saisons.
func hauteur() -> float:
	return float(_regles["orbite"]["saison"]) * sin(TAU * (0.1 + heures / 24.0 / float(_regles["orbite"]["jours"])))


## Vers le soleil.
func soleil() -> Vector3:
	var a_plat: Vector3 = planete.slide(axe).normalized().rotated(axe, deg_to_rad(phase()))
	return (a_plat * cos(deg_to_rad(hauteur())) + axe * sin(deg_to_rad(hauteur()))).normalized()


## Part du soleil qui atteint la station : 1 en plein soleil, 0 pendant l'éclipse, quand la planète le cache.
func lumiere() -> float:
	var ecart: float = rad_to_deg(soleil().angle_to(planete))
	var bord: float = rad_to_deg(asin(1.0 / float(_regles["planete"]["distance"])))
	var demi: float = float(_regles["orbite"]["penombre"]) / 2.0
	return smoothstep(bord - demi, bord + demi, ecart)


## De combien la planète a tourné sur elle-même, en radians.
func rotation() -> float:
	return fposmod(TAU * heures / float(_regles["planete"]["heures"]), TAU * 8.0)


## Place la station au début de l'éclipse. Pour les essais.
func aller_a_l_eclipse() -> void:
	var degres: float = 40.0
	aller_a(degres)
	while lumiere() > 0.0 and degres > 0.0:
		degres -= 0.5
		aller_a(degres)


## Place la station à cet endroit de son orbite, sans changer l'heure. Pour les essais.
func aller_a(degres: float) -> void:
	_avance += degres - phase()
