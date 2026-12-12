shader_type canvas_item;
// ============================================================
// FAZ F: YAĞMUR KAPLAMASI
// Ekranın üstünde ince, eğik yağmur çizgileri çizer.
// Yalnızca hava "yağmurlu" iken görünür. Ucuzdur: doku yok.
// ============================================================

uniform float yogunluk = 0.55;
uniform vec4 renk : source_color = vec4(0.72, 0.77, 0.82, 1.0);
uniform float hiz = 1.6;

void fragment() {
	vec2 uv = UV;
	// Eğik, aşağı akan çizgiler.
	float y = uv.y * 16.0 + TIME * hiz * 6.0;
	float x = uv.x * 42.0 + uv.y * 9.0;
	float cizgi = fract(x + y);
	float ince = smoothstep(0.965, 1.0, cizgi);
	// Ekranın üstünde daha çok, altında daha az.
	float dikey = smoothstep(0.0, 0.35, uv.y);
	// İkinci, daha seyrek katman.
	float cizgi2 = fract(x * 0.55 + y * 1.7 + 0.37);
	float ince2 = smoothstep(0.978, 1.0, cizgi2);
	float a = (ince + ince2 * 0.7) * yogunluk * dikey;
	COLOR = vec4(renk.rgb, a);
}
