extends Control
# ============================================================
# FAZ H: DEMİRCİ ÖRSÜ (RİTİM OYUNU)
#
# İşaretçi çubukta sağa sola gider. Oyuncu "VUR" düğmesine
# tam ortada basmalıdır. Zamanlama iyiyse ürün kaliteli olur,
# para ve beceri kazanılır; kötüyse ücret düşer.
#
# Ücret ve beceri Ekonomi sınıfındadır. Oyun yalnızca zamanlama
# ölçer ve sonucu bildirir.
# ============================================================

signal kapandi()

const EKONOMI := preload("res://scripts/ekonomi/ekonomi.gd")

const GENISLIK := 620.0
const YUKSEKLIK := 320.0
const CUBUK_GENISLIK := 520.0
const CUBUK_YUKSEKLIK := 42.0
const TAM_ORTA := 0.09             # mükemmel vuruş penceresi (oran)
const IYI_ARALIK := 0.22
const HIZ := 0.85                  # işaretçi turu / saniye

var ekonomi = null
var saat := 12.0

var _konum := 0.0
var _yon := 1.0
var _bekleme := 0.0
var _aktif := false
var _isaret: ColorRect
var _sonuc: Label
var _sayac: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_olustur()


func _stil(renk: Color) -> StyleBoxFlat:
	var kutu := StyleBoxFlat.new()
	kutu.bg_color = renk
	kutu.border_color = Color(0.55, 0.48, 0.36)
	kutu.set_border_width_all(2)
	kutu.set_corner_radius_all(6)
	return kutu


func _olustur() -> void:
	var kutu := Panel.new()
	kutu.custom_minimum_size = Vector2(GENISLIK, YUKSEKLIK)
	kutu.size = Vector2(GENISLIK, YUKSEKLIK)
	kutu.set_anchors_preset(Control.PRESET_CENTER)
	kutu.position = -Vector2(GENISLIK, YUKSEKLIK) * 0.5
	kutu.add_theme_stylebox_override("panel", _stil(Color(0.10, 0.09, 0.08)))
	add_child(kutu)

	var baslik := Label.new()
	baslik.text = "DEMİRCİ ÖRSÜ"
	baslik.position = Vector2(24.0, 12.0)
	baslik.add_theme_font_size_override("font_size", 24)
	baslik.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	kutu.add_child(baslik)

	_sayac = Label.new()
	_sayac.position = Vector2(24.0, 46.0)
	_sayac.add_theme_font_size_override("font_size", 16)
	_sayac.add_theme_color_override("font_color", Color(0.78, 0.72, 0.60))
	kutu.add_child(_sayac)

	# Çubuk ve orta pencere.
	var cubuk := ColorRect.new()
	cubuk.color = Color(0.20, 0.18, 0.15)
	cubuk.position = Vector2(50.0, 110.0)
	cubuk.size = Vector2(CUBUK_GENISLIK, CUBUK_YUKSEKLIK)
	kutu.add_child(cubuk)

	var orta := ColorRect.new()
	orta.color = Color(0.30, 0.42, 0.24)
	orta.position = Vector2(50.0 + CUBUK_GENISLIK * (0.5 - TAM_ORTA), 106.0)
	orta.size = Vector2(CUBUK_GENISLIK * TAM_ORTA * 2.0, CUBUK_YUKSEKLIK + 8.0)
	kutu.add_child(orta)

	_isaret = ColorRect.new()
	_isaret.color = Color(0.92, 0.78, 0.35)
	_isaret.size = Vector2(10.0, CUBUK_YUKSEKLIK + 16.0)
	_isaret.position = Vector2(50.0, 103.0)
	kutu.add_child(_isaret)

	_sonuc = Label.new()
	_sonuc.position = Vector2(24.0, 168.0)
	_sonuc.add_theme_font_size_override("font_size", 18)
	_sonuc.add_theme_color_override("font_color", Color(0.86, 0.76, 0.52))
	kutu.add_child(_sonuc)

	var vur := Button.new()
	vur.text = "VUR"
	vur.position = Vector2(GENISLIK * 0.5 - 80.0, 214.0)
	vur.size = Vector2(160.0, 56.0)
	vur.add_theme_font_size_override("font_size", 24)
	vur.add_theme_stylebox_override("normal", _stil(Color(0.28, 0.24, 0.18)))
	vur.add_theme_stylebox_override("pressed", _stil(Color(0.18, 0.16, 0.13)))
	vur.pressed.connect(vur_basildi)
	kutu.add_child(vur)

	var kapat := Button.new()
	kapat.text = "KAPAT"
	kapat.position = Vector2(GENISLIK - 110.0, 12.0)
	kapat.size = Vector2(90.0, 34.0)
	kapat.add_theme_font_size_override("font_size", 16)
	kapat.add_theme_stylebox_override("normal", _stil(Color(0.22, 0.20, 0.17)))
	kapat.pressed.connect(kapat_basildi)
	kutu.add_child(kapat)


func ac(yeni_ekonomi, yeni_saat: float) -> void:
	ekonomi = yeni_ekonomi
	saat = yeni_saat
	visible = true
	_aktif = ekonomi != null and ekonomi.mesai_mi(saat)
	_konum = 0.0
	_yon = 1.0
	_bekleme = 0.0
	_isaret.position.x = 50.0
	_sonuc.text = "İşaretçi yeşil alandayken VUR." if _aktif \
		else "Demirci kapalı. Mesai 09:00 - 17:00."
	_sayac.text = "Beceri: %d   Kalan günlük kazanç: %d gümüş" % [
		ekonomi.beceri_seviyesi("demirci") if _aktif else 1,
		int(ekonomi.kalan_kazanc()) if _aktif else 0]


func kapat_basildi() -> void:
	visible = false
	kapandi.emit()


func _process(delta: float) -> void:
	if not visible or not _aktif:
		return
	if _bekleme > 0.0:
		_bekleme -= delta
		return
	_konum += _yon * HIZ * delta
	if _konum >= 1.0:
		_konum = 1.0
		_yon = -1.0
	elif _konum <= 0.0:
		_konum = 0.0
		_yon = 1.0
	_isaret.position.x = 50.0 + _konum * (CUBUK_GENISLIK - _isaret.size.x)


func vur_basildi() -> void:
	if not visible or not _aktif or ekonomi == null:
		return
	var uzaklik := absf(_konum - 0.5)
	if uzaklik <= TAM_ORTA:
		var kazanc: int = int(ekonomi.is_odulu("demirci", saat))
		_sonuc.text = "MÜKEMMEL! Ürün kaliteli. +%d gümüş" % kazanc
		_bekleme = 0.6
	elif uzaklik <= IYI_ARALIK:
		var kazanc2: int = int(ekonomi.is_odulu("demirci", saat, 0.6))
		_sonuc.text = "İYİ. +%d gümüş" % kazanc2
		_bekleme = 0.4
	else:
		ekonomi.hata_yap("demirci")
		_sonuc.text = "KÖTÜ. Demir yamuldu, ücret düştü."
		_bekleme = 0.4
	# Kalan kazanç ve beceriyi tazele.
	_sayac.text = "Beceri: %d   Kalan günlük kazanç: %d gümüş" % [
		ekonomi.beceri_seviyesi("demirci"), int(ekonomi.kalan_kazanc())]
