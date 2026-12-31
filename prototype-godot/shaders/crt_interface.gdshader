// Le même vieil écran que ecran_crt.gdshader, pour un panneau posé sur la vue : lignes de balayage, léger halo,
// grain et couleurs qui bavent. À peine bombé, pour que la souris tombe juste.
shader_type canvas_item;

uniform vec3 lueur : source_color = vec3(0.3, 1.0, 0.5);
uniform float balayage = 200.0;
uniform float opacite : hint_range(0.0, 1.0) = 0.94;

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	vec2 p = c * (1.0 + 0.006 * c.yx * c.yx) * 0.5 + 0.5;
	vec2 pas = TEXTURE_PIXEL_SIZE;
	vec4 centre = texture(TEXTURE, p);
	vec3 couleur = vec3(texture(TEXTURE, p + vec2(pas.x, 0.0)).r, centre.g, texture(TEXTURE, p - vec2(pas.x, 0.0)).b);
	vec3 halo = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.7854;
		halo += texture(TEXTURE, p + vec2(cos(angle), sin(angle)) * pas * 5.0).rgb;
	}
	couleur += halo * 0.03;
	couleur *= 0.88 + 0.12 * sin(p.y * 6.2832 * balayage);
	couleur *= 1.0 + 0.02 * sin(TIME * 47.0);
	float grain = fract(sin(dot(floor(p * 400.0) + floor(TIME * 20.0), vec2(12.9898, 78.233))) * 43758.5453);
	couleur += lueur * (0.012 * grain + 0.03 * pow(max(abs(c.x), abs(c.y)), 6.0));
	float dedans = step(0.0, p.x) * step(p.x, 1.0) * step(0.0, p.y) * step(p.y, 1.0);
	COLOR = vec4(couleur, dedans * opacite * COLOR.a);
}
