extends SceneTree
## Joue la visite de la station comme le ferait Julien : touches, regard et bouton d'interaction.
## Code de sortie : 0 si tout le trajet passe, 1 sinon.
##
## Après la visite, le joueur est poussé au hasard contre les murs de chaque pièce, pour vérifier
## qu'il ne traverse rien. Le tirage est fixe : deux lancements donnent le même résultat.

const IMAGES: int = 60

var _station: Station
var _joueur: Joueur
var _ascenseur: AscenseurVue
var _echecs: PackedStringArray = []


func _initialize() -> void:
	# Ne pas lire ni changer les choix de Julien.
	Reglages.fichier_choix = "user://choix-essai-%d.cfg" % OS.get_process_id()
	Ajustements.fichier = "user://lumieres-essai-%d.json" % OS.get_process_id()
	_station = (load("res://scenes/station.tscn") as PackedScene).instantiate()
	root.add_child(_station)
	await _attendre(0.5)
	_joueur = _station.get_node("Joueur")
	_ascenseur = _station.get_node("colonne/Ascenseur_personnel")
	# Aucune fuite au hasard pendant la visite : la partie « fuites » les déclenche elle-même.
	_station.fuites.attente = INF
	_station.defense.intrus.attente = INF
	_station.defense.incendie.attente = INF
	_station.defense.pannes.attente = INF
	# « -- visite », « -- algues » ou « -- murs » ne joue qu'une partie, pour les lancer en même temps.
	# « -- en » joue la même chose en anglais, et liste à la fin les textes affichés sans traduction.
	var parties: PackedStringArray = OS.get_cmdline_user_args()
	if "en" in parties:
		parties.remove_at(parties.find("en"))
		Langue.appliquer("en")
	if parties.is_empty() or "visite" in parties:
		await _visiter()
	if parties.is_empty() or "courant" in parties:
		await _couper_le_courant()
	if parties.is_empty() or "algues" in parties:
		await _faire_une_portion()
	if parties.is_empty() or "fuites" in parties:
		await _reparer_les_fuites()
	if parties.is_empty() or "coupures" in parties:
		await _essayer_les_coupures()
	if parties.is_empty() or "etage" in parties:
		await _visiter_etage()
	if parties.is_empty() or "menu" in parties:
		await _regler_la_journee()
		await _commencer_une_partie()
	if parties.is_empty() or "glace" in parties:
		await _refaire_de_l_air()
	if parties.is_empty() or "poste" in parties:
		await _commander_du_local_technique()
	if parties.is_empty() or "terminaux" in parties:
		await _repondre_depuis_les_etages()
	if parties.is_empty() or "chantier" in parties:
		await _agrandir_la_station()
	if parties.is_empty() or "carburant" in parties:
		await _vendre_du_carburant()
	if parties.is_empty() or "machine" in parties:
		await _servir_a_la_machine()
	if parties.is_empty() or "intrus" in parties:
		await _chasser_le_blob()
	if parties.is_empty() or "depannage" in parties:
		await _depanner()
	if parties.is_empty() or "sac" in parties:
		await _ranger_le_sac()
	if parties.is_empty() or "lavage" in parties:
		await _laver_au_jet()
	if parties.is_empty() or "essais" in parties:
		await _jouer_les_scenarios()
	if parties.is_empty() or "lecons" in parties:
		await _suivre_les_lecons()
	if parties.is_empty() or "discussion" in parties:
		await _discuter()
	if parties.is_empty() or "murs" in parties:
		await _bousculer()
	for echec: String in _echecs:
		print("ECHEC  " + echec)
	if Langue.courante() != "fr":
		for texte: String in Langue.catalogue(Langue.courante()).manquants:
			print("NON TRADUIT  " + texte.c_escape())
	print("Parcours : %d échecs" % _echecs.size())
	quit(1 if _echecs.size() > 0 else 0)


func _visiter() -> void:
	# Les quatre modules du haut.
	await _aller_dans("cuisine", [Vector2(0, 0.8), Vector2(0, -6.1), Vector2(4.2, -6.2), Vector2(4.2, -9.2), Vector2(-2, -9.3)])
	await _aller_dans("cuisine", [Vector2(4.2, -9.2), Vector2(4.2, -6.2), Vector2(0, -6.1), Vector2(0, 0.8)])
	await _aller_dans("culture", [Vector2(0, 0.8), Vector2(0, -4.0), Vector2(0, -7.4), Vector2(0, 0.8)])
	await _aller([Vector3(0, 9, 3.7)])
	await _aller_dans("technique", [Vector2(0, 0.8), Vector2(0, -2.0), Vector2(0, -8.0), Vector2(-3.4, -9.7), Vector2(0, -8.0), Vector2(2.6, -7.8)])
	await _aller_dans("technique", [Vector2(0, -7.0), Vector2(0, -2.0), Vector2(0, 0.8)])
	_verifier(_joueur.nombre_de_pas > 30, "la marche fait des bruits de pas (%d)" % _joueur.nombre_de_pas)
	await _visiter_sanitaire()

	# Descente en ascenseur jusqu'à la baie.
	await _aller([Vector3(-3.3, 9, 0), Vector3(-2.4, 9, 3.0), Vector3(-0.65, 9, 3.4), Vector3(-0.65, 9, 1.1)])
	await _utiliser(_ascenseur.get_node("Cabine/Commande_0"))
	await _attendre(9.0)
	_verifier(absf(_joueur.global_position.y) < 0.1, "l'ascenseur amène le joueur en bas")
	await _aller([Vector3(-0.65, 0, 3.4), Vector3(-2.4, 0, 3.0), Vector3(-3.3, 0, 0), Vector3(-1.8, 0, -3.4)])
	await _passer_le_portail()
	await _aller_dans("bras_a", [Vector2(0, 0.6), Vector2(0, -6), Vector2(0, -11.5)])
	await _aller_dans("baie_a1", [Vector2(0, -2.0), Vector2(0.4, -4.6)])
	var sas: Porte = _station.get_node("baie_a1/Porte_sas")
	await _utiliser(sas.get_node("Bouton_salle"))
	await _attendre(1.5)
	await _aller_dans("baie_a1", [Vector2(0, -4.8), Vector2(0, -7.4)])
	await _utiliser(sas.get_node("Bouton_sas"))
	await _attendre(1.5)
	_verifier(not sas.ouverte, "le sas se referme derrière le joueur")
	await _utiliser(sas.get_node("Bouton_sas"))
	await _attendre(1.5)
	await _aller_dans("baie_a1", [Vector2(0, -4.6), Vector2(0, -0.5)])
	await _aller_dans("bras_a", [Vector2(0, -6), Vector2(0, 0.6)])
	await _revenir_par_la_porte_du_personnel()

	# Ascenseur coupé : la cabine ne répond plus, retour par l'échelle.
	await _aller([Vector3(-1.8, 0, -3.4), Vector3(-3.3, 0, 0), Vector3(-2.4, 0, 3.0), Vector3(-1.4, 0, 3.5)])
	await _utiliser(_ascenseur.get_node("Coupure_0"))
	_verifier(not _ascenseur.logique.en_service, "la coupure arrête l'ascenseur")
	await _aller([Vector3(-0.65, 0, 3.4), Vector3(-0.65, 0, 1.1)])
	_verifier(not (_ascenseur.get_node("Cabine/Commande_1") as Interactif).actif, "la commande est éteinte")
	await _aller([Vector3(-0.65, 0, 3.4)])
	await _ouvrir_l_issue(0)
	await _aller([Vector3(0.85, 0, 1.45)])
	var echelle: Echelle = _station.get_node("colonne/Echelle_0")
	await _utiliser(echelle.get_node("Prise"))
	_verifier(_joueur.echelle == echelle, "le joueur prend l'échelle")
	await _appuyer("avancer", 6.5)
	_verifier(_joueur.echelle == null and _joueur.global_position.y > 8.9, "l'échelle ramène le joueur en haut")
	await _ouvrir_l_issue(1, true)
	await _aller([Vector3(0.85, 9, 3.4)])

	# Marcher dans le puits : l'échelle rattrape le joueur, qui descend et repart à pied.
	_regarder(Vector3(0.85, 10, 0.45))
	await _appuyer("avancer", 1.2)
	_verifier(_joueur.echelle == echelle, "l'échelle rattrape le joueur dans le puits")
	await _appuyer("reculer", 6.5)
	_verifier(_joueur.echelle == null and absf(_joueur.global_position.y) < 0.1, "l'échelle lâche le joueur en bas")
	await _aller([Vector3(0.85, 0, 3.3), Vector3(0.85, 0, 1.45)])

	# Lâcher la touche juste avant le sol ne laisse pas accroché.
	await _utiliser(echelle.get_node("Prise"))
	await _appuyer("avancer", 1.0)
	await _appuyer("reculer", 0.9)
	_verifier(_joueur.echelle == null, "on quitte l'échelle en arrivant près du sol")
	await _aller([Vector3(0.85, 0, 3.3), Vector3(0.85, 0, 1.45)])

	# La touche d'interaction fait descendre de l'échelle près du sol, pas au milieu.
	await _utiliser(echelle.get_node("Prise"))
	await _appuyer("avancer", 0.4)
	await _interagir()
	_verifier(_joueur.echelle == null, "la touche d'interaction quitte l'échelle près du sol")
	await _attendre(0.5)
	await _aller([Vector3(0.85, 0, 3.3), Vector3(0.85, 0, 1.45)])
	await _utiliser(echelle.get_node("Prise"))
	await _appuyer("avancer", 2.4)
	await _interagir()
	_verifier(_joueur.echelle == echelle, "au milieu, on reste accroché")

	# En gardant la touche enfoncée en haut, on ne retombe pas dans le puits.
	await _appuyer("avancer", 6.0)
	_verifier(_joueur.echelle == null and _joueur.global_position.y > 8.9, "on reste sur le palier du haut")
	await _aller([Vector3(0.85, 9, 3.4), Vector3(0.85, 9, 1.65)])
	await _utiliser(echelle.get_node("Prise_haut"))
	await _appuyer("reculer", 6.5)
	_verifier(_joueur.echelle == null and absf(_joueur.global_position.y) < 0.1, "l'échelle descend aussi")

	# Remise en service et appel de la cabine depuis l'autre niveau.
	await _aller([Vector3(0.85, 0, 3.6)])
	var issue: PorteManuelle = _station.get_node("colonne/Issue_0")
	await _utiliser(issue.get_node("Battant/Barre_dedans"))
	await _attendre(1.0)
	_verifier(issue.est_fermee(), "l'issue de secours se referme à la main")
	_regarder(Vector3(0.85, 1.5, 0))
	await _appuyer("avancer", 1.0)
	_verifier(_joueur.global_position.z > 2.4, "fermée, elle arrête le joueur")
	await _aller([Vector3(-1.4, 0, 3.5)])
	await _utiliser(_ascenseur.get_node("Coupure_0"))
	_ascenseur.logique.appeler(1)
	await _attendre(9.0)
	_verifier(_ascenseur.logique.niveau == 1, "la cabine repart en haut à vide")
	await _aller([Vector3(-0.3, 0, 3.5)])
	await _utiliser(_ascenseur.get_node("Appel_0"))
	var voyant: Voyant = _ascenseur.get_node("Appel_0/Voyant")
	_verifier(voyant.material_override == voyant.orange, "le voyant d'appel passe à l'orange")
	_verifier((_ascenseur.get_node("Etat_0") as Label3D).text == "ARRIVE", "le panneau annonce l'ascenseur")
	await _attendre(9.0)
	_verifier(_ascenseur.logique.niveau == 0, "le bouton d'appel fait venir la cabine")
	await _aller([Vector3(-0.65, 0, 3.4), Vector3(-0.65, 0, 1.1)])
	await _utiliser(_ascenseur.get_node("Cabine/Commande_1"))
	await _attendre(9.0)
	_verifier(absf(_joueur.global_position.y - 9.0) < 0.1, "l'ascenseur remonte le joueur")
	await _aller([Vector3(-0.65, 9, 3.4)])
	await _prendre_l_ascenseur_des_clients()


## Le grand ascenseur relie l'arrimage aux pièces communes, et ne monte pas chez le joueur.
func _prendre_l_ascenseur_des_clients() -> void:
	var grand: AscenseurVue = _station.get_node("colonne/Ascenseur_clients")
	_verifier(grand.logique.niveau == 0 and not grand.has_node("Cabine/Commande_2"), "il attend à l'arrimage, sans bouton pour le niveau 2")
	await _aller([Vector3(-2.4, 9, 3.0), Vector3(-3.3, 9, 0), Vector3(-1.2, 9, -3.6)])
	await _utiliser(grand.get_node("Appel_1"))
	await _attendre(9.0)
	_verifier(grand.logique.niveau == 1 and _ascenseur.logique.niveau == 1, "chacun répond à son propre bouton")
	await _aller([Vector3(0, 9, -3.4), Vector3(0, 9, -1.2)])
	await _utiliser(grand.get_node("Cabine/Commande_0"))
	await _attendre(9.0)
	_verifier(absf(_joueur.global_position.y) < 0.1 and _ascenseur.logique.niveau == 1, "il descend sans déranger celui du personnel")
	await _aller([Vector3(0, 0, -3.4)])


## Pousse ou tire la barre de l'issue de secours de ce niveau, si elle est fermée.
func _ouvrir_l_issue(niveau: int, dedans: bool = false) -> void:
	var issue: PorteManuelle = _station.get_node("colonne/Issue_%d" % niveau)
	if not dedans:
		await _aller([Vector3(0.85, _joueur.global_position.y, 3.5)])
	if issue.ouverte:
		return
	await _utiliser(issue.get_node("Battant/Barre_dedans" if dedans else "Battant/Barre_dehors"))
	await _attendre(1.0)
	_verifier(issue.est_ouverte(), "l'issue de secours du niveau %d s'ouvre à la main" % niveau)


## Un vaisseau s'arrime : le joueur contrôle ses deux visiteurs, puis prend la porte du personnel.
func _passer_le_portail() -> void:
	var arrimage: Arrimage = _station.arrimage
	var portail: PortailVue = _station.get_node("controle/Portail")
	var porte: Porte = portail.get_node("Porte")
	var poste: PosteVue = _station.get_node("controle/Mur_portail/Pupitre_portail")
	var pupitre: PupitreVisiteurs = poste.logique
	var panneau: Label3D = _station.get_node("baie_a1/Texte_exterieur")
	await _aller_dans("controle", [Vector2(0, 0.8), Vector2(0, -2.2), Vector2(2.6, -2.3)])
	_verifier(not porte.ouverte and pupitre.visiteur() == null, "le portail est verrouillé, personne ne se présente")
	arrimage.refuser()
	arrimage.attente = 0.0
	await _attendre(0.2)
	arrimage.clients = 2
	arrimage.accepter()
	_verifier(panneau.text.contains("À QUAI"), "la porte du sas porte le nom du vaisseau")
	await _s_asseoir(poste)
	_verifier(pupitre.visiteur() == null, "pas de fiche tant que personne n'est au guichet")
	await _attendre_que(func() -> bool: return pupitre.visiteur() != null, 40.0)
	_verifier(_joueur.terminal == poste and pupitre.visiteur() == arrimage.visiteurs[0], "la fiche du premier visiteur s'affiche")
	await _toucher("droite")
	await _toucher("interagir")
	_verifier(arrimage.visiteurs.size() == 1 and not pupitre.accorde and not portail.logique.ouvert, "refusé, il n'entre pas")
	await _attendre_que(func() -> bool: return pupitre.visiteur() == arrimage.visiteurs[0], 30.0)
	_verifier((_station.get_node("Voix") as VoixStation).dite.begins_with("Visiteurs au portail"), "la voix annonce les visiteurs")
	_verifier(pupitre.visiteur() == arrimage.visiteurs[0], "la fiche du suivant la remplace")
	await _toucher("interagir")
	await _attendre_que(func() -> bool: return porte.est_ouverte(), 6.0)
	_verifier(porte.est_ouverte() and arrimage.visiteurs.is_empty(), "autorisé, le portail s'ouvre pour lui")
	await _attendre_que(func() -> bool: return porte.est_fermee() and portail.logique.passages == 1, 12.0)
	_verifier(porte.est_fermee() and portail.logique.passages == 1, "le portail se verrouille après une personne")
	_verifier(pupitre.visiteur() == null, "l'écran attend le prochain")
	await _toucher("ui_cancel")
	await _attendre(0.6)
	arrimage.attente = 0.0
	# Le vaisseau attend que son client soit revenu à bord.
	await _attendre_que(func() -> bool: return arrimage.etat == Arrimage.Etat.LIBRE, 120.0)
	await _attendre(0.2)
	_verifier(panneau.text == "AUCUN VAISSEAU", "le vaisseau parti, le sas l'indique")
	var personnel: Porte = _station.get_node("controle/Porte_personnel")
	await _aller_dans("controle", [Vector2(0, -2.0), Vector2(-1.7, -2.4)])
	await _utiliser(personnel.get_node("Bouton_station"))
	await _attendre(1.2)
	await _aller_dans("controle", [Vector2(-1.95, -2.5), Vector2(-1.95, -4.6)])
	await _utiliser(personnel.get_node("Bouton_visiteurs"))
	await _attendre(1.2)
	_verifier(personnel.est_fermee(), "la porte du personnel se referme derrière lui")
	await _aller_dans("controle", [Vector2(0, -5.0), Vector2(0, -7.0)])


