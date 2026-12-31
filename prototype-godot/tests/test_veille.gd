extends CasTest
## Un écran que le joueur ne peut pas voir ne se redessine pas. Réglages : « ecrans » de prototype.json.


func test_seul_l_etage_du_joueur_est_dessine() -> void:
	var sols: Array = [0.0, 9.0, 18.0]
	var etage: Callable = func(n: int) -> int: return 1 << (Veille.CALQUE + n)
	for n: int in 3:
		verifier_egal(Veille.calques(sols[n] + 1.65, sols), etage.call(n), "debout au niveau %d, lui seul" % n)
	verifier_egal(Veille.calques(6.0, sols), etage.call(0) | etage.call(1), "sur l'échelle, les deux étages voisins")
	for y: int in 20:
		verifier(Veille.calques(y, sols) != 0, "jamais rien du tout, à %d mètres" % y)


func test_un_ecran_dort_hors_de_la_vue() -> void:
	# Le joueur regarde vers -Z, les yeux à 1,65 m.
	var yeux: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0, 1.65, 0))
	verifier(Veille.visible_de(yeux, Vector3(0, 1.5, -6)), "devant lui, il marche")
	verifier(Veille.visible_de(yeux, Vector3(5, 1.5, -3)), "au bord de la vue aussi")
	verifier(not Veille.visible_de(yeux, Vector3(0, 1.5, 6)), "dans son dos, il dort")
	verifier(Veille.visible_de(yeux, Vector3(0, 1.5, 1.5)), "sauf tout près")
	verifier(not Veille.visible_de(yeux, Vector3(0, 1.5, -40)), "trop loin, il dort")
	verifier(not Veille.visible_de(yeux, Vector3(0, 5.5, -2)), "à un autre étage, il dort")
	verifier(Veille.visible_de(yeux, Vector3(0, 1.5, -12)) and not Veille.visible_de(yeux, Vector3(0, 1.5, -12), "portee_cameras"), "les caméras s'arrêtent plus tôt")
