extends Control
# ============================================================
# 2. ADIM: Sol alttaki sanal joystick.
# Ekranda iki daire çizer: dış daire (taban) ve iç daire (topuz).
# Parmağı sürükledikçe "yon" değişir.
#   yon = Vector2(sağ-sol, ileri-geri)
#   ileri = +1, geri = -1, sağ = +1, sol = -1
# ============================================================

const TABAN_YARICAP_ORANI := 0.45   # taban çapı, kutunun kısa kenarına göre
const TOPUZ_YARICAP_ORANI := 0.36   # topuz çapı, kutunun kısa kenarına göre

var yon := Vector2.ZERO             # Oyuncu bu değeri okur

var _aktif_dokunma := -1            # Hangi parmak bu joystick'te (yoksa -1)
var _taban_yaricap := 80.0
var _topuz_yaricap := 60.0
var _topuz := Vector2.ZERO          # Topuzun merkeze göre yeri


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP   # Dokunmaları bu düğüm alır
	_olculeri_guncelle()
	resized.connect(_olculeri_guncelle)


# Kutunun boyu değişince yarıçapları yeniden hesapla
func _olculeri_guncelle() -> void:
	var kucuk_kenar: float = minf(size.x, size.y)
	_taban_yaricap = kucuk_kenar * TABAN_YARICAP_ORANI
	_topuz_yaricap = kucuk_kenar * TOPUZ_YARICAP_ORANI
	queue_redraw()


# --- Çizim: iki daire ---
func _draw() -> void:
	var merkez := size * 0.5

	# Taban: yarı saydam dolgu + kenar çizgisi
	draw_circle(merkez, _taban_yaricap, Color(1.0, 1.0, 1.0, 0.15))
	draw_arc(merkez, _taban_yaricap, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.55), 3.0, true)

	# Topuz
	draw_circle(merkez + _topuz, _topuz_yaricap, Color(1.0, 1.0, 1.0, 0.45))
	draw_arc(merkez + _topuz, _topuz_yaricap, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.9), 3.0, true)


# --- Dokunma olayları ---
func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma != null:
		if dokunma.pressed and _aktif_dokunma == -1:
			# İlk parmak: joystick'i bu parmak kontrol eder
			_aktif_dokunma = dokunma.index
			_topuz_guncelle(dokunma.position)
			accept_event()
		elif not dokunma.pressed and dokunma.index == _aktif_dokunma:
			# Parmak kalktı: joystick merkeze döner
			_sifirla()
			accept_event()
		return

	var surukleme := olay as InputEventScreenDrag
	if surukleme != null and surukleme.index == _aktif_dokunma:
		_topuz_guncelle(surukleme.position)
		accept_event()


# Topuzu parmağın yerine taşı (taban yarıçapından daha uzağa gidemez)
func _topuz_guncelle(dokunma: Vector2) -> void:
	var merkez := size * 0.5
	var fark := dokunma - merkez
	_topuz = fark.limit_length(_taban_yaricap)

	# Ekranda y aşağı büyür; oyunda ileri yukarıdır, o yüzden y ters çevrilir.
	yon = Vector2(_topuz.x, -_topuz.y) / _taban_yaricap
	queue_redraw()


func _sifirla() -> void:
	_aktif_dokunma = -1
	_topuz = Vector2.ZERO
	yon = Vector2.ZERO
	queue_redraw()
