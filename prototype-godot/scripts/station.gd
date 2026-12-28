class_name Station
extends Node3D
## Assemble la station au lancement, à partir de data/station.json.

var plan: PlanStation


func _ready() -> void:
	plan = PlanStation.depuis_fichiers()
	for erreur: String in plan.erreurs:
		push_error("Station : " + erreur)
	var modeles: Dictionary = {}
	for piece: Dictionary in Reglages.charger("res://data/station.json")["pieces"]:
		modeles[piece["id"]] = piece["module"]
	for id: String in plan.pieces:
		var scene: PackedScene = load("res://scenes/modules/%s.tscn" % modeles.get(id, PlanStation.COLONNE))
		var module: Node3D = scene.instantiate()
		module.name = id
		module.transform = plan.poses[id]
		add_child(module)
		_equiper_raccords(id)


## Ferme les raccords libres et indique, au-dessus des autres, où ils mènent.
func _equiper_raccords(id: String) -> void:
	var modele_bouchon: PackedScene = load("res://scenes/modules/bouchon.tscn")
	var raccords: Dictionary[String, Transform3D] = PlanStation.raccords(plan.pieces[id])
	for nom: String in raccords:
		var pose: Transform3D = plan.poses[id] * raccords[nom]
		if plan.est_libre(id, nom):
			var bouchon: Node3D = modele_bouchon.instantiate()
			bouchon.transform = pose
			add_child(bouchon)
			continue
		var voisin: Dictionary = plan.pieces[plan.branchements["%s/%s" % [id, nom]]]
		var panneau: Label3D = Label3D.new()
		panneau.text = "%s  %s" % [voisin.get("numero", ""), String(voisin["nom"]).to_upper()]
		panneau.font_size = 64
		panneau.pixel_size = 0.0035
		panneau.outline_size = 0
		panneau.modulate = Color(0.95, 0.72, 0.15)
		panneau.shaded = false
		# Face à celui qui est dans la pièce et regarde le passage.
		panneau.transform = pose * Transform3D(Basis.IDENTITY,
			Vector3(0, plan.gabarit["passage_hauteur"] + 0.3, plan.gabarit["mur"] + 0.03))
		add_child(panneau)
