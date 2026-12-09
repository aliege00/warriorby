extends Control
# ============================================================
# 2. ADIM: Sağ taraftaki görünmez kamera alanı.
# Bu alanda parmağını sürükleyince "kaydirildi" sinyali çıkar.
# main.gd bu sinyali alır ve kamerayı döndürür.
# ============================================================

signal kaydirildi(fark: Vector2)   # parmağın son kareden bu yana hareketi (piksel)

var _aktif_dokunma := -1           # Bu alanı kontrol eden parmak
var _onceki := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP   # Dokunmaları bu düğüm alır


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
		# Parmağın yer değişimini hesapla ve yukarı bildir
		var fark := surukleme.position - _onceki
		_onceki = surukleme.position
		kaydirildi.emit(fark)
		accept_event()
