class_name Moniteur
extends RefCounted
## Contenu des écrans de surveillance, sans affichage : l'essentiel, en quelques lignes.
## L'image est dans EcranMoniteur.

const ELECTRICITE: String = "ÉLECTRICITÉ"
const EAU: String = "EAU ET OXYGÈNE"
const ARRIMAGE: String = "ARRIMAGE"
const CULTURES: String = "CULTURES"
const ALERTES: String = "ALERTES"

var titre: String
## Cuves suivies : numéro affiché -> cuve.
var cuves: Dictionary[int, BacAlgues] = {}

var _sujet: String
var _simulation: Simulation
var _fuites: Fuites
var _noms: Dictionary[String, String]
var _arrimage: Arrimage
## Stocks surveillés par ALERTES -> leur seuil et leur nom.
var _stocks: Dictionary = {}


## « noms » : identifiant de pièce -> nom affiché.
func _init(sujet: String, simulation: Simulation, fuites: Fuites, noms: Dictionary[String, String],
		arrimage: Arrimage = null) -> void:
	titre = sujet
	_sujet = sujet
	_simulation = simulation
	_fuites = fuites
	_noms = noms
	_arrimage = arrimage
	if sujet == ALERTES:
		_stocks = Reglages.charger("res://data/simulation.json")["alertes"]["stocks"]


## Du plus important au moins important : « titre », « valeur », « part » de 0 à 1 pour une barre, ou -1,
## et « grave » si c'est inquiétant.
func lignes() -> Array[Dictionary]:
	match _sujet:
		ELECTRICITE:
			return _electricite()
		ARRIMAGE:
			return _quai()
		CULTURES:
			return _pousses()
		ALERTES:
			return _alertes()
	return _eau()


func _electricite() -> Array[Dictionary]:
	var demande: float = _simulation.demande_totale()
	var produit: float = _simulation.production
	var uranium: float = _simulation.reserves["uranium"] / _simulation.capacite("uranium")
	var eteintes: int = _simulation.pieces().filter(func(id: String) -> bool: return not _simulation.est_alimente(id)).size()
	return [
		_ligne("Réacteur", PupitreTechnique.reacteur(_simulation), not _simulation.reacteur_actif or _simulation.ralenti),
		_ligne("Demandé / produit", "%.0f / %.0f kW" % [demande, produit], demande > produit + Simulation.ARRONDI,
			clampf(demande / maxf(produit, 1.0), 0.0, 1.0)),
		_ligne("Uranium", "%d jours" % floori(_simulation.jours_d_uranium()), uranium < Annonces.RESERVE_BASSE, uranium),
		_ligne("Pièces sans courant", "%d" % eteintes if eteintes > 0 else "aucune", eteintes > 0)]


func _eau() -> Array[Dictionary]:
	var eau: float = _simulation.reserves["eau_propre"] / _simulation.capacite("eau_propre")
	var stock: float = _simulation.reserves["oxygene"] / _simulation.capacite("oxygene")
	return [
		_ligne("Eau propre", "%d / %d L" % [floori(_simulation.reserves["eau_propre"]), int(_simulation.capacite("eau_propre"))],
			eau < Annonces.RESERVE_BASSE, eau),
		_ligne("Oxygène stocké", "%d / %d h" % [floori(_simulation.heures_d_air()), floori(_simulation.heures_d_air_au_plus())],
			stock < Annonces.RESERVE_BASSE, stock),
		_ligne("Taux d'oxygène", "%.1f %%" % _simulation.taux_oxygene, _simulation.taux_oxygene < _simulation.taux_alerte()),
		_ligne("Fuite", "aucune" if _fuites.piece == "" else _noms[_fuites.piece], _fuites.piece != "")]


