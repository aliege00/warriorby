// ============================================================
// FAZ E: CIM SHADER'I (MultiMesh)
//
// Iki capraz duzlemden olusan cim tutami. Dokunun saydam
// kenarlari alpha scissor ile kesilir. Tepe noktalari ruzgarda
// hafifce salinir. Golge cizmez (hiz icin).
// ============================================================

shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

uniform sampler2D doku : source_color, filter_nearest, repeat_disable;
uniform float salinim = 0.06;
uniform float hiz = 1.5;
uniform float boy = 0.8;
// Oyuncu çimi iter: konum, yürüme yönü ve hız.
uniform vec3 oyuncu_konum = vec3(0.0);
uniform vec2 oyuncu_yon = vec2(0.0, 0.0);
uniform float oyuncu_hiz = 0.0;
uniform float etki_yaricap = 1.8;

varying vec3 dunya;

void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Alt taraf sabit, tepe salinir.
	float agirlik = clamp(VERTEX.y / max(boy, 0.01), 0.0, 1.0);
	float faz = TIME * hiz + dunya.x * 0.7 + dunya.z * 0.5;
	VERTEX.x += sin(faz) * salinim * agirlik;
	VERTEX.z += cos(faz * 0.8) * salinim * 0.6 * agirlik;

	// Oyuncu yakınsa çim ondan yana yatar; hız arttıkça itme büyür.
	vec2 fark = dunya.xz - oyuncu_konum.xz;
	float uzaklik = length(fark);
	float etki = 1.0 - smoothstep(0.0, etki_yaricap, uzaklik);
	if (etki > 0.0) {
		vec2 itme = fark / max(uzaklik, 0.001);
		float guc = etki * (0.16 + min(oyuncu_hiz, 6.0) * 0.035) * agirlik;
		VERTEX.x += itme.x * guc;
		VERTEX.z += itme.y * guc;
		// Yürüme yönünde ek dalga.
		float yurume = max(dot(itme, oyuncu_yon), 0.0);
		VERTEX.x += oyuncu_yon.x * yurume * etki * 0.04 * agirlik;
		VERTEX.z += oyuncu_yon.y * yurume * etki * 0.04 * agirlik;
	}
}

void fragment() {
	vec4 doku_renk = texture(doku, UV);
	// COLOR: MultiMesh ornek rengi (her tutam farkli yesil).
	ALBEDO = doku_renk.rgb * COLOR.rgb;
	ALPHA = doku_renk.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.98;
	SPECULAR = 0.02;
}
