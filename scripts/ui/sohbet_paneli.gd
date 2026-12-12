extends Control
# ============================================================
# FAZ D2: SERBEST SOHBET PANELİ
# Oyuncu ya hazır cümle seçer ya da kendi cümlesini yazar.
# Köylünün cevabı burada görünür. Analiz sürerken
# "düşünüyor" yazısı çıkar.
# Tamamen kodla kurulur; resim gerekmez.
# ============================================================

signal metin_gonderildi(metin: String)
signal hazir_secildi(kategori: String)
signal kapandi

const RENK_ALTIN := Color(0.95, 0.80, 0.35)
const RENK_YAZI := Color(0.93, 0.93, 0.96)
const RENK_SOLUK := Color(0.70, 0.72, 0.78)
const RENK_OYUNCU := Color(0.62, 0.82, 1.0)

# Hazır cümle düğmeleri: [görünen ad, kategori]
const HAZIR_SECENEKLER := [
	["Selam", "selamlasma"],
	["İltifat", "iltifat"],
	["Yardım", "yardim_teklifi"],
	["Şaka", "saka"],
	["Özür", "ozur"],
	["Flört", "flort"],
	["Veda", "veda"],
]

var _baslik: Label
var _bilgi: Label
var _kayit: RichTextLabel
var _durum: Label
var _girdi: LineEdit
var _gonder: Button
var _ad := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var perde := ColorRect.new()
	perde.color = Color(0.02, 0.02, 0.04, 0.55)
	perde.anchor_right = 1.0
	perde.anchor_bottom = 1.0
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(perde)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.03
	panel.anchor_right = 0.97
	panel.anchor_top = 0.08
	panel.anchor_bottom = 0.98
	add_child(panel)

	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.05, 0.06, 0.09, 0.96)
	stil.border_color = RENK_ALTIN
	stil.set_border_width_all(2)
	stil.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", stil)

	var kenar := MarginContainer.new()
	kenar.add_theme_constant_override("margin_left", 22)
	kenar.add_theme_constant_override("margin_right", 22)
	kenar.add_theme_constant_override("margin_top", 14)
	kenar.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(kenar)

	var sutun := VBoxContainer.new()
	sutun.add_theme_constant_override("separation", 8)
	kenar.add_child(sutun)

	# 1) Başlık satırı: ad + güven/sevgi + KAPAT.
	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", 14)
	sutun.add_child(ust)

	_baslik = Label.new()
	_baslik.add_theme_font_size_override("font_size", 26)
	_baslik.add_theme_color_override("font_color", RENK_ALTIN)
	_baslik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust.add_child(_baslik)

	_bilgi = Label.new()
	_bilgi.add_theme_font_size_override("font_size", 18)
	_bilgi.add_theme_color_override("font_color", RENK_OYUNCU)
	ust.add_child(_bilgi)

	var kapat_dugmesi := Button.new()
	kapat_dugmesi.text = "KAPAT"
	kapat_dugmesi.custom_minimum_size = Vector2(110.0, 46.0)
	kapat_dugmesi.add_theme_font_size_override("font_size", 18)
	kapat_dugmesi.focus_mode = Control.FOCUS_NONE
	kapat_dugmesi.pressed.connect(_kapat)
	ust.add_child(kapat_dugmesi)

	# 2) Konuşma kaydı.
	_kayit = RichTextLabel.new()
	_kayit.bbcode_enabled = false
	_kayit.scroll_following = true
	_kayit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_kayit.custom_minimum_size = Vector2(0.0, 190.0)
	_kayit.add_theme_font_size_override("normal_font_size", 21)
	sutun.add_child(_kayit)

	# 3) "Düşünüyor..." satırı.
	_durum = Label.new()
	_durum.text = ""
	_durum.add_theme_font_size_override("font_size", 18)
	_durum.add_theme_color_override("font_color", RENK_SOLUK)
	sutun.add_child(_durum)

	# 4) Hazır cümle düğmeleri.
	var hazir := HBoxContainer.new()
	hazir.add_theme_constant_override("separation", 6)
	sutun.add_child(hazir)
	for secenek in HAZIR_SECENEKLER:
		var dugme := Button.new()
		dugme.text = str(secenek[0])
		dugme.focus_mode = Control.FOCUS_NONE
		dugme.add_theme_font_size_override("font_size", 19)
		dugme.custom_minimum_size = Vector2(0.0, 48.0)
		dugme.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kategori := str(secenek[1])
		dugme.pressed.connect(func(): hazir_secildi.emit(kategori))
		hazir.add_child(dugme)

	# 5) Serbest yazı satırı.
	var yaz := HBoxContainer.new()
	yaz.add_theme_constant_override("separation", 8)
	sutun.add_child(yaz)

	_girdi = LineEdit.new()
	_girdi.placeholder_text = "Bir şey yaz..."
	_girdi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_girdi.custom_minimum_size = Vector2(0.0, 56.0)
	_girdi.add_theme_font_size_override("font_size", 22)
	_girdi.text_submitted.connect(_gonder_yazilan)
	yaz.add_child(_girdi)

	_gonder = Button.new()
	_gonder.text = "GÖNDER"
	_gonder.custom_minimum_size = Vector2(150.0, 56.0)
	_gonder.add_theme_font_size_override("font_size", 21)
	_gonder.focus_mode = Control.FOCUS_NONE
	_gonder.pressed.connect(func(): _gonder_yazilan(_girdi.text))
	yaz.add_child(_gonder)


# --- Paneli aç ---
func ac(ad: String, guven: float, sevgi: float, analizci: String) -> void:
	_ad = ad
	_baslik.text = ad
	_bilgi.text = "Güven %d  Sevgi %d  (%s)" % [int(round(guven)), int(round(sevgi)), analizci]
	_kayit.text = ""
	_durum.text = ""
	_girdi.text = ""
	visible = true


func bilgi_guncelle(guven: float, sevgi: float) -> void:
	_bilgi.text = "Güven %d  Sevgi %d" % [int(round(guven)), int(round(sevgi))]


func oyuncu_satiri(metin: String) -> void:
	_kayit.append_text("[color=#9fd0ff]Sen:[/color] " + metin + "\n")


func cevap(metin: String) -> void:
	_durum.text = ""
	_kayit.append_text("[color=#f2c85a]%s:[/color] %s\n" % [_ad, metin])


func dusunuyor() -> void:
	_durum.text = "%s düşünüyor..." % _ad


func hata_yaz(metin: String) -> void:
	_durum.text = metin


func _gonder_yazilan(metin: String) -> void:
	var temiz := metin.strip_edges()
	if temiz == "":
		return
	_girdi.text = ""
	metin_gonderildi.emit(temiz)


func _kapat() -> void:
	visible = false
	kapandi.emit()
