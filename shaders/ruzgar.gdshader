// ============================================================
// FAZ 4: RUZGAR SHADER'I (cim ve agac yapraklari)
//
// Yalnizca tepe noktalarini (VERTEX) hafifce kaydirir.
// Compatibility renderer'da calisir. Fiyati dusuktur.
//   - salinim : en fazla kac metre yana kayacak
//   - hiz     : saniyedeki salinim hizi
//   - boy     : bitkinin boyu (ustu daha cok sallanir)
// ============================================================

shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform vec4 renk : source_color = vec4(0.28, 0.46, 0.18, 1.0);
uniform float salinim = 0.08;
uniform float hiz = 1.4;
uniform float boy = 0.9;

void vertex() {
	// Yerel yukseklik: alt taraf sabit, tepe daha cok salinir.
	float agirlik = clamp(VERTEX.y / max(boy, 0.01), 0.0, 1.0);
	// Her bitki kendi fazinda sallansin (dunya konumuna gore).
	vec3 dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float faz = TIME * hiz + dunya.x * 0.6 + dunya.z * 0.4;
	VERTEX.x += sin(faz) * salinim * agirlik;
	VERTEX.z += cos(faz * 0.8) * salinim * 0.6 * agirlik;
}

void fragment() {
	ALBEDO = renk.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
