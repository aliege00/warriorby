extends Node
# ============================================================
# FAZ F: GÜN-GECE DÖNGÜSÜ VE HAVA
#
#   - Bir oyun günü 5 dakika sürer (GUN_SURESI = 300 s).
#   - Oyun akşam başlar (SAAT_BASLANGIC = 17.6).
#   - Prolog sırasında zaman hızlı akar (PROLOG_CARPANI).
#   - Hava ara ara değişir: güneşli, bulutlu, yağmurlu, sisli.
#   - Güneş, gökyüzü, ortam ışığı ve sis bu ayarlardan sürülür.
#
# Bütün sayılar buradaki sabitlerden değişir.
# ============================================================

signal hava_degisti(yeni_hava: String)

const GUN_SURESI := 300.0             # tam bir gün kaç saniye
const SAAT_BASLANGIC := 17.6          # oyun akşam başlar
const PROLOG_CARPANI := 3.0           # prologda zaman kaç kat hızlı
const HAVA_ARALIGI := Vector2(70.0, 160.0)   # iki hava arası saniye
const HAVA_DURUMLARI := ["güneşli", "bulutlu", "yağmurlu", "sisli"]

# Hava durumunun ışığa ve sise etkisi (sıra HAVA_DURUMLARI ile aynı).
const HAVA_ISIK := [1.0, 0.78, 0.58, 0.62]
# FAZ OPT: sis yoğunluğu. Değerler görüş mesafesine göre seçildi:
# 140 m'de nesneler sise karışır, kesik kenar görünmez.
const HAVA_SIS := [0.0032, 0.0042, 0.0056, 0.0110]

const GECE_GUNES := Color(0.52, 0.60, 0.78)
const GUNDUZ_GUNES := Color(1.0, 0.94, 0.84)
const GUNBATIMI_GUNES := Color(0.95, 0.66, 0.42)

const GUNDUZ_GOK := Color(0.28, 0.36, 0.48)
const GECE_GOK := Color(0.04, 0.05, 0.09)
const GUNDUZ_UFUK := Color(0.62, 0.64, 0.60)
const GECE_UFUK := Color(0.07, 0.08, 0.11)
const GUNDUZ_ZEMIN := Color(0.44, 0.44, 0.38)
const GECE_ZEMIN := Color(0.05, 0.06, 0.07)

var zaman := 0.0                      # günün oranı: 0.0 - 1.0
# Grafik ön ayarı (0 düşük, 1 orta, 2 yüksek). Işık tabanını seçer.
# main.gd _grafik_uygula() içinde yazılır.
var onayar := 1
var prolog := true                    # prolog zaman çarpanı açık mı?
var hava := "güneşli"
var ortam: Environment = null
var gunes: DirectionalLight3D = null

var _hava_sayac := 0.0
var _hava_indeks := 0
# FAZ OPT: sis yumuşak akar. Hava değişince sıçrama olmaz.
var _sis_akim := 0.0
const SIS_YUMUSAMA := 2.5


# --- Döngüyü başlat: ortam ve güneş düğümlerini bağla ---
func baslat(yeni_ortam: Environment, yeni_gunes: DirectionalLight3D,
		baslangic_saat: float = SAAT_BASLANGIC) -> void:
	ortam = yeni_ortam
	gunes = yeni_gunes
	zaman = fposmod(baslangic_saat / 24.0, 1.0)
	_hava_sayac = randf_range(HAVA_ARALIGI.x, HAVA_ARALIGI.y)
	_uygula()


# --- Her karede zamanı ilerlet ---
func guncelle(delta: float) -> void:
	var carpan := PROLOG_CARPANI if prolog else 1.0
	zaman = fposmod(zaman + delta * carpan / GUN_SURESI, 1.0)

	# Hava kendi kendine değişir.
	_hava_sayac -= delta
	if _hava_sayac <= 0.0:
		_hava_sayac = randf_range(HAVA_ARALIGI.x, HAVA_ARALIGI.y)
		var yeni := _hava_indeks
		if HAVA_DURUMLARI.size() > 1:
			while yeni == _hava_indeks:
				yeni = randi() % HAVA_DURUMLARI.size()
		_hava_indeks = clampi(yeni, 0, HAVA_DURUMLARI.size() - 1)
		hava = HAVA_DURUMLARI[_hava_indeks]
		hava_degisti.emit(hava)

	_uygula(delta)


# --- Havayı hemen değiştir (test ve hikâye için) ---
func hava_degistir(yeni_hava: String) -> void:
	var indeks := HAVA_DURUMLARI.find(yeni_hava)
	if indeks < 0:
		return
	_hava_indeks = indeks
	hava = yeni_hava
	_uygula()
	hava_degisti.emit(hava)


# --- Grafik ön ayarı: ışık tabanları değişir (menüden) ---
func onayar_ayarla(yeni_onayar: int) -> void:
	onayar = clampi(yeni_onayar, 0, 2)
	_uygula()


# --- Saati elle ayarla (kayıt yükleme için) ---
func saat_ayarla(yeni_saat: float) -> void:
	zaman = fposmod(yeni_saat / 24.0, 1.0)
	_uygula()


