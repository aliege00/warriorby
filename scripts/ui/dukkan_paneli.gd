extends Control
# ============================================================
# FAZ H: DÜKKÂN PANELİ
#
# Alış ve satış fiyat listesini gösterir. Her eşyanın yanında
# AL ve SAT düğmeleri vardır. Para ve envanter Ekonomi'de tutulur.
# Dükkân yalnızca mesai saatlerinde açıktır.
# ============================================================

signal kapandi()

const EKONOMI := preload("res://scripts/ekonomi/ekonomi.gd")

const ESYALAR := ["ekmek", "iksir", "odun", "cevher", "demir", "balta", "kazma"]
const PANEL_GENISLIK := 640.0
const PANEL_YUKSEKLIK := 470.0

var ekonomi = null
var saat := 12.0

var _para: Label
var _bilgi: Label
var _satirlar: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_olustur()


func _stil(renk: Color, kenar: Color = Color(0.55, 0.48, 0.36)) -> StyleBoxFlat:
	var kutu := StyleBoxFlat.new()
	kutu.bg_color = renk
	kutu.border_color = kenar
	kutu.set_border_width_all(2)
	kutu.set_corner_radius_all(6)
	return kutu


func _dugme(metin: String, ebeveyn: Control) -> Button:
	var dugme := Button.new()
	dugme.text = metin
	dugme.custom_minimum_size = Vector2(86.0, 34.0)
	dugme.add_theme_font_size_override("font_size", 16)
	dugme.add_theme_stylebox_override("normal", _stil(Color(0.22, 0.20, 0.17)))
	dugme.add_theme_stylebox_override("hover", _stil(Color(0.28, 0.25, 0.20)))
	dugme.add_theme_stylebox_override("pressed", _stil(Color(0.16, 0.15, 0.13)))
	ebeveyn.add_child(dugme)
	return dugme


func _olustur() -> void:
	var kutu := Panel.new()
	kutu.name = "DukkanKutusu"
	kutu.custom_minimum_size = Vector2(PANEL_GENISLIK, PANEL_YUKSEKLIK)
	kutu.size = Vector2(PANEL_GENISLIK, PANEL_YUKSEKLIK)
	kutu.set_anchors_preset(Control.PRESET_CENTER)
	kutu.position = -Vector2(PANEL_GENISLIK, PANEL_YUKSEKLIK) * 0.5
	var arka := _stil(Color(0.10, 0.09, 0.08))
	kutu.add_theme_stylebox_override("panel", arka)
	add_child(kutu)

	var baslik := Label.new()
	baslik.text = "DÜKKÂN"
	baslik.position = Vector2(24.0, 14.0)
	baslik.add_theme_font_size_override("font_size", 26)
	baslik.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	kutu.add_child(baslik)

	_para = Label.new()
	_para.position = Vector2(190.0, 20.0)
	_para.add_theme_font_size_override("font_size", 18)
	_para.add_theme_color_override("font_color", Color(0.86, 0.76, 0.52))
	kutu.add_child(_para)

	var kapat := _dugme("KAPAT", kutu)
	kapat.position = Vector2(PANEL_GENISLIK - 110.0, 12.0)
	kapat.pressed.connect(kapat_pressed)

	var liste := VBoxContainer.new()
	liste.position = Vector2(24.0, 64.0)
	liste.custom_minimum_size = Vector2(PANEL_GENISLIK - 48.0, 320.0)
	kutu.add_child(liste)

	for esya in ESYALAR:
		var satir := HBoxContainer.new()
		satir.custom_minimum_size = Vector2(PANEL_GENISLIK - 48.0, 38.0)
		liste.add_child(satir)

		var ad := Label.new()
		ad.custom_minimum_size = Vector2(120.0, 34.0)
		ad.add_theme_font_size_override("font_size", 18)
		ad.add_theme_color_override("font_color", Color(0.90, 0.87, 0.78))
		satir.add_child(ad)

		var fiyat := Label.new()
		fiyat.custom_minimum_size = Vector2(220.0, 34.0)
		fiyat.add_theme_font_size_override("font_size", 16)
		fiyat.add_theme_color_override("font_color", Color(0.70, 0.66, 0.56))
		satir.add_child(fiyat)

		var al := _dugme("AL", satir)
		al.pressed.connect(_al_basildi.bind(esya))
		var sat := _dugme("SAT", satir)
		sat.pressed.connect(_sat_basildi.bind(esya))

		_satirlar[esya] = {"ad": ad, "fiyat": fiyat, "al": al, "sat": sat}

	_bilgi = Label.new()
	_bilgi.position = Vector2(24.0, PANEL_YUKSEKLIK - 46.0)
	_bilgi.add_theme_font_size_override("font_size", 16)
	_bilgi.add_theme_color_override("font_color", Color(0.82, 0.72, 0.50))
	kutu.add_child(_bilgi)


func ac(yeni_ekonomi, yeni_saat: float) -> void:
	ekonomi = yeni_ekonomi
	saat = yeni_saat
	visible = true
	_bilgi.text = ""
	_yenile()


func kapat() -> void:
	visible = false
	kapandi.emit()


func kapat_pressed() -> void:
	kapat()


# --- Fiyatları, parayı ve envanteri tazele ---
func _yenile() -> void:
	if ekonomi == null:
		return
	_para.text = ekonomi.para_metni()
	for esya in _satirlar.keys():
		var satir: Dictionary = _satirlar[esya]
		var alim: int = int(ekonomi.fiyat(esya))
		var satis: int = int(ekonomi.fiyat(esya, true))
		var adet: int = int(ekonomi.envanter_sayisi(esya))
		satir["ad"].text = "%s  (%d)" % [
			str(EKONOMI.ESYA_ADLARI.get(esya, esya)), adet]
		satir["fiyat"].text = "Al: %d gümüş   Sat: %d gümüş" % [alim, satis]
		satir["al"].disabled = ekonomi.toplam_gumus() < alim
		satir["sat"].disabled = adet <= 0


func _al_basildi(esya: String) -> void:
	if ekonomi == null:
		return
	if not ekonomi.mesai_mi(saat):
		_bilgi.text = "Dükkân kapalı. Mesai 09:00 - 17:00."
		return
	if ekonomi.al(esya):
		_bilgi.text = "Aldın: %s" % str(EKONOMI.ESYA_ADLARI.get(esya, esya))
	else:
		_bilgi.text = "Yeterli para yok."
	_yenile()


func _sat_basildi(esya: String) -> void:
	if ekonomi == null:
		return
	if not ekonomi.mesai_mi(saat):
		_bilgi.text = "Dükkân kapalı. Mesai 09:00 - 17:00."
		return
	var kazanc: int = int(ekonomi.sat(esya))
	if kazanc > 0:
		_bilgi.text = "Sattın: %d gümüş" % kazanc
	else:
		_bilgi.text = "Satacak eşya yok."
	_yenile()