## Le vaisseau à quai, ou celui qui attend une réponse.
func _quai() -> Array[Dictionary]:
	if _arrimage.etat == Arrimage.Etat.LIBRE:
		return [_ligne("Vaisseau amarré", "aucun", false), _ligne("Quai", "libre", false)]
	var amarre: bool = _arrimage.etat == Arrimage.Etat.A_QUAI
	return [
		_ligne("Vaisseau amarré" if amarre else "Vaisseau en approche", _arrimage.vaisseau, false),
		_plein() if _arrimage.ravitaillement != null and _arrimage.ravitaillement.voulu > 0.0
			else _ligne("Quai", "occupé" if amarre else "EN ATTENTE", not amarre),
		_ligne("Au portail", "%d sur %d" % [_arrimage.visiteurs.size(), _arrimage.clients], not _arrimage.visiteurs.is_empty())
			if amarre else _ligne("Clients", "%d" % _arrimage.clients, false),
		_ligne("Départ" if amarre else "Repart sans réponse", "dans %d h" % ceili(_arrimage.attente), false)]


## Le carburant que veut ce vaisseau.
func _plein() -> Dictionary:
	var pompe: Ravitaillement = _arrimage.ravitaillement
	return _ligne("Carburant", "%d / %d kg" % [floori(pompe.livre), int(pompe.voulu)], false, pompe.livre / pompe.voulu)


## Suit ces cuves : le titre dit lesquelles.
func suivre(a_suivre: Dictionary[int, BacAlgues]) -> void:
	cuves = a_suivre
	titre = "CUVES %d À %d" % [cuves.keys().min(), cuves.keys().max()]


## La pousse de chaque cuve et ce qui la bloque, puis les algues déjà récoltées.
func _pousses() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for numero: int in cuves:
		var cuve: BacAlgues = cuves[numero]
		var valeur: String = "%d %%" % floori(cuve.pousse * 100.0)
		match cuve.etat():
			BacAlgues.Etat.MUR:
				valeur = "À RÉCOLTER"
			BacAlgues.Etat.SANS_EAU:
				valeur = "PAS D'EAU"
			BacAlgues.Etat.SANS_COURANT:
				valeur = "PAS DE COURANT"
			BacAlgues.Etat.POUSSE when cuve.usure.a_nettoyer():
				valeur += "  À NETTOYER"
		liste.append(_ligne("Cuve %d" % numero, valeur,
			cuve.etat() in [BacAlgues.Etat.SANS_EAU, BacAlgues.Etat.SANS_COURANT], cuve.pousse))
	var recolte: float = _simulation.reserves["algues"]
	liste.append(_ligne("Algues récoltées", "%.1f / %d kg" % [recolte, int(_simulation.capacite("algues"))], false,
		recolte / _simulation.capacite("algues")))
	return liste


## Ce qui ne va pas (« grave »), puis ce qui attend le joueur : un vaisseau, des stocks à refaire.
func _alertes() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for texte: String in Terminal.alertes_en_cours(_simulation, _fuites, _noms):
		liste.append(_ligne(texte, "", true))
	if _simulation.reacteur_actif and _simulation.demande() > _simulation.production + Simulation.ARRONDI:
		liste.append(_ligne("Manque de courant", "", true))
	if _arrimage.etat == Arrimage.Etat.APPEL:
		liste.append(_ligne("Demande d'arrimage", "", false))
	var sales: Array[Usure] = _simulation.usures.filter(func(u: Usure) -> bool: return u.a_nettoyer() and not u.bouchee())
	if _simulation.souillee != "":
		liste.append(_ligne("Gelée à laver : %s" % _noms[_simulation.souillee], "", false))
	if not sales.is_empty():
		liste.append(_ligne("À nettoyer : %s" % (sales[0].nom if sales.size() == 1 else "%d machines" % sales.size()), "", false))
	for stock: String in _stocks:
		var reste: float = _simulation.reserves[stock]
		if reste < float(_stocks[stock]["seuil"]):
			liste.append(_ligne("%s %s" % ["Peu" if reste > 0.0 else "Plus", _stocks[stock]["nom"]], "", false))
	return liste


static func _ligne(nom: String, valeur: String, grave: bool, part: float = -1.0) -> Dictionary:
	return {"titre": nom, "valeur": valeur, "grave": grave, "part": part}
