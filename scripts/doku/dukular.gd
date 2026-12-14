extends RefCounted
class_name Dokular
# ============================================================
# FAZ E: PS1 DOKULARI VE MALZEMELERI
#
# Butun dunya malzemeleri tek bir shader kullanir (ps1_dunya):
#   - Dokular 128 piksele indirilir, nearest filtre ile keskin kalir.
#   - Normal/AO haritalari kapatildi; PS1 doneminde yoktu.
#   - Triplanar kaplama: kutu, duvar ve kaya her yonden dogru.
#   - Her yuzey blogunda hafif ton farki (el boyamasi hissi).
#   - Kokse titremesi ve afin doku Ayarlar'dan acilir.
#
# Renkler scripts/ui/palet.gd icindeki tek paletten gelir.
# ============================================================

const PS1_SHADER := preload("res://shaders/ps1_dunya.gdshader")
const KARAKTER_SHADER := preload("res://shaders/karakter.gdshader")
const PS1_DOKU_BOYU := 128       # dokular bu boyuta indirilir
const RENK_SEVIYESI := 3         # 3 x 3 x 3 = 27 renk (el boyama)
const DOKU_BOYU := 64            # yedek prosedurel dokunun boyu

static var _onbellek: Dictionary = {}
static var _malzemeler: Array = []
static var _snap := 0.0
static var _afin := 0.0


# ============================================================
# DOKU YUKLEME
# ============================================================
# 512 px kaynak dokuyu 128 px'e indirir ve mipmap uretir.
# Dosya yoksa prosedurel yedek doku uretilir.
# FAZ G DUZELTME: dosyalar "ahsap_renk.jpg" gibi biter. Eski kod
# "ahsap.jpg" aradigi icin hicbir gercek doku yuklenmiyordu ve butun
# dunya gri gurultuye dusuyordu. Artik once "_renk" eki denenir.
static func doku_yolu(dosya: String) -> String:
	for ek in ["_renk.jpg", ".jpg"]:
		var aday := "res://assets/dokular/%s%s" % [dosya, ek]
		if ResourceLoader.exists(aday):
			return aday
	return ""


static func _doku_yukle(dosya: String) -> Texture2D:
	var anahtar := "doku_" + dosya
	if _onbellek.has(anahtar):
		return _onbellek[anahtar] as Texture2D
	var yol := doku_yolu(dosya)
	var sonuc: Texture2D = null
	if yol != "":
		var kaynak := load(yol)
		if kaynak is Texture2D:
			var resim: Image = (kaynak as Texture2D).get_image()
			if resim != null:
				if resim.is_compressed():
					resim.decompress()
				resim.resize(PS1_DOKU_BOYU, PS1_DOKU_BOYU,
					Image.INTERPOLATE_BILINEAR)
				_el_boyama(resim)
				resim.generate_mipmaps()
				sonuc = ImageTexture.create_from_image(resim)
			else:
				sonuc = kaynak
	if sonuc == null:
		sonuc = _gurultu(dosya, Palet.renk("tas").darkened(0.2),
			Palet.renk("tas").lightened(0.1), 3)
	_onbellek[anahtar] = sonuc
	return sonuc


# --- FAZ N: dokuyu 16-32 renkli el boyama hissine indir ---
# Her kanal 3 seviyeye iner (27 renk). 4x4 Bayer esigi ile
# bantlanma yumusatilir. Nearest filtre keskin pikselleri korur.
static func _el_boyama(resim: Image) -> void:
	var bayer := [0.0, 0.5, 0.125, 0.625, 0.75, 0.25, 0.875, 0.375,
		0.1875, 0.6875, 0.0625, 0.5625, 0.9375, 0.4375, 0.8125, 0.3125]
	var seviye := float(RENK_SEVIYESI - 1)
	for y in resim.get_height():
		for x in resim.get_width():
			var renk := resim.get_pixel(x, y)
			var esik := float(bayer[(y % 4) * 4 + (x % 4)]) / seviye
			renk.r = floor(clampf(renk.r + esik * 0.5, 0.0, 1.0) * seviye + 0.5) / seviye
			renk.g = floor(clampf(renk.g + esik * 0.5, 0.0, 1.0) * seviye + 0.5) / seviye
			renk.b = floor(clampf(renk.b + esik * 0.5, 0.0, 1.0) * seviye + 0.5) / seviye
			resim.set_pixel(x, y, renk)