# --- Prolog bitti: zaman normal hızda aksın ---
func prolog_bitir() -> void:
	prolog = false


# --- Saat: 0.0 - 24.0 ---
func saat() -> float:
	return zaman * 24.0


# --- "18:24 · Akşam" metni ---
func saat_metni() -> String:
	var toplam_dakika := int(round(saat() * 60.0)) % (24 * 60)
	var s := int(toplam_dakika / 60)
	var d := toplam_dakika % 60
	var dilim := "Gece"
	if s >= 5 and s < 11:
		dilim = "Sabah"
	elif s >= 11 and s < 17:
		dilim = "Gündüz"
	elif s >= 17 and s < 21:
		dilim = "Akşam"
	return "%02d:%02d · %s" % [s, d, dilim]


# --- Güneş ufkun altında mı? ---
func gece_mi() -> bool:
	return sin((zaman - 0.25) * TAU) < -0.04


# --- Güneş yüksekliği: -1 (gece) ... +1 (öğlen) ---
func yukseklik() -> float:
	return sin((zaman - 0.25) * TAU)


# --- Işık ve gökyüzünü ayarla ---
# gecen: son çağrıdan bu yana geçen süre. 0 ise değerler hemen yazılır.
func _uygula(gecen: float = 0.0) -> void:
	var y := yukseklik()
	var gunduz := clampf(y * 1.3 + 0.38, 0.0, 1.0)
	var isik_carpani := float(HAVA_ISIK[clampi(_hava_indeks, 0, HAVA_ISIK.size() - 1)])
	var sis := float(HAVA_SIS[clampi(_hava_indeks, 0, HAVA_SIS.size() - 1)])
	# FAZ OPT: ön ayarın ışık tabanı. Gün-gece ve hava bunun altına inmez.
	var taban: Dictionary = GrafikAyarlari.isik_tabani(onayar)
	isik_carpani = maxf(isik_carpani, float(taban["hava"]))

	if gunes != null:
		if y >= -0.02:
			gunes.rotation_degrees = Vector3(
				-lerpf(12.0, 78.0, clampf(y, 0.0, 1.0)),
				25.0 + zaman * 360.0, 0.0)
			gunes.light_energy = maxf(float(taban["gunes"]),
				lerpf(0.05, 0.86, clampf(y * 1.5, 0.0, 1.0)) * isik_carpani)
			# Gün batımında ışık turuncuya döner.
			gunes.light_color = GUNDUZ_GUNES.lerp(GUNBATIMI_GUNES,
				1.0 - clampf(y * 3.0, 0.0, 1.0))
		else:
			# Gece: ay ışığı gibi zayıf, mavi ışık.
			gunes.rotation_degrees = Vector3(-58.0, 25.0 + zaman * 360.0, 0.0)
			gunes.light_energy = maxf(float(taban["gunes_gece"]),
				0.45 * isik_carpani)
			gunes.light_color = GECE_GUNES

	if ortam != null:
		# Gece taban, gunduz daha aydinlik ortam. Gunesli gunde ortam
		# yukselir; boylece isik gune gore gercekten degisir.
		ortam.ambient_light_energy = maxf(float(taban["ortam"]),
			lerpf(0.30, 0.48, gunduz) * isik_carpani)
		# Gece sisi nesneleri karartıp içi boş göstermesin: ön ayar
		# rengi açık sise doğru iter.
		ortam.fog_light_color = GUNDUZ_UFUK.lerp(GECE_UFUK,
			1.0 - gunduz).lerp(GUNDUZ_UFUK, float(taban["sis_karisim"]))
		ortam.fog_light_energy = maxf(float(taban["sis_isik"]),
			lerpf(0.32, 0.7, gunduz))
		# On ayarin sis ust siniri. Sisli havada bile bu deger asilmaz.
		var sis_hedef := minf(float(taban["sis_ust"]),
			sis * lerpf(1.15, 1.0, gunduz))
		# FAZ OPT: sis yumusak akar; hava degisince sıçrama olmaz.
		if gecen > 0.0:
			_sis_akim = lerpf(_sis_akim, sis_hedef,
				minf(1.0, gecen * SIS_YUMUSAMA))
		else:
			_sis_akim = sis_hedef
		ortam.fog_density = minf(float(taban["sis_ust"]), _sis_akim)
		ortam.fog_sky_affect = lerpf(0.7, 0.45, gunduz)

		var gokyuzu := ortam.sky
		if gokyuzu != null:
			var mat := gokyuzu.sky_material as ProceduralSkyMaterial
			if mat != null:
				mat.sky_top_color = GECE_GOK.lerp(GUNDUZ_GOK, gunduz)
				mat.sky_horizon_color = GECE_UFUK.lerp(GUNDUZ_UFUK, gunduz)
				mat.ground_horizon_color = GECE_ZEMIN.lerp(GUNDUZ_ZEMIN, gunduz)
				mat.ground_bottom_color = GECE_ZEMIN.darkened(0.4).lerp(
					GUNDUZ_ZEMIN.darkened(0.35), gunduz)
				mat.sky_energy_multiplier = maxf(float(taban["gok"]),
					lerpf(0.55, 0.62, gunduz) * isik_carpani)
