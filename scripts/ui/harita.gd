extends Control
# ============================================================
# FAZ 10: HARİTA
# Tam ekran harita paneli. Oyuncunun, kulelerin, düşmanların ve
# toplanabilirlerin konumunu gösterir. Açılınca oyun durur.
# ============================================================

var ana: Node = null                 # ana sahne referansı
var dunya_boyu: float = 120.0        # dünya kenar uzunluğu (metre)

var _harita_alani: Control
var _kapat_dugmesi: Button


func _ready() -> void:
	add_to_group("harita")
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Koyu arka plan.
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.05, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var sutun := VBoxContainer.new()
	sutun.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sutun.alignment = BoxContainer.ALIGNMENT_CENTER
	sutun.add_theme_constant_override("separation", 12)
	add_child(sutun)

	var baslik := Label.new()
	baslik.text = "HARİTA"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 32)
	baslik.add_theme_color_override("font_color", Color(0.96, 0.82, 0.44))
	sutun.add_child(baslik)

	_harita_alani = Control.new()
	_harita_alani.name = "HaritaAlani"
	_harita_alani.custom_minimum_size = Vector2(420.0, 420.0)
	_harita_alani.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_harita_alani.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_harita_alani.draw.connect(_ciz)
	sutun.add_child(_harita_alani)

	var lejant := Label.new()
	lejant.text = "Mavi: sen  |  Sarı/Yeşil: kule  |  Kırmızı: düşman  |  Altın: altın"
	lejant.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lejant.add_theme_font_size_override("font_size", 16)
	lejant.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	sutun.add_child(lejant)

	_kapat_dugmesi = Button.new()
	_kapat_dugmesi.text = "KAPAT"
	_kapat_dugmesi.custom_minimum_size = Vector2(200.0, 52.0)
	_kapat_dugmesi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_kapat_dugmesi.pressed.connect(_kapat_basildi)
	sutun.add_child(_kapat_dugmesi)


func _process(_delta: float) -> void:
	if not visible:
		return
	if _harita_alani != null:
		_harita_alani.queue_redraw()


func ac() -> void:
	visible = true


func kapat() -> void:
	visible = false


func _kapat_basildi() -> void:
	if ana != null and ana.has_method("_haritayi_kapat"):
		ana.call("_haritayi_kapat")
	else:
		visible = false


func _ciz() -> void:
	if _harita_alani == null:
		return
	var alan := _harita_alani
	var boyut := alan.size
	if boyut.x < 10.0 or boyut.y < 10.0:
		return
	var merkez := boyut * 0.5
	var olcek: float = min(boyut.x, boyut.y) / max(dunya_boyu, 1.0)

	# Harita zemini.
	alan.draw_rect(Rect2(Vector2.ZERO, boyut), Color(0.06, 0.1, 0.06, 1.0), true)
	alan.draw_rect(Rect2(Vector2.ZERO, boyut), Color(0.35, 0.55, 0.3, 1.0), false, 2.0)

	if ana == null:
		return

	# Kuleler.
	var kuleler = ana.get("KULELER")
	if kuleler is Array:
		var tamam = ana.get("kule_tamam")
		for i in kuleler.size():
			var k = kuleler[i]
			if not (k is Dictionary):
				continue
			var konum = k.get("konum")
			if not (konum is Vector2):
				continue
			var pos := merkez + Vector2(konum.x * olcek, -konum.y * olcek)
			var renk := Color(0.95, 0.8, 0.3)
			if tamam is Array and i < tamam.size() and bool(tamam[i]):
				renk = Color(0.3, 0.9, 0.3)
			alan.draw_rect(Rect2(pos - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), renk, true)
			alan.draw_rect(Rect2(pos - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), Color.WHITE, false, 1.0)
			alan.draw_string(ThemeDB.fallback_font, pos + Vector2(9.0, -9.0),
				"K%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

	# Düşmanlar.
	var dusmanlar = ana.get("dusmanlar")
	if dusmanlar is Array:
		for d in dusmanlar:
			if d == null or not is_instance_valid(d):
				continue
			var can_val = d.get("can")
			var can := 0.0
			if can_val != null:
				can = float(can_val)
			if can <= 0.0:
				continue
			var p = d.global_position
			var pos := merkez + Vector2(p.x * olcek, -p.z * olcek)
			alan.draw_circle(pos, 4.0, Color(0.9, 0.2, 0.2))

	# Toplanabilirler.
	var toplamalar = ana.get("toplamalar")
	if toplamalar is Array:
		for t in toplamalar:
			if t == null or not is_instance_valid(t):
				continue
			var tur_val = t.get("tur")
			var tur := ""
			if tur_val != null:
				tur = str(tur_val)
			var p = t.global_position
			var pos := merkez + Vector2(p.x * olcek, -p.z * olcek)
			var renk := Color(1.0, 0.84, 0.35)
			if tur == "iksir":
				renk = Color(0.3, 0.9, 0.4)
			alan.draw_circle(pos, 3.0, renk)

	# Oyuncu.
	var oyuncu = ana.get("oyuncu")
	if oyuncu != null and is_instance_valid(oyuncu):
		var p = oyuncu.global_position
		var opos := merkez + Vector2(p.x * olcek, -p.z * olcek)
		var yaw := 0.0
		var km = ana.get("kamera_mentesesi")
		if km != null and is_instance_valid(km):
			yaw = float(km.rotation.y)
		var fwd := Vector2(-sin(yaw), cos(yaw))
		var tri := 9.0
		var sag := Vector2(fwd.y, -fwd.x)
		var p1 := opos + fwd * tri
		var p2 := opos - fwd * (tri * 0.6) + sag * (tri * 0.6)
		var p3 := opos - fwd * (tri * 0.6) - sag * (tri * 0.6)
		alan.draw_colored_polygon(PackedVector2Array([p1, p2, p3]), Color(0.2, 0.5, 1.0))
		alan.draw_arc(opos, tri + 2.0, 0.0, TAU, 24, Color.WHITE, 1.5)
