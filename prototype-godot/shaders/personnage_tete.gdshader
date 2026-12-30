// Tête d'un personnage. Les couches viennent de tools/personnages/tetes.py et se combinent ici : peau, cheveux,
// barbe, cicatrices, taches, yeux. Les mélanges se font sur les valeurs des images, converties seulement à la fin.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D peau : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cheveux : filter_linear_mipmap_anisotropic, hint_default_black, repeat_enable;
uniform sampler2D relief_cheveux : filter_linear_mipmap, repeat_enable;
uniform sampler2D barbe : filter_linear_mipmap_anisotropic, hint_default_black, repeat_enable;
uniform sampler2D barbe_zones : filter_linear_mipmap, hint_default_black, repeat_enable;
uniform sampler2D cicatrices_1 : filter_linear_mipmap, hint_default_black, repeat_enable;
uniform sampler2D cicatrices_2 : filter_linear_mipmap, hint_default_black, repeat_enable;
uniform sampler2D taches : filter_linear_mipmap, hint_default_black, repeat_enable;

uniform vec3 teint = vec3(0.80, 0.60, 0.48);
uniform vec3 couleur_cheveux = vec3(0.16, 0.11, 0.08);
uniform vec3 couleur_barbe = vec3(0.16, 0.11, 0.08);
uniform vec3 couleur_yeux = vec3(0.35, 0.42, 0.40);
uniform vec3 couleur_tissu = vec3(0.15, 0.15, 0.14);
// Part de cheveux blancs, crâne dégarni, épaisseur des cheveux.
uniform float gris = 0.0;
uniform float calvitie = 0.0;
uniform float coupe = 1.0;
// Moustache, menton, joues ; puis longueur du poil, de la barbe de trois jours (0) à la barbe pleine (1).
uniform vec3 barbe_forme = vec3(0.0);
uniform float barbe_longueur = 1.0;
uniform vec3 cicatrice_1 = vec3(0.0);
uniform vec3 cicatrice_2 = vec3(0.0);
// Taches de rousseur, grains de beauté, tatouages.
uniform vec3 marques = vec3(0.0);
uniform float fatigue = 0.3;
// 1 si la coiffure est un chapeau.
uniform float tissu = 0.0;
uniform float suie = 0.0;

#include "res://shaders/poils.gdshaderinc"

