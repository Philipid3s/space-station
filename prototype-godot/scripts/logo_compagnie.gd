class_name LogoCompagnie
extends RefCounted
## Logo de Kessler-Moriyama, tiré de docs/moodboard/logo-kessler-moriyama.svg : une station au centre d'une
## orbite qui se brise en débris. Ne fait que dessiner.

## Morceaux de l'orbite, de l'entier vers les débris : points x et y à la suite, la station à l'origine.
## Pas de PackedFloat32Array ici : Godot 4.8 relit mal une constante qui en contient plusieurs.
const ORBITE: Array[Array] = [
	[39, -67.5, 46, -63, 52.5, -57.7, 58.4, -51.7, 63.6, -45.1, 68.1, -38, 71.8, -30.5, 74.7, -22.6, 76.7, -14.4, 77.8, -6.1, 78, 2.3, 77.3, 10.6, 75.7, 18.9, 56.3, 14, 57.5, 7.9, 58, 1.7, 57.8, -4.6, 57, -10.7, 55.5, -16.8, 53.4, -22.7, 50.6, -28.3, 47.3, -33.5, 43.4, -38.4, 39.1, -42.9, 34.2, -46.8, 29, -50.2],
	[72.8, 28, 69.3, 35.8, 65, 43.1, 59.9, 50, 54, 56.2, 47.6, 61.8, 40.5, 66.7, 33, 70.7, 24.5, 52.6, 30.1, 49.6, 35.4, 46, 40.2, 41.8, 44.5, 37.2, 48.3, 32.1, 51.5, 26.6, 54.1, 20.8],
	[23.4, 76.5, 13.9, 78.8, 4.2, 79.9, -5.6, 79.8, -15.3, 78.5, -11.4, 58.9, -4.2, 59.9, 3.1, 59.9, 10.4, 59.1, 17.5, 57.4],
	[-25.7, 70.5, -32.9, 67.4, -39.7, 63.6, -46.2, 59.1, -33.9, 43.3, -29.1, 46.6, -24.1, 49.4, -18.8, 51.7],
	[-61.7, 55.5, -65.4, 51.1, -68.8, 46.4, -71.9, 41.5, -54.6, 31.5, -52.2, 35.2, -49.6, 38.8, -46.8, 42.2],
	[-68.1, 23.4, -69.1, 20.2, -70, 17, -70.7, 13.7, -51, 9.9, -50.5, 12.3, -49.9, 14.6, -49.2, 16.9],
	[-86, -1.5, -85.9, -4, -85.8, -6.5, -85.5, -9, -65.6, -6.9, -65.8, -5, -65.9, -3.1, -66, -1.2],
	[-65.2, -22.5, -64.8, -23.8, -64.3, -25.1, -63.7, -26.4, -45.3, -18.8, -45.6, -17.8, -46, -16.9, -46.3, -16],
]
## Premier morceau dessiné comme un débris.
const DEBRIS: int = 2
const STATION: Array[Rect2] = [Rect2(-7, -36, 14, 72), Rect2(-24, -24, 48, 10), Rect2(-18, -4, 36, 10), Rect2(-30, 20, 60, 6)]


## « part » : morceaux de l'orbite déjà dessinés, de 0 à 1.
static func dessiner(toile: CanvasItem, centre: Vector2, echelle: float, part: float = 1.0) -> void:
	for i: int in ceili(ORBITE.size() * clampf(part, 0.0, 1.0)):
		var points: PackedVector2Array = []
		for k: int in range(0, ORBITE[i].size(), 2):
			points.append(centre + Vector2(ORBITE[i][k], ORBITE[i][k + 1]) * echelle)
		toile.draw_colored_polygon(points, EcranPoste.CLAIR if i < DEBRIS else EcranPoste.ROUGE)
	for bloc: Rect2 in STATION:
		toile.draw_rect(Rect2(centre + bloc.position * echelle, bloc.size * echelle), EcranPoste.CHOISI)
