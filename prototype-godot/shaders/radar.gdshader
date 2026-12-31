// Écran rond du radar d'approche : cercles, faisceau qui tourne et vaisseau repéré. Réglé par RadarVue.
shader_type spatial;
render_mode unshaded;

uniform vec3 lueur : source_color = vec3(0.35, 1.0, 0.45);
uniform float force = 0.0;
uniform float angle = 0.0;
// Vaisseau : place dans l'écran, de -1 à 1, et éclat.
uniform vec2 echo = vec2(0.0);
uniform float eclat = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float trait = 0.0;
	for (int i = 1; i <= 3; i++) {
		trait += smoothstep(0.018, 0.0, abs(r - float(i) * 0.3)) * 0.35;
	}
	trait += (smoothstep(0.012, 0.0, abs(p.x)) + smoothstep(0.012, 0.0, abs(p.y))) * 0.22;
	// Traînée du faisceau, qui s'éteint derrière lui.
	float retard = mod(angle - atan(p.y, p.x), TAU) / TAU;
	float faisceau = pow(1.0 - retard, 6.0) * 0.8 + smoothstep(0.006, 0.0, retard) * 0.8;
	float vu = mod(angle - atan(echo.y, echo.x), TAU) / TAU;
	float point = smoothstep(0.085, 0.03, length(p - echo)) * eclat * (0.35 + 1.8 * pow(1.0 - vu, 3.0));
	float verre = 0.05 + 0.05 * (1.0 - r);
	vec3 couleur = lueur * (trait + faisceau * smoothstep(0.95, 0.9, r) + verre) + mix(lueur, vec3(1.0), 0.5) * point;
	ALBEDO = mix(vec3(0.006, 0.01, 0.007), couleur * 1.5, force);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = step(r, 1.0);
}
