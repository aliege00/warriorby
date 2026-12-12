extends Control
# ============================================================
# 8. ADIM: Eğitim kutusu (ekranın üst ortasında).
# main.gd bu kutuya sırayla görev yazısı verir.
# Kutuda başlık, açıklama ve "GEÇ" düğmesi vardır.
# GEÇ düğmesine basınca "gecildi" sinyali çıkar.
# Kutu tamamen kodla kurulur. Resim dosyası gerekmez.
# ============================================================

signal gecildi

const RENK_ALTIN := Color(0.72, 0.62, 0.38)
const RENK_YAZI := Color(0.86, 0.83, 0.75)

var _baslik: Label
var _metin: Label


func _ready() -> void:
	# Kutunun dışında dokunmayı engelleme; kamera sürüklemesi geçsin.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 1) Koyu, altın kenarlı panel
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.05, 0.06, 0.09, 0.92)
	stil.border_color = RENK_ALTIN
	stil.set_border_width_all(2)
	stil.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", stil)

	# 2) Kenar boşluğu
	var kenar := MarginContainer.new()
	kenar.add_theme_constant_override("margin_left", 20)
	kenar.add_theme_constant_override("margin_right", 20)
	kenar.add_theme_constant_override("margin_top", 12)
	kenar.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(kenar)

	# 3) Başlık + açıklama + GEÇ düğmesi
	var sutun := VBoxContainer.new()
	sutun.add_theme_constant_override("separation", 4)
	kenar.add_child(sutun)

	_baslik = Label.new()
	_baslik.add_theme_font_size_override("font_size", 24)
	_baslik.add_theme_color_override("font_color", RENK_ALTIN)
	sutun.add_child(_baslik)

	_metin = Label.new()
	_metin.add_theme_font_size_override("font_size", 30)
	_metin.add_theme_color_override("font_color", RENK_YAZI)
	_metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sutun.add_child(_metin)

	var alt := HBoxContainer.new()
	alt.alignment = BoxContainer.ALIGNMENT_END
	sutun.add_child(alt)

	var gec_dugmesi := Button.new()
	gec_dugmesi.text = "GEÇ"
	gec_dugmesi.custom_minimum_size = Vector2(120.0, 52.0)
	gec_dugmesi.add_theme_font_size_override("font_size", 22)
	gec_dugmesi.add_theme_color_override("font_color", RENK_ALTIN)
	gec_dugmesi.pressed.connect(_gec_bas)
	alt.add_child(gec_dugmesi)


# main.gd kutunun yazısını bununla değiştirir.
func metin_ayarla(baslik: String, metin: String) -> void:
	_baslik.text = baslik
	_metin.text = metin


func _gec_bas() -> void:
	gecildi.emit()
