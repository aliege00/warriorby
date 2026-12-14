extends RefCounted
class_name GrafikAyarlari
# ============================================================
# FAZ M: GRAFIK AYARLARI (MOBILE / Vulkan)
#
# Android'de renderer "mobile" (Vulkan) calisir; masaustu ve
# editor "gl_compatibility" kalir (project.godot).
# Mobile'da desteklenenler kullanilir:
#   - 3D MSAA, yumusak golge, tonemap, normal sis, ambient isik
#   - yansima kaynagi gokyuzu (hafif; reflection probe yok)
# Mobile'da DESTEKLENMEYENLER kapali:
#   SSAO, SSIL, SSR, SDFGI, hacimsel sis, glow.
#
# On ayar tablosu (0 dusuk / 1 orta / 2 yuksek) tek yerde durur:
# MSAA, golge kalitesi ve mesafesi, cozunurluk olcegi, cim
# yogunlugu ve mesafesi, gorus mesafesi, FPS siniri.
# ============================================================

const ON_AYAR_SAYISI := 3
const GOLGE_MESAFESI := 55.0        # en fazla bu kadar uzakta golge

# --- FAZ M: on ayar tablosu ---
# Dusuk on ayar 2-3 GB RAM'li telefonlar icindir.
const ON_AYAR_MSAA := [0, 1, 2]                 # 0 kapali, 1 = 2x, 2 = 4x
const ON_AYAR_GOLGE := [1, 2, 3]                # 1 dusuk, 2 orta, 3 yuksek
const ON_AYAR_GOLGE_ATLASI := [1024, 2048, 4096] # golge haritasi boyutu
const ON_AYAR_GOLGE_YUMUSAK := [1, 3, 4]        # RenderingServer yumusaklik
const ON_AYAR_GOLGE_MESAFE := [32.0, 45.0, GOLGE_MESAFESI]
const ON_AYAR_COZUNURLUK := [0.60, 0.80, 1.0]   # 3B cozunurluk olcegi
const ON_AYAR_CIM := [0.50, 0.80, 1.0]          # cim yogunlugu
const ON_AYAR_CIM_MESAFE := [22.0, 34.0, 45.0]  # cim cizim mesafesi (m)
const ON_AYAR_GORUS := [80.0, 110.0, 140.0]     # agac/kaya gorunurlugu (m)
const ON_AYAR_FPS := [45, 60, 90]               # FPS siniri
# Pil tasarrufu: en dusuk on ayarin da altina iner.
const PIL_COZUNURLUK := 0.50
const PIL_CIM := 0.40
const PIL_CIM_MESAFE := 20.0
const PIL_GORUS := 70.0
const PIL_FPS := 30

# Kamera derinlik ayarlari. Mobile ters derinlik (reverse-Z)
# kullanir; kucuk yakin duzlem artik daha az z-fighting yapar.
const KAMERA_YAKIN := 0.1
const KAMERA_UZAK := 700.0


# --- Bir on ayarin butun sayilari ---
static func on_ayar(onayar: int) -> Dictionary:
	var o: int = clampi(onayar, 0, 2)
	return {
		"msaa": int(ON_AYAR_MSAA[o]),
		"golge": int(ON_AYAR_GOLGE[o]),
		"golge_atlasi": int(ON_AYAR_GOLGE_ATLASI[o]),
		"golge_yumusak": int(ON_AYAR_GOLGE_YUMUSAK[o]),
		"golge_mesafe": float(ON_AYAR_GOLGE_MESAFE[o]),
		"cozunurluk": float(ON_AYAR_COZUNURLUK[o]),
		"cim": float(ON_AYAR_CIM[o]),
		"cim_mesafe": float(ON_AYAR_CIM_MESAFE[o]),
		"gorus": float(ON_AYAR_GORUS[o]),
		"fps": int(ON_AYAR_FPS[o]),
	}


# --- Golge haritasi ve yumusaklik: Mobile'da da desteklenir ---
# Golge haritasi boyutu proje acilisinda sabittir; burada calisma
# aninda degistirilir. Dusuk on ayarda 16 bit golge bellek tasarrufu
# saglar.
static func golge_atlasi_uygula(onayar: int) -> void:
	var o: int = clampi(onayar, 0, 2)
	RenderingServer.directional_shadow_atlas_set_size(
		int(ON_AYAR_GOLGE_ATLASI[o]), o == 0)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		int(ON_AYAR_GOLGE_YUMUSAK[o]))


