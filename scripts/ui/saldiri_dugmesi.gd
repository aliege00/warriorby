extends Control
# ============================================================
# 4. ADIM: Saldırı düğmesi (sağ alt köşe).
# Dokununca "saldirildi" sinyali çıkar. main.gd bunu kılıca bağlar.
# Kamera alanının üstünde durur, sadece kendi karesinde dokunma alır.
# ============================================================

signal saldirildi

var _aktif_dokunma := -1
var _basili := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


# --- Çizim: daire + "VUR" yazısı ---
func _draw() -> void:
	var merkez := size * 0.5
	var yaricap: float = minf(size.x, size.y) * 0.5 - 2.0

	# Basılıyken daha parlak görünür.
	var dolgu := Color(1.0, 0.35, 0.2, 0.65) if _basili else Color(1.0, 0.35, 0.2, 0.35)
	draw_circle(merkez, yaricap, dolgu)
	draw_arc(merkez, yaricap, 0.0, TAU, 48, Color(1.0, 0.85, 0.8, 0.9), 3.0, true)

	var yazi := "VUR"
	var yazi_boyu := 26
	var font := ThemeDB.fallback_font
	var genislik := font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	var yeri := Vector2(merkez.x - genislik * 0.5, merkez.y + yazi_boyu * 0.35)
	draw_string(font, yeri, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu, Color(1.0, 1.0, 1.0))


# --- Dokunma: basınca hemen bir vuruş ---
func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma == null:
		return

	if dokunma.pressed and _aktif_dokunma == -1:
		_aktif_dokunma = dokunma.index
		_basili = true
		saldirildi.emit()
		queue_redraw()
		accept_event()
	elif not dokunma.pressed and dokunma.index == _aktif_dokunma:
		_aktif_dokunma = -1
		_basili = false
		queue_redraw()
		accept_event()
