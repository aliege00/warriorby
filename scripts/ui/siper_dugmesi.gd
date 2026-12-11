extends Control
# ============================================================
# FAZ 1: SİPER (blok) düğmesi (sağ alt, KILIÇ düğmesinin solunda).
#
# Basılı tuttuğun sürece kılıç yukarı kalkar ve göğsünü kapatır.
# Parmağı kaldırınca kılıç normal duruşa döner.
# "siper" özelliğini oyuncu scripti okur (dayanıklılık harcar).
# "degisti" sinyalini main.gd kılıca bağlar.
# ============================================================

signal degisti(aktif: bool)

var siper := false               # düğme basılı mı?

var _aktif_dokunma := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Menü açılınca düğme gizlenir; parmak kalkma olayı gelmez.
	visibility_changed.connect(_durumu_sifirla)


func _durumu_sifirla() -> void:
	_aktif_dokunma = -1
	siper = false
	queue_redraw()


# --- Çizim: daire + kalkan simgesi + yazı ---
func _draw() -> void:
	var merkez := size * 0.5
	var yaricap: float = minf(size.x, size.y) * 0.5 - 2.0

	# FAZ A: mavi/parlak yok. Mat koyu daire ve sade kalkan çizgisi.
	var dolgu := Color(0.28, 0.24, 0.20, 0.62) if siper else Color(0.09, 0.09, 0.10, 0.4)
	draw_circle(merkez, yaricap, dolgu)
	draw_arc(merkez, yaricap, 0.0, TAU, 48, Color(0.6, 0.56, 0.48, 0.65), 2.0, true)

	# Kalkan: beş köşeli sade çizim
	var g := yaricap * 0.5
	var kalkan := PackedVector2Array([
		merkez + Vector2(-g, -g * 0.85),
		merkez + Vector2(g, -g * 0.85),
		merkez + Vector2(g, g * 0.05),
		merkez + Vector2(0.0, g * 0.9),
		merkez + Vector2(-g, g * 0.05),
		merkez + Vector2(-g, -g * 0.85),
	])
	draw_polyline(kalkan, Color(0.82, 0.8, 0.74, 0.9), 2.0, true)
	draw_line(merkez + Vector2(0.0, -g * 0.7), merkez + Vector2(0.0, g * 0.6),
		Color(0.65, 0.58, 0.45, 0.9), 2.0, true)

	var yazi := "SİPER"
	var yazi_boyu := 20
	var font := ThemeDB.fallback_font
	var genislik := font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	var yeri := Vector2(merkez.x - genislik * 0.5, merkez.y + yaricap * 0.82)
	draw_string(font, yeri, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu,
		Color(0.92, 0.9, 0.84, 0.95))


# --- Dokunma: basılı tut = blok ---
func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma == null:
		return

	if dokunma.pressed and _aktif_dokunma == -1:
		_aktif_dokunma = dokunma.index
		siper = true
		degisti.emit(true)
		queue_redraw()
		accept_event()
	elif not dokunma.pressed and dokunma.index == _aktif_dokunma:
		_aktif_dokunma = -1
		siper = false
		degisti.emit(false)
		queue_redraw()
		accept_event()
