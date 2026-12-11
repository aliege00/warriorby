extends RefCounted
class_name GrafikAyarlari
# ============================================================
# FAZ 4: GRAFIK AYARLARI
#
# Renderer: Compatibility (gl_compatibility). Burada YALNIZCA
# Compatibility'nin destekledigi ozellikler kullanilir:
#   - PBR malzemeler (zaten var)
#   - Yumusak golge (shadow_blur)
#   - Filmic / ACES tonemap
#   - Derinlik sisi (fog)
#   - MSAA (SubViewport)
#   - Cozunurluk olcegi
#   - Renk ayari (parlaklik, kontrast, doygunluk)
#
# KULLANILMAZ: SSAO, SSR, SDFGI, hacimsel sis, glow.
# Glow Compatibility renderer'da guvenilir degil; kapali kalir.
# ============================================================

# On ayar: 0 = dusuk, 1 = orta, 2 = yuksek
const ON_AYAR_SAYISI := 3


# --- Ortam (gokyuzu, ton, sis, glow) ---
static func ortam_ayarla(ortam: Environment, onayar: int) -> void:
	if ortam == null:
		return
	var o: int = clampi(onayar, 0, 2)

	# 1) Tonemap: filmic gorunum. Yuksek on ayarda ACES.
	ortam.tonemap_mode = (Environment.TONE_MAPPER_ACES if o == 2
		else Environment.TONE_MAPPER_FILMIC)
	ortam.tonemap_exposure = [1.0, 1.08, 1.14][o]
	ortam.tonemap_white = 6.0

	# 1b) Renk ayari: hafif kontrast ve doygunluk. Dogal, sicak ton.
	ortam.adjustment_enabled = true
	ortam.adjustment_brightness = 1.0
	ortam.adjustment_contrast = [1.0, 1.05, 1.08][o]
	ortam.adjustment_saturation = [1.0, 1.06, 1.1][o]

	# 2) Ortam isigi
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ortam.ambient_light_sky_contribution = 1.0
	ortam.ambient_light_energy = [0.45, 0.60, 0.72][o]
	ortam.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# 3) Gokyuzu renkleri (yumusak gun isigi)
	var gokyuzu := ortam.sky
	if gokyuzu != null:
		var mat := gokyuzu.sky_material as ProceduralSkyMaterial
		if mat != null:
			mat.sky_top_color = Color(0.24, 0.42, 0.74)
			mat.sky_horizon_color = Color(0.78, 0.82, 0.78)
			mat.ground_bottom_color = Color(0.20, 0.22, 0.18)
			mat.ground_horizon_color = Color(0.58, 0.60, 0.54)
			mat.sun_angle_max = 24.0
			mat.sun_curve = 0.10
			mat.sky_energy_multiplier = [0.85, 1.05, 1.2][o]

	# 4) Derinlik sisi (volumetrik DEGIL; Compatibility destekler).
	#    Uzak kule sisin icinde siluet olur; yakin yerler net kalir.
	ortam.fog_enabled = true
	ortam.fog_light_color = Color(0.70, 0.76, 0.82)
	ortam.fog_light_energy = 0.85
	ortam.fog_density = [0.0055, 0.0032, 0.0020][o]
	ortam.fog_aerial_perspective = 0.35
	ortam.fog_sky_affect = 0.40

	# 5) Glow Compatibility'de kullanilmaz. Kapali kalir.
	ortam.glow_enabled = false

	# Compatibility'de desteklenmeyen efektler KAPALI kalsin.
	ortam.ssao_enabled = false
	ortam.ssil_enabled = false
	ortam.ssr_enabled = false
	ortam.sdfgi_enabled = false
	ortam.volumetric_fog_enabled = false


# --- Gunes isigi ve golge kalitesi ---
static func isik_ayarla(gunes: DirectionalLight3D, onayar: int,
		golge: int) -> void:
	if gunes == null:
		return
	var o: int = clampi(onayar, 0, 2)
	var g: int = clampi(golge, 0, 3)

	gunes.light_color = Color(1.0, 0.95, 0.85)
	gunes.light_energy = [1.15, 1.3, 1.45][o]
	gunes.light_specular = 1.0
	gunes.light_angular_distance = 0.4    # yumusak gunes kenari

	# Golge: 0 kapali, 1 dusuk, 2 orta, 3 yuksek
	gunes.shadow_enabled = g > 0
	if g <= 0:
		return
	gunes.shadow_blur = [0.0, 1.0, 1.8, 2.6][g]
	gunes.shadow_bias = 0.04
	gunes.shadow_normal_bias = 1.6
	gunes.shadow_opacity = 1.0
	match g:
		1:
			gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			gunes.directional_shadow_max_distance = 22.0
		2:
			gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			gunes.directional_shadow_max_distance = 45.0
			gunes.directional_shadow_split_1 = 0.30
		_:
			gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			gunes.directional_shadow_max_distance = 70.0
			gunes.directional_shadow_split_1 = 0.12
			gunes.directional_shadow_split_2 = 0.30
			gunes.directional_shadow_split_3 = 0.62


# --- MSAA: 0 kapali, 1 = 2x, 2 = 4x ---
static func msaa_modu(msaa: int) -> Viewport.MSAA:
	match clampi(msaa, 0, 2):
		1:
			return Viewport.MSAA_2X
		2:
			return Viewport.MSAA_4X
	return Viewport.MSAA_DISABLED


# --- Goruntu boyutu: retro ise kucuk ekran, degilse ekran x olcek ---
static func boyut_hesapla(ekran: Vector2, retro: bool, olcek: float) -> Vector2i:
	if retro:
		return Vector2i(320, 180)
	var oran := clampf(olcek, 0.4, 1.0)
	var g: int = maxi(320, int(round(ekran.x * oran)))
	var y: int = maxi(180, int(round(ekran.y * oran)))
	return Vector2i(g, y)
