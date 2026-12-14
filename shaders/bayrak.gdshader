shader_type spatial;
// FAZ B: rüzgarda dalgalanan bayrak.
// Mobile (Vulkan) ve Compatibility renderer ile uyumludur
// (sadece vertex kaydırma).
render_mode cull_disabled, diffuse_burley;

uniform vec4 renk : source_color = vec4(0.48, 0.11, 0.10, 1.0);
uniform float genlik = 0.16;      // dalga yüksekliği (metre)
uniform float hiz = 2.4;          // dalga hızı
uniform float dalga_boyu = 7.0;   // kaç dalga

void vertex() {
	// Direğe yakın kenar sabit kalır, uç daha çok dalgalanır.
	float kenar = UV.x;
	float dalga = sin(TIME * hiz + UV.x * dalga_boyu + UV.y * 2.5);
	VERTEX.z += dalga * genlik * kenar;
	VERTEX.y += sin(TIME * hiz * 0.8 + UV.x * 4.0) * genlik * 0.25 * kenar;
}

void fragment() {
	ALBEDO = renk.rgb;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
}