func _revenir_par_la_porte_du_personnel() -> void:
	var porte: Porte = _station.get_node("controle/Porte_personnel")
	await _aller_dans("controle", [Vector2(0, -6.0), Vector2(-1.7, -4.8)])
	await _utiliser(porte.get_node("Bouton_visiteurs"))
	await _attendre(1.2)
	await _aller_dans("controle", [Vector2(-1.95, -4.6), Vector2(-1.95, -2.5)])
	await _utiliser(porte.get_node("Bouton_station"))
	await _attendre(1.2)
	_verifier(porte.est_fermee(), "la porte du personnel se referme")
	await _aller_dans("controle", [Vector2(0, -1.4), Vector2(0, 0.8)])


## Niveau 2 : ascenseur, bureau, chambre, puis descente par l'échelle jusqu'en bas, palier par palier.
func _visiter_etage() -> void:
	_joueur.global_position = Vector3(-0.65, 9.05, 3.4)
	await _attendre(0.3)
	if _ascenseur.logique.niveau != 1:
		_ascenseur.logique.appeler(1)
		await _attendre(9.0)
	await _aller([Vector3(-0.65, 9, 1.1)])
	await _utiliser(_ascenseur.get_node("Cabine/Commande_2"))
	await _attendre(9.0)
	_verifier(absf(_joueur.global_position.y - 18.0) < 0.1, "l'ascenseur monte au niveau 2")
	# Le bureau est juste en face de la porte.
	await _aller([Vector3(-0.65, 18, 3.4)])
	await _aller_dans("bureau", [Vector2(0, 0.8), Vector2(0, -2.0), Vector2(-1.6, -4.0), Vector2(0, -3.6), Vector2(1.6, -4.0)])
	await _commander_de_l_eau()
	await _recevoir_un_vaisseau()
	await _aller_dans("bureau", [Vector2(0, -2.0), Vector2(0, 0.8)])
	await _aller([Vector3(2.4, 18, 3.0), Vector3(3.3, 18, 0)])
	await _aller_dans("chambre", [Vector2(0, 0.8), Vector2(0, -2.0), Vector2(-1.2, -2.8), Vector2(0.9, -3.4), Vector2(0, -2.0), Vector2(0, 0.8)])
	await _regarder_la_chaine()

	var haute: Echelle = _station.get_node("colonne/Echelle_1")
	var basse: Echelle = _station.get_node("colonne/Echelle_0")
	await _aller([Vector3(3.3, 18, 0), Vector3(2.4, 18, 3.0)])
	await _ouvrir_l_issue(2)
	await _aller([Vector3(0.85, 18, 1.65)])
	await _utiliser(haute.get_node("Prise_haut"))
	await _appuyer("reculer", 5.4)
	_verifier(_joueur.echelle == null and absf(_joueur.global_position.y - 9.0) < 0.1, "l'échelle dépose au palier du niveau 1")
	await _ouvrir_l_issue(1, true)
	await _aller([Vector3(0.85, 9, 3.4), Vector3(0.85, 9, 1.65)])
	await _utiliser(haute.get_node("Prise"))
	_verifier(_joueur.echelle == haute, "du palier, on peut remonter")
	await _appuyer("avancer", 6.5)
	_verifier(_joueur.echelle == null and _joueur.global_position.y > 17.9, "jusqu'au niveau 2")
	await _aller([Vector3(0.85, 18, 3.4)])
	_regarder(Vector3(0.85, 19, 0.45))
	await _appuyer("avancer", 1.2)
	_verifier(_joueur.echelle == haute, "le puits du niveau 2 rattrape le joueur")
	await _appuyer("reculer", 5.4)
	await _aller([Vector3(0.85, 9, 3.4), Vector3(0.85, 9, 1.65)])
	await _utiliser(basse.get_node("Prise_haut"))
	_verifier(_joueur.echelle == basse, "du palier, on peut aussi descendre")
	await _appuyer("reculer", 6.5)
	_verifier(_joueur.echelle == null and absf(_joueur.global_position.y) < 0.1, "jusqu'en bas")
	await _ouvrir_l_issue(0, true)
	await _aller([Vector3(0.85, 0, 3.3)])


## S'assoit au terminal et y commande de l'eau, puis un recycleur.
func _commander_de_l_eau() -> void:
	var s: Simulation = _station.simulation
	var terminal: PosteVue = _terminal()
	await _aller([(terminal.get_parent() as Node3D).global_transform * Vector3(0.8, 0, 1.3)])
	var place: Vector3 = _joueur.global_position
	await _s_asseoir()
	_verifier(_joueur.terminal == terminal, "le joueur s'assoit au terminal")
	var bureau: Node3D = _station.get_node("bureau")
	_verifier(bureau.find_children("*", "EcranSuivi", true, false).size() == 3, "autour, il ne reste que trois jauges")
	# Une droite qui part du bureau s'arrête à la vitre ; sans elle, elle sortirait dans l'espace.
	var dehors: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(bureau.to_global(Vector3(0, 1.7, -3)), bureau.to_global(Vector3(-6.48, 1.7, -8.8)))
	var touche: Dictionary = _joueur.get_world_3d().direct_space_state.intersect_ray(dehors)
	_verifier(not touche.is_empty() and String((touche["collider"] as Node).name).begins_with("Vitre"), "la baie vitrée donne sur l'extérieur")
	for i: int in Terminal.TITRES.size():
		if (terminal.logique as Terminal).page != Terminal.Page.RESSOURCES:
			await _toucher("droite")
	_verifier(terminal.logique.titre() == "RESSOURCES" and terminal.logique.lignes().size() > 8, "les réserves sont dans leur page")
	var argent: float = s.reserves["argent"]
	await _valider_au_terminal(Terminal.Page.COMMANDES, "commander:eau")
	_verifier(_station.commandes.article == "eau" and s.reserves["argent"] < argent, "l'eau est commandée et payée")
	argent = s.reserves["argent"]
	await _toucher("interagir")
	_verifier(s.reserves["argent"] == argent and terminal.logique.message != "", "une seule livraison à la fois")
	_station.commandes.attente = s.heures(1.0)
	var avant: float = s.reserves["eau_propre"]
	await _attendre(1.5)
	_verifier(s.reserves["eau_propre"] > avant + 90.0, "la livraison remplit la cuve")
	await _ouvrir_le_module("technique", Terminal.AMELIORATIONS, "ameliorer:recycleur")
	_verifier(_station.ameliorations.article == "recycleur", "un meilleur recycleur est commandé")
	_station.ameliorations.attente = s.heures(1.0)
	await _attendre(1.5)
	_verifier(s.niveaux_machines["filtration"] == 1, "il remplace l'ancien à la livraison")
	for i: int in 3:
		await _toucher("ui_cancel")
	# Les deux écrans du mur de gauche sont des améliorations du bureau.
	var murs: Array[Node3D] = [_station.get_node("bureau/Mur_plan"), _station.get_node("bureau/Mur_air")]
	_verifier(not murs[0].visible and not murs[1].visible, "au départ, rien au mur de gauche du bureau")
	s.ajouter("argent", 200.0)
	await _ouvrir_le_module("bureau", Terminal.AMELIORATIONS, "ameliorer:ecran_plan")
	_verifier(_station.ameliorations.article == "ecran_plan" and not murs[0].visible, "le plan mural est commandé, pas encore posé")
	_station.ameliorations.attente = s.heures(1.0)
	await _attendre(1.5)
	_verifier(murs[0].visible and not murs[1].visible, "il est posé, l'autre non")
	await _valider_au_terminal(Terminal.Page.STATION, "ameliorer:ecran_air")
	_station.ameliorations.attente = s.heures(1.0)
	await _attendre(1.5)
	_verifier(murs[1].visible and _station.ameliorations.manque("ecran_air") == "maximum", "puis l'écran de l'oxygène")
	for i: int in 4:
		await _toucher("ui_cancel")
	await _attendre(0.6)
	await _gerer_les_drones_du_bureau()
	await _aller([(terminal.get_parent() as Node3D).global_transform * Vector3(0.8, 0, 1.3)])
	await _s_asseoir()
	await _ouvrir_le_module("culture", Terminal.COURANT, "module:culture")
	_verifier(not s.est_alimente("culture"), "le terminal coupe un module")
	await _toucher("interagir")
	_verifier(s.est_alimente("culture"), "et le rétablit")
	for i: int in 3:
		await _toucher("ui_cancel")
	_verifier(_joueur.terminal != null, "Échap sort d'abord du sous-menu, du module, puis du plan")
	await _toucher("ui_cancel")
	await _attendre(0.6)
	_verifier(_joueur.terminal == null and not (_station.get_node("Menu") as Menu).visible, "Échap quitte le terminal, sans ouvrir le menu")
	var camera: Camera3D = _joueur.get_node("Camera")
	_verifier(_joueur.global_position.distance_to(place) < 0.1 and camera.position.distance_to(Vector3(0, 1.62, 0)) < 0.01,
		"le joueur se relève où il était")


## Le terminal des drones n'est là qu'une fois acheté ; il commande alors les drones du hangar.
func _gerer_les_drones_du_bureau() -> void:
	var s: Simulation = _station.simulation
	var mur: Node3D = _station.get_node("bureau/Mur_drones")
	var pupitre: PosteVue = mur.get_node("Pupitre_drone")
	_joueur.global_position = mur.global_transform * Vector3(0, 0.05, 1.2)
	_regarder(pupitre.global_position)
	await _attendre(0.3)
	_verifier(not mur.visible and _joueur.cible == null, "pas encore acheté, le terminal des drones ne se vise pas")
	s.ameliorer("ecran_drones")
	await _attendre(0.3)
	_verifier(mur.visible and _joueur.cible == pupitre.get_node("Commande"), "acheté, on peut s'y asseoir")
	await _s_asseoir(pupitre)
	var drone: Drone = _station.hangar.drones[0]
	var avant: bool = drone.autonome
	_verifier(pupitre.logique.titre() == "DRONES" and pupitre.logique.lignes()[1]["titre"].contains("Mode"), "il montre les drones de la station")
	await _toucher("reculer")
	await _toucher("interagir")
	_verifier(drone.autonome != avant, "il change le mode d'un drone du hangar")
	await _toucher("interagir")
	await _toucher("ui_cancel")
	await _attendre(0.6)


## Règle la taxe, autorise un vaisseau au terminal et vérifie que ses clients se servent en payant.
func _recevoir_un_vaisseau() -> void:
	var s: Simulation = _station.simulation
	var arrimage: Arrimage = _station.arrimage
	await _s_asseoir()
	await _valider_au_terminal(Terminal.Page.ADMINISTRATION, "regler:taxe")
	await _toucher("droite")
	_verifier(arrimage.taxe == 15.0, "le joueur monte la taxe")
	await _toucher("gauche")
	_verifier(arrimage.taxe == 10.0, "puis la baisse")
	await _toucher("ui_cancel")
	_verifier(_joueur.terminal != null and not _terminal().logique.en_reglage, "Échap finit le réglage sans quitter l'écran")
	if arrimage.etat == Arrimage.Etat.LIBRE:
		arrimage.attente = 0.0
		await _attendre(0.2)
	_verifier(arrimage.etat == Arrimage.Etat.APPEL, "un vaisseau appelle")
	await _attendre(3.0)
	_verifier((_station.get_node("Voix") as VoixStation).dite.begins_with("Vaisseau en approche"), "la voix l'annonce")
	await _valider_au_terminal(Terminal.Page.ADMINISTRATION, "regler:taxe")
	await _toucher("droite")
	_verifier(arrimage.taxe == 15.0 and arrimage.taxe_due == 10.0, "la taxe montée après l'appel ne le concerne pas")
	await _toucher("interagir")
	s.ajouter("pate", 5.0)
	s.ajouter("jus", 5.0)
	var argent: float = s.reserves["argent"]
	await _valider_au_terminal(Terminal.Page.ARRIMAGE, "accepter")
	_verifier(arrimage.etat == Arrimage.Etat.A_QUAI and s.reserves["argent"] == argent + 10.0, "il paie la taxe")
	var quai: EcranMoniteur = _station.get_node("controle/Mur_arrimage/Moniteur")
	_verifier(quai.contenu.lignes()[0]["valeur"] == arrimage.vaisseau and quai.allume(), "l'écran du contrôle donne son nom")
	_verifier(arrimage.visiteurs.size() == arrimage.clients and arrimage.envies.is_empty(), "ses clients attendent au portail")
	while arrimage.laisser_entrer():
		pass
	var foule: Clientele = _station.clientele.logique
	var assis: Array[bool] = [false]
	await _attendre_que(func() -> bool:
		assis[0] = assis[0] or foule.clients.any(func(c: Client) -> bool: return c.etat == Client.Etat.MANGE and c.est_assis())
		return assis[0], 150.0)
	_verifier(assis[0], "un client s'assoit à table pour manger")
	_verifier((s.reserves["pate"] < 5.0 or s.reserves["jus"] < 5.0) and s.reserves["argent"] > argent + 10.0, "un client se sert et paie")
	_verifier(_station.journal.messages.any(func(m: Dictionary) -> bool: return String(m["texte"]).contains(arrimage.vaisseau)),
		"sa demande est dans les messages")
	_surveiller()
	await _toucher("ui_cancel")
	await _attendre(0.6)
	await _choisir_une_camera()
	await _s_asseoir()
	s.couper_module("bureau")
	await _attendre(1.0)
	_verifier(_joueur.terminal == null, "sans courant, le terminal rend la main")
	await _attendre(0.3)
	_verifier(_joueur.cible == null, "et on ne peut plus s'y asseoir")
	s.retablir_module("bureau")
	await _attendre(0.5)


## Les quatre écrans de surveillance suivent chacun une pièce, et perdent l'image sans courant.
func _surveiller() -> void:
	var ecrans: Array[Node] = _station.get_node("bureau").find_children("*", "EcranCamera", true, false)
	_verifier(ecrans.size() == 4 and ecrans.all(func(e: Node) -> bool: return (e as EcranCamera).en_direct()),
		"les quatre caméras montrent leur pièce")
	_station.simulation.couper_module("culture")
	_verifier(ecrans.filter(func(e: Node) -> bool: return not (e as EcranCamera).en_direct()).size() == 1,
		"une pièce sans courant ne se voit plus")
	_station.simulation.retablir_module("culture")


## Assis à la régie, choisit une autre caméra pour le premier écran.
func _choisir_une_camera() -> void:
	var regie: PosteVue = _station.get_node("bureau").find_child("Regie", true, false)
	await _s_asseoir(regie)
	_verifier(_joueur.terminal == regie, "le joueur s'assoit à la régie")
	var choix: Array[int] = (regie.logique as RegieCameras).choix
	var avant: int = choix[0]
	await _toucher("droite")
	await _attendre(0.5)
	_verifier(choix[0] != avant, "la touche droite change la caméra du premier écran")
	var ecrans: Array[Node] = _station.get_node("bureau").find_children("*", "EcranCamera", true, false)
	_verifier(ecrans.all(func(e: Node) -> bool: return (e as EcranCamera).en_direct()), "les quatre écrans ont une image")
	await _toucher("ui_cancel")
	await _attendre(0.6)
	_verifier(_joueur.terminal == null, "et se relève")


