class_name ClientVue
extends AnimatableBody3D
## Montre un client : son corps, sa marche, ce qu'il porte. Il suit la logique de Client, sans décider de rien.

const COUCHE_DEBOUT: int = 1 | 4
## Assis, son tabouret suffit à barrer le passage.
const COUCHE_ASSIS: int = 4

## Où la paume tient le gobelet, vu de son milieu.
const PRISE: Vector3 = Vector3(0.04, -0.015, -0.01)

var client: Client
var personnage: Personnage
var armoire: Node3D
var machine: Node3D

var _regles: Dictionary
var _joueur: Joueur
var _gobelet: Node3D
var _barquette: Node3D
var _assis: float = 0.0
## Le gobelet quand il boit, et ses mesures.
var _boisson: Transform3D
var _haut_du_gobelet: float = 0.0
var _rayon_du_gobelet: float = 0.0
## Où en sont les mains, dans le repère du corps.
var _mains: Array[Vector3] = [Vector3(-0.2, 0.9, -0.2), Vector3(0.2, 0.9, -0.2)]
var _marche: String = "marche"
var _songe: float = 0.0


func _init(suivi: Client, joueur: Joueur, frigo: Node3D, appareil: Node3D, regles: Dictionary) -> void:
	client = suivi
	armoire = frigo
	machine = appareil
	_joueur = joueur
	_regles = regles
	name = "Client"
	sync_to_physics = false
	collision_layer = COUCHE_DEBOUT
	collision_mask = 0


func _ready() -> void:
	var forme: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.24
	capsule.height = 1.7
	forme.shape = capsule
	forme.position.y = 0.86
	add_child(forme)
	personnage = Personnage.new(client.visiteur.apparence)
	add_child(personnage)
	# Chacun sa démarche.
	var allures: Array[String] = ["marche", "marche_souple", "marche_lente"]
	_marche = allures[int(client.vitesse * 1000.0) % 3]
	if not personnage.possede(_marche):
		_marche = "marche"
	_gobelet = Personnage.accessoire("gobelet")
	personnage.tenir("R", _gobelet)
	_barquette = Personnage.accessoire("barquette")
	add_child(_barquette)
	for forme_3d: Node in [_gobelet] + _gobelet.find_children("*", "MeshInstance3D", true, false):
		if not forme_3d is MeshInstance3D:
			continue
		var boite: AABB = (forme_3d as MeshInstance3D).get_aabb()
		_haut_du_gobelet = maxf(_haut_du_gobelet, boite.end.y)
		_rayon_du_gobelet = maxf(_rayon_du_gobelet, boite.end.x)
	_suivre(1.0)


func _physics_process(delta: float) -> void:
	_suivre(delta)


func _suivre(delta: float) -> void:
	global_position = Vector3(client.position.x, client.hauteur, client.position.y)
	rotation.y = atan2(-client.face.x, -client.face.y)
	collision_layer = COUCHE_ASSIS if client.est_assis() else COUCHE_DEBOUT
	match client.geste:
		Client.Geste.MARCHE:
			personnage.jouer(_marche, clampf(personnage.cadence(_marche, client.allure), 0.5, 1.6))
		Client.Geste.S_ASSOIT:
			personnage.jouer("asseoir", personnage.duree("asseoir") / float(_regles["assise"]))
		Client.Geste.SE_LEVE:
			personnage.jouer("lever", personnage.duree("lever") / float(_regles["assise"]))
		Client.Geste.ASSIS:
			personnage.jouer("assis_detendu" if client.fini and client.regarde == Vector3.INF else "assis")
		Client.Geste.MANGE:
			personnage.jouer("boire_assis")
		Client.Geste.BOIT:
			personnage.jouer("assis")
		_:
			personnage.jouer("attente")
	# Assis, le corps est à la hauteur du siège.
	var sur_siege: bool = client.est_assis()
	_assis = move_toward(_assis, 1.0 if sur_siege else 0.0, delta / 0.6)
	personnage.recaler(_assis, client.assise.origin.y - client.hauteur if client.siege >= 0 and not client.dans_cabine else 0.45)
	_regarder(delta)
	_montrer_les_plats(delta)