void fragment() {
	// Le bas du cou est rangé une image plus loin (tools/personnages/modeles.py) : ni cheveux, ni barbe, ni bonnet.
	bool cou = UV.x > 1.0;
	// Une image plus bas : chignon, longues mèches ou casquette, et non les yeux.
	vec2 lieu = vec2(UV.x - (cou ? 1.0 : 0.0), UV.y) * 1024.0;
	vec3 detail = texture(peau, UV).rgb;
	vec3 creux = texture(relief, UV).rgb;
	vec3 couleur;
	float rugueux = creux.b;
	float eclat = 0.4;
	float sous_peau = 0.0;
	// La bouche et les yeux sont rangés dans un coin, en vraies couleurs.
	if (!cou && lieu.y < 1024.0 && lieu.y > 614.0 + max(0.0, lieu.x - 165.0) * 0.74 && lieu.x < 366.0) {
		couleur = detail;
		float d = distance(lieu, vec2(268.0, 955.0));
		float iris = smoothstep(19.5, 17.0, d) * smoothstep(5.0, 7.5, d);
		couleur = mix(couleur, couleur_yeux * (0.30 + 1.5 * dot(detail, vec3(0.3, 0.6, 0.1))), iris);
		// Le blanc de l'oeil n'est jamais blanc : gris rosé, assombri par la paupière.
		couleur *= lieu.x > 205.0 ? mix(vec3(0.70, 0.66, 0.63), vec3(0.95), iris) : vec3(0.62);
		rugueux = lieu.x > 205.0 ? 0.12 : 0.35;
		eclat = 0.5;
	} else {
		// Vers le bas du cou, la peau rejoint la teinte unie de la tenue.
		vec3 fond = max(textureLod(peau, UV, 5.0).rgb, vec3(0.05));
		detail = mix(detail, detail / fond * 0.5, cou ? 1.0 : smoothstep(600.0, 700.0, lieu.y));
		float clair = dot(detail, vec3(0.3, 0.6, 0.1)) * 2.0;
		couleur = detail * 2.0 * teint;
		// Les peaux sombres rougissent moins, les creux restent chauds.
		couleur = mix(couleur, clair * teint, 0.25);
		// Cernes, plus marqués avec la fatigue.
		vec2 oeil = (vec2(abs(lieu.x - 512.0), lieu.y) - vec2(70.0, 312.0)) / vec2(42.0, 15.0);
		couleur *= mix(vec3(1.0), vec3(0.72, 0.66, 0.70), fatigue * exp(-dot(oeil, oeil)));
		// Sourcils : ils suivent la couleur des cheveux.
		float dx = abs(lieu.x - 512.0);
		float sourcil = smoothstep(14.0, 24.0, dx) * smoothstep(135.0, 118.0, dx) * smoothstep(226.0, 236.0, lieu.y) * smoothstep(276.0, 264.0, lieu.y);
		sourcil *= smoothstep(0.86, 0.5, clair);
		couleur = mix(couleur, poil(couleur_barbe, gris, 0.4 * clair + 0.14, UV), sourcil * 0.8);
		vec3 tache = texture(taches, UV).rgb;
		couleur *= mix(vec3(1.0), vec3(0.74, 0.58, 0.47), tache.r * marques.x);
		couleur *= mix(vec3(1.0), vec3(0.36, 0.27, 0.24), tache.g * marques.y);
		couleur = mix(couleur, vec3(0.07, 0.10, 0.12) + couleur * 0.18, tache.b * marques.z * 0.82);
		// Cicatrices : un trait clair et lisse, bordé de rouge.
		vec3 c1 = texture(cicatrices_1, UV).rgb;
		vec3 c2 = texture(cicatrices_2, UV).rgb;
		vec3 l1 = textureLod(cicatrices_1, UV, 3.2).rgb;
		vec3 l2 = textureLod(cicatrices_2, UV, 3.2).rgb;
		float trait_net = max(dot(c1, cicatrice_1), dot(c2.rg, cicatrice_2.rg));
		float bord = clamp(2.2 * max(dot(l1, cicatrice_1), dot(l2.rg, cicatrice_2.rg)), 0.0, 1.0);
		float brulure = c2.b * cicatrice_2.b;
		couleur = mix(couleur, couleur * vec3(0.88, 0.68, 0.64), bord * 0.7);
		couleur = mix(couleur, mix(teint, vec3(0.85, 0.62, 0.56), 0.55) * 1.02, trait_net * 0.8);
		float grain = nuage(lieu * 0.10) * 0.6 + nuage(lieu * 0.27) * 0.4;
		couleur = mix(couleur, couleur * mix(vec3(0.80, 0.60, 0.55), vec3(1.08, 0.92, 0.87), grain), brulure * 0.8);
		rugueux = mix(rugueux, 0.36, max(trait_net, brulure * 0.7));
		creux.rg += brulure * 0.22 * (vec2(nuage(lieu * 0.16 + 3.0), nuage(lieu * 0.16 + 31.0)) - 0.5);
		// Barbe.
		vec3 b = texture(barbe, UV).rgb;
		vec3 z = texture(barbe_zones, UV).rgb;
		float zone = clamp(dot(z, barbe_forme), 0.0, 1.0);
		float force = zone * mix(smoothstep(0.35, 0.95, b.g) * 0.55 + 0.12 * step(0.05, b.g), b.g, barbe_longueur);
		couleur = mix(couleur, poil(couleur_barbe, gris, b.r, UV + 0.31), force * 0.95);
		rugueux = mix(rugueux, 0.72, force);
		// Cheveux et tissu.
		vec3 h = cou ? vec3(0.0) : texture(cheveux, UV).rgb;
		if (UV.y > 1.0) {
			// Coin partagé avec les yeux : rien n'y est dessiné, c'est toujours le chapeau ou les cheveux.
			h = vec3(mix(0.26 + 0.2 * nuage(lieu * vec2(0.30, 0.02)), 0.38, tissu), 1.0 - tissu, tissu);
		}
		float cote = abs(lieu.x - 512.0);
		float reste = max(smoothstep(215.0, 285.0, lieu.y), smoothstep(320.0, 420.0, cote) * smoothstep(80.0, 210.0, lieu.y));
		float couvert = h.g * mix(1.0, reste * 0.9, calvitie) * coupe;
		vec3 creux_cheveux = UV.y > 1.0 ? vec3(0.5, 0.5, 0.8) : texture(relief_cheveux, UV).rgb;
		couleur = mix(couleur, poil(couleur_cheveux, gris, h.r, UV), couvert);
		couleur = mix(couleur, couleur_tissu * h.r * 2.5, h.b);
		float dessus = max(couvert, h.b);
		creux = mix(creux, creux_cheveux, dessus);
		rugueux = mix(rugueux, h.b > 0.5 ? 0.95 : 0.7, dessus);
		eclat = mix(eclat, 0.18, dessus);
		sous_peau = 0.35 * (1.0 - max(dessus, force));
		// Traces de cambouis : un voile léger.
		float voile = nuage(lieu * 0.010 + 7.0) * 0.6 + nuage(lieu * 0.035) * 0.25 + nuage(lieu * 0.16) * 0.15;
		couleur *= mix(vec3(1.0), vec3(0.62, 0.58, 0.55), suie * smoothstep(0.42, 0.85, voile) * 0.5 * (1.0 - dessus));
	}
	vec2 n = creux.rg * 2.0 - 1.0;
	NORMAL_MAP = vec3(creux.rg, sqrt(clamp(1.0 - dot(n, n), 0.0, 1.0)) * 0.5 + 0.5);
	ALBEDO = pow(clamp(couleur, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rugueux;
	SPECULAR = eclat;
	// La lumière diffuse sous la peau : les ombres du visage sont moins dures.
	SSS_STRENGTH = sous_peau;
}
