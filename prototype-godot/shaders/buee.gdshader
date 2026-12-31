shader_type spatial;
// Buée sur une vitre : dans les coins et le long du bas, avec un bord qui suit les gouttes. Le milieu reste net.
render_mode depth_draw_never, specular_disabled, shadows_disabled, cull_disabled;

uniform sampler2D grain : repeat_enable;
uniform vec2 taille = vec2(1.0);
// Mètres de buée depuis le bord.
uniform float largeur = 0.30;
uniform float force : hint_range(0.0, 1.0) = 0.42;

void fragment() {
	vec2 p = UV * taille;
	vec2 bord = min(p, taille - p);
	// Le bas de la vitre est plus froid : UV.y descend.
	bord.y = min(p.y * 1.6, taille.y - p.y);
	// Distance arrondie : les coins sont plus pris que les côtés.
	float loin = 1.0 / (1.0 / (bord.x + 0.02) + 1.0 / (bord.y + 0.02));
	float bruit = texture(grain, p * 0.9).r;
	float gouttes = texture(grain, p * 6.0).r;
	float voile = 1.0 - smoothstep(0.0, largeur, loin + (bruit - 0.5) * 0.16);
	voile *= voile;
	ALBEDO = vec3(0.62, 0.68, 0.68);
	ROUGHNESS = 1.0;
	ALPHA = voile * force * mix(0.65, 1.0, gouttes);
}
