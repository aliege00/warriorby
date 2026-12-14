// ============================================================
// FAZ N: KARAKTER SHADER'I
//
// Tek skinned mesh + vertex rengi + kumas dokusu. Yuzler duz
// golgelidir (mesh her yuz icin ayri normal tasir).
// Mobile (Vulkan) ve Compatibility renderer'da calisir.
// Glow ve parlakliga izin verilmez.
// ============================================================

shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D doku : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec2 uv_olcek = vec2(1.6, 1.6);
uniform float puruzluluk = 0.92;

void fragment() {
	vec3 desen = texture(doku, UV * uv_olcek).rgb;
	// Vertex rengi: kiyafet, zirh, ten ve sac tonu.
	ALBEDO = desen * COLOR.rgb;
	ROUGHNESS = puruzluluk;
	SPECULAR = 0.04;
}
