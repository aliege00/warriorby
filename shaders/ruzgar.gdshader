// ============================================================
// FAZ E: RUZGAR SHADER'I (agac yapraklari)
//
// MultiMesh ile kullanilir. Ornek rengi COLOR ile gelir; her
// agacin yapragi farkli yesil tondadir. Mobile (Vulkan) ve
// Compatibility renderer'da calisir; yalnizca vertex kaydirma.
// ============================================================

shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform vec4 renk : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float salinim = 0.08;
uniform float hiz = 1.4;
uniform float boy = 0.9;

void vertex() {
	float agirlik = clamp(VERTEX.y / max(boy, 0.01), 0.0, 1.0);
	vec3 dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float faz = TIME * hiz + dunya.x * 0.6 + dunya.z * 0.4;
	VERTEX.x += sin(faz) * salinim * agirlik;
	VERTEX.z += cos(faz * 0.8) * salinim * 0.6 * agirlik;
}

void fragment() {
	ALBEDO = renk.rgb * COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.03;
}