## Envoie le drone depuis le hangar, attend sa glace, puis lance l'électrolyseur au local technique.
func _refaire_de_l_air() -> void:
	var s: Simulation = _station.simulation
	_station.arrimage.attente = INF
	_joueur.global_position = _station.plan.poses["colonne"] * Vector3(0, 0.05, 2.4)
	await _attendre(0.3)
	await _aller_dans("hangar", [Vector2(0, 0.8), Vector2(0, -1.2)])
	_verifier(_station.get_node("hangar").find_children("*", "CameraSecurite", true, false).size() == 1, "le hangar est filmé")
	var pupitre: PosteVue = _station.get_node("hangar").find_child("Pupitre_drone", true, false)
	await _aller([(pupitre.get_parent() as Node3D).global_transform * Vector3(0.5, 0, 1.3)])
	await _s_asseoir(pupitre)
	await _toucher("interagir")
	var appareil: Node3D = _station.get_node("hangar/Rack/Place_1/Appareil")
	var hangar: Hangar = _station.hangar
	var drone: Drone = hangar.drones[0]
	await _attendre(9.0)
	_verifier(appareil.visible and drone.place > 0.9 and hangar.exterieure == 0.0, "le drone descend du rack et entre dans le sas")
	await _attendre(14.0)
	_verifier(hangar.en_manoeuvre == null and hangar.exterieure == 0.0, "le sas se referme derrière lui")
	_verifier(drone.etat() == Drone.Etat.EN_VOL and not appareil.visible, "le drone est parti")
	drone.attente = s.heures(1.0)
	await _attendre(23.0)
	_verifier(appareil.visible and s.reserves["glace"] > 50.0, "il revient avec de la glace")
	var eau: float = s.reserves["eau_propre"]
	await _attendre(8.0)
	_verifier(s.reserves["eau_propre"] > eau + 1.0, "le fondoir en fait de l'eau")
	await _toucher("ui_cancel")
	await _attendre(0.6)
	var machine: ElectrolyseurVue = _station.get_node("technique").find_child("Electrolyse", true, false)
	_joueur.global_position = machine.global_transform * Vector3(0, 0.05, 1.7)
	await _attendre(0.3)
	var oxygene: float = s.reserves["oxygene"]
	await _utiliser(machine.get_node("Commande"))
	await _attendre(5.0)
	_verifier(s.reserves["oxygene"] > oxygene, "l'électrolyseur refait de l'air")
	var cellule: ImageElectrolyseur = machine.get_node("Vue/Ecran")
	_verifier(cellule.tourne and cellule.jours == floori(s.jours_d_air_dans_l_eau()), "son écran donne les jours d'air que contient l'eau")
	var cuve: ImageReservoir = _station.get_node("technique").find_child("Reservoir_hydrogene", true, false).get_node("Vue/Ecran")
	_verifier(cuve.part > 0.0 and cuve.message == "En stock", "l'hydrogène remplit sa cuve")
	_verifier(not s.est_alimente("sanitaire") and s.est_alimente("technique"), "il prend le courant du local sanitaire")
	await _utiliser(machine.get_node("Commande"))
	await _attendre(0.3)
	_verifier(machine.logique.etat() == Electrolyseur.Etat.ARRETE and s.est_alimente("sanitaire"), "arrêté, il le rend")
	# Le diffuseur puise dans le réservoir pour tenir le taux d'oxygène.
	var diffuseur: DiffuseurVue = _station.get_node("technique").find_child("Diffusion", true, false)
	await _aller([diffuseur.global_transform * Vector3(0, 0.05, 1.5)])
	await _utiliser(diffuseur.get_node("Commande"))
	await _attendre(6.0)
	var bas: float = s.taux_oxygene
	_verifier(diffuseur.logique.etat() == Diffuseur.Etat.ARRETE and bas < 20.99, "diffuseur arrêté, le taux d'oxygène baisse")
	var manette: Levier = diffuseur.get_node("Commande/Levier")
	var vert: Node3D = diffuseur.get_node("Commande/Voyant_marche")
	var rouge: Node3D = diffuseur.get_node("Commande/Voyant_arret")
	_verifier(not manette.releve() and rouge.visible and not vert.visible, "levier baissé, voyant rouge")
	await _utiliser(diffuseur.get_node("Commande"))
	await _attendre(4.0)
	_verifier(s.taux_oxygene > bas and s.taux_oxygene > 20.99, "remis en marche, il le remonte")
	_verifier(manette.releve() and vert.visible and not rouge.visible, "levier relevé, voyant vert")
	var niveau: ImageReservoir = _station.get_node("technique").find_child("Reservoir", true, false).get_node("Vue/Ecran")
	_verifier(niveau.valeur == "%d h" % floori(s.heures_d_air()) and niveau.bars > 0, "l'écran du réservoir donne les heures d'air")
	var ecran: EcranAir = diffuseur.get_parent().get_node("Suivi_air")
	_verifier(ecran.suivi.taux().size() > 3, "l'écran trace le taux")
	var petit: EcranMoniteur = _station.get_node("colonne/Mur_alertes_0/Moniteur")
	var alertes: EcranMoniteur = _station.get_node("bureau/Appui_fond/Alertes")
	_verifier(alertes.contenu.lignes() == petit.contenu.lignes() and not petit.contenu.lignes().is_empty(),
		"le bureau montre les mêmes alertes que les petits écrans")
	var double: EcranAir = _station.get_node("bureau/Mur_air/Suivi_air")
	_verifier(double.suivi.taux() == ecran.suivi.taux(), "et celui du bureau trace le même")
	# Le plan mural ne se dessine qu'une fois posé, si le joueur le voit, et seulement si l'état d'une pièce change.
	var avant: Vector3 = _joueur.global_position
	_joueur.global_position = _station.plan.poses["bureau"] * Vector3(1.4, 0.05, -2.2)
	_regarder(_plan_mural().global_position)
	_station.simulation.niveaux_machines["ecran_plan"] = 0
	await _attendre(1.2)
	var avant_pose: int = _plan_mural().images
	await _attendre(1.2)
	_verifier(not _plan_mural().is_visible_in_tree() and _plan_mural().images == avant_pose, "pas encore acheté, il ne coûte rien")
	s.ameliorer("ecran_plan")
	await _attendre(1.2)
	var images: int = _plan_mural().images
	await _attendre(1.5)
	_verifier(images > 0 and _plan_mural().images == images, "rien ne change : le plan mural garde son image")
	s.couper_module("culture")
	await _attendre(1.2)
	_verifier(_plan_mural().images == images + 1, "un module coupé : il se redessine une fois")
	_joueur.rotation.y += PI
	await _attendre(0.2)
	s.retablir_module("culture")
	await _attendre(1.2)
	_verifier(_plan_mural().images == images + 1, "dans le dos du joueur, il dort")
	_regarder(_plan_mural().global_position)
	await _attendre(0.2)
	_verifier(_plan_mural().images == images + 2, "il se réveille dès qu'on le regarde")
	_joueur.global_position = avant
	# Quand l'oxygène manque, le joueur ralentit et sa vue se trouble, puis il s'en remet.
	var flou: ColorRect = _joueur.get_node("Interface/Flou")
	_verifier(not flou.visible, "la vue est nette quand l'air est bon")
	var normale: float = await _vitesse_de_marche()
	diffuseur.logique.actif = false
	s.taux_oxygene = 16.5
	var lente: float = await _vitesse_de_marche()
	_verifier(lente > 0.5 and lente < normale * 0.65, "sans assez d'oxygène, il marche lentement (%.1f, %.1f)" % [normale, lente])
	_verifier(flou.visible and _joueur.vertige > 0.8, "et sa vue se trouble")
	await _attendre(12.0)
	_verifier((_station.get_node("Voix") as VoixStation).dite.contains("Taux d'oxygène"), "la voix annonce le taux trop bas")
	diffuseur.logique.actif = true
	s.taux_oxygene = s.taux_normal()
	await _attendre(0.2)
	_verifier(not flou.visible and is_zero_approx(_joueur.vertige), "l'air revenu, tout redevient net")


## Vitesse atteinte en marchant tout droit au milieu du local technique.
func _vitesse_de_marche() -> float:
	_joueur.global_transform = _station.plan.poses["technique"] * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -2.0))
	Input.action_press("avancer")
	await _attendre(0.8)
	var vitesse: float = _joueur.velocity.length()
	Input.action_release("avancer")
	await _attendre(0.3)
	return vitesse


## Au poste de commande : réacteur coupé puis relancé, une machine arrêtée, l'eau d'un étage fermée.
func _commander_du_local_technique() -> void:
	var s: Simulation = _station.simulation
	var poste: PosteVue = _station.get_node("technique").find_child("Poste_commande", true, false)
	_joueur.global_position = _station.plan.poses["technique"] * Vector3(0, 0.05, -1.2)
	await _attendre(0.3)
	await _aller([(poste.get_parent() as Node3D).global_transform * Vector3(0, 0, 1.4)])
	await _s_asseoir(poste)
	await _toucher("interagir")
	await _attendre(9.0)
	_verifier(s.production == 0.0 and not s.est_alimente("technique"), "le poste coupe le réacteur")
	_verifier(_joueur.terminal == poste, "il marche encore dans le noir")
	await _toucher("interagir")
	await _attendre(11.0)
	_verifier(s.est_alimente("sanitaire"), "et le relance")
	await _toucher("droite")
	await _toucher("reculer")
	await _toucher("interagir")
	var diffuseur: DiffuseurVue = _station.get_node("technique").find_child("Diffusion", true, false)
	_verifier(not diffuseur.logique.actif, "il arrête le diffuseur")
	await _toucher("interagir")
	await _toucher("droite")
	await _toucher("interagir")
	_verifier(not s.vanne_ouverte("sommet"), "il ferme l'eau du niveau 2")
	await _toucher("interagir")
	_verifier(diffuseur.logique.actif and s.vanne_ouverte("sommet"), "et remet tout en service")
	await _toucher("ui_cancel")
	await _attendre(0.6)
	_verifier(_joueur.terminal == null, "le joueur se relève")


## À chaque niveau : lire les messages, puis accepter un vaisseau et en refuser un autre sans monter au bureau.
func _repondre_depuis_les_etages() -> void:
	var arrimage: Arrimage = _station.arrimage
	for numero: int in 3:
		var poste: PosteVue = _station.get_node("colonne/Mur_terminal_%d/Terminal_etage" % numero)
		_joueur.global_position = Vector3(-0.65, numero * 9.0 + 0.05, 3.4)
		await _attendre(0.3)
		await _aller([(poste.get_parent() as Node3D).global_transform * Vector3(0, 0, 1.2)])
		if arrimage.etat == Arrimage.Etat.A_QUAI:
			# L'heure passée, ses clients remontent à bord avant qu'il parte.
			arrimage.attente = 0.0
			await _attendre_que(func() -> bool: return arrimage.etat == Arrimage.Etat.LIBRE, 60.0)
		arrimage.attente = 0.0
		await _attendre(0.3)
		_verifier(arrimage.etat == Arrimage.Etat.APPEL and _station.journal.non_lus > 0, "niveau %d : un vaisseau appelle" % numero)
		var alertes: EcranMoniteur = _station.get_node("colonne/Mur_alertes_%d/Moniteur" % numero)
		_verifier(alertes.allume() and alertes.contenu.lignes().any(func(l: Dictionary) -> bool: return l["titre"] == "Demande d'arrimage"),
			"niveau %d : le petit écran d'alertes le dit" % numero)
		await _s_asseoir(poste)
		_verifier(_joueur.terminal == poste and _station.journal.non_lus == 0, "niveau %d : les messages sont lus" % numero)
		await _toucher("droite")
		if numero >= 1:
			await _toucher("reculer")
		await _toucher("interagir")
		_verifier(arrimage.etat == (Arrimage.Etat.A_QUAI if numero == 0 else Arrimage.Etat.LIBRE),
			"niveau %d : le vaisseau a sa réponse" % numero)
		await _toucher("ui_cancel")
		await _attendre(0.6)
		_verifier(_joueur.terminal == null, "niveau %d : le joueur repart" % numero)


## Canal K-M : la même émission partout, et elle continue quand un écran s'éteint.
func _regarder_la_chaine() -> void:
	var chambre: EcranSalle = _station.get_node("chambre/Appui_ecran/Ecran_salle")
	var salle: EcranSalle = _station.get_node("cuisine").find_children("*", "EcranSalle", true, false)[0]
	_verifier(chambre.allume() and chambre.chaine == salle.chaine, "la chambre et le réfectoire passent la même émission")
	_station.simulation.couper_module("chambre")
	var genre: String = chambre.chaine.genre
	var temps: float = chambre.chaine.temps
	await _attendre(1.0)
	_verifier(not chambre.allume() and salle.allume(), "sans courant, seul l'écran de la chambre s'éteint")
	_verifier(chambre.chaine.genre != genre or absf(chambre.chaine.temps - temps - 1.0) < 0.1, "la chaîne continue, à la bonne vitesse")
	_station.simulation.retablir_module("chambre")
	await _attendre(0.5)


func _plan_mural() -> EcranPlan:
	return _station.get_node("bureau/Mur_plan/Plan_mural")


func _terminal() -> PosteVue:
	return _station.get_node("bureau").find_child("Terminal", true, false)


## Au terminal du bureau, sauf si un autre écran est donné.
func _s_asseoir(poste: PosteVue = _terminal()) -> void:
	await _utiliser(poste.get_node("Commande"))
	await _attendre(0.5)


## Va à un module dans la page Station : son étage, puis le tour de la colonne.
func _aller_au_module(id: String) -> void:
	var logique: Terminal = _terminal().logique
	await _aller_a_l_etage(_station.plan.niveaux.get(id, logique.etage))
	for i: int in logique.cibles().size():
		if logique.module != id:
			await _toucher("droite")
	_verifier(logique.module == id, "le plan mène à « %s »" % id)


func _aller_a_l_etage(etage: String) -> void:
	var logique: Terminal = _terminal().logique
	var etages: Array = (_station.plan.pieces["colonne"]["niveaux"] as Dictionary).keys()
	for i: int in etages.size():
		if logique.etage != etage:
			await _toucher("reculer" if etages.find(etage) < etages.find(logique.etage) else "avancer")


## Va à la page puis à la ligne voulues avec les touches, et valide.
func _valider_au_terminal(page: Terminal.Page, action: String) -> void:
	var logique: Terminal = _terminal().logique
	for i: int in Terminal.TITRES.size():
		if logique.page != page:
			await _toucher("droite")
	for i: int in logique.lignes().size():
		if logique.lignes()[logique.rang()]["action"] != action:
			await _toucher("reculer")
	_verifier(logique.lignes()[logique.rang()]["action"] == action, "la ligne « %s » se choisit au clavier" % action)
	await _toucher("interagir")


## Entre dans la page Station, ouvre ce module puis ce sous-menu, et y valide cette ligne.
func _ouvrir_le_module(id: String, menu: String, action: String) -> void:
	await _valider_au_terminal(Terminal.Page.STATION, "plan")
	await _aller_au_module(id)
	await _toucher("interagir")
	await _valider_au_terminal(Terminal.Page.STATION, "menu:" + menu)
	await _valider_au_terminal(Terminal.Page.STATION, action)


## Achète un module au terminal, attend sa pose, puis va le visiter à pied.
func _agrandir_la_station() -> void:
	var s: Simulation = _station.simulation
	s.ajouter("argent", 3000.0)
	_joueur.global_position = _station.get_node("bureau").to_global(Vector3(0, 0.05, -1.5))
	await _aller([(_terminal().get_parent() as Node3D).global_transform * Vector3(0.8, 0, 1.3)])
	for achat: Array in [["energie", "haut", "colonne", "haut_3"], ["reserve", "haut", "energie_1", "fond"], ["traitement", "haut", "colonne", "haut_1"], ["culture", "sommet", "colonne", "sommet_0"]]:
		await _s_asseoir()
		await _valider_au_terminal(Terminal.Page.STATION, "plan")
		var logique: Terminal = _terminal().logique
		await _aller_a_l_etage(achat[1])
		for i: int in logique.cibles().size():
			var place: Dictionary = {} if logique.place_choisie() < 0 else _station.chantier.emplacements(achat[1])[logique.place_choisie()]
			if place.get("sur") != achat[2] or place.get("raccord") != achat[3]:
				await _toucher("droite")
		await _toucher("interagir")
		await _valider_au_terminal(Terminal.Page.STATION, "batir:" + achat[0])
		_verifier(_station.chantier.piece.get("raccord", "") == achat[3] and _station.chantier.piece["sur"] == achat[2],
			"%s : acheté, à l'emplacement choisi" % achat[0])
		_station.chantier.attente = s.heures(0.5)
		await _attendre(1.0)
		_verifier(_station.has_node(_station.plan.types.keys()[-1]), "%s : posé" % achat[0])
		for i: int in 3:
			if _joueur.terminal != null:
				await _toucher("ui_cancel")
		await _attendre(0.6)
	s.reserves["dechets"] = 2.0
	_verifier(s.production > 70.0 and s.capacite("eau_propre") == 800.0, "le courant et les cuves ont augmenté")
	var bac: BacVue = _station.get_node("culture_2").find_children("*", "BacVue", true, false)[0]
	_verifier(bac.logique != null and s.est_alimente("culture_2"), "la nouvelle culture pousse")
	_verifier(_station._regie.nombre() == _station.find_children("*", "CameraSecurite", true, false).size(), "ses caméras sont à la régie")
	await _aller_dans("bureau", [Vector2(1.2, -3.0), Vector2(0, -1.5), Vector2(0, 0.8)])
	_joueur.global_position = _station.plan.poses["energie_1"] * Vector3(0, 0.05, 1.0)
	await _aller_dans("energie_1", [Vector2(0, -2.0), Vector2(0, -5.8)])
	await _aller_dans("reserve_1", [Vector2(0, -2.0), Vector2(0, -6.0), Vector2(0, 0.5)])
	await _aller_dans("energie_1", [Vector2(0, -2.0), Vector2(0, 0.8)])
	_joueur.global_position = _station.plan.poses["traitement_1"] * Vector3(0, 0.05, 1.0)
	await _aller_dans("traitement_1", [Vector2(0, -2.0), Vector2(0, -6.0)])
	_verifier(s.reserves["dechets"] < 2.0, "le traitement recycle les déchets")
	var enrichissement: TraitementVue = _station.get_node("traitement_1").find_child("Enrichissement", true, false)
	_verifier(enrichissement.get_node("Barres").get_children().any(func(b: Node) -> bool: return (b as Node3D).visible),
		"on les voit dans la piscine")
	_joueur.global_position = enrichissement.global_transform * Vector3(0, 0.05, 1.6)
	await _attendre(0.2)
	await _utiliser(enrichissement.get_node("Commande"))
	_verifier(enrichissement.logique.etat() == Traitement.Etat.ARRETE, "la machine s'arrête à la main")
	for id: String in ["energie_1", "reserve_1", "traitement_1"]:
		_station.fuites.declencher(id, 0)
		var niveau: String = _station.plan.niveaux[id]
		_verifier(_station.fuites.coule(), "%s peut fuir" % id)
		s.fermer_vanne(niveau)
		var point: Interactif = _station.get_node(id).find_children("*", "PointFuite", true, false)[0].get_node("Commande")
		_joueur.global_position = point.global_transform * Vector3(0, -1.15, 1.2)
		await _attendre(0.2)
		_regarder(point.global_position)
		await _attendre(0.2)
		_verifier(_joueur.cible == point, "%s : la fuite s'atteint" % id)
		_station.fuites.souder(100.0)
		s.ouvrir_vanne(niveau)


