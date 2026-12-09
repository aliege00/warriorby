// ============================================================
// CRT GÖRÜNÜM SHADER'I (5. Adım)
// Bu shader, düşük çözünürlüklü 3B görüntüyü büyütürken
// eski tüplü televizyon (CRT) görünümü verir:
//   - Yatay tarama çizgileri (scanline)
//   - Hafif renk kayması (kromatik sapma)
//   - Kenarlarda karartma (vinyet)
// Resim çizmez, sadece ekrandaki görüntünün renklerini değiştirir.
// Sayıları istediğin zaman değiştirebilirsin.
// ============================================================

shader_type canvas_item;

// Tarama çizgilerinin ne kadar koyu olacağı (0 = yok, 1 = çok koyu)
uniform float tarama_gucu : hint_range(0.0, 0.8) = 0.22;
// Ekranda kaç tarama çizgisi olsun (görüntü yüksekliği kadar iyi sonuç verir)
uniform float satir_sayisi = 180.0;
// Kırmızı ve mavi rengin yana kayma miktarı (piksel)
uniform float krom_kayma : hint_range(0.0, 3.0) = 0.8;
// Kenarların ne kadar kararacağı (0 = yok, 1 = çok koyu)
uniform float vinyet_gucu : hint_range(0.0, 1.5) = 0.35;
// Görüntünün genel parlaklığı
uniform float parlaklik : hint_range(0.5, 1.5) = 1.08;

void fragment() {
	vec2 uv = UV;

	// 1) Renk kayması: kırmızıyı sağa, maviyi sola hafifçe kaydır.
	//    kayma miktarı "piksel / ekran genişliği" olarak hesaplanır.
	float kayma = krom_kayma / 320.0;
	vec3 renk;
	renk.r = texture(TEXTURE, uv + vec2(kayma, 0.0)).r;
	renk.g = texture(TEXTURE, uv).g;
	renk.b = texture(TEXTURE, uv - vec2(kayma, 0.0)).b;

	// 2) Tarama çizgileri: yatay ince koyu çizgiler.
	//    sin() -1 ile 1 arasında dalgalanır; 0.5 ile 1.0 arasına çekiyoruz.
	float dalga = sin(uv.y * satir_sayisi * 3.14159265);
	float maske = 1.0 - tarama_gucu * (0.5 + 0.5 * dalga);

	// 3) Vinyet: merkezden uzaklaştıkça karart.
	vec2 merkez = uv - vec2(0.5, 0.5);
	float vinyet = 1.0 - dot(merkez, merkez) * vinyet_gucu;

	renk *= maske * vinyet * parlaklik;

	COLOR = vec4(renk, 1.0);
}
