extends Control
# ============================================================
# FAZ D: KONUŞMA PANELİ
# Köylüyle konuşurken ekranın altında konuşma kutusu açılır.
# Ekrana dokununca bir sonraki satıra geçer.
# Son satırda "KAPAT" düğmesi görünür.
# Tamamen kodla kurulur; resim dosyası gerekmez.
# ============================================================

signal kapandi

const RENK_ALTIN := Color(0.95, 0.80, 0.35)
const RENK_YAZI := Color(0.93, 0.93, 0.96)
const RENK_SOLUK := Color(0.70, 0.72, 0.78)
const PANEL_YUKSEKLIK := 270.0

var _ad_yazisi: Label
var _iliski_yazisi: Label
var _metin: Label
var _devam: Button
var _satirlar: Array = []      # gösterilecek satırlar
var _indeks := 0
var _acik := false


func _ready() -> void:
	# Oyun dursa da panel çalışsın ve dokunmayı alsın.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	# 1) Arka perde: tam ekran, hafif koyu. Dokununca ilerler.
	var perde := ColorRect.new()
	perde.color = Color(0.02, 0.02, 0.04, 0.35)
	perde.anchor_right = 1.0
	perde.anchor_bottom = 1.0
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(perde)

	# 2) Dokunma düğmesi: perdenin üstünde, görünmez. Butun ekrani kaplar.
	var dokun := Button.new()
	dokun.name = "DokunAlani"
	dokun.flat = true
	dokun.focus_mode = Control.FOCUS_NONE
	dokun.anchor_right = 1.0
	dokun.anchor_bottom = 1.0
	dokun.pressed.connect(_ileri)
	add_child(dokun)

	# 3) Alt panel: ad, dostluk, konuşma metni ve KAPAT düğmesi.
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.03
	panel.anchor_right = 0.97
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -(PANEL_YUKSEKLIK + 18.0)
	panel.offset_bottom = -18.0
	add_child(panel)

	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.05, 0.06, 0.09, 0.94)
	stil.border_color = RENK_ALTIN
	stil.set_border_width_all(2)
	stil.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", stil)

	var kenar := MarginContainer.new()
	kenar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kenar.add_theme_constant_override("margin_left", 26)
	kenar.add_theme_constant_override("margin_right", 26)
	kenar.add_theme_constant_override("margin_top", 14)
	kenar.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(kenar)

	var sutun := VBoxContainer.new()
	sutun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sutun.add_theme_constant_override("separation", 6)
	kenar.add_child(sutun)

	# 3a) Üst satır: köylünün adı + dostluk derecesi.
	var ust := HBoxContainer.new()
	ust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ust.add_theme_constant_override("separation", 18)
	sutun.add_child(ust)

	_ad_yazisi = Label.new()
	_ad_yazisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ad_yazisi.add_theme_font_size_override("font_size", 28)
	_ad_yazisi.add_theme_color_override("font_color", RENK_ALTIN)
	ust.add_child(_ad_yazisi)

	_iliski_yazisi = Label.new()
	_iliski_yazisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_iliski_yazisi.add_theme_font_size_override("font_size", 20)
	_iliski_yazisi.add_theme_color_override("font_color", RENK_SOLUK)
	ust.add_child(_iliski_yazisi)

	# 3b) Konuşma metni.
	_metin = Label.new()
	_metin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_metin.add_theme_font_size_override("font_size", 28)
	_metin.add_theme_color_override("font_color", RENK_YAZI)
	_metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_metin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_metin.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sutun.add_child(_metin)

	# 3c) Alt satır: "dokun" ipucu + DEVAM/KAPAT düğmesi.
	var alt := HBoxContainer.new()
	alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alt.add_theme_constant_override("separation", 12)
	sutun.add_child(alt)

	var ipucu := Label.new()
	ipucu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ipucu.text = "Devam etmek için ekrana dokun"
	ipucu.add_theme_font_size_override("font_size", 17)
	ipucu.add_theme_color_override("font_color", RENK_SOLUK)
	ipucu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alt.add_child(ipucu)

	_devam = Button.new()
	_devam.name = "DevamDugmesi"
	_devam.text = "DEVAM"
	_devam.custom_minimum_size = Vector2(160.0, 54.0)
	_devam.add_theme_font_size_override("font_size", 22)
	_devam.focus_mode = Control.FOCUS_NONE
	_devam.pressed.connect(_ileri)
	alt.add_child(_devam)


# main.gd bu fonksiyonu çağırır: paneli aç ve ilk satırı göster.
# satirlar: Array[String]; iliski: "Dostluk: Tanıdık (12/100)" gibi.
func goster(ad: String, satirlar: Array, iliski: String) -> void:
	_ad_yazisi.text = ad
	_iliski_yazisi.text = iliski
	_satirlar = satirlar.duplicate()
	_indeks = 0
	_acik = true
	visible = true
	_satiri_goster()


# --- Bir sonraki satıra geç. Son satırda paneli kapat. ---
func _ileri() -> void:
	if not _acik:
		return
	_indeks += 1
	if _indeks >= _satirlar.size():
		_kapat()
		return
	_satiri_goster()


func _satiri_goster() -> void:
	if _satirlar.is_empty():
		_metin.text = "..."
		_devam.text = "KAPAT"
		return
	_metin.text = str(_satirlar[_indeks])
	var son := _indeks >= _satirlar.size() - 1
	_devam.text = "KAPAT" if son else "DEVAM"


func _kapat() -> void:
	_acik = false
	visible = false
	kapandi.emit()
