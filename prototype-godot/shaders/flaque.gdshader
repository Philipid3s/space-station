// Flaque d'une fuite : un bord irrégulier, un fond sombre et mouillé, des reflets, et des ronds là où l'eau tombe.
shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_schlick_ggx;

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
// 1 : l'eau y tombe encore. 0 : elle dort. Réglé par PointFuite.
instance uniform float remous : hint_range(0.0, 1.0) = 1.0;

varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Hauteur des ronds qui s'écartent de quatre points de chute.
float ronds(vec2 p) {
	float h = 0.0;
	for (int i = 0; i < 4; i++) {
		float n = float(i);
		float temps = TIME * (1.1 + 0.17 * n) + n * 0.37;
		float tour = floor(temps);
		float age = fract(temps);
		vec2 centre = (vec2(fract(sin(tour * 12.99 + n * 4.1) * 437.5), fract(sin(tour * 78.23 + n * 9.7) * 437.5)) - 0.5) * 0.34;
		float d = length(p - centre);
		h += sin((d - age * 0.75) * 70.0) * exp(-abs(d - age * 0.75) * 22.0) * (1.0 - age);
	}
	return h;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(bruit, monde.xz * 0.45).r;
	float fin = texture(bruit, monde.xz * 2.1).r;
	float bord = length(p) + (n - 0.5) * 0.75 + (fin - 0.5) * 0.12;
	float eau = 1.0 - smoothstep(0.66, 0.71, bord);
	// Autour, le sol reste humide un peu plus loin.
	float humide = 1.0 - smoothstep(0.68, 0.90, bord);
	float e = 0.012;
	vec2 pente = vec2(ronds(p + vec2(e, 0.0)) - ronds(p - vec2(e, 0.0)), ronds(p + vec2(0.0, e)) - ronds(p - vec2(0.0, e))) * remous * 0.16;
	// L'épaisseur de l'eau arrondit le bord.
	float lisere = smoothstep(0.52, 0.70, bord) * eau;
	pente += normalize(p + 0.0001) * lisere * 0.45;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(pente.x, 1.0, pente.y)), 0.0)).xyz);
	ALBEDO = vec3(0.018, 0.022, 0.022);
	ROUGHNESS = mix(0.45, 0.04, eau);
	SPECULAR = mix(0.4, 0.75, eau);
	METALLIC = 0.0;
	ALPHA = max(eau * 0.74, humide * 0.42);
}