## Les plats restent droits, portés devant lui ; à table, la barquette est posée.
func _montrer_les_plats(delta: float) -> void:
	var c: Client = client
	_gobelet.visible = "jus" in c.plats
	_barquette.visible = "pate" in c.plats
	var droit: Basis = Basis(Vector3.UP, rotation.y)
	var attable: bool = c.est_assis() and c.etat == Client.Etat.MANGE
	var pose: bool = attable and c.geste != Client.Geste.S_ASSOIT
	# Main gauche, main droite : un but et une force.
	var buts: Array[Vector3] = [_devant(-0.12, 1.06, 0.33), _devant(0.17, 1.12, 0.29)]
	var bout: float = 0.0
	var forces: Array[float] = [1.0 if _barquette.visible else 0.0, 1.0 if _gobelet.visible else 0.0]
	if c.geste == Client.Geste.SE_SERT:
		_prendre(buts, forces)
	elif c.geste == Client.Geste.APPUIE:
		_appuyer(buts, forces)
	elif pose:
		var assiette: Vector3 = c.assise * Vector3(0.0, 0.0, -0.44) + Vector3.UP * 0.275
		_barquette.global_transform = Transform3D(droit, assiette)
		buts[0] = c.assise * Vector3(-0.2, 0.31, -0.36)
		forces[0] = 0.9
		if _barquette.visible:
			# De la barquette à la bouche, sans se presser.
			var t: float = fmod(c.temps, _regles["bouchee"]) / float(_regles["bouchee"])
			var leve: float = smoothstep(0.3, 0.48, t) * (1.0 - smoothstep(0.62, 0.82, t))
			buts[1] = (assiette + Vector3.UP * 0.07 + droit * Vector3(0.05, 0, 0.03)).lerp(personnage.bouche() + droit * Vector3(0.0, -0.012, -0.02), leve)
			forces[1] = 1.0
			bout = 1.0
			personnage.regard.parole = maxf(0.0, sin(c.temps * 7.0)) * 0.35 * (1.0 if t > 0.62 or t < 0.2 else 0.0)
		elif _gobelet.visible:
			# Il porte le gobelet à ses lèvres, l'incline, puis le repose.
			var t: float = fmod(c.temps, _regles["gorgee"]) / float(_regles["gorgee"])
			var leve: float = smoothstep(0.25, 0.42, t) * (1.0 - smoothstep(0.62, 0.8, t))
			var incline: float = 0.75 * smoothstep(0.4, 0.5, t) * (1.0 - smoothstep(0.55, 0.64, t))
			var verre: Basis = droit * Basis(Vector3.RIGHT, incline)
			var bord: Vector3 = personnage.bouche() - verre * Vector3(0.0, _haut_du_gobelet, _rayon_du_gobelet)
			_boisson = Transform3D(verre, (c.assise * Vector3(0.17, 0.0, -0.46) + Vector3.UP * 0.33).lerp(bord, leve))
			buts[1] = _boisson * PRISE
			forces[1] = 1.0
			personnage.regard.parole = 0.25 * leve
		else:
			forces[1] = 0.0
			personnage.regard.parole = 0.0
	elif attable:
		# Il s'assoit en approchant déjà ses plats de la table.
		var part: float = smoothstep(0.1, 0.9, c.temps / float(_regles["assise"]))
		buts[0] = buts[0].lerp(c.assise * Vector3(-0.08, 0.0, -0.40) + Vector3.UP * 0.36, part)
		buts[1] = buts[1].lerp(c.assise * Vector3(0.24, 0.0, -0.44) + Vector3.UP * 0.40, part)
	elif c.est_assis() and c.etat == Client.Etat.AU_BAR and c.geste == Client.Geste.ASSIS:
		# Accoudé au comptoir.
		for k: int in 2:
			buts[k] = c.assise * Vector3(-0.13 if k == 0 else 0.16, 0.0, -0.5) + Vector3.UP * 0.315
			forces[k] = 1.0
	var penche: float = 0.0
	if c.geste == Client.Geste.SE_SERT:
		penche = 0.16 * sin(PI * clampf(c.part_du_service(_regles), 0.0, 1.0))
	elif pose and c.geste == Client.Geste.MANGE:
		penche = 0.12
	elif forces[0] > 0.0 and c.etat == Client.Etat.AU_BAR:
		penche = 0.06
	personnage.bras.bouts[1] = move_toward(personnage.bras.bouts[1], bout, delta * 1.5)
	personnage.bras.penche = lerpf(personnage.bras.penche, penche, 1.0 - exp(-delta * 4.0))
	for k: int in 2:
		personnage.bras.forces[k] = move_toward(personnage.bras.forces[k], forces[k], delta * 2.6)
		var suivi: float = 1.0 if personnage.bras.forces[k] < 0.05 else 1.0 - exp(-delta * 9.0)
		_mains[k] = _mains[k].lerp(to_local(buts[k]), suivi)
		personnage.bras.cibles[k] = to_global(_mains[k])
	if _barquette.visible and not pose:
		_barquette.global_transform = Transform3D(droit, personnage.paume("L") + Vector3.UP * 0.02)
	if _gobelet.visible:
		if pose and _barquette.visible:
			# Le jus attend à côté de l'assiette.
			_gobelet.global_transform = Transform3D(droit, c.assise * Vector3(0.24, 0.0, -0.5) + Vector3.UP * 0.33)
		elif c.geste == Client.Geste.BOIT:
			# Il suit la main, sans jamais la quitter.
			_gobelet.global_transform = Transform3D(_boisson.basis, personnage.paume("R") - _boisson.basis * PRISE)
		else:
			_gobelet.global_transform = Transform3D(droit, personnage.paume("R"))


