// Acier qui a vécu : brossé, terni, piqué de rouille, avec des coulures sous chaque défaut. La graisse gagne avec
// « crasse », de 0 à 1 : elle part des bords bas et des creux, puis couvre tout d'un film brun qui luit.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 acier : source_color = vec3(0.50, 0.49, 0.46);
uniform vec3 rouille : source_color = vec3(0.255, 0.140, 0.070);
uniform vec3 graisse : source_color = vec3(0.085, 0.060, 0.034);
// Part de rouille, et taille du dessin.
uniform float age : hint_range(0.0, 1.0) = 0.38;
uniform float echelle = 1.0;

instance uniform float crasse : hint_range(0.0, 1.0) = 0.15;
// Pour que deux pièces pareilles ne portent pas les mêmes taches.
instance uniform float piece = 0.0;

varying vec3 ici;
varying vec3 face;

void vertex() {
	ici = VERTEX * echelle + vec3(piece * 1.37, piece * 0.61, piece * 0.93);
	face = abs(NORMAL);
}

vec2 plan(vec3 p) {
	if (face.z > face.x && face.z > face.y) {
		return p.xy;
	}
	return face.x > face.y ? p.zy : p.xz;
}

void fragment() {
	vec2 p = plan(ici);
	float gros = texture(bruit, p * 0.9).r;
	float fin = texture(bruit, p * 5.3 + 0.37).r;
	float brosse = texture(bruit, p * vec2(0.9, 34.0)).r;
	// Les coulures : un bruit étiré vers le bas, sous les endroits attaqués.
	float coule = texture(bruit, p * vec2(7.0, 0.42) + 0.11).r;
	float attaque = gros * 0.55 + fin * 0.45;
	float oxyde = smoothstep(0.66 - 0.20 * age, 0.86 - 0.20 * age, attaque * 0.62 + coule * 0.46);
	float voile = smoothstep(0.35, 0.75, coule) * 0.35 * age;
	vec3 teinte = acier * mix(0.72, 1.08, brosse) * mix(0.82, 1.05, gros);
	teinte = mix(teinte, rouille * mix(0.6, 1.5, fin), clamp(oxyde + voile, 0.0, 1.0));
	float metal = mix(0.88, 0.12, oxyde);
	float rugueux = mix(0.34, 0.50, brosse) + 0.10 * gros;
	rugueux = mix(rugueux, 0.92, oxyde);
	// La graisse : en taches d'abord, qui se rejoignent.
	float film = gros * 0.66 + coule * 0.20 + fin * 0.14;
	float couvre = smoothstep(0.98 - 0.78 * crasse, 1.30 - 0.78 * crasse, film + 0.24);
	teinte = mix(teinte, graisse * mix(0.7, 1.6, fin), couvre * 0.94);
	metal = mix(metal, 0.0, couvre);
	rugueux = mix(rugueux, mix(0.22, 0.55, fin), couvre);
	ALBEDO = teinte;
	METALLIC = metal;
	ROUGHNESS = clamp(rugueux, 0.08, 1.0);
	// Un relief léger, tiré des mêmes dessins.
	float relief = fin * (0.35 + 0.65 * max(oxyde, couvre)) + brosse * 0.10;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 pente = sign(det) * (dFdx(relief) * r1 + dFdy(relief) * r2);
	NORMAL = normalize(abs(det) * NORMAL - 0.0013 * pente);
}
