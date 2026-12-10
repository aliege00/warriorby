extends RefCounted
class_name Dokular
# ============================================================
# FAZ 3: Dokular ve PBR malzemeler.
#
# assets/dokular/ icinde ambientCG'den indirilmis gercek PBR
# dokulari var (renk, normal, puruzluluk, AO). Dosya bulunamazsa
# ayni islevi goren prosedurel (NoiseTexture2D) doku uretilir.
#
# Butun malzemeler triplanar kaplanir; boylece kutu, duvar ve
# kayalar her yonden dogru gorunur.
#
# Kaynak ve lisans: assets/KAYNAKLAR.md
# ============================================================

const DOKU_BOYU := 256          # prosedurel yedek dokunun boyu
const BUMP_GUCU := 6.0

static var _onbellek: Dictionary = {}


# ============================================================
# GERCEK DOKULAR (assets/dokular/*.jpg)
# ============================================================
# ad: "cim", "tas", "ahsap", ...  olcek: dokunun dunya boyu
# renk: istege bagli renk carpani (kumas/zirh icin)
static func _pbr(ad: String, dosya: String, olcek: float, metalik: float,
		puruzluluk: float, renk: Color = Color.WHITE) -> StandardMaterial3D:
	var anahtar := "%s_%d_%d_%d_%d" % [ad, int(renk.r * 9), int(renk.g * 9),
		int(renk.b * 9), int(olcek * 100)]
	if _onbellek.has(anahtar):
		return _onbellek[anahtar] as StandardMaterial3D

	var malzeme := StandardMaterial3D.new()
	var renk_yolu := "res://assets/dokular/%s_renk.jpg" % dosya
	if ResourceLoader.exists(renk_yolu):
		malzeme.albedo_texture = load(renk_yolu)
		malzeme.albedo_color = renk
		var normal_yolu := "res://assets/dokular/%s_normal.jpg" % dosya
		if ResourceLoader.exists(normal_yolu):
			malzeme.normal_enabled = true
			malzeme.normal_texture = load(normal_yolu)
			malzeme.normal_scale = 0.8
		var puruz_yolu := "res://assets/dokular/%s_puruz.jpg" % dosya
		if ResourceLoader.exists(puruz_yolu):
			malzeme.roughness_texture = load(puruz_yolu)
			malzeme.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		var ao_yolu := "res://assets/dokular/%s_ao.jpg" % dosya
		if ResourceLoader.exists(ao_yolu):
			malzeme.ao_enabled = true
			malzeme.ao_texture = load(ao_yolu)
			malzeme.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	else:
		# Yedek: prosedurel doku.
		malzeme.albedo_texture = _gurultu(ad + "_a", renk.darkened(0.25),
			renk.lightened(0.2), false, 3)
		malzeme.normal_enabled = true
		malzeme.normal_texture = _gurultu(ad + "_n", Color.BLACK, Color.WHITE,
			true, 3)
		malzeme.roughness_texture = _gurultu(ad + "_r", Color(0.4, 0.4, 0.4),
			Color.WHITE, false, 9)

	malzeme.metallic = metalik
	malzeme.roughness = puruzluluk

	# Triplanar: UV gerekmez, dokuyu dunya uzayinda kaplar.
	malzeme.uv1_triplanar = true
	malzeme.uv1_world_triplanar = true
	malzeme.uv1_scale = Vector3(olcek, olcek, olcek)

	_onbellek[anahtar] = malzeme
	return malzeme


# --- Prosedurel yedek doku ---
static func _gurultu(ad: String, renk_a: Color, renk_b: Color, normal: bool,
		tohum: int) -> NoiseTexture2D:
	var anahtar := ad + ("_n" if normal else "_a")
	if _onbellek.has(anahtar):
		return _onbellek[anahtar] as NoiseTexture2D

	var gurultu := FastNoiseLite.new()
	gurultu.seed = tohum
	gurultu.frequency = 0.9
	gurultu.fractal_type = FastNoiseLite.FRACTAL_FBM
	gurultu.fractal_octaves = 4
	gurultu.fractal_gain = 0.55

	var doku := NoiseTexture2D.new()
	doku.width = DOKU_BOYU
	doku.height = DOKU_BOYU
	doku.seamless = true
	doku.generate_mipmaps = true
	doku.noise = gurultu
	if normal:
		doku.as_normal_map = true
		doku.bump_strength = BUMP_GUCU
	else:
		var renk_gecisi := Gradient.new()
		renk_gecisi.set_color(0, renk_a)
		renk_gecisi.set_color(1, renk_b)
		doku.color_ramp = renk_gecisi
	_onbellek[anahtar] = doku
	return doku


# ============================================================
# HAZIR MALZEMELER
# ============================================================
static func tas(koyu: bool = false) -> StandardMaterial3D:
	if koyu:
		return _pbr("tas_koyu", "tas", 0.35, 0.0, 0.9, Color(0.62, 0.62, 0.66))
	return _pbr("tas", "tas", 0.3, 0.0, 0.85)


static func cim() -> StandardMaterial3D:
	return _pbr("cim", "cim", 0.18, 0.0, 0.95)


static func toprak() -> StandardMaterial3D:
	return _pbr("toprak", "toprak", 0.25, 0.0, 1.0)


static func ahsap() -> StandardMaterial3D:
	return _pbr("ahsap", "ahsap", 0.4, 0.0, 0.8)


static func deri() -> StandardMaterial3D:
	return _pbr("deri", "deri", 0.5, 0.0, 0.75)


static func kumas(renk: Color) -> StandardMaterial3D:
	var ad := "kumas_%d_%d_%d" % [
		int(renk.r * 255.0), int(renk.g * 255.0), int(renk.b * 255.0)]
	var acik := renk.lightened(0.35)
	# Gercek kumas dokusu varsa onu kullan, yoksa prosedurel.
	return _pbr(ad, "kumas", 0.75, 0.0, 0.9, acik)


static func zirh(renk: Color = Color(0.55, 0.57, 0.63)) -> StandardMaterial3D:
	var ad := "zirh_%d_%d_%d" % [
		int(renk.r * 255.0), int(renk.g * 255.0), int(renk.b * 255.0)]
	return _pbr(ad, "metal", 0.9, 0.75, 0.35, renk)


static func metal() -> StandardMaterial3D:
	return _pbr("metal", "metal", 1.1, 0.85, 0.3)


# --- Testler icin ---
static func malzeme_sayisi() -> int:
	return _onbellek.size()