## Pose un module à vendre sans passer par le terminal, au premier endroit où il tient. Renvoie son nom.
func _poser(type: String, niveaux: Array) -> String:
	for niveau: String in niveaux:
		for place: Dictionary in _station.chantier.emplacements(niveau):
			_station.simulation.reserves["argent"] = 5000.0
			if _station.chantier.acheter(type, place):
				var id: String = _station.chantier.piece["id"]
				_station.chantier.attente = 0.0
				await _attendre(0.2)
				return id
	_verifier(false, "%s : aucun emplacement libre" % type)
	return ""


## Va devant une pompe et tient la touche jusqu'à ce que le tuyau soit branché.
func _brancher_la_pompe(pompe: PompeVue) -> void:
	var commande: Interactif = pompe.get_node("Commande")
	_regarder(commande.global_position + Vector3.UP * 0.3)
	await _attendre(0.1)
	_verifier(_joueur.cible == commande, "la pompe se vise")
	var raccord: Node3D = pompe.get_node("Raccord")
	_verifier(raccord.position.distance_to(pompe.etui.origin) < 0.01, "le raccord attend dans son étui")
	var ecart: float = 0.0
	Input.action_press("interagir")
	for image: int in roundi(5.4 * IMAGES):
		await physics_frame
		if image == roundi(2.0 * IMAGES):
			_verifier(raccord.position.distance_to(pompe.etui.origin) > 0.3 and _joueur.corps.personnage.bras.forces[1] > 0.9, "il le porte à deux mains")
		if image == roundi(3.6 * IMAGES):
			_verifier(absf((raccord.get_node("Bague") as Node3D).rotation.z) > 0.8, "il visse la bague")
			ecart = _joueur.corps.personnage.bras.cibles[1].distance_to(raccord.global_position)
	Input.action_release("interagir")
	_verifier(ecart > 0.0 and ecart < 0.2, "la main est sur la bague, à %.2f m de son milieu" % ecart)
	_verifier(pompe.logique.branche and raccord.position.distance_to(pompe.prise + Vector3(0, 0, PompeVue.VISSE)) < 0.02, "le tuyau est branché")


## Raffine du carburant, en vend à un vaisseau, puis à un cargo automatique.
func _vendre_du_carburant() -> void:
	var s: Simulation = _station.simulation
	var pompe: PompeVue = _station.get_node("baie_a1/Pompe")
	_verifier(pompe.logique.etat() == Ravitaillement.Etat.HORS_SERVICE, "la pompe est en panne au départ")
	s.ameliorer("reacteur")
	s.ameliorer("pompe")
	var raffinerie: String = await _poser("raffinerie", ["bas", "haut"])
	_joueur.global_position = _station.plan.poses[raffinerie] * Vector3(0, 0.05, 1.0)
	await _attendre(12.0)
	await _aller_dans(raffinerie, [Vector2(0, -2.0), Vector2(0, -6.0)])
	_verifier(s.reserves["carburant"] > 0.5, "la raffinerie fait du carburant avec l'eau, ici %.2f kg" % s.reserves["carburant"])
	var raffinage: RaffinerieVue = _station.get_node(raffinerie).find_child("Raffinage", true, false)
	_verifier(not (raffinage.get_node("Niveau_2") as Node3D).visible, "une seule colonne au départ")
	s.ameliorer("raffinerie")
	await _attendre(0.1)
	_verifier((raffinage.get_node("Niveau_2") as Node3D).visible, "l'amélioration en ajoute une")
	_joueur.global_position = raffinage.global_transform * Vector3(0, 0.05, 1.6)
	await _attendre(0.2)
	await _utiliser(raffinage.get_node("Commande"))
	_verifier(raffinage.logique.etat() == Raffinerie.Etat.ARRETE, "elle s'arrête à la main")
	var soute: String = await _poser("soute", ["bas", "haut"])
	_joueur.global_position = _station.plan.poses[soute] * Vector3(0, 0.05, 1.0)
	await _aller_dans(soute, [Vector2(0, -2.0), Vector2(0, -6.0)])
	s.reserves["carburant"] = 400.0

	# Un vaisseau de passage.
	_joueur.global_position = _station.plan.poses["baie_a1"] * Vector3(0, 0.05, -1.0)
	_station.arrimage._regles["part_carburant"] = 1.0
	_station.arrimage.attente = 0.0
	await _attendre(0.2)
	_station.arrimage.accepter()
	_verifier(pompe.logique.etat() == Ravitaillement.Etat.DEMANDE, "le vaisseau veut du carburant")
	await _aller_dans("baie_a1", [Vector2(2.5, -4.9), Vector2(2.6, -7.3)])
	var voulu: float = pompe.logique.voulu
	var annonces: PackedStringArray = []
	await _attendre_que(func() -> bool:
		annonces.append((_station.get_node("Voix") as VoixStation).dite)
		return annonces[-1].contains("carburant"), 20.0)
	_verifier(annonces[-1].contains("carburant"), "la voix l'annonce")
	await _brancher_la_pompe(pompe)
	await _attendre(voulu / 2.0 + 0.5)
	_verifier(not pompe.logique.branche and absf(s.reserves["carburant"] - 400.0 + voulu) < 0.1, "il reçoit ses %d kg" % int(voulu))
	await _aller_dans("baie_a1", [Vector2(2.5, -4.9), Vector2(0, -1.0)])

	# Un cargo automatique.
	var quai: String = await _poser("quai", ["bas", "haut"])
	_station.quai.attente = 0.0
	await _attendre(0.2)
	_verifier(_station.quai.cargo != "", "un cargo arrive au quai")
	_joueur.global_position = _station.plan.poses[quai] * Vector3(0, 0.05, 1.0)
	await _aller_dans(quai, [Vector2(0, -2.0), Vector2(2.0, -5.2)])
	voulu = _station.quai.pompe.voulu
	var argent: float = s.reserves["argent"]
	await _brancher_la_pompe(_station.get_node(quai + "/Pompe"))
	await _attendre(voulu / 2.0 + 0.5)
	_verifier(_station.quai.cargo == "" and s.reserves["argent"] >= argent + voulu - 1.0, "servi, il paie %d crédits et repart (%s, %.1f kg livrés, %d cr reçus)" % [
		int(voulu), _station.quai.cargo, _station.quai.pompe.livre, int(s.reserves["argent"] - argent)])
	await _aller_dans(quai, [Vector2(0, -2.0), Vector2(0, 0.8)])

	# L'observatoire : on s'assoit, on tourne la tête, et on se lève en marchant.
	var accueil: float = _station.lavage.accueil()
	var salle: String = await _poser("observatoire", ["sommet", "haut", "bas"])
	_verifier(_station.lavage.accueil() > accueil, "les visiteurs apprécient la vue")
	_joueur.global_position = _station.plan.poses[salle] * Vector3(0, 0.05, 1.0)
	await _aller_dans(salle, [Vector2(0, -2.0), Vector2(1.65, -2.3)])
	await _utiliser(_station.get_node(salle + "/Place_droite"))
	await _attendre(1.2)
	var yeux: float = _joueur.camera().global_position.y - _station.plan.poses[salle].origin.y
	_verifier(_joueur.siege != null and absf(yeux - 1.18) < 0.1, "assis, les yeux à %.2f m" % yeux)
	_verifier(_station.find_children("*", "Ciel", true, false).any(func(c: Node) -> bool: return c.visible_du_joueur()), "il voit dehors")
	var cap: float = _joueur.rotation.y
	_joueur.tourner(0.5, 0.0)
	await _attendre(0.2)
	_verifier(absf(_joueur.rotation.y - cap) > 0.4, "il tourne la tête")
	await _appuyer("avancer", 0.1)
	await _attendre(1.2)
	_verifier(_joueur.siege == null and _joueur.is_on_floor(), "il se lève en marchant")
	await _aller_dans(salle, [Vector2(0, -2.0), Vector2(0, 0.8)])


## Armoire vide : les clients montent, lancent la machine eux-mêmes et vont s'asseoir.
func _servir_a_la_machine() -> void:
	var s: Simulation = _station.simulation
	var foule: Clientele = _station.clientele.logique
	s.reserves["pate"] = 0.0
	s.reserves["jus"] = 0.0
	s.reserves["algues"] = 10.0
	_station.arrimage.preparer_visite(2, 4)
	var debut: Array[int] = [0]
	_station.arrimage.vendu.connect(func(_plat: String, a_la_machine: bool) -> void: debut[0] += 1 if a_la_machine else 100)
	await _attendre_que(func() -> bool:
		if not _station.arrimage.visiteurs.is_empty() and _station.arrimage.visiteurs[0].present:
			_station.arrimage.laisser_entrer()
		return foule.clients.any(func(c: Client) -> bool: return c.lancee), 120.0)
	_verifier(foule.clients.any(func(c: Client) -> bool: return c.lancee), "un client lance la machine : %s" % " / ".join(
		foule.clients.map(func(c: Client) -> String: return "%s %s en %s, niveau %d, cabine %s, envies %s, temps %.0f, ascenseur %d %s" % [
			Client.Etat.keys()[c.etat], Client.Geste.keys()[c.geste], c.position, c.niveau, c.dans_cabine, c.visiteur.envies, c.temps,
			_station.clientele.logique._ascenseur.niveau, Ascenseur.Etat.keys()[_station.clientele.logique._ascenseur.etat]])))
	_joueur.global_position = _station.plan.poses["cuisine"] * Vector3(0, 0.05, -4.0)
	# Loin de la paume quand il est tenu, saut quand il est posé, gorgées.
	var verres: Dictionary[String, float] = {"loin": 0.0, "saut": 0.0, "gorgees": 0.0}
	for vue: ClientVue in _station.clientele._vues.values():
		_surveiller_le_verre(vue, verres)
	await _attendre(0.3)
	_verifier(not (_station.get_node("cuisine").find_child("Commande_jus", true, false) as Interactif).actif, "le joueur attend son tour")
	await _attendre_que(func() -> bool: return debut[0] >= 4, 120.0)
	_verifier(debut[0] == 4, "deux pâtes et deux jus, tous faits à la machine, ici %d" % debut[0])
	await _attendre_que(func() -> bool: return foule.clients.is_empty(), 160.0)
	_verifier(foule.clients.is_empty(), "puis ils repartent")
	_verifier(verres["gorgees"] >= 1.0, "ils boivent, ici %d gorgées" % int(verres["gorgees"]))
	_verifier(verres["loin"] < 0.12, "un verre tenu reste dans la main, au pire à %.3f m" % verres["loin"])
	_verifier(verres["saut"] < 0.03, "un verre posé ne bouge pas seul, au pire de %.3f m par image" % verres["saut"])


## Mesuré juste après les mains, comme le verre lui-même.
func _surveiller_le_verre(vue: ClientVue, verres: Dictionary[String, float]) -> void:
	var avant: Array = [null, ClientVue.Verre.TENU]
	vue.personnage.bras.modification_processed.connect(func() -> void:
		if not vue._gobelet.visible:
			avant[0] = null
			return
		var ici: Vector3 = vue._gobelet.global_position
		if vue._verre_en_main():
			verres["loin"] = maxf(verres["loin"], ici.distance_to(vue.personnage.paume("R")))
		elif avant[0] != null:
			verres["saut"] = maxf(verres["saut"], ici.distance_to(avant[0]))
		if vue._verre == ClientVue.Verre.GORGEE and avant[1] != ClientVue.Verre.GORGEE:
			verres["gorgees"] += 1.0
		avant[0] = ici
		avant[1] = vue._verre)


## Vrai si rien ne cache ce point au joueur, comme pour les jets.
func _voit(point: Vector3) -> bool:
	var choc: Dictionary = _joueur.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(_joueur.camera().global_position, point, 1, [_joueur.get_rid()]))
	return choc.is_empty() or (choc["position"] as Vector3).distance_to(point) < 0.4


## Ce qui se trouve entre le joueur et l'amas le plus proche, pour comprendre un jet qui n'arrive pas.
func _ce_qui_cache(menace: Intrus) -> String:
	if menace.amas.is_empty():
		return ""
	var oeil: Vector3 = _joueur.camera().global_position
	var proches: Array = menace.amas.keys()
	proches.sort_custom(func(a: int, b: int) -> bool: return oeil.distance_to(menace.position(a)) < oeil.distance_to(menace.position(b)))
	var point: Vector3 = menace.position(proches[0])
	var choc: Dictionary = _joueur.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(oeil, point, 1, [_joueur.get_rid()]))
	return ", à %.1f m en %s, caché par %s, joueur en %s, mains %s" % [oeil.distance_to(point), point,
		"rien" if choc.is_empty() else "%s en %s" % [(choc["collider"] as Node).get_path(), choc["position"]], _joueur.global_position, _joueur.mains.objet]


## Prend l'arme à la salle d'armes, brûle un blob dans le bras d'arrimage, puis en étouffe un autre au hangar.
func _chasser_le_blob() -> void:
	var s: Simulation = _station.simulation
	var defense: Defense = _station.defense
	var intrus: Intrus = defense.intrus
	_joueur.global_position = _station.plan.poses["armurerie"] * Vector3(0, 0.05, 1.0)
	await _aller_dans("armurerie", [Vector2(0, -0.8), Vector2(0, -2.8)])
	var arme: RatelierVue = _station.get_node("armurerie").find_child("Place_lance_flammes", true, false)
	var soudeuse: RatelierVue = _station.get_node("armurerie").find_child("Place_poste_a_souder", true, false)
	await _decrocher(soudeuse)
	_verifier(_joueur.mains.objet == Mains.POSTE_A_SOUDER, "il décroche le poste à souder")
	await _decrocher(arme)
	_verifier(_joueur.mains.objet == Mains.POSTE_A_SOUDER and _joueur.mains.sac.size() == 1, "et rien d'autre tant qu'il l'a en main")
	await _decrocher(soudeuse)
	await _decrocher(arme)
	_verifier(_joueur.mains.objet == Mains.LANCE_FLAMMES, "il le repose et prend le lance-flammes")

	intrus.declencher("bras_a")
	for i: int in 25:
		intrus.avancer(5.0)
	await _attendre(2.5)
	_verifier(s.intrusion == 0 and _station.arrimage.quarantaine, "un blob pousse au niveau 0, plus aucun vaisseau n'appelle")
	_verifier("intrus_0" in Annonces.alertes(s) and _station.voix().dite.contains("Menace biologique"), "la voix prévient : %s" % _station.voix().dite)
	var rouges: Array[Node] = _station.find_children("*", "LampeSecours", true, false)
	var vues: Array[bool] = []
	for i: int in 200:
		# L'horloge du moteur est la vraie : attendre pour de bon.
		await create_timer(0.02, true, false, true).timeout
		var allumee: bool = (rouges[0].get_node("Lampe") as Light3D).visible
		if allumee not in vues:
			vues.append(allumee)
	_verifier(vues.size() == 2, "les lampes rouges clignotent")

	_joueur.global_position = _station.plan.poses["bras_a"] * Vector3(0, 0.05, -0.5)
	await _attendre(0.3)
	var pose: Vector3 = _joueur.global_position
	_joueur.global_position = _amas_au_sol(intrus) + Vector3.UP * 0.05
	await _attendre(1.0)
	_verifier(s.sante < 0.95 and s.sante > 0.7, "il blesse au contact, vie %.2f" % s.sante)
	_joueur.global_position = pose
	Input.action_press("tirer")
	for i: int in 60 * IMAGES:
		if intrus.piece == "":
			break
		# Vise le plus proche, et s'avance si la flamme n'y arrive pas.
		var oeil: Vector3 = _joueur.camera().global_position
		var proches: Array = intrus.amas.keys()
		proches.sort_custom(func(a: int, b: int) -> bool: return oeil.distance_to(intrus.position(a)) < oeil.distance_to(intrus.position(b)))
		var a_vue: Array = proches.filter(func(rang: int) -> bool: return _voit(intrus.position(rang)))
		if a_vue.is_empty():
			# Caché par un pan de mur : il lâche la détente et fait un pas de côté, d'un bord puis de l'autre.
			Input.action_release("tirer")
			var ici: Vector3 = _station.plan.poses["bras_a"].affine_inverse() * _joueur.global_position
			await _aller_dans("bras_a", [Vector2(0.5 if i % 2 == 0 else -0.5, ici.z - 0.5)])
			Input.action_press("tirer")
			continue
		_regarder(intrus.position(a_vue[0]))
		if oeil.distance_to(intrus.position(a_vue[0])) > 3.5:
			Input.action_press("avancer")
		else:
			Input.action_release("avancer")
		if defense.arme.charge <= 0.0:
			break
		await physics_frame
	Input.action_release("avancer")
	Input.action_release("tirer")
	_verifier(intrus.piece == "", "le lance-flammes le détruit, il reste %d amas et %d %% de réservoir%s" % [intrus.amas.size(),
		defense.arme.part() * 100.0, _ce_qui_cache(intrus)])
	await _attendre(0.5)
	_verifier(s.intrusion == -1 and not _station.arrimage.quarantaine, "fin de l'alerte, les vaisseaux reviennent")
	intrus.attente = INF
	_joueur.global_position = _station.plan.poses["armurerie"] * Vector3(0, 0.05, -2.8)
	s.reserves["hydrogene"] = 1.0
	await _decrocher(arme)
	_verifier(_joueur.mains.libres(), "l'arme retourne au râtelier")
	await _attendre(22.0)
	_verifier(defense.arme.part() > 0.99 and s.reserves["hydrogene"] < 1.0, "elle s'y remplit d'hydrogène")

	await _etouffer_le_blob()
	s.sante = 0.01
	intrus.declencher("hangar")
	_joueur.global_position = _amas_au_sol(intrus) + Vector3.UP * 0.05
	await _attendre(1.0)
	_verifier(_station.plan.piece_au_point(_joueur.global_position + Vector3.UP * 0.5) == "chambre" and s.sante > 0.4,
		"trop blessé, il se réveille dans sa chambre")
	intrus.bruler(intrus.amas.keys(), 100.0)
	intrus.attente = INF


