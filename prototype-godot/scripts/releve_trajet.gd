class_name ReleveTrajet
extends RefCounted
## Relève dans la station montée tout ce qu'il faut savoir pour y marcher : murs et meubles, portail,
## ascenseur, bancs, armoire et tabourets. À appeler pendant une étape de physique.

## Corps d'un passant : rayon et hauteur, en mètres.
const RAYON: float = 0.3
const HAUTEUR: float = 1.6
const MARGE: float = 5.0


static func relever(station: Node3D, plan: PlanStation) -> Trajet:
	var t: Trajet = Trajet.new()
	var controle: Node3D = station.get_node(_piece(plan, "controle"))
	var refectoire: Node3D = station.get_node(_piece(plan, "cuisine"))
	var baie: Node3D = station.get_node(_piece(plan, "baie"))
	var ascenseur: AscenseurVue = station.get_node("colonne/Ascenseur_clients")
	t.hauteurs = [ascenseur.to_global(Vector3.UP * ascenseur.hauteurs[0]).y, ascenseur.to_global(Vector3.UP * ascenseur.hauteurs[1]).y]

	var sas: Node3D = baie.get_node("Porte_sas")
	t.sas = plat(sas.global_position)
	t.vaisseau = plat(sas.to_global(Vector3(0, 0, -2.3)))
	var portail: Node3D = controle.get_node("Portail/Porte")
	t.portail = plat(portail.global_position)
	t.entree = plat(portail.global_basis.z).normalized()
	t.guichet = t.portail - t.entree * 1.35
	for banc: Node in controle.find_children("Banc", "StaticBody3D", true, false):
		for cote: float in [-0.7, 0.7]:
			# Assis dos au mur : l'avant (-Z) va vers la pièce.
			t.bancs.append((banc as Node3D).global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(cote, 0.225, 0.02)))

	var seuil: float = (ascenseur.get_node("Seuil_0") as Node3D).position.z
	t.palier = plat(ascenseur.to_global(Vector3(0, 0, seuil - 0.8)))
	for place: Vector3 in [Vector3(-0.8, 0, 0.35), Vector3(0.75, 0, 0.4), Vector3(-0.05, 0, 0.15), Vector3(0.7, 0, -0.35), Vector3(-0.75, 0, -0.4)]:
		t.cabine.append(plat(ascenseur.to_global(place)))

	var armoire: Node3D = refectoire.find_children("*", "ArmoireFroide", true, false)[0]
	t.armoire = plat(armoire.to_global(Vector3(0, 0, 1.12)))
	t.rayon = plat(armoire.to_global(Vector3(0, 0, 0.3)))
	var machine: Node3D = refectoire.find_children("*", "MachineVue", true, false)[0]
	t.machine = plat(machine.to_global(Vector3(0.3, 0, 1.75)))
	t.appareil = plat(machine.to_global(Vector3(0.3, 0, 0.5)))
	for groupe: Node in refectoire.get_children():
		if not String(groupe.name).begins_with("Tables_"):
			continue
		for tabouret: Node in groupe.find_children("Tabouret*", "StaticBody3D", false, false):
			var table: Node3D = null
			for autre: Node in groupe.find_children("Table_*", "StaticBody3D", false, false):
				if table == null or absf((autre as Node3D).position.x - (tabouret as Node3D).position.x) \
						< absf(table.position.x - (tabouret as Node3D).position.x):
					table = autre
			var sens: float = signf(table.position.x - (tabouret as Node3D).position.x)
			var pose: Transform3D = Transform3D(Basis(Vector3.UP, -sens * PI / 2.0), (tabouret as Node3D).position + Vector3(0, 0.04, 0))
			t.places.append((groupe as Node3D).global_transform * pose)

	for tabouret: Node in refectoire.find_children("Tabouret*", "StaticBody3D", false, false):
		t.bar.append((tabouret as Node3D).global_transform.translated(Vector3.UP * 0.04))
	t.ecran = (refectoire.find_children("Ecran_salle", "", true, false)[0] as Node3D).global_position

	for niveau: int in 2:
		var reperes: Array[Vector2] = [t.palier]
		reperes.append_array([t.vaisseau, t.portail] if niveau == 0 else [t.armoire, t.machine])
		if niveau == 1:
			for place: Transform3D in t.places:
				reperes.append(plat(place.origin))
		var zone: Rect2 = Rect2(t.palier, Vector2.ZERO)
		for repere: Vector2 in reperes:
			zone = zone.expand(repere)
		t.chemins.append(_explorer(station, zone.grow(MARGE if niveau == 1 else 4.0), t.hauteurs[niveau]))
		t.chemins[niveau].garder_relie(t.palier)
	return t


static func plat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func _piece(plan: PlanStation, type: String) -> String:
	for id: String in plan.types:
		if plan.types[id] == type:
			return id
	return ""


## Une case est libre s'il y a un sol et la place d'un corps debout. Les portes mobiles ne comptent pas.
static func _explorer(station: Node3D, zone: Rect2, sol: float) -> Chemins:
	var chemins: Chemins = Chemins.new(zone)
	var espace: PhysicsDirectSpaceState3D = station.get_world_3d().direct_space_state
	var corps: CylinderShape3D = CylinderShape3D.new()
	corps.radius = RAYON
	corps.height = HAUTEUR
	var question: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	question.shape = corps
	question.collision_mask = 1
	var mobiles: Array[RID] = []
	for mobile: Node in station.find_children("*", "AnimatableBody3D", true, false):
		mobiles.append((mobile as AnimatableBody3D).get_rid())
	question.exclude = mobiles
	var region: Rect2i = chemins.cases()
	for x: int in range(region.position.x, region.end.x):
		for y: int in range(region.position.y, region.end.y):
			var ici: Vector2 = Chemins.centre(Vector2i(x, y))
			question.transform.origin = Vector3(ici.x, sol + 0.12 + HAUTEUR / 2.0, ici.y)
			if not espace.intersect_shape(question, 1).is_empty():
				continue
			var rayon: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				Vector3(ici.x, sol + 0.5, ici.y), Vector3(ici.x, sol - 0.4, ici.y), 1, mobiles)
			if not espace.intersect_ray(rayon).is_empty():
				chemins.liberer(Vector2i(x, y))
	chemins.terminer()
	return chemins
