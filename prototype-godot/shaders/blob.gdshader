// Matière du blob : une gelée vert sombre, veinée, qui se gonfle et luit un peu par les bords.
// « chaleur » : de 0 à 1 quand le feu la touche.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

instance uniform float chaleur = 0.0;
instance uniform float decalage = 0.0;

varying vec3 lieu;

float relief(vec3 p, float t) {
	return sin(p.x * 3.1 + t) * sin(p.y * 2.7 - t * 1.3 + 1.0) + 0.5 * sin(p.z * 4.3 + t * 0.7 + p.x * 2.0);
}

void vertex() {
	float t = TIME * 0.7 + decalage;
	float ici = relief(VERTEX, t);
	// Pente du relief, pour que la lumière suive les bosses.
	vec3 pente = vec3(relief(VERTEX + vec3(0.05, 0, 0), t), relief(VERTEX + vec3(0, 0.05, 0), t), relief(VERTEX + vec3(0, 0, 0.05), t)) - ici;
	lieu = VERTEX * 3.0 + decalage;
	VERTEX *= 1.0 + ici * 0.14 + 0.04 * sin(t * 1.7);
	NORMAL = normalize(NORMAL - (pente / 0.05 - NORMAL * dot(pente / 0.05, NORMAL)) * 0.14);
}

void fragment() {
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float veine = smoothstep(0.82, 1.0, 1.0 - abs(sin(lieu.x * 2.1 + sin(lieu.y * 3.3) * 1.4) * cos(lieu.z * 1.9 + sin(lieu.x * 2.7))));
	vec3 gelee = mix(vec3(0.022, 0.060, 0.012), vec3(0.10, 0.17, 0.03), bord);
	gelee = mix(gelee, vec3(0.12, 0.05, 0.03), veine * 0.6);
	ALBEDO = mix(gelee, vec3(0.03, 0.015, 0.005), chaleur);
	ROUGHNESS = 0.22 + 0.2 * veine;
	SPECULAR = 0.6;
	EMISSION = mix(vec3(0.05, 0.16, 0.015) * bord, vec3(0.9, 0.24, 0.03) * (0.3 + 0.7 * veine), chaleur);
	ALPHA = mix(0.93, 1.0, max(bord, chaleur));
}