static func _gurultu(ad: String, renk_a: Color, renk_b: Color,
		tohum: int) -> Texture2D:
	var anahtar := "gurultu_%s_%d" % [ad, tohum]
	if _onbellek.has(anahtar):
		return _onbellek[anahtar] as Texture2D
	var gurultu := FastNoiseLite.new()
	gurultu.seed = tohum
	gurultu.frequency = 0.16
	gurultu.fractal_type = FastNoiseLite.FRACTAL_FBM
	gurultu.fractal_octaves = 3
	var resim := Image.create(PS1_DOKU_BOYU, PS1_DOKU_BOYU, false, Image.FORMAT_RGB8)
	for y in PS1_DOKU_BOYU:
		for x in PS1_DOKU_BOYU:
			var n := (gurultu.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			resim.set_pixel(x, y, renk_a.lerp(renk_b, n))
	var doku := ImageTexture.create_from_image(resim)
	_onbellek[anahtar] = doku
	return doku


# ============================================================
# MALZEME URETIMI
# ============================================================
static func _ps1(ad: String, dosya: String, olcek: float, ton: Color,
		puruzluluk: float = 0.95) -> ShaderMaterial:
	var anahtar := "%s_%d_%d_%d_%d" % [ad,
		int(ton.r * 255.0), int(ton.g * 255.0), int(ton.b * 255.0),
		int(olcek * 100.0)]
	if _onbellek.has(anahtar):
		return _onbellek[anahtar] as ShaderMaterial

	var malzeme := ShaderMaterial.new()
	malzeme.shader = PS1_SHADER
	malzeme.set_shader_parameter("doku", _doku_yukle(dosya))
	malzeme.set_shader_parameter("doku_olcek", 1.0 / maxf(olcek, 0.01))
	malzeme.set_shader_parameter("renk", ton)
	malzeme.set_shader_parameter("puruzluluk", puruzluluk)
	malzeme.set_shader_parameter("snap", _snap)
	malzeme.set_shader_parameter("afin", _afin)
	_onbellek[anahtar] = malzeme
	_malzemeler.append(malzeme)
	return malzeme


# --- Kokse titremesi ve afin doku anahtarlari (Ayarlar) ---
static func ps1_ayarla(snap: bool, afin: bool) -> void:
	_snap = 1.0 if snap else 0.0
	_afin = 1.0 if afin else 0.0
	for m in _malzemeler:
		if m != null and is_instance_valid(m):
			m.set_shader_parameter("snap", _snap)
			m.set_shader_parameter("afin", _afin)


# ============================================================
# HAZIR MALZEMELER
# ============================================================
static func tas(koyu: bool = false) -> ShaderMaterial:
	var ton: Color = Palet.renk("tas_koyu") if koyu else Palet.renk("tas")
	return _ps1("tas", "tas", 0.32, ton, 0.95)


static func cim() -> ShaderMaterial:
	return _ps1("cim", "cim", 0.22, Palet.renk("yosun"), 1.0)


static func toprak() -> ShaderMaterial:
	return _ps1("toprak", "toprak", 0.3, Palet.renk("toprak_acik"), 1.0)


static func ahsap() -> ShaderMaterial:
	return _ps1("ahsap", "ahsap", 0.45, Palet.renk("ahsap"), 0.92)


static func deri() -> ShaderMaterial:
	return _ps1("deri", "deri", 0.5, Palet.renk("deri"), 0.9)


static func kumas(renk: Color) -> ShaderMaterial:
	var ton := renk
	ton.s = minf(ton.s, 0.42)
	ton = ton.lightened(0.08)
	var ad := "kumas_%d_%d_%d" % [
		int(ton.r * 255.0), int(ton.g * 255.0), int(ton.b * 255.0)]
	return _ps1(ad, "kumas", 0.75, ton, 0.96)


static func zirh(renk: Color = Color(0.55, 0.57, 0.63)) -> ShaderMaterial:
	var ton := renk
	ton.s = minf(ton.s, 0.3)
	var ad := "zirh_%d_%d_%d" % [
		int(ton.r * 255.0), int(ton.g * 255.0), int(ton.b * 255.0)]
	return _ps1(ad, "metal", 0.9, ton, 0.55)


static func metal() -> ShaderMaterial:
	return _ps1("metal", "metal", 1.1, Palet.renk("tas_koyu"), 0.55)


# --- FAZ N: tek skinned karakter mesh'i icin ortak malzeme ---
# Ten, kumas, zirh ve sac rengi vertex renginde gelir; doku ortaktir.
static func karakter() -> ShaderMaterial:
	var anahtar := "karakter_ortak"
	if _onbellek.has(anahtar):
		return _onbellek[anahtar] as ShaderMaterial
	var malzeme := ShaderMaterial.new()
	malzeme.shader = KARAKTER_SHADER
	malzeme.set_shader_parameter("doku", _doku_yukle("kumas"))
	malzeme.set_shader_parameter("uv_olcek", Vector2(1.6, 1.6))
	malzeme.set_shader_parameter("puruzluluk", 0.92)
	_onbellek[anahtar] = malzeme
	_malzemeler.append(malzeme)
	return malzeme


# --- Ek dokular: hepsi palet tonlarıyla uyumlu ---
static func kiremit() -> ShaderMaterial:
	return _ps1("kiremit", "tas", 0.28, Palet.renk("kiremit"), 0.9)


static func kerpic() -> ShaderMaterial:
	return _ps1("kerpic", "toprak", 0.34, Palet.renk("kerpic"), 0.96)


static func cobble() -> ShaderMaterial:
	return _ps1("cobble", "tas", 0.18, Palet.renk("cobble"), 0.9)


static func plaster() -> ShaderMaterial:
	return _ps1("plaster", "toprak", 0.4, Palet.renk("plaster"), 0.98)


static func bark() -> ShaderMaterial:
	return _ps1("bark", "ahsap", 0.3, Palet.renk("kabuk"), 0.95)


static func stone_light() -> ShaderMaterial:
	return _ps1("stone_light", "tas", 0.32, Palet.renk("tas_acik"), 0.95)


static func wood_dark() -> ShaderMaterial:
	return _ps1("wood_dark", "ahsap", 0.45, Palet.renk("ahsap_koyu"), 0.92)


# --- Çeşitlilik: aynı dokunun farklı tonu (her ev biraz farklı) ---
static func tas_renk(renk: Color) -> ShaderMaterial:
	var ton := renk
	ton.s = minf(ton.s, 0.4)
	return _ps1("tas_ozel_%d" % int(ton.r * 255.0 + ton.g * 127.0 + ton.b * 31.0),
		"tas", 0.32, ton, 0.95)


static func ahsap_renk(renk: Color) -> ShaderMaterial:
	var ton := renk
	ton.s = minf(ton.s, 0.4)
	return _ps1("ahsap_ozel_%d" % int(ton.r * 255.0 + ton.g * 127.0 + ton.b * 31.0),
		"ahsap", 0.45, ton, 0.92)


# --- Testler icin ---
static func malzeme_sayisi() -> int:
	return _malzemeler.size()


static func docku_boyu() -> int:
	return PS1_DOKU_BOYU