## Un amas posé au sol, pas sur un meuble : le joueur ne tiendrait pas debout à l'intérieur. Recommence l'intrusion
## s'il n'y en a pas.
func _amas_au_sol(intrus: Intrus) -> Vector3:
	for essai: int in 30:
		for rang: int in intrus.amas:
			if absf(intrus.position(rang).y - _station.plan.poses[intrus.piece].origin.y) < 0.1:
				return intrus.position(rang)
		intrus.declencher(intrus.piece)
	return intrus.position(intrus.amas.keys()[0])


func _decrocher(place: RatelierVue) -> void:
	var devant: Vector3 = place.to_global(Vector3(0, 0, 1.1))
	await _aller([Vector3(devant.x, _joueur.global_position.y, devant.z)])
	_regarder((place.get_node("Prise") as Node3D).global_position)
	await _attendre(0.2)
	if _joueur.cible == place.get_node("Prise"):
		await _interagir()


## Du bureau : ferme les sas du hangar, coupe son oxygène, attend, puis rouvre.
func _etouffer_le_blob() -> void:
	var s: Simulation = _station.simulation
	var defense: Defense = _station.defense
	defense.intrus.declencher("hangar")
	await _attendre(0.2)
	_verifier(not _station.hangar.envoyer(0), "hangar envahi : aucun drone ne part")
	_joueur.global_position = _station.plan.poses["bureau"] * Vector3(0, 0.05, -4.0)
	await _attendre(0.2)
	await _s_asseoir()
	await _ouvrir_le_module("hangar", Terminal.AIR, "sas:hangar")
	await _attendre(2.0)
	_verifier(defense.isolement.fermee("hangar") and defense.sas_entre("hangar", "colonne").est_ferme(), "du bureau, il ferme les sas du hangar")
	await _valider_au_terminal(Terminal.Page.STATION, "air:hangar")
	_verifier(defense.isolement.air_coupe("hangar"), "et lui coupe l'oxygène")
	var minutes: float = s.minutes_par_journee
	s.minutes_par_journee = 1.0
	await _attendre_que(func() -> bool: return defense.intrus.piece == "", 40.0)
	_verifier(defense.intrus.piece == "", "le blob s'étouffe")
	defense.intrus.attente = INF
	await _valider_au_terminal(Terminal.Page.STATION, "air:hangar")
	await _attendre_que(func() -> bool: return defense.isolement.taux("hangar") > 19.6, 20.0)
	await _valider_au_terminal(Terminal.Page.STATION, "sas:hangar")
	await _attendre(2.0)
	_verifier(not defense.isolement.fermee("hangar") and not defense.sas_entre("hangar", "colonne").est_ferme(), "l'air revenu, il rouvre")
	s.minutes_par_journee = minutes
	for i: int in 4:
		if _joueur.terminal != null:
			await _toucher("ui_cancel")
	_verifier(_joueur.terminal == null, "il quitte l'écran")
	await _attendre(0.6)


## Coupe le réacteur au pupitre, vérifie le noir complet, puis relance.
func _couper_le_courant() -> void:
	_joueur.global_position = _station.plan.poses["technique"] * Vector3(0, 0.05, -2.0)
	await _attendre(0.3)
	var s: Simulation = _station.simulation
	var recyclage: FiltrationVue = _station.get_node("technique").find_child("Recyclage", true, false)
	s.ajouter("eau_usee", 50.0)
	var propre: float = s.reserves["eau_propre"]
	await _attendre(5.0)
	_verifier(recyclage.logique.etat() == Filtration.Etat.EN_MARCHE and s.reserves["eau_propre"] > propre,
		"la filtration rend de l'eau propre")
	var poste: PosteVue = _station.get_node("technique").find_child("Poste_commande", true, false)
	var devant: Vector3 = (poste.get_parent() as Node3D).global_transform * Vector3(0, 0, 1.4)
	await _aller([devant])
	_verifier(_lampes_allumees() > 20, "la station est éclairée au départ")
	await _s_asseoir(poste)
	await _toucher("interagir")
	_verifier(_lampes_allumees() > 0, "le réacteur ralentit avant de s'arrêter")
	await _toucher("ui_cancel")
	await _attendre(8.0)
	_verifier(_lampes_allumees() == 0, "couper le réacteur plonge la station dans le noir")
	_verifier(not _ascenseur.logique.en_service, "l'ascenseur s'arrête sans courant")
	_verifier(recyclage.logique.etat() == Filtration.Etat.SANS_COURANT, "la filtration s'arrête aussi")
	var ecran: EcranMoniteur = _station.get_node("technique/Mur_electricite/Moniteur")
	_verifier(ecran.contenu.lignes()[0]["valeur"] == "À L'ARRÊT", "l'écran du courant le montre")
	_verifier(not (_station.get_node("controle/Mur_portail/Pupitre_portail/Commande") as Interactif).actif,
		"l'écran du portail s'éteint sans courant")
	await _attendre(3.0)
	_verifier(_lampes_allumees() == _station.find_children("*", "LampeSecours", true, false).size(),
		"le groupe électrogène allume toutes les lampes de secours, et rien d'autre")
	await _attendre(2.0)
	_verifier((_station.get_node("Voix") as VoixStation).dite.contains("générateur de secours"),
		"la voix annonce le générateur de secours")
	# Le joueur retrouve la sortie, puis le poste, à la lumière rouge.
	await _aller_dans("technique", [Vector2(0, -2.0), Vector2(0, 0.8)])
	await _aller([Vector3(-0.8, 9, 3.6)])
	await _ouvrir_l_issue(1)
	await _aller([Vector3(-0.8, 9, 3.6)])
	await _aller_dans("technique", [Vector2(0, 0.8), Vector2(0, -2.0)])
	await _aller([devant])
	await _s_asseoir(poste)
	await _toucher("interagir")
	await _toucher("ui_cancel")
	await _attendre(12.0)
	_verifier(_lampes_allumees() > 20, "relancer le réacteur rallume la station")
	_verifier(_ascenseur.logique.en_service, "l'ascenseur repart avec le courant")

	# Un ascenseur coupé à la main le reste quand le courant revient.
	_ascenseur._basculer_service()
	_ascenseur.alimenter(false)
	_ascenseur.alimenter(true)
	_verifier(not _ascenseur.logique.en_service, "la coupure à la main survit à une panne")
	_ascenseur._basculer_service()


## Étape 3 de bout en bout : récolter, porter, verser, lancer la machine et ranger au froid.
func _faire_une_portion() -> void:
	var s: Simulation = _station.simulation
	var bac: BacVue = _station.get_node("culture/Bac_0")
	var machine: MachineVue = _station.get_node("cuisine/Appui_entree/Machine_a_pate")
	var passe: Interactif = _station.get_node("cuisine/Appui_droite/Armoire_froide/Passe_pate/Commande")
	var armoire: ArmoireFroide = _station.get_node("cuisine/Appui_droite/Armoire_froide")
	var devant: Vector3 = armoire.global_transform * Vector3(0, 0, 1.75)
	_joueur.echelle = null
	_joueur.global_position = _station.plan.poses["culture"] * Vector3(0, 0.05, -1.0)
	await _attendre(0.3)
	await _aller_dans("culture", [Vector2(-1.0, -2.5)])
	for cote: String in ["gauche", "droite"]:
		var ecran: EcranMoniteur = _station.get_node("culture/Ecran_%s/Moniteur" % cote)
		_verifier(ecran.allume() and ecran.contenu.cuves.keys() == ([1, 2, 3] if cote == "gauche" else [4, 5, 6]), "l'écran de %s donne la pousse de ses trois cuves" % cote)
	await _utiliser(bac.get_node("Commande"))
	_verifier(_joueur.mains.objet == Mains.ALGUES and bac.logique.pousse < 0.1, "le joueur récolte un bac mûr")
	_verifier((_joueur.get_node("Camera/Main/algues") as Node3D).visible, "on voit ce qu'il porte")
	_verifier(not (machine.get_node("Commande_pate") as Interactif).actif, "la machine attend des algues")

	await _aller_dans("culture", [Vector2(0, -2.0), Vector2(0, 0.8)])
	await _aller([Vector3(3.3, 9, 0), Vector3(1.8, 9, -3.4)])
	await _aller_dans("cuisine", [Vector2(0, 0.8), Vector2(0, -1.5)])
	await _aller([machine.global_transform * Vector3(-0.1, 0, 1.95)])
	await _utiliser(machine.get_node("Tremie"))
	_verifier(_joueur.mains.libres() and s.reserves["algues"] > 0.0, "il verse les algues dans la trémie")
	await _utiliser(machine.get_node("Commande_pate"))
	_verifier(machine.logique.etat() == MachinePate.Etat.EN_COURS, "la machine démarre")
	await _attendre(0.4)
	_verifier((machine.get_node("Vue/Ecran") as ImageMachine).avancement > 0.0, "son écran montre l'avancement")
	await _attendre(12.5)
	await _utiliser(machine.get_node("Sortie"))
	_verifier(_joueur.mains.objet == Mains.PATE, "il prend la portion")
	_verifier(not armoire.est_ouverte(), "l'armoire froide est fermée")
	await _aller_dans("cuisine", [Vector2(0, -6.1), Vector2(4.2, -6.2), Vector2(4.2, -9.0)])
	await _aller([devant])
	await _attendre(0.5)
	_verifier(not armoire.est_ouverte(), "elle ne s'ouvre pas toute seule")
	await _utiliser(armoire.get_node("Commande"))
	await _attendre(0.5)
	_verifier(armoire.est_ouverte(), "le joueur l'ouvre")
	await _utiliser(passe)
	_verifier(_joueur.mains.libres() and s.reserves["pate"] == 1.0, "il la range dans l'armoire")
	await _utiliser(passe)
	_verifier(_joueur.mains.objet == Mains.PATE and s.reserves["pate"] == 0.0, "il peut la reprendre")
	await _utiliser(passe)

	# Avec le reste des algues, un verre de jus.
	await _aller_dans("cuisine", [Vector2(4.2, -9.0), Vector2(4.2, -6.2), Vector2(0, -6.1)])
	await _aller([machine.global_transform * Vector3(0.3, 0, 1.95)])
	_verifier(not armoire.est_ouverte(), "elle se referme derrière lui")
	await _utiliser(machine.get_node("Commande_jus"))
	await _attendre(6.5)
	await _utiliser(machine.get_node("Sortie"))
	_verifier(_joueur.mains.objet == Mains.JUS, "il prend un verre de jus")
	await _aller_dans("cuisine", [Vector2(0, -6.1), Vector2(4.2, -6.2), Vector2(4.2, -9.0)])
	await _aller([devant])
	await _utiliser(armoire.get_node("Commande"))
	_regarder(passe.global_position)
	await _attendre(0.1)
	_verifier(_joueur.cible == null, "l'étage des pâtes refuse le jus")
	await _utiliser(_station.get_node("cuisine/Appui_droite/Armoire_froide/Passe_jus/Commande"))
	_verifier(_joueur.mains.libres() and s.reserves["jus"] == 1.0, "il range le jus dans l'armoire")

	# Fermer la vanne de l'étage arrête la culture.
	var jeune: BacAlgues = (_station.get_node("culture/Bac_5") as BacVue).logique
	s.fermer_vanne("haut")
	var avant: float = jeune.pousse
	await _attendre(2.0)
	_verifier(jeune.etat() == BacAlgues.Etat.SANS_EAU and jeune.pousse == avant, "sans eau, les algues ne poussent plus")
	s.ouvrir_vanne("haut")
	await _attendre(2.0)
	_verifier(jeune.pousse > avant, "la pousse reprend avec l'eau")


## Entretien, panne électrique, incendie et soin, avec les gestes du joueur.
func _depanner() -> void:
	var s: Simulation = _station.simulation
	var defense: Defense = _station.defense
	var essais: Essais = _station.essais.essais
	essais.lancer("entretien")
	await _attendre(0.3)
	var cuve: BacVue = _station.get_node("culture/Bac_0")
	# Mûre, elle se récolte d'abord.
	if cuve.logique.etat() == BacAlgues.Etat.MUR:
		cuve.logique.recolter()
	_regarder((cuve.get_node("Commande") as Node3D).global_position)
	await _appuyer("interagir", 5.0)
	_verifier(cuve.logique.usure.part < 0.1, "il nettoie la cuve en maintenant la touche, reste %.2f" % cuve.logique.usure.part)

	essais.lancer("grille")
	await _attendre(0.5)
	var grille: GrilleVue = _station.get_node("technique").find_children("*", "GrilleVue", true, false)[0]
	_regarder((grille.get_node("Commande") as Node3D).global_position)
	_verifier(_station.combustible.echappement.surcroit() > 1.0, "grillage bouché : la pression monte plus vite")
	await _appuyer("interagir", 7.0)
	_verifier(not _station.combustible.echappement.grillage.a_nettoyer(), "il décrasse le grillage derrière les volets")

	essais.lancer("surchauffe")
	await _attendre(0.5)
	_verifier(s.surchauffe and not s.relancer_reacteur(), "refroidissement bouché : arrêt d'urgence, et il ne repart pas")
	await _appuyer("interagir", 9.0)
	_verifier(not _station.combustible.refroidissement.a_nettoyer() and s.relancer_reacteur(), "purgé au volant, il repart")

	essais.lancer("panne")
	await _attendre(0.3)
	var boitier: Interactif = _station.get_node("cuisine").find_child("Boitier_electrique", true, false).get_node("Commande")
	_regarder(boitier.global_position)
	await _attendre(0.2)
	_verifier(_joueur.cible == null and not s.est_alimente("cuisine"), "sous tension, le boîtier refuse la réparation")
	s.couper_module("cuisine")
	await _appuyer("interagir", 6.0)
	_verifier(defense.pannes.piece == "", "courant coupé, il répare avec la trousse")
	s.retablir_module("cuisine")
	_verifier(s.est_alimente("cuisine"), "le réfectoire se rallume")

	# Un extincteur vidé lors d'un essai précédent revient plein avec le suivant.
	for extincteur: Extincteur in defense._extincteurs.values():
		extincteur.charge = 0.0
	defense.arme.charge = 0.0
	essais.lancer("incendie")
	_verifier(defense.arme.part() == 1.0 and defense._extincteurs.values().all(func(x: Extincteur) -> bool: return x.part() == 1.0), "F1 remplit les extincteurs et le lance-flammes")
	await _attendre(0.3)
	var feu: Intrus = defense.incendie
	var air: float = s.taux_oxygene
	var detours: int = 0
	for i: int in 30 * IMAGES:
		if feu.piece == "":
			break
		var oeil: Vector3 = _joueur.camera().global_position
		var visibles: Array = feu.amas.keys().filter(func(rang: int) -> bool: return _voit(feu.position(rang)))
		if visibles.is_empty():
			# Caché par une cuve : il lâche la détente et cherche un autre angle.
			Input.action_release("tirer")
			var la_bas: Vector3 = _station.plan.poses["culture"].affine_inverse() * feu.position(feu.amas.keys()[0])
			var ecart: Vector2 = [Vector2(0, 0.8), Vector2(0, -0.8), Vector2(0.9, 1.4), Vector2(-0.9, 1.4), Vector2(0.9, -1.4),
				Vector2(-0.9, -1.4), Vector2(0, 2.2), Vector2(0, -2.2)][detours % 8]
			detours += 1
			await _aller_dans("culture", [Vector2(ecart.x, clampf(la_bas.z + ecart.y, -7.4, -0.8))])
			continue
		var proches: Array = visibles
		proches.sort_custom(func(a: int, b: int) -> bool: return oeil.distance_to(feu.position(a)) < oeil.distance_to(feu.position(b)))
		_regarder(feu.position(proches[0]))
		# Comme un vrai joueur, il ne tire qu'à portée : un plein ne dure que 14 secondes.
		var loin: float = oeil.distance_to(feu.position(proches[0]))
		for geste: Array in [["avancer", loin > 3.0], ["tirer", loin < 3.8]]:
			if geste[1]:
				Input.action_press(geste[0])
			else:
				Input.action_release(geste[0])
		await physics_frame
	Input.action_release("avancer")
	Input.action_release("tirer")
	_verifier(feu.piece == "", "l'extincteur vient à bout du feu, vie %.2f, plein à %d %%%s" % [s.sante,
		roundi(defense._extincteurs[_joueur.mains.tenu.origine as RatelierVue].part() * 100.0), _ce_qui_cache(feu)])
	_verifier(s.taux_oxygene < air + 0.01, "le feu a pris de l'oxygène")
	await _attendre(0.3)
	_verifier(s.incendie == "", "fin de l'alerte")

	# L'alarme à côté de l'extincteur se déclenche et s'arrête à la main.
	essais.lancer("alarme")
	await _attendre(0.3)
	_verifier(_joueur.cible != null and _joueur.cible.name == "Alarme_feu", "l'alarme incendie se vise")
	await _interagir()
	await _attendre(0.3)
	var lampes: Array = _station.find_children("*", "LampeSecours", true, false)
	_verifier(s.alarme and lampes.all(func(l: LampeSecours) -> bool: return l.alerte), "tirée, toutes les lampes de la station alertent")
	_verifier(_station.arrimage.quarantaine and "Alarme incendie déclenchée à la main" in Terminal.alertes_en_cours(s, _station.fuites, _station._noms), "plus de vaisseau, et le terminal le dit")
	await _interagir()
	await _attendre(0.3)
	_verifier(not s.alarme and not _station.arrimage.quarantaine, "tirée encore, tout se calme")

	essais.lancer("blesse")
	await _attendre(0.2)
	await _appuyer("tirer", 2.8)
	_verifier(s.sante > 0.75 and _joueur.mains.sac.is_empty(), "le kit médical rend de la vie et disparaît, vie %.2f" % s.sante)
	defense.incendie.attente = INF
	defense.pannes.attente = INF


