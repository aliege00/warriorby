extends Control
# ============================================================
# 6. ADIM (ek): Duraklat düğmesi (sağ üst köşe).
# Dokununca "duraklatildi" sinyali çıkar.
# main.gd bu sinyalle oyunu durdurur ve menüyü açar.
# Sadece kendi karesinde dokunma alır; joystick ve kamerayı etkilemez.
# ============================================================

signal duraklatildi

var _aktif_dokunma := -1     # Bu düğmeyi tutan parmak
var _basili := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Menü açılınca bu düğme gizlenir. O sırada parmak kalkma olayı
	# gelmeyeceği için durumu burada sıfırlıyoruz.
	visibility_changed.connect(_durumu_sifirla)


func _durumu_sifirla() -> void:
	_aktif_dokunma = -1
	_basili = false
	queue_redraw()


# --- Çizim: yuvarlak zemin + iki dikey çubuk (duraklat işareti) ---
func _draw() -> void:
	var merkez := size * 0.5
	var yaricap: float = minf(size.x, size.y) * 0.5 - 2.0

	# FAZ A: mat koyu daire, parlak beyaz yok.
	var dolgu := Color(0.26, 0.24, 0.21, 0.6) if _basili else Color(0.09, 0.09, 0.10, 0.42)
	draw_circle(merkez, yaricap, dolgu)
	draw_arc(merkez, yaricap, 0.0, TAU, 48, Color(0.6, 0.56, 0.48, 0.6), 2.0, true)

	# İki dikey çubuk: evrensel "duraklat" işareti. Yazı gerektirmez.
	var cubuk_genislik := yaricap * 0.22
	var cubuk_yukseklik := yaricap * 1.0
	var ara := yaricap * 0.26
	for yon: float in [-1.0, 1.0]:
		var sol: float = merkez.x + yon * ara - cubuk_genislik * 0.5
		var ust: float = merkez.y - cubuk_yukseklik * 0.5
		var kutu := Rect2(sol, ust, cubuk_genislik, cubuk_yukseklik)
		draw_rect(kutu, Color(0.84, 0.82, 0.76, 0.9))


# --- Dokunma: basınca hemen duraklat ---
func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma == null:
		return

	if dokunma.pressed and _aktif_dokunma == -1:
		_aktif_dokunma = dokunma.index
		_basili = true
		duraklatildi.emit()
		queue_redraw()
		accept_event()
	elif not dokunma.pressed and dokunma.index == _aktif_dokunma:
		_aktif_dokunma = -1
		_basili = false
		queue_redraw()
		accept_event()
