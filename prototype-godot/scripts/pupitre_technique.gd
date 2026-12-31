class_name PupitreTechnique
extends Poste
## Contenu du poste de commande du local technique, sans affichage : il regroupe le réacteur, les machines,
## les disjoncteurs et les vannes. Expliqué dans tests/simulation.md. L'image est dans EcranTechnique.

enum Page { ENERGIE, MACHINES, EAU, MODULES, ENTRETIEN }

const TITRES: Array[String] = ["ÉNERGIE", "MACHINES", "EAU", "MODULES", "ENTRETIEN"]
const NOMS: Dictionary[String, String] = {
	"electrolyseur": "Électrolyseur", "diffuseur": "Diffuseur d'air", "fondoir": "Fondoir", "filtration": "Filtration"}

var page: Page = Page.ENERGIE

var _simulation: Simulation
var _fuites: Fuites
var _electrolyseur: Electrolyseur
var _diffuseur: Diffuseur
var _fondoir: Fondoir
var _filtration: Filtration
var _noms: Dictionary[String, String]
## Niveaux de la colonne, du plus haut au plus bas, et leur numéro.
var _niveaux: Array[String] = []
var _numeros: Dictionary[String, int] = {}


func _init(simulation: Simulation, fuites: Fuites, plan: PlanStation, electrolyseur: Electrolyseur,
		diffuseur: Diffuseur, fondoir: Fondoir, filtration: Filtration) -> void:
	_simulation = simulation
	_fuites = fuites
	_electrolyseur = electrolyseur
	_diffuseur = diffuseur
	_fondoir = fondoir
	_filtration = filtration
	_noms = plan.noms
	for niveau: String in plan.pieces[PlanStation.COLONNE]["niveaux"]:
		_numeros[niveau] = _niveaux.size()
		_niveaux.append(niveau)
	_niveaux.reverse()


func systeme() -> PackedStringArray:
	var alertes: PackedStringArray = Terminal.alertes_en_cours(_simulation, _fuites, _noms)
	return ["KM-TECH", "aucune alerte" if alertes.is_empty() else "! " + alertes[0]]


func titre() -> String:
	return TITRES[page]


func gestes() -> Dictionary[String, String]:
	return {"cotes": "page", "lignes": "ligne",
		"valider": "ouvrir, fermer" if page == Page.EAU else "arrêter, remettre", "echap": "quitter"}


func changer(sens: int) -> void:
	page = posmod(page + sens, TITRES.size()) as Page
	_choix = ""
	message = ""


func lignes() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	match page:
		Page.ENERGIE:
			liste.append(_ligne("Réacteur", reacteur(_simulation), "reacteur"))
			for niveau: String in _niveaux:
				liste.append(_ligne("Courant du niveau %d" % _numeros[niveau],
					"COUPÉ" if _simulation.etage_coupe(niveau) else "en service", "etage:" + niveau))
			liste.append(_ligne("Uranium", ("%.1f barres, %d jours" % [_simulation.reserves["uranium"], floori(_simulation.jours_d_uranium())]).replace(".", ",")))
			liste.append(_ligne("Cuve de déchets", "%d %%" % roundi(100.0 * _simulation.reserves["dechets"] / _simulation.capacite("dechets"))))
			liste.append(_ligne("Produit", "%.0f kW" % _simulation.production))
			liste.append(_ligne("Demandé", "%.0f kW" % _simulation.demande_totale()))
			liste.append(_ligne("Générateur de secours", "en marche" if _simulation.secours_actif else "en veille"))
		Page.MACHINES:
			for nom: String in NOMS:
				liste.append(_ligne(NOMS[nom], _etat(nom), "machine:" + nom))
			liste.append(_ligne("Taux d'oxygène", "%.1f %%" % _simulation.taux_oxygene))
			liste.append(_ligne("Oxygène stocké", "%d / %d h" % [floori(_simulation.heures_d_air()), floori(_simulation.heures_d_air_au_plus())]))
			liste.append(_ligne("Hydrogène stocké", "%d %%" % roundi(100.0 * _simulation.reserves["hydrogene"] / _simulation.capacite("hydrogene"))))
		Page.EAU:
			for niveau: String in _niveaux:
				liste.append(_ligne("Eau du niveau %d" % _numeros[niveau],
					"ouverte" if _simulation.vanne_ouverte(niveau) else "FERMÉE", "vanne:" + niveau))
			liste.append(_ligne("Fuite", "aucune" if _fuites.piece == "" else _noms[_fuites.piece]))
			for ressource: String in ["eau_propre", "eau_usee", "glace"]:
				var fiche: Dictionary = _simulation.description(ressource)
				liste.append(_ligne(fiche["nom"], "%d / %d %s" % [floori(_simulation.reserves[ressource]), int(_simulation.capacite(ressource)), fiche["unite"]]))
		Page.MODULES:
			for id: String in _simulation.pieces():
				var allume: String = "EN PANNE" if _simulation.panne == id else ("ok" if _simulation.est_alimente(id) else "ÉTEINT")
				liste.append(_ligne(_noms[id], "COUPÉ" if _simulation.module_coupe(id) else allume, "module:" + id))
		Page.ENTRETIEN:
			for usure: Usure in _a_entretenir():
				var valeur: String = "à surveiller" if usure.se_sent() else "bon état"
				if usure.a_nettoyer():
					valeur = "BOUCHÉ" if usure.bouchee() else "À NETTOYER"
				liste.append(_ligne("%s, %s" % [usure.nom, String(_noms[usure.piece]).to_lower()], valeur))
	return liste