## Ouvre le sac, traîne les objets à la souris, et se sert de la barre rapide.
func _ranger_le_sac() -> void:
	await _verifier_les_prises()
	var mains: Mains = _joueur.mains
	_station.essais.essais.lancer("ordre")
	mains.prendre(Mains.POSTE_A_SOUDER)
	var poste: Mains.Paquet = mains.tenu
	mains.tenir(poste)
	mains.prendre(Mains.KIT)
	var kit: Mains.Paquet = mains.tenu
	_verifier(mains.barre[0] == poste and mains.barre[1] == kit, "chaque objet pris va sur une touche libre")
	await _toucher("barre_2")
	_verifier(mains.libres(), "sa touche le range")
	await _toucher("barre_1")
	_verifier(mains.objet == Mains.POSTE_A_SOUDER and (_joueur.get_node("Camera/Main/poste_a_souder") as Node3D).visible, "une autre touche change d'outil")
	await _toucher("sac")
	_verifier(_joueur.inventaire.ouvert, "la touche du sac l'ouvre")
	var avant: Vector3 = _joueur.global_position
	await _appuyer("avancer", 0.5)
	_verifier(_joueur.global_position.distance_to(avant) < 0.05, "le joueur ne marche pas pendant ce temps")
	var case: Callable = func(x: float, y: float) -> Vector2: return ImageSac.GRILLE + Vector2(x, y) * ImageSac.CASE
	await _glisser(case.call(poste.place.x + 0.5, poste.place.y + 0.5), case.call(3.5, 2.5))
	_verifier(poste.place == Vector2i(3, 2), "il traîne le poste à souder ailleurs, ici %s" % poste.place)
	await _glisser(case.call(3.5, 2.5), ImageSac.BARRE + Vector2(4 * (ImageSac.CASE + ImageSac.ECART) + 50, 50))
	_verifier(mains.barre[4] == poste and mains.barre[0] == null, "puis sur la cinquième touche")
	await _glisser(case.call(kit.place.x + 0.5, kit.place.y + 0.5), case.call(3.5, 2.5))
	_verifier(kit.place != Vector2i(3, 2), "une place prise refuse l'objet")
	await _toucher("ui_cancel")
	_verifier(not _joueur.inventaire.ouvert and not (_station.get_node("Menu") as Menu).visible, "Échap referme le sac sans ouvrir le menu")
	mains.vider()


## Prend le nettoyeur au râtelier, lave un bout de sol du réfectoire, puis finit un mur.
func _laver_au_jet() -> void:
	var s: Simulation = _station.simulation
	var place: RatelierVue = _station.get_node("armurerie").find_child("Place_nettoyeur", true, false)
	(place.get_node("Prise") as Interactif).utilise.emit(_joueur)
	_verifier(_joueur.mains.objet == Mains.NETTOYEUR, "le nettoyeur se prend au râtelier d'outils")
	_joueur.mains.vider()
	_station.essais.essais.lancer("crasse")
	# Le relevé de ce que le joueur atteint se fait petit à petit.
	await _attendre(3.0)
	var crasse: Crasse = _station.lavage.crasses["cuisine"]
	var pose: Transform3D = _station.plan.poses["cuisine"]
	var vise: Vector3 = Vector3(0.4, 0, -4.2)
	var a_cote: Vector3 = Vector3(1.8, 0, -4.2)
	var salete: Callable = func(point: Vector3) -> float:
		var ici: Vector3 = crasse.pans[0].inverse * point
		return crasse.sale(0, Vector2(ici.x, ici.y))
	_regarder(pose * vise)
	await _attendre(0.3)
	var avant: Array[float] = [salete.call(vise), salete.call(a_cote), s.reserves["eau_propre"], s.reserves["eau_usee"], _station.lavage.accueil()]
	Input.action_press("tirer")
	await _attendre(0.6)
	Input.action_release("tirer")
	_verifier(avant[0] > 0.1 and salete.call(vise) < 0.02, "le sol est propre là où passe le jet, il était sale à %.2f" % avant[0])
	_verifier(is_equal_approx(salete.call(a_cote), avant[1]), "et inchangé à côté")
	_verifier(s.reserves["eau_propre"] < avant[2] and s.reserves["eau_usee"] > avant[3], "le jet prend de l'eau propre et en rend en eau usée")
	_verifier(_joueur.progres >= 0.0 and _joueur.progres_nom == crasse.nom, "une seule jauge, celle de la pièce")
	_verifier(_joueur.conseil.size() == 2 and _joueur.aide == "", "les touches sont dans la fiche, pas au milieu de l'écran")
	# Clic droit tenu : la souris guide le jet, la tête ne bouge pas.
	var regard: Basis = _joueur.camera().global_basis
	Input.action_press("reperer")
	_joueur.orienter(0.3, 0.1)
	await _attendre(0.2)
	_verifier(_joueur.camera().global_basis.is_equal_approx(regard) and _joueur.visee().z.angle_to(regard.z) > 0.2, "le jet tourne, la tête reste fixe")
	_joueur.orienter(0.6, 0.0)
	_verifier(not _joueur.camera().global_basis.is_equal_approx(regard), "au bord de la vue, la tête suit")
	Input.action_release("reperer")
	await _attendre(1.0)
	_verifier(_joueur.pointage.length() < 0.01, "relâché, le jet revient devant")
	# Un mur entier, d'un bout à l'autre.
	var mur: int = 1
	while crasse.pans[mur].temoins.size() < 20:
		mur += 1
	var pan: Crasse.Pan = crasse.pans[mur]
	crasse.laver(pan.repere * Vector3(0, 0.4, 0), pan.repere * Vector3(pan.taille.x, 0.4, 0), 0.9, 1.0)
	await _attendre(0.5)
	_verifier(crasse.proprete_du_pan(mur) > 0.999 and (_station.lavage._ding as AudioStreamPlayer).stream != null, "le mur est fini, avec sa note")
	_verifier(_station.lavage.accueil() > avant[4], "les visiteurs trouvent la station plus propre")
	# Le blob éclate : sa gelée part au jet, en insistant.
	var bras: Crasse = _station.lavage.crasses[_station.plan.types.find_key("bras")]
	var propre: float = bras.proprete()
	_station.essais.essais.lancer("blob_restes")
	await _attendre(1.5)
	_verifier(bras.proprete() < propre - 0.05 and s.souillee != "", "les restes du blob salissent le bras : %d %% propre, puis %d %%" % [roundi(propre * 100.0), roundi(bras.proprete() * 100.0)])
	# Une flaque au milieu du couloir, à un mètre et demi devant le joueur.
	var flaque: Vector2i = Vector2i(-1, -1)
	var sol: Crasse.Pan = bras.pans[0]
	var gelee: Callable = func(case: Vector2i) -> int:
		return bras.restes[(sol.place.y + case.y) * bras.dimensions.x + sol.place.x + case.x]
	for case: Vector2i in sol.temoins + sol.rares:
		var au_sol: Vector3 = sol.repere * Vector3(case.x * 0.04, case.y * 0.04, 0)
		if absf(au_sol.x) < 0.6 and au_sol.z < -2.0 and au_sol.z > -10.0:
			flaque = case
			if gelee.call(flaque) == 255:
				break
	var ou: Vector3 = _station.plan.poses[_station.plan.types.find_key("bras")] * (sol.repere * Vector3(flaque.x * 0.04, flaque.y * 0.04, 0))
	var ici: Transform3D = _station.plan.poses[_station.plan.types.find_key("bras")]
	_joueur.placer(ici * Vector3(0, 0.05, (ici.affine_inverse() * ou).z + 1.5))
	_regarder(ou)
	await _attendre(0.3)
	var au_debut: int = gelee.call(flaque)
	Input.action_press("tirer")
	await _attendre(1.0)
	Input.action_release("tirer")
	_verifier(au_debut == 255 and gelee.call(flaque) == 0, "le jet enlève la gelée")
	for pan_sale: int in bras.pans.size():
		bras.finir(pan_sale)
	await _attendre(1.5)
	_verifier(s.souillee == "" and bras.proprete() > 0.99, "tout lavé, l'écran n'en parle plus")
	s.reserves["eau_propre"] = 0.0
	Input.action_press("tirer")
	await _attendre(0.2)
	_verifier(not _joueur.arme(Mains.NETTOYEUR).tire and _joueur.conseil[1] == "Plus d'eau propre.", "sans eau propre, plus de jet")
	Input.action_release("tirer")
	_station.essais.essais.lancer("reserves_pleines")
	_joueur.mains.vider()


