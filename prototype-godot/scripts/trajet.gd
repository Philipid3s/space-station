class_name Trajet
extends RefCounted
## Les lieux par où passent les clients, relevés dans la station, sans affichage. Voir StationVivante pour
## le relevé, et Client pour ce qu'on y fait.

const ARRIMAGE: int = 0
const REFECTOIRE: int = 1

## Un plan de marche par niveau.
var chemins: Array[Chemins] = []
## Hauteur du sol de chaque niveau.
var hauteurs: PackedFloat32Array = [0.0, 9.0]
## Derrière la porte du sas, là où le vaisseau est à quai.
var vaisseau: Vector2
var sas: Vector2
## Où se tient celui qui est contrôlé, puis les bancs de ceux qui attendent leur tour.
var guichet: Vector2
var bancs: Array[Transform3D] = []
## Milieu du portail, et sens dans lequel on le passe pour entrer.
var portail: Vector2
var entree: Vector2
## Devant les portes de l'ascenseur, et places dans la cabine.
var palier: Vector2
var cabine: Array[Vector2] = []
## Où l'on se tient devant l'armoire froide, et ce qu'on y regarde.
var armoire: Vector2
var rayon: Vector2
## Où l'on se tient devant la machine à pâte, et son milieu.
var machine: Vector2
var appareil: Vector2
## Tabourets des tables : origine sur l'assise, -Z vers la table.
var places: Array[Transform3D] = []
## Tabourets du bar, -Z vers le comptoir, et la télévision qu'on y regarde.
var bar: Array[Transform3D] = []
var ecran: Vector3
