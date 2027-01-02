// Grillage fin en fil tressé, devant un tuyau noir. Les fils gardent leur épaisseur exacte à toute distance, sans
// scintiller : de loin, ils se fondent en une teinte moyenne. « crasse » bouche les mailles une à une d'une pâte grasse.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
// Pas des mailles et épaisseur du fil, en mètres.
uniform float pas = 0.0115;
uniform float fil = 0.0026;
uniform float rayon = 0.155;
uniform vec3 acier : source_color = vec3(0.46, 0.45, 0.42);
uniform vec3 pate : source_color = vec3(0.155, 0.105, 0.055);

instance uniform float crasse : hint_range(0.0, 1.0) = 0.15;
// La vapeur passe : le fond du tuyau blanchit.
instance uniform float souffle : hint_range(0.0, 1.0) = 0.0;

varying vec3 ici;

void vertex() {
	ici = VERTEX;
}

// Part du fil dans le pixel, moyennée sur sa largeur.
float trait(float x, float large, float flou) {
	float d = abs(fract(x) - 0.5);
	float net = clamp((large * 0.5 - d) / max(flou, 0.0001) + 0.5, 0.0, 1.0);
	return mix(net, large, smoothstep(0.35, 0.9, flou));
}

void fragment() {
	vec2 p = ici.xy;
	// Les mailles sont en biais, comme sur la photo, et un peu déformées par les années.
	float bosse = texture(bruit, p * 2.1).r - 0.5;
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.7071 / pas + bosse * 0.7;
	vec2 flou = fwidth(q);
	float large = fil / pas;
	float a = trait(q.x, large, flou.x);
	float b = trait(q.y, large, flou.y);
	// Tressé : un fil passe dessus, puis dessous.
	float damier = mod(floor(q.x) + floor(q.y), 2.0);
	float dessus = mix(a, b, damier);
	float metal = max(a, b);
	float bombe = mix(0.55, 1.0, dessus);
	float bord = length(p) / rayon;
	// Derrière : le tuyau, de plus en plus noir vers le fond.
	vec3 vers = normalize(VIEW);
	vec3 trou = vec3(0.010, 0.009, 0.008) * smoothstep(0.2, 1.0, bord) * 3.0;
	trou = mix(trou, vec3(0.42, 0.44, 0.45), souffle * 0.22);
	// La pâte : elle part du bas et des bords, et bouche maille par maille.
	float gros = texture(bruit, p * 3.3 + 0.21).r;
	float fin = texture(bruit, p * 17.0).r;
	vec2 maille = (floor(q) + 0.5) * pas;
	float tirage = texture(bruit, maille * 9.0 + 0.43).r;
	float niveau = gros * 0.50 + tirage * 0.22 + fin * 0.13 + bord * 0.16 - p.y * 0.75;
	float seuil = mix(1.02, 0.12, crasse);
	float bouche = smoothstep(seuil, seuil + 0.07, niveau);
	float epais = smoothstep(seuil + 0.05, seuil + 0.30, niveau);
	vec3 gras = pate * mix(0.45, 1.5, fin) * mix(1.0, 0.72, epais);
	vec3 teinte = mix(trou, acier * bombe * mix(0.6, 1.1, gros), metal);
	teinte = mix(teinte, mix(gras, acier * 0.35, metal * (1.0 - epais) * 0.7), bouche);
	ALBEDO = teinte;
	METALLIC = metal * (1.0 - bouche) * 0.85;
	ROUGHNESS = mix(mix(0.95, 0.42, metal), mix(0.30, 0.62, fin), bouche);
	SPECULAR = mix(0.15 + 0.35 * metal, 0.5, bouche);
	EMISSION = vec3(0.30, 0.32, 0.33) * souffle * (1.0 - metal) * (1.0 - bouche) * 0.04;
	float relief = bouche * (0.5 + gros * 0.6 + fin * 0.35) + metal * (1.0 - bouche) * bombe * 0.35;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 pente = sign(det) * (dFdx(relief) * r1 + dFdy(relief) * r2);
	NORMAL = normalize(abs(det) * NORMAL - 0.0030 * pente);
}
