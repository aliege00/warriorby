extends Control
# ============================================================
# FAZ 2: Kısa beyaz ekran parlaması (kılıç temasında).
# Ekranın kenarlarında beyaz bir çerçeve belirir ve hızla söner.
# Dokunmayı engellemez; yazı ve düğmelerin üstünde durmaz.
# ============================================================

const KENAR_KALINLIK := 26.0     # parlama çerçevesinin kalınlığı (piksel)
const SONME_HIZI := 4.0          # saniyede sönme

var _alfa := 0.0                 # 0 = görünmez, 1 = tam beyaz


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


# --- Dışarıdan: parla() çağrılınca kısa parlama ---
func parla(guc: float = 0.55) -> void:
	_alfa = clampf(guc, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if _alfa <= 0.0:
		return
	_alfa = maxf(_alfa - delta * SONME_HIZI, 0.0)
	queue_redraw()


func _draw() -> void:
	if _alfa <= 0.0:
		return
	# Kenarlarda beyaz çerçeve: dört ince şerit.
	var renk := Color(1.0, 1.0, 1.0, _alfa)
	draw_rect(Rect2(0.0, 0.0, size.x, KENAR_KALINLIK), renk)
	draw_rect(Rect2(0.0, size.y - KENAR_KALINLIK, size.x, KENAR_KALINLIK), renk)
	draw_rect(Rect2(0.0, 0.0, KENAR_KALINLIK, size.y), renk)
	draw_rect(Rect2(size.x - KENAR_KALINLIK, 0.0, KENAR_KALINLIK, size.y), renk)
	# Çok hafif tam ekran beyazlığı: çarpma hissi
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, _alfa * 0.08))
