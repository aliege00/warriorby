extends Control
# ============================================================
# 9. ADIM: Bilgi kutusu (ekranın ortasında).
# Kısa bir haber gösterir: "Kuleye vardın!" gibi.
# Belirli bir süre görünür, sonra kendiliğinden kaybolur.
# Düğmesi yoktur; dokunmayı engellemez.
# Kutu tamamen kodla kurulur. Resim dosyası gerekmez.
# ============================================================

const RENK_ALTIN := Color(0.72, 0.62, 0.38)
const RENK_YAZI := Color(0.86, 0.83, 0.75)

var _baslik: Label
var _metin: Label
var _sure := 0.0        # > 0 ise kutu görünür


func _ready() -> void:
	# Kutunun dışında dokunmayı engelleme; kamera sürüklemesi geçsin.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	# 1) Koyu, altın kenarlı panel
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.05, 0.06, 0.09, 0.9)
	stil.border_color = RENK_ALTIN
	stil.set_border_width_all(2)
	stil.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", stil)

	# 2) Kenar boşluğu
	var kenar := MarginContainer.new()
	kenar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kenar.add_theme_constant_override("margin_left", 24)
	kenar.add_theme_constant_override("margin_right", 24)
	kenar.add_theme_constant_override("margin_top", 14)
	kenar.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(kenar)

	# 3) Başlık + açıklama
	var sutun := VBoxContainer.new()
	sutun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sutun.add_theme_constant_override("separation", 6)
	kenar.add_child(sutun)

	_baslik = Label.new()
	_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_baslik.add_theme_font_size_override("font_size", 26)
	_baslik.add_theme_color_override("font_color", RENK_ALTIN)
	sutun.add_child(_baslik)

	_metin = Label.new()
	_metin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_metin.add_theme_font_size_override("font_size", 30)
	_metin.add_theme_color_override("font_color", RENK_YAZI)
	_metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sutun.add_child(_metin)


# main.gd yazıyı bununla gösterir. saniye = kaç saniye kalsın.
func goster(baslik: String, metin: String, saniye: float) -> void:
	_baslik.text = baslik
	_metin.text = metin
	_sure = saniye
	modulate.a = 1.0
	visible = true


func _process(delta: float) -> void:
	if _sure <= 0.0:
		return
	_sure -= delta
	if _sure <= 0.0:
		_sure = 0.0
		visible = false
		return
	# Son yarım saniyede yavaşça soluklaş.
	modulate.a = clampf(_sure / 0.5, 0.0, 1.0)