# --- Ortam (gokyuzu, ton, sis) ---
static func ortam_ayarla(ortam: Environment, onayar: int) -> void:
	if ortam == null:
		return
	var o: int = clampi(onayar, 0, 2)

	# 1) Tonemap: filmic gorunum, dusuk pozlama. Goruntu soluk kalsin.
	# Mobile'da ACES ve FILMIC tonemap desteklenir.
	ortam.tonemap_mode = (Environment.TONE_MAPPER_ACES if o == 2
		else Environment.TONE_MAPPER_FILMIC)
	ortam.tonemap_exposure = [0.92, 0.92, 0.96][o]
	ortam.tonemap_white = 5.0

	# 1b) Renk ayari: hafif kontrast, dusuk doygunluk (ortaçag paleti).
	ortam.adjustment_enabled = true
	ortam.adjustment_brightness = 1.0
	ortam.adjustment_contrast = [0.98, 1.02, 1.04][o]
	ortam.adjustment_saturation = [0.90, 0.94, 0.97][o]

	# 2) Ortam isigi: gokyuzunden gelen yumusak isik.
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ortam.ambient_light_sky_contribution = 1.0
	ortam.ambient_light_energy = [0.28, 0.31, 0.34][o]
	# Yansima: gokyuzu (ucuz). Reflection probe kullanilmaz.
	ortam.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# 3) Gokyuzu renkleri: soluk, dogal tonlar.
	var gokyuzu := ortam.sky
	if gokyuzu != null:
		var mat := gokyuzu.sky_material as ProceduralSkyMaterial
		if mat != null:
			mat.sky_top_color = Color(0.28, 0.36, 0.48)
			mat.sky_horizon_color = Color(0.62, 0.64, 0.60)
			mat.ground_bottom_color = Color(0.18, 0.18, 0.15)
			mat.ground_horizon_color = Color(0.44, 0.44, 0.38)
			mat.sun_angle_max = 24.0
			mat.sun_curve = 0.10
			mat.sky_energy_multiplier = [0.45, 0.52, 0.60][o]

	# 4) Derinlik sisi (normal sis; hacimsel sis degil). Uzak kule
	# sisin icinde siluet olur.
	ortam.fog_enabled = true
	ortam.fog_light_color = Color(0.62, 0.65, 0.65)
	ortam.fog_light_energy = 0.7
	ortam.fog_density = [0.0040, 0.0032, 0.0022][o]
	ortam.fog_aerial_perspective = 0.35
	ortam.fog_sky_affect = 0.45

	# 5) Mobile'da desteklenmeyen / palete uymayan efektler KAPALI.
	ortam.glow_enabled = false
	ortam.ssao_enabled = false
	ortam.ssil_enabled = false
	ortam.ssr_enabled = false
	ortam.sdfgi_enabled = false
	ortam.volumetric_fog_enabled = false


# --- FAZ OPT: isik tabani ---
# Gun-gece dongusu her karede isigi yazar. Bu taban, on ayarin ve
# gecenin altina inmemesi gereken en dusuk degerleri verir. Boylece
# dusuk on ayar gercekten uygulanir ve aksam karakterler kararmaz.
# Sira: 0 dusuk, 1 orta, 2 yuksek.
static func isik_tabani(onayar: int) -> Dictionary:
	var o: int = clampi(onayar, 0, 2)
	return {
		"gunes": [0.50, 0.46, 0.42][o],
		"gunes_gece": [0.62, 0.55, 0.48][o],
		"ortam": [0.40, 0.36, 0.32][o],
		"gok": [0.62, 0.58, 0.55][o],
		"sis_isik": [0.48, 0.42, 0.36][o],
		"sis_karisim": [0.50, 0.40, 0.30][o],
		"hava": [0.82, 0.76, 0.72][o],
		# Sis yogunlugu ust siniri. Hava sisi bunu asamaz.
		"sis_ust": [0.0120, 0.0100, 0.0085][o],
	}


# --- Parlaklik kaydiricisi (0.7 - 1.3) ---
static func parlaklik_uygula(ortam: Environment, parlaklik: float) -> void:
	if ortam == null:
		return
	ortam.adjustment_enabled = true
	ortam.adjustment_brightness = clampf(parlaklik, 0.7, 1.3)


# --- Gunes isigi ve golge kalitesi ---
static func isik_ayarla(gunes: DirectionalLight3D, onayar: int,
		golge: int) -> void:
	if gunes == null:
		return
	var o: int = clampi(onayar, 0, 2)
	var g: int = clampi(golge, 0, 3)
	var ayar := on_ayar(o)

	gunes.light_color = Color(1.0, 0.94, 0.84)
	# FAZ E: enerji dusuruldu; sahne artik patlamis parlamiyor.
	gunes.light_energy = [0.70, 0.82, 0.92][o]
	gunes.light_specular = 0.35
	gunes.light_angular_distance = 0.5

	gunes.shadow_enabled = g > 0
	if g <= 0:
		return
	gunes.shadow_blur = [0.0, 1.0, 1.6, 2.2][g]
	# Mobile ters derinlik (reverse-Z) kullanir: kucuk bias yeterli,
	# buyuk bias golgeyi nesneden koparir.
	gunes.shadow_bias = 0.03
	gunes.shadow_normal_bias = 1.0
	gunes.shadow_opacity = 0.85
	var mesafe := float(ayar["golge_mesafe"])
	match g:
		1:
			gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			gunes.directional_shadow_max_distance = mesafe
		2:
			gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			gunes.directional_shadow_max_distance = mesafe
			gunes.directional_shadow_split_1 = 0.35
		_:
			gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			gunes.directional_shadow_max_distance = mesafe
			gunes.directional_shadow_split_1 = 0.14
			gunes.directional_shadow_split_2 = 0.34
			gunes.directional_shadow_split_3 = 0.64


# --- MSAA: 0 kapali, 1 = 2x, 2 = 4x ---
static func msaa_modu(msaa: int) -> Viewport.MSAA:
	match clampi(msaa, 0, 2):
		1:
			return Viewport.MSAA_2X
		2:
			return Viewport.MSAA_4X
	return Viewport.MSAA_DISABLED


# --- Goruntu boyutu: PS1 acikken ekran * piksel olcegi ---
static func boyut_hesapla(ekran: Vector2, ps1: bool, olcek: float) -> Vector2i:
	if not ps1:
		return Vector2i(maxi(320, int(ekran.x)), maxi(180, int(ekran.y)))
	var oran := clampf(olcek, 0.4, 1.0)
	var g: int = maxi(320, int(round(ekran.x * oran)))
	var y: int = maxi(180, int(round(ekran.y * oran)))
	return Vector2i(g, y)