## Traîne d'un point du sac à un autre, comme avec la souris.
func _glisser(de: Vector2, vers: Vector2) -> void:
	var coin: Vector2 = _joueur.inventaire.coin()
	for etape: Array in [[de, true, false], [(de + vers) / 2.0, false, true], [vers, false, true], [vers, false, false]]:
		var geste: InputEventMouse
		if etape[2]:
			geste = InputEventMouseMotion.new()
		else:
			geste = InputEventMouseButton.new()
			(geste as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
			(geste as InputEventMouseButton).pressed = etape[1]
		geste.position = coin + (etape[0] as Vector2)
		_joueur.inventaire.recevoir(geste)
		await _attendre(0.05)


## Échap arrête le temps ; la durée choisie s'applique tout de suite et reste pour la partie suivante.
## Le panneau de test : chaque scénario met vraiment la station dans la situation annoncée.
func _jouer_les_scenarios() -> void:
	var s: Simulation = _station.simulation
	var a: Arrimage = _station.arrimage
	var c: Clientele = _station.clientele.logique
	var intrus: Intrus = _station.defense.intrus
	var panneau: PanneauEssais = _station.essais
	var ici: Callable = func(type: String) -> bool: return _station.plan.types.get(_station.piece_du_joueur(), "") == type
	var tous: Callable = func(nombre: int, etats: Array) -> bool:
		return c.clients.size() == nombre and c.clients.all(func(x: Client) -> bool: return x.etat in etats)
	# Scénario -> [secondes à attendre au plus, ce qui doit être vrai].
	var attendus: Dictionary[String, Array] = {
		"fuite": [2.0, func() -> bool: return _station.fuites.coule() and ici.call("cuisine")],
		"reacteur": [25.0, func() -> bool: return s.secours_actif and not s.est_alimente("cuisine") and ici.call("technique")],
		"uranium": [40.0, func() -> bool: return s.a_sec and s.production > 30.0 and not s.est_alimente("sanitaire") and s.est_alimente("bureau")],
		"soleil": [2.0, func() -> bool: return _station.ciel.orbite.lumiere() == 1.0 and _station.ciel.visible_du_joueur() and ici.call("bureau")],
		"eclipse": [2.0, func() -> bool: return _station.ciel.orbite.lumiere() == 0.0 and _station.ciel.visible_du_joueur() and ici.call("bureau")],
		"blob_restes": [2.0, func() -> bool: return _station.plan.types.get(s.souillee, "") == "bras" and intrus.piece == "" and _joueur.mains.objet == Mains.NETTOYEUR],
		"ascenseur_grippe": [2.0, func() -> bool: return not (_station.get_node("colonne/Ascenseur_clients") as AscenseurVue).logique.en_service and _joueur.cible != null and String(_joueur.cible.name).begins_with("Treuil")],
		"crasse": [2.0, func() -> bool: return _station.lavage.crasses["cuisine"].proprete() < 0.05 and _joueur.mains.objet == Mains.NETTOYEUR and ici.call("cuisine")],
		"crasse_legere": [2.0, func() -> bool: return _station.lavage.crasses["cuisine"].proprete() > 0.6 and _station.lavage.crasses["cuisine"].proprete() < 0.97],
		"tous_modules": [2.0, func() -> bool: return panneau.essais.salles()[-1][1].is_empty()],
		"uranium_fin": [60.0, func() -> bool: return s.production == 0.0 and s.secours_actif and _terminal()._allume() and _station.commandes.manque("uranium") == ""],
		"reserves_basses": [2.0, func() -> bool: return ["oxygene", "eau", "uranium", "dechets"].all(func(x: String) -> bool: return x in Annonces.alertes(s))],
		"oxygene": [2.0, func() -> bool: return _joueur.vertige > 0.2 and s.air_respirable()],
		"air": [2.0, func() -> bool: return not s.air_respirable() and s.souffle < 1.0],
		"blob_combat": [2.0, func() -> bool: return _station.plan.types.get(intrus.piece, "") == "bras" and _joueur.mains.objet == Mains.LANCE_FLAMMES and s.sante == 1.0],
		"blob_bureau": [2.0, func() -> bool: return _station.plan.types.get(intrus.piece, "") == "hangar" and ici.call("bureau")],
		"ecrans_poses": [2.0, func() -> bool: return ["Mur_air", "Mur_plan", "Mur_drones"].all(func(mur: String) -> bool:
			return (_station.get_node("bureau/" + mur) as Node3D).is_visible_in_tree()) and ici.call("bureau")],
		"ecrans_bureau": [2.0, func() -> bool: return not _plan_mural().is_visible_in_tree() and _station.ameliorations.manque("ecran_plan") == "" \
			and _station.ameliorations.delai < 1.0 and ici.call("bureau")],
		"plan_mural": [2.0, func() -> bool: return _plan_mural().is_visible_in_tree() and _plan_mural().logique.defauts("culture") == ([Terminal.SAS, Terminal.AIR] as Array[String]) \
			and _plan_mural().logique.defauts("hangar") == ([Terminal.SAS] as Array[String]) \
			and _plan_mural().logique.defauts("cuisine") == ([Terminal.COURANT] as Array[String]) and ici.call("bureau")],
		"blesse": [2.0, func() -> bool: return "sante" in Annonces.alertes(s) and _joueur.mains.objet == Mains.KIT],
		"panne": [2.0, func() -> bool: return _station.defense.pannes.sous_tension() and not s.est_alimente("cuisine") and _joueur.mains.objet == Mains.TROUSSE and ici.call("cuisine")],
		"incendie": [2.0, func() -> bool: return _station.plan.types.get(_station.defense.incendie.piece, "") == "culture" and s.sante > 0.9 and _joueur.mains.objet == Mains.EXTINCTEUR],
		"alarme": [2.0, func() -> bool: return _joueur.cible != null and _joueur.cible.name == "Alarme_feu" and not s.alarme and ici.call("colonne")],
		"entretien": [2.0, func() -> bool: return s.usures.all(func(u: Usure) -> bool: return u.a_nettoyer()) and ici.call("culture")],
		"grille": [2.0, func() -> bool: return _station.combustible.echappement.grillage.part > 0.9 and s.reacteur_actif and ici.call("technique")],
		"pression": [2.0, func() -> bool: return _station.combustible.echappement.pression() > 0.9 and s.reacteur_actif and ici.call("technique")],
		"surchauffe": [2.0, func() -> bool: return s.surchauffe and not s.reacteur_actif and ici.call("technique")],
		"sac": [2.0, func() -> bool: return _joueur.mains.sac.size() == 4 and _joueur.mains.refus(Mains.TROUSSE) == "Sac à dos plein" and ici.call("armurerie")],
		"soins": [2.0, func() -> bool: return ici.call("chambre") and s.sante >= 0.5],
		"reveil": [16.0, func() -> bool: return ici.call("chambre") and _joueur.corps.visible and not _joueur.couche \
			and absf(_joueur.camera().position.x) < 0.01 and _joueur.camera().global_position.y - _joueur.global_position.y > 1.4],
		"appel": [2.0, func() -> bool: return a.etat == Arrimage.Etat.APPEL and ici.call("bureau")],
		"portail": [25.0, func() -> bool: return c.clients.size() == 3 and a.visiteurs.size() == 3 and a.visiteurs[0].present and ici.call("controle")],
		"ascenseur": [40.0, func() -> bool: return c.clients.size() == 4 and c.clients.all(func(x: Client) -> bool: return x.dans_cabine)],
		"discussion": [2.0, func() -> bool: return c.clients.size() == 3 and c.clients.any(c.abordable) and s.reserves["pate"] == 0.0 and ici.call("cuisine")],
		"armoire": [40.0, func() -> bool: return a.ventes > 0.0 and c.clients.size() == 3 and ici.call("cuisine")],
		"machine": [60.0, func() -> bool: return a.ventes > 0.0 and c.clients.any(func(x: Client) -> bool: return x.etat == Client.Etat.A_LA_MACHINE)],
		"table": [45.0, func() -> bool: return tous.call(5, [Client.Etat.MANGE]) and c.clients.all(func(x: Client) -> bool: return x.est_assis())],
		"depart": [90.0, func() -> bool: return c.clients.is_empty() and a.etat == Arrimage.Etat.LIBRE],
		"plein": [2.0, func() -> bool: return a.ravitaillement.etat() == Ravitaillement.Etat.DEMANDE and a.ravitaillement.voulu == 40.0 and ici.call("baie")],
		"observatoire": [2.0, func() -> bool: return _joueur.cible is BancVue and ici.call("observatoire")],
		"cargo": [2.0, func() -> bool: return _station.quai.pompe.etat() == Ravitaillement.Etat.DEMANDE and ici.call("quai")],
		"achats": [2.0, func() -> bool: return s.reserves["argent"] >= 2000.0],
		"reserves_pleines": [2.0, func() -> bool: return s.reserves["pate"] == 40.0 and s.reserves["carburant"] >= 119.0],
		"ordre": [2.0, func() -> bool: return Annonces.alertes(s).is_empty() and c.clients.is_empty() and intrus.piece == "" and _station.fuites.piece == ""],
	}
	await _toucher("essais")
	_verifier(panneau.visible and paused, "F1 ouvre le panneau de test et arrête le temps")
	await _toucher("ui_cancel")
	_verifier(not panneau.visible and not paused and not (_station.get_node("Menu") as Menu).visible, "Échap le ferme sans ouvrir le menu")
	for scenario: Dictionary in panneau.essais.scenarios():
		var id: String = scenario["id"]
		await _choisir_le_scenario(panneau, id)
		_verifier(not panneau.visible and not paused, "%s : le panneau se ferme, le temps repart" % id)
		_verifier(attendus.has(id), "%s : la visite sait quoi vérifier" % id)
		if attendus.has(id):
			await _attendre_que(attendus[id][1], attendus[id][0])
			_verifier(attendus[id][1].call(), "scénario « %s »" % scenario["nom"])
		_verifier(_joueur.is_on_floor(), "%s : le joueur a les pieds au sol" % id)
	await _visiter_librement(panneau)
	await _passer_de_salle_en_salle(panneau)
	# Depuis un écran, F1 marche aussi, et un scénario fait lever le joueur.
	await _choisir_le_scenario(panneau, "appel")
	await _s_asseoir(_station.find_children("Terminal", "PosteVue", true, false)[0])
	await _toucher("essais")
	_verifier(panneau.visible and _joueur.terminal != null, "assis à un écran, F1 ouvre le panneau")
	await _toucher("essais")
	await _choisir_le_scenario(panneau, "portail")
	await _attendre(1.0)
	_verifier(_joueur.terminal == null and ici.call("controle"), "le scénario le fait lever et le place")
	await _regler_la_lumiere(panneau)


## Chaque leçon du tutoriel, lancée depuis F1 et suivie jusqu'au bout.
func _suivre_les_lecons() -> void:
	var s: Simulation = _station.simulation
	var d: Defense = _station.defense
	var a: Arrimage = _station.arrimage
	var m: Mains = _joueur.mains
	var tutoriel: Tutoriel = _station.tutoriel
	var lecons: Lecons = tutoriel.lecons
	var machine: MachineVue = _station.find_children("*", "MachineVue", true, false)[0]
	var niveau: String = _station.plan.niveaux["cuisine"]
	var portail: PosteVue = _station.get_node("controle/Mur_portail/Pupitre_portail")
	var rien: Callable = func() -> void: pass
	# Leçon -> ce que fait le joueur à chaque étape.
	var gestes: Dictionary[String, Array] = {
		"incendie": [func() -> void: m.prendre(Mains.EXTINCTEUR, d._extincteurs.keys()[0]), func() -> void: d.incendie.retirer()],
		"observatoire": [func() -> void: _joueur.se_poser(_station.find_children("*", "BancVue", true, false)[0].get_node("Place")), func() -> void: _joueur.quitter_le_siege()],
		"alarme": [func() -> void: d.alarme.basculer(), func() -> void: d.alarme.basculer()],
		"blob": [func() -> void: m.prendre(Mains.LANCE_FLAMMES), func() -> void: d.intrus.retirer()],
		"fuite": [func() -> void: s.fermer_vanne(niveau), func() -> void: _station.fuites.arreter(), func() -> void: s.ouvrir_vanne(niveau)],
		"panne": [func() -> void: m.prendre(Mains.TROUSSE), func() -> void: s.couper_etage(niveau), func() -> void: d.pannes.arreter(),
			func() -> void: s.retablir_etage(niveau)],
		"grille": [func() -> void: _station.combustible.echappement.grillage.remettre_a_neuf()],
		"surchauffe": [func() -> void: _station.combustible.refroidissement.remettre_a_neuf(), func() -> void: s.relancer_reacteur()],
		"reacteur": [func() -> void: s.relancer_reacteur()],
		"soins": [func() -> void: m.prendre(Mains.KIT), func() -> void: s.sante = 1.0],
		"premiers_pas": [func() -> void: tutoriel._marche = Tutoriel.PAS + 0.1, func() -> void: _joueur.s_asseoir(_terminal()),
			func() -> void: _joueur.se_lever()],
		"arrimage": [func() -> void: a.refuser()],
		"portail": [func() -> void: _joueur.s_asseoir(portail), func() -> void: a.refouler()],
		"carburant": [func() -> void: a.ravitaillement.brancher(60.0), rien],
		"nutri_g": [func() -> void: m.prendre(Mains.ALGUES), func() -> void: machine._verser(), func() -> void: machine.logique.lancer(Mains.PATE),
			func() -> void: m.prendre(Mains.PATE), func() -> void: m.vider()],
		"entretien": [func() -> void: tutoriel._sale.remettre_a_neuf()],
		"eau": [func() -> void: _station.hangar.envoyer(0), rien],
		"oxygene": [func() -> void: (_station.find_children("*", "ElectrolyseurVue", true, false)[0] as ElectrolyseurVue).logique.basculer(), rien],
		"uranium": [func() -> void: _station.commandes.passer("uranium")],
		"lavage": [func() -> void:
			m.prendre(Mains.NETTOYEUR)
			_joueur.placer(_station.plan.poses["cuisine"] * Vector3(0.4, 0.05, -2.2)),
			func() -> void: _station.lavage.crasses["cuisine"].salir(0.0)],
		"discussion": [func() -> void:
			_station.discussion.aborder(_station.clientele.vue_de(tutoriel._client_au_repos()))
			_station.discussion.demander()
			_station.discussion.demander()
			_station.discussion.quitter()],
		"sac": [rien],
	}
	for lecon: Dictionary in lecons.liste():
		var id: String = lecon["id"]
		var etapes: Array = lecon["etapes"]
		_verifier(gestes.has(id) and gestes[id].size() == etapes.size(), "%s : la visite sait suivre la leçon" % id)
		await _choisir_le_scenario(_station.essais, "lecon_" + id)
		if id == "discussion":
			await _attendre_que(func() -> bool: return tutoriel._client_au_repos() != null, 60.0)
		if id == "portail":
			await _attendre_que(func() -> bool: return not a.visiteurs.is_empty() and a.visiteurs[0].present, 25.0)
		await _attendre(0.6)
		for rang: int in etapes.size():
			_verifier(lecons.courante.get("id", "") == id and not lecons.finie and lecons.etape == rang, "%s : étape %d" % [id, rang + 1])
			_verifier(not tutoriel.texte(etapes[rang]["texte"]).contains("{"), "%s : la consigne est complète" % id)
			if etapes[rang].has("repere"):
				var point: Vector3 = tutoriel._reperes[etapes[rang]["repere"]].call()
				_verifier(point != Vector3.INF and _station.plan.piece_au_point(point) != "", "%s : le repère « %s » est dans la station" % [id, etapes[rang]["repere"]])
			(gestes[id][rang] as Callable).call()
			await _attendre(0.6 if etapes[rang].has("fait") else 9.6)
		_verifier(lecons.finie and id in lecons.vues, "%s : la leçon est finie" % id)
		if _joueur.terminal != null:
			_joueur.se_lever()
		await _attendre(3.0)
		_verifier(lecons.courante.is_empty(), "%s : elle s'efface" % id)
	_station.essais.essais.lancer("ordre")

	# Dans une vraie partie, une leçon vient seule, une seule fois.
	Tutoriel.choisir(true, tutoriel)
	lecons.vues.assign(lecons.liste().map(func(l: Dictionary) -> String: return l["id"]).filter(func(id: String) -> bool: return id != "fuite"))
	_station.fuites.declencher("cuisine")
	await _attendre(1.0)
	_verifier(lecons.courante.get("id", "") == "fuite", "la première fuite fait venir sa leçon")
	await _toucher("masquer")
	_verifier(lecons.courante.is_empty() and Reglages.choix(Tutoriel.VUE % "fuite", 0.0) == 1.0, "une touche la masque, et c'est retenu")
	await _attendre(4.0)
	_verifier(lecons.courante.is_empty(), "elle ne revient pas")
	Tutoriel.choisir(false, tutoriel)
	_verifier(not lecons.actif, "les conseils se refusent dans les options")
	_station.essais.essais.lancer("ordre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Reglages.fichier_choix))


## Tout devrait arriver d'un coup, et rien n'arrive ; puis la vie de la station reprend.
func _passer_de_salle_en_salle(panneau: PanneauEssais) -> void:
	for etage: Array in panneau.essais.salles():
		for salle: Array in etage[1]:
			await _choisir_le_scenario(panneau, "salle_" + String(salle[0]).replace(":", "_"))
			await _attendre(0.5)
			_verifier(_station.piece_du_joueur() == String(salle[0]).get_slice(":", 0) and _joueur.is_on_floor(), "onglet Salles : %s, %s" % [salle[1], etage[0]])
	var vues: Dictionary[String, bool] = {}
	for k: int in 12:
		await panneau.essais.aller_a_cote(1)
		await _attendre(0.2)
		vues[_station.piece_du_joueur()] = true
	_verifier(vues.size() >= 9, "Page suiv. passe à une autre salle à chaque fois, %d vues" % vues.size())
	panneau.essais.salir_ici(0.0)
	var heure: float = _station.lavage.crasses.values()[0].niveau
	panneau.essais.passer(24.0)
	_verifier(_station.lavage.crasses.values()[0].niveau > heure, "un jour passe d'un coup")


func _visiter_librement(panneau: PanneauEssais) -> void:
	var s: Simulation = _station.simulation
	var d: Defense = _station.defense
	await _choisir_le_scenario(panneau, "fuite")
	await _choisir_le_scenario(panneau, "Visite_libre")
	_verifier(_station.visite_libre and not panneau.visible and not paused, "la visite libre se choisit au panneau de test")
	_verifier(_station.fuites.piece == "", "elle arrête la fuite en cours")
	for source: RefCounted in [_station.fuites, d.intrus, d.incendie, d.pannes, _station.arrimage]:
		source.set("attente", 0.0)
	s.reserves["eau_propre"] = 0.0
	s.reserves["oxygene"] = 0.0
	_station.voix().dite = ""
	await _attendre(8.0)
	_verifier([_station.fuites.piece, d.intrus.piece, d.incendie.piece, d.pannes.piece].all(func(p: String) -> bool: return p == ""),
		"visite libre : ni fuite, ni blob, ni feu, ni panne")
	_verifier(_station.arrimage.etat == Arrimage.Etat.LIBRE, "visite libre : aucun vaisseau n'appelle")
	_verifier(Annonces.alertes(s).is_empty() and _station.voix().dite == "", "visite libre : aucune alerte, la voix se tait")
	await _choisir_le_scenario(panneau, "Visite_libre")
	await _attendre(1.0)
	_verifier(not _station.visite_libre and _station.arrimage.etat == Arrimage.Etat.APPEL, "arrêtée, les événements reprennent")
	await _choisir_le_scenario(panneau, "Visite_libre")
	await _choisir_le_scenario(panneau, "fuite")
	await _attendre(1.0)
	_verifier(not _station.visite_libre and _station.fuites.coule(), "un scénario arrête la visite libre")


## Au clavier, comme le joueur : le temps ne doit pas repartir au milieu d'une étape physique.
func _choisir_le_scenario(panneau: PanneauEssais, id: String) -> void:
	await _toucher("essais")
	var bouton: Button = panneau.find_child(id, true, false)
	panneau._onglets.current_tab = range(panneau._onglets.get_tab_count()).filter(func(k: int) -> bool: return panneau._onglets.get_tab_control(k).is_ancestor_of(bouton))[0]
	bouton.grab_focus()
	await _toucher("ui_accept")


func _regler_la_lumiere(panneau: PanneauEssais) -> void:
	var lampe: Light3D = _lampe_saine("controle")
	var ailleurs: Light3D = _lampe_saine("cuisine")
	var avant: float = lampe.light_energy
	var la_bas: float = ailleurs.light_energy
	await _toucher("essais")
	(panneau.find_child("force", true, false) as HSlider).value = 2.0
	_verifier(is_equal_approx(lampe.light_energy, avant * 2.0), "la lumière de la pièce change aussitôt")
	_verifier(ailleurs.light_energy == la_bas, "celle des autres pièces ne bouge pas")
	await _toucher("ui_cancel")
	_verifier(Ajustements.new().de("controle")["force"] == 2.0, "le réglage est gardé dans le fichier")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustements.fichier))


## La lumière d'un néon sans usure : elle ne bouge pas toute seule.
func _lampe_saine(module: String) -> Light3D:
	for n: Node in _station.get_node(module).find_children("*", "Neon", true, false):
		if not (n as Neon).est_use():
			return n.get_node("Lampe")
	return null


## Aborde un client qui marche, puis un client à table, et vérifie que les réponses suivent l'état de la station.
func _discuter() -> void:
	var d: Discussion = _station.discussion
	var c: Clientele = _station.clientele.logique
	_station.essais.essais.lancer("discussion")
	await _attendre(1.0)
	var debout: Client = c.clients[0]
	_verifier(c.abordable(debout), "on peut aborder quelqu'un qui marche")
	_joueur.placer(Vector3(debout.position.x, debout.hauteur + 0.05, debout.position.y) + Vector3(debout.face.x, 0, debout.face.y) * 1.5)
	_joueur.regarder(Vector3(debout.position.x, debout.hauteur + 1.3, debout.position.y))
	await _attendre(0.3)
	_joueur.regarder(Vector3(debout.position.x, debout.hauteur + 1.3, debout.position.y))
	await _attendre(0.1)
	_verifier(_joueur.cible != null and _joueur.cible.libelle == "Discuter", "le viser propose de discuter")
	await _toucher("interagir")
	_verifier(d.client == debout and _joueur.discussion == d, "la touche d'interaction ouvre la discussion")
	var place: Vector2 = debout.position
	await _attendre(3.0)
	_verifier(debout.position.distance_to(place) < 0.3 and c.clients.any(func(x: Client) -> bool: return x != debout and x.allure > 0.0 or x.est_assis()), "il s'arrête, les autres continuent")
	_verifier(_station.get_viewport().get_camera_3d() != _joueur.camera(), "la vue se cadre sur lui")
	_verifier(debout.face.angle_to(Vector2(_joueur.global_position.x, _joueur.global_position.z) - debout.position) < 0.3, "il se tourne vers le joueur")
	await _toucher("interagir")
	_verifier(d._avis.situation("station", d.etat()) in ["sale", "gelee"] and d.derniere in d._textes["reponses"]["sale"], "le réfectoire est sale : il le dit")
	_station.lavage.crasses[_station.plan.types.find_key("cuisine")].salir(0.0)
	_station.simulation.reserves["pate"] = 0.0
	await _attendre(3.0)
	await _toucher("reculer")
	await _toucher("interagir")
	_verifier(d.derniere in d._textes["reponses"]["manque_plat"], "l'armoire est vide : c'est ce qui manque")
	await _attendre(3.0)
	await _toucher("ui_cancel")
	await _attendre(1.5)
	_verifier(d.client == null and _joueur.discussion == null and _station.get_viewport().get_camera_3d() == _joueur.camera() and not paused, "Échap rend la vue au joueur, sans ouvrir le menu")
	await _attendre(1.0)
	_verifier(debout.allure > 0.0 or debout.est_assis() or debout.geste == Client.Geste.S_ASSOIT, "le client reprend son chemin")

	# À table, même abordé de dos, on voit son visage.
	await _attendre_que(func() -> bool: return c.clients.any(func(x: Client) -> bool: return x.est_assis() and c.abordable(x)), 60.0)
	var assis: Client = c.clients.filter(func(x: Client) -> bool: return x.est_assis() and c.abordable(x))[0]
	d.aborder(_station.clientele.vue_de(assis))
	await _attendre(2.0)
	var vers: Vector3 = _station.get_viewport().get_camera_3d().global_position - _station.clientele.vue_de(assis).personnage.bouche()
	_verifier(vers.length() < 0.95 and absf(assis.face.angle_to(Vector2(vers.x, vers.z))) < 0.7, "la vue vient se placer devant son visage")
	await _toucher("avancer")
	await _toucher("interagir")
	await _attendre(5.0)
	_verifier(d.client == null, "« Bonne route » met fin à la discussion")
	_station.essais.essais.lancer("ordre")


