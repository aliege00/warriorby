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

	var dolgu := Color(0.3, 0.55, 1.0, 0.65) if siper else Color(0.3, 0.55, 1.0, 0.3)
	draw_circle(merkez, yaricap, dolgu)
	draw_arc(merkez, yaricap, 0.0, TAU, 48, Color(0.85, 0.9, 1.0, 0.9), 3.0, true)

	# Kalkan: beş köşeli basit kalkan
	var g := yaricap * 0.5
	var kalkan := PackedVector2Array([
		merkez + Vector2(-g, -g * 0.85),
		merkez + Vector2(g, -g * 0.85),
		merkez + Vector2(g, g * 0.05),
		merkez + Vector2(0.0, g * 0.9),
		merkez + Vector2(-g, g * 0.05),
	])
	draw_colored_polygon(kalkan, Color(1.0, 1.0, 1.0, 0.92))
	# Kalkanın ortasındaki çapraz çizgi (süs)
	draw_line(merkez + Vector2(0.0, -g * 0.7), merkez + Vector2(0.0, g * 0.6),
		Color(0.3, 0.55, 1.0, 0.9), 3.0, true)

	var yazi := "SİPER"
	var yazi_boyu := 20
	var font := ThemeDB.fallback_font
	var genislik := font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	var yeri := Vector2(merkez.x - genislik * 0.5, merkez.y + yaricap * 0.82)
	draw_string(font, yeri, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu,
		Color(1.0, 1.0, 1.0))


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
