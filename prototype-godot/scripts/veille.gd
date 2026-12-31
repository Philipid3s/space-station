class_name Veille
## Dit si le joueur peut voir un écran. Les autres dorment : ils gardent leur dernière image sans la
## redessiner, et se réveillent dès qu'on se tourne vers eux. Réglages : « ecrans » de data/prototype.json.

## Premier calque des modules d'un étage. La colonne, qui les traverse tous, reste sur le calque 1.
const CALQUE: int = 12

static var _reglages: Dictionary = Reglages.charger("res://data/prototype.json")["ecrans"]


## Vrai si l'écran est au même étage que les yeux du joueur, à portée, et devant lui. Tout près, il reste
## éveillé même dans son dos. « portee » : le réglage qui donne la distance.
static func reveille(ecran: Node3D, portee: String = "portee") -> bool:
	var camera: Camera3D = ecran.get_viewport().get_camera_3d()
	if camera == null:
		return false
	return visible_de(camera.global_transform, ecran.global_position, portee)


## Calques à dessiner pour des yeux à cette hauteur : ceux de leur étage, et de deux étages entre les deux.
static func calques(y: float, sols: Array) -> int:
	var masque: int = 0
	for n: int in sols.size():
		if y > float(sols[n]) - float(_reglages["etage"][0]) and y < float(sols[n]) + float(_reglages["etage"][1]):
			masque |= 1 << (CALQUE + n)
	return masque


## Les calques de tous les étages.
static func tous_les_calques(etages: int) -> int:
	return ((1 << etages) - 1) << CALQUE


static func visible_de(yeux: Transform3D, point: Vector3, portee: String = "portee") -> bool:
	var ecart: Vector3 = point - yeux.origin
	if absf(ecart.y) > float(_reglages["hauteur"]) or ecart.length() > float(_reglages[portee]):
		return false
	return ecart.length() < float(_reglages["tout_pres"]) or ecart.dot(-yeux.basis.z) > 0.0
