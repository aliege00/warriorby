// ============================================================
// PS1 DUNYA SHADER'I
//
// Butun dunya malzemeleri bunu kullanir:
//   - 128 px'e indirilmis doku, nearest filtre (keskin pikseller)
//   - Triplanar kaplama: UV gerekmez, doku her yonde dogru durur
//   - El boyamasi hissi: her yuzey blogu hafif farkli ton
//   - Istege bagli kokse titremesi (vertex snapping, varsayilan kapali)
//   - Istege bagli afin doku (perspektif duzeltmesi kapali, varsayilan kapali)
// Mobile (Vulkan) ve Compatibility renderer'da calisir. Parilti
// (glow) yoktur; her sey mat. Yalnizca Mobile'da da desteklenen
// ozellikler kullanilir: lambert isik, normal doku, vertex konumu.
// ============================================================

shader_type spatial;
// Yuzler tek yonlu; arka yuz cizilmez. Isik yumusak ve mat.
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform vec4 renk : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D doku : source_color, filter_nearest_mipmap, repeat_enable;
uniform float doku_olcek = 3.0;     // 1 / metrelik doku boyu
uniform float puruzluluk = 0.95;
uniform float snap = 0.0;           // 0 kapali, 1 acik (320x180 izgara)
uniform float afin = 0.0;           // 0 kapali, 1 acik

varying vec3 dunya_konum;
varying vec3 dunya_normal;
varying vec2 afin_uv;

void vertex() {
	// Dunya uzayindaki konum ve normal (triplanar icin).
	dunya_konum = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Egik olcekli karakter parcalarinda normal dogru kalsin.
	dunya_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	afin_uv = UV * doku_olcek;

	// Kokse titremesi: ekran izgarasina yuvarla. PS1 donemindeki
	// titreyen koselerin aynisi. Varsayilan kapali.
	if (snap > 0.5) {
		vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		vec2 izgara = vec2(320.0, 180.0);
		clip.xy = floor(clip.xy / clip.w * izgara + 0.5) / izgara * clip.w;
		POSITION = clip;
	}
}

// Kucuk, tekrar etmeyen ton farki: her yuzey blogu el boyanmis gibi.
float boya_farki(vec3 p) {
	vec3 hucre = floor(p * 4.0);
	float h = fract(sin(dot(hucre, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	return 0.90 + h * 0.20;
}

void fragment() {
	vec3 n = abs(normalize(dunya_normal));
	vec3 c;

	if (afin > 0.5) {
		// Afin doku: perspektif duzeltmesi yok; doku yamuk kayar.
		c = texture(doku, afin_uv).rgb;
	} else {
		// Triplanar: duvar, zemin ve tavan ayni dokuyu dogru kaplar.
		vec2 uv_x = dunya_konum.zy * doku_olcek;
		vec2 uv_y = dunya_konum.xz * doku_olcek;
		vec2 uv_z = dunya_konum.xy * doku_olcek;
		n = n / max(n.x + n.y + n.z, 0.001);
		c = texture(doku, uv_x).rgb * n.x
			+ texture(doku, uv_y).rgb * n.y
			+ texture(doku, uv_z).rgb * n.z;
	}

	// FAZ N: vertex rengi (pişmiş ışık / el boyaması) taban tonu çarpar.
	c *= renk.rgb * COLOR.rgb * boya_farki(dunya_konum);
	ALBEDO = c;
	ROUGHNESS = puruzluluk;
	SPECULAR = 0.04;
}
