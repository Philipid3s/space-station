// Les blocs de glace des anneaux, tout près de la station. Éclairés ici même par le soleil et le reflet de la
// planète : les lampes de la station ne les touchent pas. Placés par scripts/ciel.gd.
shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;

uniform vec3 soleil = vec3(0.0, 1.0, 0.0);
uniform vec3 planete = vec3(1.0, 0.0, 0.0);
// Sens de leur orbite.
uniform vec3 route = vec3(0.0, 0.0, 1.0);
// 1 en plein soleil, 0 dans l'ombre de la planète.
uniform float lumiere = 1.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 roche : source_color = vec3(0.34, 0.31, 0.28);
uniform vec3 glace : source_color = vec3(0.80, 0.84, 0.86);

varying vec3 ici;
varying vec3 face;
varying float teinte;

void vertex() {
	teinte = INSTANCE_CUSTOM.x;
	float loin = INSTANCE_CUSTOM.w;
	ici = VERTEX * 0.6;
	// Il tourne lentement sur lui-même.
	float angle = TIME * INSTANCE_CUSTOM.z;
	mat3 tour = mat3(vec3(cos(angle), 0.0, -sin(angle)), vec3(0.0, 1.0, 0.0), vec3(sin(angle), 0.0, cos(angle)));
	vec3 origine = MODEL_MATRIX[3].xyz;
	// Il dérive, et revient par l'autre bout quand il est loin. Aux bords il rapetisse, pour ne pas surgir.
	float avant = dot(origine, route);
	float demi = sqrt(max(loin * loin - dot(origine - route * avant, origine - route * avant), 1.0));
	float place = mod(avant + TIME * INSTANCE_CUSTOM.y + demi, 2.0 * demi) - demi;
	float bord = smoothstep(demi, demi * 0.96, abs(place));
	mat3 pose = mat3(MODEL_MATRIX);
	float carre = dot(pose[0], pose[0]);
	VERTEX = tour * VERTEX * bord + transpose(pose) * (route * (place - avant)) / carre;
	NORMAL = tour * NORMAL;
	face = normalize(pose * NORMAL);
}

void fragment() {
	float fin = texture(grain, ici.xy + teinte).r * 0.5 + texture(grain, ici.zy * 2.3).r * 0.5;
	vec3 creux = vec3(fin, texture(grain, ici.yz * 1.7).r, texture(grain, ici.zx * 1.7).r) - 0.5;
	vec3 n = normalize(face + creux * 0.9);
	float jour = max(dot(n, soleil), 0.0) * lumiere;
	float reflet = max(dot(n, planete), 0.0) * 0.05 * max(dot(planete, -soleil) * 0.5 + 0.5, 0.05);
	vec3 matiere = mix(roche, glace, smoothstep(0.3, 0.7, fin + (teinte - 0.5) * 0.4));
	ALBEDO = matiere * (jour * vec3(0.95, 0.89, 0.80) + reflet * vec3(1.0, 0.7, 0.45) + 0.005);
}
