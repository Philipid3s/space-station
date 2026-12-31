class_name Extincteur
extends LanceFlammes
## Règles d'un extincteur, sans affichage : un jet qui se vise comme la flamme, sans hydrogène et sans brûler
## l'air. Il se recharge tout seul, accroché au mur.


func tirer(delta: float) -> bool:
	if charge <= 0.0:
		return false
	charge = maxf(0.0, charge - float(_regles["capacite"]) * delta / float(_regles["secondes_de_jet"]))
	return true


func recharger(delta: float) -> void:
	charge = minf(float(_regles["capacite"]), charge + float(_regles["capacite"]) * delta / float(_regles["secondes_de_plein"]))
