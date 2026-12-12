// ============================================================
// PS1 EKRAN EFEKTI
//
// Kucuk cozunurluklu 3B goruntuyu buyuturken:
//   - cok hafif dithering (4x4 Bayer) ve renk azaltma
//   - istege bagli cok hafif tarama cizgisi (eski CRT)
// Renk paleti soluk kalir; parilti, neon veya gradyan eklemez.
// ============================================================

shader_type canvas_item;

uniform float dither_gucu : hint_range(0.0, 1.0) = 0.5;
uniform float renk_sayisi : hint_range(8.0, 64.0) = 40.0;
uniform float tarama_gucu : hint_range(0.0, 0.4) = 0.0;
uniform float parlaklik : hint_range(0.5, 1.5) = 1.0;

// 4x4 Bayer esigi (0..1)
float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	float m[16] = float[16](
		0.0, 8.0, 2.0, 10.0,
		12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0,
		15.0, 7.0, 13.0, 5.0
	);
	return m[y * 4 + x] / 16.0;
}

void fragment() {
	vec3 renk = texture(TEXTURE, UV).rgb * parlaklik;

	// 1) Renk azaltma + hafif dithering.
	float seviye = max(renk_sayisi, 8.0);
	float esik = (bayer(FRAGCOORD.xy) - 0.5) * dither_gucu / seviye;
	renk = floor((renk + esik) * seviye + 0.5) / seviye;

	// 2) Istege bagli tarama cizgisi (retro acikken).
	float dalga = sin(UV.y * 180.0 * 3.14159265);
	renk *= 1.0 - tarama_gucu * (0.5 + 0.5 * dalga);

	COLOR = vec4(clamp(renk, 0.0, 1.0), 1.0);
}
