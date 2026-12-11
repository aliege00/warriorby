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

	# FAZ A: parlak/neon yok. Açıkken sadece mat kahve tonu.
	var dolgu := Color(0.34, 0.27, 0.19, 0.6) if acik else Color(0.09, 0.09, 0.10, 0.4)
	draw_circle(merkez, yaricap, dolgu)
	draw_arc(merkez, yaricap, 0.0, TAU, 48, Color(0.6, 0.56, 0.48, 0.65), 2.0, true)

	# Kısa, net yazı
	var yazi := "DUR" if acik else "KOŞ"
	var yazi_boyu := 22
	var font := ThemeDB.fallback_font
	var genislik := font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	var yeri := Vector2(merkez.x - genislik * 0.5, merkez.y + yazi_boyu * 0.35)
	draw_string(font, yeri, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu,
		Color(0.92, 0.9, 0.84, 0.95))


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
