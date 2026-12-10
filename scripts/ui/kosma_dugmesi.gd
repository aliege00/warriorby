extends Control
# ============================================================
# KOŞ düğmesi: koşmayı açar/kapatır (eğil düğmesi gibi çalışır).
# Açıkken joystick'i az itsen bile oyuncu koşar.
# "acik" değerini oyuncu scripti okur ve dayanıklılık harcar.
# ============================================================

var acik := false                  # true = koşma açık
var _aktif_dokunma := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Menü açılınca düğme gizlenir; parmak kalkma olayı gelmez.
	visibility_changed.connect(_durumu_sifirla)


func _durumu_sifirla() -> void:
	_aktif_dokunma = -1
	acik = false
	queue_redraw()


# --- Çizim: daire + yazı ---
func _draw() -> void:
	var merkez := size * 0.5
	var yaricap: float = minf(size.x, size.y) * 0.5 - 2.0

	# Koşma açıkken düğme yeşil olur.
	var dolgu := Color(0.3, 0.85, 0.45, 0.6) if acik else Color(1.0, 1.0, 1.0, 0.2)
	draw_circle(merkez, yaricap, dolgu)
	draw_arc(merkez, yaricap, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.85), 3.0, true)

	# Koşan figür: iki çizgi bacak
	var g := yaricap * 0.42
	draw_line(merkez + Vector2(-g * 0.7, -g), merkez + Vector2(g * 0.2, g),
		Color(1.0, 1.0, 1.0, 0.9), 4.0, true)
	draw_line(merkez + Vector2(g * 0.2, g), merkez + Vector2(-g * 0.1, g * 0.2),
		Color(1.0, 1.0, 1.0, 0.9), 4.0, true)

	var yazi := "DUR" if acik else "KOŞ"
	var yazi_boyu := 22
	var font := ThemeDB.fallback_font
	var genislik := font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	var yeri := Vector2(merkez.x - genislik * 0.5, merkez.y + yazi_boyu * 0.35)
	draw_string(font, yeri, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu,
		Color(1.0, 1.0, 1.0))


# --- Dokunma: aç/kapat ---
func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma == null:
		return
	if dokunma.pressed and _aktif_dokunma == -1:
		_aktif_dokunma = dokunma.index
		acik = not acik
		queue_redraw()
		accept_event()
	elif not dokunma.pressed and dokunma.index == _aktif_dokunma:
		_aktif_dokunma = -1
		accept_event()
