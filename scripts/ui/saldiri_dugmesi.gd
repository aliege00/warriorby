extends Control
# ============================================================
# FAZ 1: KILIÇ düğmesi (sağ alt köşe).
#
# - Dokunup bırakırsan: hafif vuruş.
# - Basılı tutarsan (AGIR_ESIK saniye): ağır vuruş.
# - Parmağı kaydırırsan vuruş yönü değişir:
#     sağa kaydır  -> "sag"   (soldan sağa kesik)
#     sola kaydır  -> "sol"   (sağdan sola kesik)
#     aşağı kaydır -> "asagi" (yukarıdan aşağı kesik)
#     yukarı kaydır-> "saplama" (ileri saplama)
# - Yön belirlemeden dokunursan varsayılan "sag" olur.
#
# "vurus" sinyalini main.gd kılıca bağlar.
# "saldirildi" sinyali eğitim görevi için eskisi gibi çalışır.
# ============================================================

signal vurus(yon: String, agir: bool)
signal saldirildi

const AGIR_ESIK := 0.45          # bu kadar basılı tutulursa ağır vuruş (saniye)
const KAYDIRMA_ESIGI := 42.0     # bu kadar piksel kaydırma yön sayılır

var _aktif_dokunma := -1         # düğmeyi tutan parmak
var _basili := false
var _baslama := 0.0              # basıldığı an (milisaniye)
var _surukleme := Vector2.ZERO   # basıldığından beri toplam kaydırma
var _agir_gonderildi := false    # ağır vuruş bir kez gönderilsin


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP   # dokunmayı kameradan önce bu alır
	set_process(true)


# --- Basılı tutma süresini izle: süre dolunca ağır vuruş ---
func _process(_delta: float) -> void:
	if _aktif_dokunma == -1 or _agir_gonderildi:
		return
	var gecen := (Time.get_ticks_msec() - _baslama) / 1000.0
	if gecen >= AGIR_ESIK:
		_agir_gonderildi = true
		vurus.emit("agir", true)
		saldirildi.emit()
		queue_redraw()


# --- Çizim: daire, kılıç simgesi ve yazı ---
func _draw() -> void:
	var merkez := size * 0.5
	var yaricap: float = minf(size.x, size.y) * 0.5 - 2.0

	# FAZ A: koyu, mat daire. Parlak turuncu yok.
	var dolgu := Color(0.28, 0.24, 0.20, 0.62) if _basili else Color(0.09, 0.09, 0.10, 0.4)
	draw_circle(merkez, yaricap, dolgu)
	draw_arc(merkez, yaricap, 0.0, TAU, 48, Color(0.6, 0.56, 0.48, 0.65), 2.0, true)

	# Basılı tutma ilerlemesi: ince taş grisi yay
	if _aktif_dokunma != -1 and not _agir_gonderildi:
		var gecen := (Time.get_ticks_msec() - _baslama) / 1000.0
		var oran: float = clampf(gecen / AGIR_ESIK, 0.0, 1.0)
		draw_arc(merkez, yaricap - 6.0, -PI * 0.5, -PI * 0.5 + TAU * oran,
			32, Color(0.78, 0.7, 0.55, 0.8), 3.0, true)

	# Kılıç simgesi: ince çelik çizgi + siper
	var boy := yaricap * 0.75
	draw_line(merkez + Vector2(0.0, boy * 0.45), merkez - Vector2(0.0, boy * 0.5),
		Color(0.82, 0.82, 0.8, 0.9), 3.0, true)
	draw_line(merkez + Vector2(-boy * 0.24, boy * 0.12),
		merkez + Vector2(boy * 0.24, boy * 0.12), Color(0.65, 0.58, 0.45, 0.95), 3.0, true)

	var yazi := "KILIÇ"
	var yazi_boyu := 24
	var font := ThemeDB.fallback_font
	var genislik := font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	var yeri := Vector2(merkez.x - genislik * 0.5, merkez.y + yaricap * 0.72)
	draw_string(font, yeri, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu,
		Color(0.92, 0.9, 0.84, 0.95))


# --- Dokunma olayları ---
func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma != null:
		if dokunma.pressed and _aktif_dokunma == -1:
			_aktif_dokunma = dokunma.index
			_basili = true
			_baslama = Time.get_ticks_msec()
			_surukleme = Vector2.ZERO
			_agir_gonderildi = false
			queue_redraw()
			accept_event()
		elif not dokunma.pressed and dokunma.index == _aktif_dokunma:
			_bitir()
			accept_event()
		return

	var surukleme := olay as InputEventScreenDrag
	if surukleme != null and surukleme.index == _aktif_dokunma:
		_surukleme += surukleme.relative
		accept_event()


# --- Parmak kalktı: ağır vuruş gönderilmediyse hafif vuruş ---
func _bitir() -> void:
	var agir_gonderildi := _agir_gonderildi
	_aktif_dokunma = -1
	_basili = false
	queue_redraw()

	if agir_gonderildi:
		return   # ağır vuruş zaten basılı tutarken gönderildi

	var yon := _yon_bul()
	vurus.emit(yon, false)
	saldirildi.emit()


# --- Kaydırma yönünden vuruş yönü ---
func _yon_bul() -> String:
	if _surukleme.length() < KAYDIRMA_ESIGI:
		return "sag"                      # yön yok: varsayılan kesik
	if absf(_surukleme.x) >= absf(_surukleme.y):
		return "sag" if _surukleme.x > 0.0 else "sol"
	return "asagi" if _surukleme.y > 0.0 else "saplama"
