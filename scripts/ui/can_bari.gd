extends Control
# ============================================================
# 4. ADIM: Oyuncunun can barı (sol üst köşe).
# main.gd "oran_ayarla" fonksiyonunu çağırır.
# ============================================================

var oran := 1.0          # 0 = boş, 1 = dolu
var baslik := "CAN"
var renk := Color(0.85, 0.15, 0.15)   # dolgu rengi (can = kırmızı, dayanıklılık = yeşil)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # Dokunmayı engellemez


# --- Can oranını değiştir ---
func oran_ayarla(yeni_oran: float) -> void:
	oran = clampf(yeni_oran, 0.0, 1.0)
	queue_redraw()


# --- Çizim: yazı + bar ---
func _draw() -> void:
	var yazi_boyu := 18
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0.0, yazi_boyu), baslik, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu, Color(1.0, 1.0, 1.0))

	var ust := yazi_boyu + 6.0
	var yukseklik := size.y - ust
	if yukseklik <= 0.0:
		return

	# Arka plan
	draw_rect(Rect2(0.0, ust, size.x, yukseklik), Color(0.0, 0.0, 0.0, 0.55))
	# Dolgu (can barında kırmızı, dayanıklılık barında yeşil)
	draw_rect(Rect2(2.0, ust + 2.0, (size.x - 4.0) * oran, yukseklik - 4.0), renk)
	# Kenar çizgisi
	draw_rect(Rect2(0.0, ust, size.x, yukseklik), Color(1.0, 1.0, 1.0, 0.8), false, 2.0)
