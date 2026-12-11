extends Control
# ============================================================
# 3. ADIM: Eğilme düğmesi (sol altta, joystick'in sağında).
# Dokununca eğilir, tekrar dokununca kalkar.
# "egik" değerini oyuncu scripti okur.
# ============================================================

var egik := false                  # true = eğik, false = ayakta
var _aktif_dokunma := -1           # Bu düğmeyi tutan parmak


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


# --- Çizim: daire + yazı ---
func _draw() -> void:
	var merkez := size * 0.5
	var yaricap: float = minf(size.x, size.y) * 0.5 - 2.0

	# FAZ A: mat doğal renkler. Eğikken sadece koyu kahve tonu.
	var dolgu := Color(0.34, 0.27, 0.19, 0.6) if egik else Color(0.09, 0.09, 0.10, 0.4)
	draw_circle(merkez, yaricap, dolgu)
	draw_arc(merkez, yaricap, 0.0, TAU, 48, Color(0.6, 0.56, 0.48, 0.65), 2.0, true)

	# Yazı: duruma göre "EĞİL" veya "KALK"
	var yazi := "KALK" if egik else "EĞİL"
	var yazi_boyu := 24
	var font := ThemeDB.fallback_font
	var genislik := font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	var yeri := Vector2(merkez.x - genislik * 0.5, merkez.y + yazi_boyu * 0.35)
	draw_string(font, yeri, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu,
		Color(0.92, 0.9, 0.84, 0.95))


# --- Dokunma: eğik/ayakta durumunu değiştir ---
func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma != null and dokunma.pressed and _aktif_dokunma == -1:
		_aktif_dokunma = dokunma.index
		egik = not egik        # her dokunuşta durum değişir
		queue_redraw()
		accept_event()
		return

	var birakma := olay as InputEventScreenTouch
	if birakma != null and not birakma.pressed and birakma.index == _aktif_dokunma:
		_aktif_dokunma = -1
		accept_event()
