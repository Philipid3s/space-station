// L'image telle qu'une caméra des années 80 l'aurait filmée : halo chaud autour des lumières, ombres froides et hautes
// lumières ambrées, bords assombris et un peu frangés, grain d'argent. Forces dans « image » de data/ambiance.json.
shader_type canvas_item;

uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// Lumière qui traverse la pellicule et revient par le dos, en rouge orangé.
uniform float halo = 0.35;
uniform vec3 teinte_halo = vec3(1.0, 0.42, 0.16);
uniform float contraste = 0.35;
uniform vec3 ombres = vec3(0.90, 1.02, 1.07);
uniform vec3 clartes = vec3(1.06, 1.0, 0.91);
uniform float saturation = 1.08;
uniform float grain = 0.05;
uniform float vignette = 0.42;
// Écart des couleurs dans les coins, en part de la hauteur de l'écran.
uniform float frange = 0.0011;

float tirer(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 centre = SCREEN_UV - 0.5;
	float loin = dot(centre, centre) * 2.0;
	vec2 ecart = centre * loin * frange * 2.0;
	vec3 c = vec3(textureLod(ecran, SCREEN_UV + ecart, 0.0).r, textureLod(ecran, SCREEN_UV, 0.0).g, textureLod(ecran, SCREEN_UV - ecart, 0.0).b);
	// Deux tailles de halo : un liseré serré, et une lueur large.
	vec3 pres = textureLod(ecran, SCREEN_UV, 3.5).rgb;
	vec3 large = textureLod(ecran, SCREEN_UV, 5.5).rgb;
	float fort = max(0.0, max(pres.r, max(pres.g, pres.b)) - 0.42) * 0.6 + max(0.0, max(large.r, max(large.g, large.b)) - 0.28) * 0.7;
	c += (1.0 - c) * fort * halo * mix(teinte_halo, normalize(large + 0.001) * 1.2, 0.45);
	float clair = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(clair), c, saturation);
	c *= mix(ombres, clartes, smoothstep(0.05, 0.75, clair));
	// Courbe en S : des noirs profonds sans boucher ce qui s'y cache.
	c = clamp(c, 0.0, 1.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), contraste);
	c *= 1.0 - vignette * smoothstep(0.12, 0.62, loin);
	// Vingt-quatre images par seconde, plus visible dans les tons moyens.
	vec2 point = floor(FRAGCOORD.xy / max(1.0, 1.0 / SCREEN_PIXEL_SIZE.y / 1080.0));
	float image = floor(TIME * 24.0);
	float bruit = tirer(point + mod(image, 97.0) * 17.3) + tirer(point.yx + mod(image, 89.0) * 31.7) - 1.0;
	float moyen = dot(c, vec3(0.3333));
	c += bruit * grain * (0.25 + 0.75 * sqrt(moyen)) * (1.0 - 0.6 * moyen);
	COLOR = vec4(c, 1.0);
}
