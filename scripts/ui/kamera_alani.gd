extends Control
# ============================================================
# BAKMA ALANI: ekranin ortasindan ve bos alanlarindan kaydirarak
# kamerayi cevirir. (Eskiden yalnizca sag yariydi.)
#
# Bu alan butun ekrani kaplar ve ARAYUZUN EN ALTINDA durur.
# Joystick'ler ve dugmeler ustte oldugu icin onlarin uzerindeki
# dokunuslari almaz; yalnizca bos alana basinca calisir.
#
# Coklu dokunma: her parmak kendi kontrolunu tutar. Bu alan tek
# parmak izler; o parmak kalkinca birakir. Baska parmaklar
# joystick'leri kullanmaya devam eder.
# ============================================================

signal kaydirildi(fark: Vector2)   # parmagin son kareden bu yana hareketi

const ESIK := 1.0                  # bu kadar kucuk titremeyi yok say (piksel)

var _aktif_dokunma := -1           # bu alani kontrol eden parmak
var _onceki := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma != null:
		if dokunma.pressed and _aktif_dokunma == -1:
			_aktif_dokunma = dokunma.index
			_onceki = dokunma.position
			accept_event()
		elif not dokunma.pressed and dokunma.index == _aktif_dokunma:
			_aktif_dokunma = -1
			accept_event()
		return

	var surukleme := olay as InputEventScreenDrag
	if surukleme != null and surukleme.index == _aktif_dokunma:
		var fark := surukleme.position - _onceki
		_onceki = surukleme.position
		if fark.length() >= ESIK:
			kaydirildi.emit(fark)
		accept_event()


# --- Menude ya da duraklatmada parmak takili kalmasin ---
func sifirla() -> void:
	_aktif_dokunma = -1