## Une main ouvre la vitre, l'autre va chercher le plat sur son étage et le ramène.
func _prendre(buts: Array[Vector3], forces: Array[float]) -> void:
	var part: float = client.part_du_service(_regles)
	var prise: float = _regles["prise"]
	var jus: bool = client.choix == "jus"
	var prend: int = 1 if jus else 0
	var ouvre: int = 1 - prend
	var a_l_armoire: bool = client.etat == Client.Etat.SE_SERT
	if a_l_armoire and part < prise * 0.55 and not (client.plats.size() > 0):
		buts[ouvre] = armoire.to_global(Vector3(0.1 if ouvre == 1 else -0.1, 1.4, 0.84))
		forces[ouvre] = smoothstep(0.0, 0.15, part)
	var etage: Vector3 = armoire.to_global(Vector3(0.12 if prend == 1 else -0.12, 1.52 if jus else 0.99, 0.55))
	if not a_l_armoire:
		etage = machine.to_global(Vector3(0.5 if jus else 0.1, 0.9, 1.14))
	var porte: Vector3 = buts[prend]
	var avance: float = smoothstep(prise * 0.4, prise * 0.92, part) * (1.0 - smoothstep(prise * 1.08, 0.95, part))
	buts[prend] = porte.lerp(etage, avance)
	forces[prend] = 1.0 if part > prise * 0.3 else forces[prend]
	# Il se penche un peu et regarde ce qu'il prend.
	personnage.regard.cible = etage


## D'un doigt, sur le bouton de sa recette, de la main qui ne porte rien.
func _appuyer(buts: Array[Vector3], forces: Array[float]) -> void:
	var main: int = 0 if _gobelet.visible else 1
	var bouton: Vector3 = machine.to_global(Vector3(0.5 if client.commande == "jus" else 0.1, 1.2, 1.0))
	var part: float = client.temps / float(_regles["appui"])
	buts[main] = _devant(-0.2 if main == 0 else 0.2, 1.05, 0.3).lerp(bouton, smoothstep(0.1, 0.7, part))
	forces[main] = 1.0
	personnage.regard.cible = bouton


## Un point devant lui : vers sa droite, en hauteur, vers l'avant.
func _devant(cote: float, haut: float, avant: float) -> Vector3:
	return to_global(Vector3(cote, haut * personnage.scale.x, -avant))


## De temps en temps, il jette un coup d'œil au joueur s'il est près.
func _regarder(delta: float) -> void:
	_songe += delta
	var tete: Vector3 = _joueur.global_position + Vector3.UP * 1.62
	var pres: bool = global_position.distance_to(_joueur.global_position) < 4.0
	var attentif: bool = client.etat == Client.Etat.GUICHET or fmod(_songe + client.vitesse * 10.0, 9.0) < 3.5
	# Celui qui mange ne se tourne pas : sa main suivrait sa bouche.
	if client.geste in [Client.Geste.MANGE, Client.Geste.BOIT]:
		personnage.regard.cible = Vector3.INF
	elif client.regarde != Vector3.INF and client.est_assis():
		# Assis, la tête penche un peu : on vise plus haut que l'écran.
		personnage.regard.cible = client.regarde + Vector3.UP * 0.8
	else:
		personnage.regard.cible = tete if pres and attentif else Vector3.INF