## Les plus encrassées d'abord : la page montre les premières.
func _a_entretenir() -> Array[Usure]:
	var liste: Array[Usure] = _simulation.usures.duplicate()
	liste.sort_custom(func(a: Usure, b: Usure) -> bool: return a.part > b.part)
	return liste


## État du réacteur, en toutes lettres.
static func reacteur(simulation: Simulation) -> String:
	if simulation.surchauffe:
		return "SURCHAUFFE"
	if not simulation.reacteur_actif:
		return "À L'ARRÊT"
	if simulation.a_sec:
		return "S'ÉTEINT, %d %%" % ceili(simulation.elan * 100.0) if simulation.elan > 0.0 else "ÉTEINT"
	return "AU RALENTI" if simulation.ralenti else "en marche"


func valider() -> bool:
	if rang() < 0:
		return false
	var cible: String = _choix.get_slice(":", 1)
	match _choix.get_slice(":", 0):
		"reacteur":
			return _basculer_reacteur()
		"machine":
			return _basculer_machine(cible)
		"etage":
			if _simulation.etage_coupe(cible):
				_simulation.retablir_etage(cible)
				return _repondre(true, "Niveau %d : courant rétabli" % _numeros[cible])
			_simulation.couper_etage(cible)
			return _repondre(true, "Niveau %d : courant coupé" % _numeros[cible])
		"vanne":
			if _simulation.vanne_ouverte(cible):
				_simulation.fermer_vanne(cible)
				return _repondre(true, "Niveau %d : eau coupée" % _numeros[cible])
			_simulation.ouvrir_vanne(cible)
			return _repondre(true, "Niveau %d : eau rétablie" % _numeros[cible])
		"module":
			if _simulation.module_coupe(cible):
				_simulation.retablir_module(cible)
				return _repondre(true, ("%s : courant rétabli" if _simulation.est_alimente(cible)
					else "%s : rétabli, mais le courant manque") % _noms[cible])
			_simulation.couper_module(cible)
			return _repondre(true, "%s : courant coupé" % _noms[cible])
	return false


func _basculer_reacteur() -> bool:
	if _simulation.reacteur_actif:
		_simulation.couper_reacteur()
		return _repondre(true, "Arrêt du réacteur : la station va s'éteindre")
	if not _simulation.relancer_reacteur():
		return _repondre(false, "", "Impossible : purgez d'abord le refroidissement, sur le réacteur")
	return _repondre(true, "Relancé, mais il n'a plus d'uranium" if _simulation.a_sec else "Le réacteur redémarre")


func _basculer_machine(nom: String) -> bool:
	if nom == "electrolyseur":
		var deborde: bool = _electrolyseur.manque_de_courant()
		if not _electrolyseur.basculer():
			return _repondre(false, "", "Impossible : %s" % ("pas de courant" if not _simulation.est_alimente("technique")
				else "le réservoir d'oxygène est plein"))
		return _annoncer(nom, _electrolyseur.actif, ", des modules s'éteignent" if deborde else "")
	var machine: RefCounted = {"diffuseur": _diffuseur, "fondoir": _fondoir, "filtration": _filtration}[nom]
	machine.call("basculer")
	return _annoncer(nom, machine.get("actif"))


func _annoncer(nom: String, actif: bool, suite: String = "") -> bool:
	return _repondre(true, "%s : %s" % [NOMS[nom], ("remis en service" + suite) if actif else "à l'arrêt"])


func _etat(nom: String) -> String:
	match nom:
		"electrolyseur":
			return ElectrolyseurVue.TEXTES[_electrolyseur.etat()]
		"diffuseur":
			return DiffuseurVue.TEXTES[_diffuseur.etat()]
		"fondoir":
			return FondoirVue.TEXTES[_fondoir.etat()]
	return FiltrationVue.TEXTES[_filtration.etat()]