func _regler_la_journee() -> void:
	var s: Simulation = _station.simulation
	var menu: Menu = _station.get_node("Menu")
	_verifier(s.minutes_par_journee == 15.0 and not menu.visible, "les journées durent 15 minutes au départ")
	await _toucher("ui_cancel")
	var eau: float = s.reserves["eau_propre"]
	await _attendre(1.0)
	_verifier(menu.visible and paused and s.reserves["eau_propre"] == eau, "Échap ouvre le menu et arrête le temps")
	_verifier((menu.get_node("Mention") as Control).is_visible_in_tree(), "le menu dit que le jeu est en pré-alpha")
	(menu.find_child("Journee", true, false) as HSlider).value = 30.0
	_verifier(s.minutes_par_journee == 30.0, "le joueur choisit 30 minutes")
	var pas: HSlider = menu.find_child("VolumePas", true, false)
	pas.value = 40.0
	_verifier(is_equal_approx(_joueur.volume_des_pas, 0.4), "les bruits de pas se baissent dans les options")
	pas.value = 0.0
	_verifier(_joueur.volume_des_pas == 0.0 and Reglages.choix("volume_pas", 100.0) == 0.0, "ils se coupent, et c'est gardé")
	await _toucher("ui_cancel")
	await _attendre(1.0)
	_verifier(not menu.visible and not paused and s.reserves["eau_propre"] < eau, "Échap reprend la partie")
	_verifier(Reglages.choix("minutes_par_journee", 0.0) == 30.0, "le choix est gardé")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Reglages.fichier_choix))


## Écran-titre, lettre du groupe, puis réveil dans le lit.
func _commencer_une_partie() -> void:
	var menu: Menu = _station.get_node("Menu")
	var lettre: Lettre = menu.get_node("Lettre")
	var depart: Vector3 = _joueur.global_position
	menu.montrer_l_accueil()
	await _attendre(4.0)
	_verifier(paused and not _joueur.visible, "l'écran-titre arrête le temps")
	menu._jouer()
	await _attendre(1.0)
	_verifier(lettre.visible and paused, "une nouvelle partie commence par la lettre du groupe")
	_verifier(lettre._ronflement.playing, "l'écran ronfle une fois sous tension")
	await _attendre(6.0)
	_verifier(lettre._ecrites > 0, "les caractères font du bruit en s'écrivant")
	await _toucher("ui_cancel")
	_verifier(not lettre.visible and menu.accueil, "Échap revient à l'écran-titre")
	_verifier(not lettre._ronflement.playing, "l'écran se tait avec la lettre")
	menu._jouer()
	await _attendre(1.0)
	await _toucher("interagir")
	_verifier(lettre.visible, "une touche finit d'écrire la lettre")
	await _toucher("interagir")
	_verifier(not lettre.visible and not paused and _joueur.couche, "la suivante réveille le joueur, dans son lit")
	_verifier(_joueur.camera().global_position.y - _joueur.global_position.y < 1.0, "il est couché")
	await _attendre(15.0)
	_verifier(not _joueur.couche and _joueur.camera().global_position.y - _joueur.global_position.y > 1.4, "puis il est debout")
	_verifier(_station.plan.types.get(_station.piece_du_joueur(), "") == "chambre", "dans sa chambre")
	_joueur.placer(depart)


## Une fuite dans chaque pièce : l'eau se perd, la vanne de l'étage l'arrête, puis le joueur soude.
## Les autres raccords d'une même pièce sont seulement soudés, vanne déjà fermée.
func _reparer_les_fuites() -> void:
	# Les vaisseaux appellent au hasard : leur annonce remplacerait celle qu'on vérifie.
	_station.arrimage.attente = INF
	var s: Simulation = _station.simulation
	var f: Fuites = _station.fuites
	var points: Array[Node] = _station.find_children("*", "PointFuite", true, false)
	var servies: Dictionary[String, bool] = {}
	for point: Node in points:
		servies[_station.get_path_to(point).get_name(0)] = true
	# La colonne et la salle d'armes n'ont pas d'eau.
	_verifier(servies.size() == _station.plan.pieces.size() - 2, "chaque pièce qui a l'eau a un point de fuite")
	for type: String in ["MachineVue", "BacVue"]:
		for appareil: Node3D in _station.find_children("*", type, true, false):
			_verifier(points.any(func(p: Node3D) -> bool:
				return p.global_position.distance_to(appareil.global_position) < 1.3), "%s a son arrivée d'eau" % appareil.name)
	for cabine: String in ["Douche", "Toilettes"]:
		_verifier(not _station.get_node("sanitaire/" + cabine).find_children("*", "PointFuite", true, false).is_empty(),
			"%s : une fuite est possible" % cabine)
	for point: PointFuite in points:
		var id: String = _station.get_path_to(point).get_name(0)
		var niveau: String = _station.plan.niveaux[id]
		var vanne: Interactif = _station.get_node("colonne/Vanne_%d/Commande" % _station.plan.numero_niveau(id))
		var raccord: Interactif = point.get_node("Commande")
		_joueur.echelle = null
		f.declencher(id, point.numero)
		if point.numero > 0:
			_joueur.global_position = point.global_transform * Vector3(0, 0.05, 1.0)
			await _attendre(0.3)
			s.fermer_vanne(niveau)
			_regarder(raccord.global_position)
			await _appuyer("interagir", 4.5)
			_verifier(f.piece == "", "%s, raccord %d : la soudure répare la fuite" % [id, point.numero])
			s.ouvrir_vanne(niveau)
			f.attente = INF
			continue
		_joueur.global_position = point.global_transform * Vector3(0, 0.05, 1.7)
		await _attendre(0.3)
		await _aller([point.global_transform * Vector3(0, 0, 1.2)])
		var avant: float = s.reserves["eau_propre"]
		await _attendre(1.0)
		_verifier(s.reserves["eau_propre"] < avant - 0.5, "%s : la fuite vide la réserve" % id)
		await _attendre(9.0)
		var voix: VoixStation = _station.get_node("Voix")
		var etage: String = ["zéro", "un", "deux"][_station.plan.numero_niveau(id)]
		_verifier(voix.dite.contains("Niveau %s." % etage) and voix.dite.contains("Réserve d'eau"),
			"%s : la voix annonce la fuite, son niveau et l'eau restante" % id)
		_regarder(raccord.global_position)
		await _appuyer("interagir", 5.0)
		_verifier(f.piece == id and f.soudure == 0.0, "%s : pas de soudure tant que l'eau coule" % id)

		var y: float = vanne.global_position.y - 1.25
		_joueur.global_position = Vector3(-2.8, y + 0.05, 1.0)
		await _attendre(0.3)
		await _utiliser(vanne)
		_verifier(not f.coule(), "%s : la vanne arrête la fuite" % id)
		_joueur.global_position = point.global_transform * Vector3(0, 0.05, 1.2)
		await _attendre(0.3)
		_regarder(raccord.global_position)
		await _appuyer("interagir", 2.0)
		_verifier(f.piece == id and f.soudure > 0.3, "%s : relâcher la touche arrête la soudure" % id)
		await _appuyer("interagir", 2.5)
		_verifier(f.piece == "", "%s : la soudure répare la fuite" % id)
		await _attendre(10.0)
		_verifier(voix.dite.contains("Fuite réparée"), "%s : la voix annonce la réparation" % id)
		s.ouvrir_vanne(niveau)
		f.attente = INF


## À chaque niveau : le tableau électrique éteint puis rallume l'étage, la vanne ferme puis rouvre l'eau.
func _essayer_les_coupures() -> void:
	var s: Simulation = _station.simulation
	var niveaux: Dictionary = _station.plan.pieces[PlanStation.COLONNE]["niveaux"]
	for n: int in niveaux.size():
		var niveau: String = niveaux.keys()[n]
		var y: float = niveaux[niveau]
		var pieces: Array[String] = s.pieces_de_l_etage(niveau)
		var ailleurs: Array[String] = s.pieces().filter(func(id: String) -> bool: return id not in pieces)
		_joueur.global_position = Vector3(2.7, y + 0.05, -1.6)
		await _attendre(0.3)
		await _aller([Vector3(2.7, y, 0)])
		var levier: Interactif = _station.get_node("colonne/Tableau_%d/Commande" % n)
		await _utiliser(levier)
		await _attendre(1.0)
		_verifier(not pieces.any(s.est_alimente), "niveau %d : le tableau éteint l'étage" % n)
		_verifier(ailleurs.all(s.est_alimente), "niveau %d : le reste de la station garde son courant" % n)
		await _utiliser(levier)
		await _attendre(1.0)
		_verifier(pieces.all(s.est_alimente), "niveau %d : le tableau rallume l'étage" % n)
		await _aller([Vector3(2.7, y, 2.6), Vector3(0, y, 3.6), Vector3(-2.7, y, 2.6), Vector3(-2.8, y, 1.0)])
		var volant: Interactif = _station.get_node("colonne/Vanne_%d/Commande" % n)
		await _utiliser(volant)
		_verifier(not pieces.any(s.eau_arrive), "niveau %d : la vanne coupe l'eau de l'étage" % n)
		_verifier(ailleurs.all(s.eau_arrive), "niveau %d : l'eau arrive encore ailleurs" % n)
		await _attendre(2.0)
		await _utiliser(volant)
		_verifier(pieces.all(s.eau_arrive), "niveau %d : la vanne rend l'eau" % n)


## Sans les panneaux d'issue de secours : sur batterie, ils restent toujours allumés.
func _lampes_allumees() -> int:
	var total: int = 0
	for lampe: Node in _station.find_children("*", "Light3D", true, false):
		total += 1 if (lampe as Light3D).is_visible_in_tree() and lampe.name != "Lueur_issue" else 0
	return total


## Lavabo, puis chaque cabine : la porte s'ouvre, se referme derrière le joueur et le laisse ressortir.
func _visiter_sanitaire() -> void:
	await _aller_dans("sanitaire", [Vector2(0, 0.8), Vector2(0, -2.0), Vector2(0, -3.9)])
	await _essayer_cabine("Douche", 1.0)
	await _essayer_cabine("Toilettes", -1.0)
	await _aller_dans("sanitaire", [Vector2(0, -2.0), Vector2(0, 0.8)])


func _essayer_cabine(nom: String, sens: float) -> void:
	var porte: Porte = _station.get_node("sanitaire/%s/Porte" % nom)
	await _aller_cabine(nom, sens, [Vector2(0.7, 2.5)])
	_verifier(porte.est_fermee(), "%s : fermée au départ" % nom)
	await _utiliser(porte.get_node("Bouton_salle"))
	await _attendre(1.5)
	_verifier(porte.est_ouverte(), "%s : la porte s'ouvre" % nom)
	await _aller_cabine(nom, sens, [Vector2(0.5, 2.3), Vector2(0.5, 0.7)])
	await _utiliser(porte.get_node("Bouton_cabine"))
	await _attendre(1.5)
	_verifier(porte.est_fermee(), "%s : la porte se referme derrière le joueur" % nom)
	await _utiliser(porte.get_node("Bouton_cabine"))
	await _attendre(1.5)
	await _aller_cabine(nom, sens, [Vector2(0.5, 0.9), Vector2(0.5, 2.3)])


## Trajet dans le repère d'une cabine : x depuis sa cloison d'entrée, y vers l'allée.
func _aller_cabine(nom: String, sens: float, points: Array) -> void:
	var cabine: Node3D = _station.get_node("sanitaire/" + nom)
	var etapes: Array[Vector3] = []
	for p: Vector2 in points:
		etapes.append(cabine.global_transform * Vector3(p.x * sens, 0, p.y))
	await _aller(etapes)


## Pousse le joueur au hasard dans chaque pièce, et vérifie qu'il reste dans la station.
func _bousculer() -> void:
	var hasard: RandomNumberGenerator = RandomNumberGenerator.new()
	hasard.seed = 2026
	var departs: Dictionary[String, Vector3] = {
		"cuisine": Vector3(0, 0.05, -2), "culture": Vector3(0, 0.05, -4), "technique": Vector3(0, 0.05, -4),
		"sanitaire": Vector3(0, 0.05, -2.5),
		"controle": Vector3(0, 0.05, -5.5), "bras_a": Vector3(0, 0.05, -6), "baie_a1": Vector3(0, 0.05, -3), "hangar": Vector3(0, 0.05, -1.5), "bureau": Vector3(0, 0.05, -3.0), "chambre": Vector3(0, 0.05, -2.8),
		"colonne": Vector3(0, 0.05, -3.6), "colonne au niveau 2": Vector3(0, 18.05, -3.6)}
	for id: String in departs:
		_joueur.echelle = null
		_joueur.velocity = Vector3.ZERO
		_joueur.global_position = _station.plan.poses[id.get_slice(" ", 0)] * departs[id]
		Input.action_press("avancer")
		Input.action_press("courir")
		for essai: int in 40:
			_joueur.rotation.y = hasard.randf() * TAU
			await _attendre(0.8)
			var p: Vector3 = _joueur.global_position
			if _station.plan.piece_au_point(p + Vector3.UP * 0.5) == "":
				_echecs.append("sorti du décor depuis %s, en %s" % [id, p])
				break
		Input.action_release("avancer")
		Input.action_release("courir")


# --- Gestes du joueur ---

## Attend que « fait » soit vrai, au plus ce nombre de secondes.
func _attendre_que(fait: Callable, au_plus: float) -> void:
	var reste: float = au_plus
	while reste > 0.0 and not fait.call():
		await _attendre(0.25)
		reste -= 0.25


func _attendre(secondes: float) -> void:
	for i: int in roundi(secondes * IMAGES):
		await physics_frame


func _verifier(condition: bool, message: String) -> void:
	print("%s  %s" % ["OK    " if condition else "ECHEC ", message])
	if not condition:
		_echecs.append("%s (joueur en %s)" % [message, _joueur.global_position])


func _appuyer(action: String, secondes: float) -> void:
	Input.action_press(action)
	await _attendre(secondes)
	Input.action_release(action)
	await _attendre(0.2)


func _regarder(point: Vector3) -> void:
	var camera: Camera3D = _joueur.get_node("Camera")
	var ecart: Vector3 = point - camera.global_position
	_joueur.rotation.y = atan2(-ecart.x, -ecart.z)
	camera.rotation.x = atan2(ecart.y, Vector2(ecart.x, ecart.z).length())


func _aller_dans(id: String, points: Array) -> void:
	var etapes: Array[Vector3] = []
	for p: Vector2 in points:
		etapes.append(_station.plan.poses[id] * Vector3(p.x, 0, p.y))
	var avant: int = _echecs.size()
	await _aller(etapes)
	if _echecs.size() == avant:
		print("OK      trajet dans %s" % id)


func _aller(points: Array[Vector3]) -> void:
	for point: Vector3 in points:
		var reste: float = INF
		Input.action_press("avancer")
		for i: int in 12 * IMAGES:
			var ecart: Vector3 = point - _joueur.global_position
			reste = Vector2(ecart.x, ecart.z).length()
			if reste < 0.15:
				break
			_joueur.rotation.y = atan2(-ecart.x, -ecart.z)
			await physics_frame
		Input.action_release("avancer")
		await _attendre(0.25)
		if reste >= 0.15:
			_echecs.append("bloqué en %s en allant vers %s" % [_joueur.global_position, point])
			_joueur.global_position = point + Vector3.UP * 0.05


## Vise l'objet et appuie sur la touche d'interaction.
func _utiliser(objet: Interactif) -> void:
	var visee: Vector3 = objet.global_position
	if objet.name.begins_with("Prise"):
		visee.y = _joueur.global_position.y + (1.4 if objet.name == "Prise" else 0.6)
	_regarder(visee)
	await _attendre(0.1)
	if _joueur.cible != objet:
		_echecs.append("%s n'est pas visé depuis %s" % [objet.name, _joueur.global_position])
		return
	await _interagir()


func _interagir() -> void:
	await _toucher("interagir")


func _toucher(action: String) -> void:
	var touche: InputEventAction = InputEventAction.new()
	touche.action = action
	touche.pressed = true
	Input.parse_input_event(touche)
	await _attendre(0.1)
	touche = touche.duplicate()
	touche.pressed = false
	Input.parse_input_event(touche)
	await _attendre(0.1)


## Chaque objet est tenu : la paume est contre sa poignée, qu'il regarde devant, en haut ou en bas.
func _verifier_les_prises() -> void:
	var bras: Bras = _joueur.corps.personnage.bras
	var regard: float = _joueur.camera().rotation.x
	for nom: String in Reglages.charger("res://data/prototype.json")["joueur"]["corps"]["prises"]:
		_joueur.mains.vider()
		_joueur.mains.prendre(nom)
		var pire: float = 0.0
		for angle: float in [0.0, 0.5, -0.6]:
			_joueur.camera().rotation.x = angle
			await _attendre(0.5)
			for k: int in 2:
				if bras.serres[k] > 0.9:
					pire = maxf(pire, (bras.get_skeleton().global_transform * bras.paumes[k]).distance_to(bras.cibles[k]))
		_verifier(bras.serres[1] > 0.9 and pire < 0.03, "%s bien en main, écart de %.1f cm" % [nom, pire * 100.0])
	_joueur.camera().rotation.x = regard
	_joueur.mains.vider()
	await _attendre(0.3)
