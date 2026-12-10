extends Control
# ============================================================
# FAZ 6: KAYDIRMALI KILIÇ ALANI (alternatif kontrol)
#
# Ekranın sağ yarısının tamamı kılıç alanıdır. Parmağı koyup
# kaydırdıkça kılıç parmağı takip eder; yay ağırlığı hissi verir.
# Parmağı kaldırınca kılıç kısa sürede merkeze döner.
#
# yon: (-1..1, -1..1). Kılıç scripti bu değeri okur.
# Joystick ve kamera koduna dokunulmadı.
# ============================================================

const YARICAP := 150.0        # bu kadar piksel kaydırma = tam savurma

var yon := Vector2.ZERO       # kılıca giden yön

var _aktif := -1              # bu alanı tutan parmak
var _baslangic := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Alan gizlenince (menü / duraklat) parmak takılı kalmasın.
	visibility_changed.connect(_sifirla)


func _gui_input(olay: InputEvent) -> void:
	var dokunma := olay as InputEventScreenTouch
	if dokunma != null:
		if dokunma.pressed and _aktif == -1:
			_aktif = dokunma.index
			_baslangic = dokunma.position
			accept_event()
		elif not dokunma.pressed and dokunma.index == _aktif:
			_aktif = -1
			accept_event()
		return

	var surukleme := olay as InputEventScreenDrag
	if surukleme != null and surukleme.index == _aktif:
		var fark := surukleme.position - _baslangic
		yon = (fark / YARICAP).limit_length(1.0)
		accept_event()


func _process(delta: float) -> void:
	# Parmak yoksa kılıç merkeze doğru döner.
	if _aktif == -1 and yon != Vector2.ZERO:
		yon = yon.move_toward(Vector2.ZERO, 8.0 * delta)


# --- Menü açılınca / duraklatınca temizle ---
func _sifirla() -> void:
	_aktif = -1
	yon = Vector2.ZERO
