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
#   - Glow (surum desteklerse; yuksek on ayarda acilir)
#
# KULLANILMAZ: SSAO, SSR, SDFGI, hacimsel sis (Compatibility'de yok).
# ============================================================

# On ayar: 0 = dusuk, 1 = orta, 2 = yuksek
const ON_AYAR_SAYISI := 3


# --- Ortam (gokyuzu, ton, sis, glow) ---
static func ortam_ayarla(ortam: Environment, onayar: int) -> void:
	if ortam == null:
		return
	var o: int = clampi(onayar, 0, 2)

	# 1) Tonemap: dusuk/orta filmic, yuksek ACES.
	ortam.tonemap_mode = (Environment.TONE_MAPPER_ACES if o == 2
		else Environment.TONE_MAPPER_FILMIC)
	ortam.tonemap_exposure = 1.0
	ortam.tonemap_white = 6.0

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
			mat.sky_top_color = Color(0.30, 0.48, 0.78)
			mat.sky_horizon_color = Color(0.76, 0.80, 0.76)
			mat.ground_bottom_color = Color(0.22, 0.24, 0.20)
			mat.ground_horizon_color = Color(0.62, 0.64, 0.58)
			mat.sun_angle_max = 16.0
			mat.sun_curve = 0.12
			mat.sky_energy_multiplier = [0.8, 1.0, 1.15][o]

	# 4) Derinlik sisi (volumetrik DEGIL; Compatibility destekler)
	ortam.fog_enabled = true
	ortam.fog_light_color = Color(0.68, 0.74, 0.80)
	ortam.fog_light_energy = 0.8
	ortam.fog_density = [0.0060, 0.0035, 0.0022][o]
	ortam.fog_aerial_perspective = 0.25
	ortam.fog_sky_affect = 0.35

	# 5) Glow yalnizca yuksek on ayarda. Desteklenmiyorsa zararsizdir.
	ortam.glow_enabled = (o == 2)
	ortam.glow_intensity = 0.45
	ortam.glow_strength = 0.9
	ortam.glow_bloom = 0.06
	ortam.glow_hdr_threshold = 1.05
	ortam.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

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

	gunes.light_color = Color(1.0, 0.96, 0.88)
	gunes.light_energy = [1.15, 1.25, 1.35][o]
	gunes.light_specular = 1.0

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
