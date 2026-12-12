extends Control
# ============================================================
# FAZ 10 / FAZ A: BÜYÜK HARİTA
# Tam ekran harita paneli. Oyuncunun, kulelerin, patikaların,
# düşmanların ve toplanabilirlerin konumunu gösterir.
# Açılınca oyun durur.
#
# FAZ A düzeltmesi: kule listesi artık ana sahnedeki sabit
# değerden okunmuyor (Godot sabitleri get() ile okunamaz).
# main.gd harita_kuleler() ve harita_yollar() fonksiyonlarını verir.
# Harita dünyanın gerçek boyuna ölçeklenir.
# ============================================================

var ana: Node = null                 # ana sahne referansı
var dunya_boyu: float = 120.0        # dünya kenar uzunluğu (metre)

var _harita_alani: Control
var _kapat_dugmesi: Button
var _lejant: Label


func _ready() -> void:
	add_to_group("harita")
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Koyu, mat arka plan.
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.055, 0.05, 0.96)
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
	baslik.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	sutun.add_child(baslik)

	_harita_alani = Control.new()
	_harita_alani.name = "HaritaAlani"
	_harita_alani.custom_minimum_size = Vector2(560.0, 560.0)
	_harita_alani.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_harita_alani.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_harita_alani.size_flags_stretch_ratio = 1.0
	_harita_alani.draw.connect(_ciz)
	sutun.add_child(_harita_alani)

	_lejant = Label.new()
	_lejant.text = "Ok: sen  |  Altın kare: kule  |  Kahverengi yuvarlak: köy  |  Kırmızı nokta: düşman  |  Çizgi: patika"
	_lejant.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lejant.add_theme_font_size_override("font_size", 16)
	_lejant.add_theme_color_override("font_color", Color(0.78, 0.77, 0.73))
	sutun.add_child(_lejant)

	_kapat_dugmesi = Button.new()
	_kapat_dugmesi.text = "KAPAT"
	_kapat_dugmesi.custom_minimum_size = Vector2(200.0, 52.0)
	_kapat_dugmesi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_kapat_dugmesi.add_theme_font_size_override("font_size", 22)
	_kapat_dugmesi.pressed.connect(_kapat_basildi)
	sutun.add_child(_kapat_dugmesi)


func _process(_delta: float) -> void:
	if not visible:
		return
	if _harita_alani != null:
		_harita_alani.queue_redraw()


func ac() -> void:
	visible = true
	if ana != null and ana.has_method("harita_dunya_boyu"):
		dunya_boyu = float(ana.call("harita_dunya_boyu"))
	if _harita_alani != null:
		_harita_alani.queue_redraw()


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
	# Harita kare kalsın ve ekrana sığsın.
	var kenar: float = minf(boyut.x, boyut.y)
	var kare := Rect2((boyut - Vector2(kenar, kenar)) * 0.5, Vector2(kenar, kenar))
	var merkez := kare.position + kare.size * 0.5
	var olcek: float = kenar / maxf(dunya_boyu, 1.0)

	# Harita zemini (mat, doğal yeşil-kahve).
	alan.draw_rect(kare, Color(0.13, 0.16, 0.12, 1.0), true)
	# Izgara: her 200 metrede bir ince çizgi (3 km harita).
	var adim := 200.0
	var sayi := int(dunya_boyu / adim)
	for i in sayi + 1:
		var kayma := float(i) * adim * olcek
		var x := kare.position.x + kayma
		var y := kare.position.y + kayma
		alan.draw_line(Vector2(x, kare.position.y), Vector2(x, kare.end.y),
			Color(0.32, 0.36, 0.3, 0.25), 1.0)
		alan.draw_line(Vector2(kare.position.x, y), Vector2(kare.end.x, y),
			Color(0.32, 0.36, 0.3, 0.25), 1.0)
	alan.draw_rect(kare, Color(0.42, 0.52, 0.4, 0.9), false, 2.0)

	if ana == null:
		return

	# --- 1) Patikalar (YOLLAR) ---
	var yollar = ana.call("harita_yollar") if ana.has_method("harita_yollar") else []
	if yollar is Array:
		for yol in yollar:
			if not (yol is Array) or yol.size() < 2:
				continue
			var a = yol[0]
			var b = yol[1]
			if not (a is Vector3) or not (b is Vector3):
				continue
			var pa := merkez + Vector2(a.x, a.z) * olcek
			var pb := merkez + Vector2(b.x, b.z) * olcek
			alan.draw_line(pa, pb, Color(0.55, 0.48, 0.36, 0.95), 7.0, true)
			alan.draw_line(pa, pb, Color(0.68, 0.6, 0.45, 0.9), 2.0, true)

	# --- 2) Kuleler ---
	var kuleler = ana.call("harita_kuleler") if ana.has_method("harita_kuleler") else []
	var tamam = ana.get("kule_tamam")
	if kuleler is Array:
		for i in kuleler.size():
			var k = kuleler[i]
			if not (k is Dictionary):
				continue
			var konum = k.get("konum")
			if not (konum is Vector2):
				continue
			var pos := merkez + Vector2(konum.x * olcek, konum.y * olcek)
			var renk := Color(0.67, 0.56, 0.32)
			if tamam is Array and i < tamam.size() and bool(tamam[i]):
				renk = Color(0.42, 0.52, 0.34)
			# Kule simgesi: kare gövde + küçük mazgal çizgileri.
			alan.draw_rect(Rect2(pos - Vector2(8.0, 8.0), Vector2(16.0, 16.0)), renk, true)
			alan.draw_rect(Rect2(pos - Vector2(8.0, 8.0), Vector2(16.0, 16.0)),
				Color(0.12, 0.12, 0.1, 0.9), false, 1.5)
			alan.draw_line(pos + Vector2(-8.0, -8.0), pos + Vector2(-8.0, -14.0),
				renk, 2.0)
			alan.draw_line(pos + Vector2(0.0, -8.0), pos + Vector2(0.0, -14.0), renk, 2.0)
			alan.draw_line(pos + Vector2(8.0, -8.0), pos + Vector2(8.0, -14.0), renk, 2.0)
			var ad := str(k.get("ad", "KULE"))
			alan.draw_string(ThemeDB.fallback_font, pos + Vector2(11.0, 5.0),
				ad, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.9, 0.86))

	# --- 3) FAZ F: köy, evler ve güvenli bölge ---
	var koy = ana.call("harita_koy") if ana.has_method("harita_koy") else null
	if koy is Vector2:
		var koy_pos := merkez + Vector2(koy.x * olcek, koy.y * olcek)
		# Güvenli bölge halkası (75 m).
		alan.draw_arc(koy_pos, 75.0 * olcek, 0.0, TAU, 48,
			Color(0.55, 0.68, 0.45, 0.8), 2.0, true)
		alan.draw_circle(koy_pos, 5.0, Color(0.62, 0.55, 0.38))
		alan.draw_string(ThemeDB.fallback_font, koy_pos + Vector2(9.0, 4.0),
			"KÖY (güvenli)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12,
			Color(0.85, 0.84, 0.76))
		# Evler: küçük kareler.
		var evler = ana.call("harita_evler") if ana.has_method("harita_evler") else []
		if evler is Array:
			for ev in evler:
				if not (ev is Dictionary):
					continue
				var konum = ev.get("konum")
				if not (konum is Vector2):
					continue
				var ev_konum: Vector2 = konum
				var ev_pos: Vector2 = merkez + ev_konum * olcek
				alan.draw_rect(Rect2(ev_pos - Vector2(2.0, 2.0),
					Vector2(4.0, 4.0)), Color(0.44, 0.38, 0.29, 0.95), true)

	# --- 4) Başlangıç / patika başı ---
	var bas := merkez
	alan.draw_circle(bas, 5.0, Color(0.62, 0.7, 0.8))
	alan.draw_arc(bas, 9.0, 0.0, TAU, 24, Color(0.62, 0.7, 0.8), 1.5)
	alan.draw_string(ThemeDB.fallback_font, bas + Vector2(10.0, 14.0),
		"BAŞLANGIÇ", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.82, 0.86))

	# --- 5) Düşmanlar ---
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
			var pos := merkez + Vector2(p.x * olcek, p.z * olcek)
			alan.draw_circle(pos, 3.5, Color(0.50, 0.30, 0.25))

	# --- 6) Toplanabilirler ---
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
			var pos := merkez + Vector2(p.x * olcek, p.z * olcek)
			var renk := Color(0.67, 0.56, 0.32)
			if tur == "iksir":
				renk = Color(0.40, 0.50, 0.34)
			alan.draw_circle(pos, 2.5, renk)

	# --- 7) Oyuncu: yön oku ---
	var oyuncu = ana.get("oyuncu")
	if oyuncu != null and is_instance_valid(oyuncu):
		var p = oyuncu.global_position
		var opos := merkez + Vector2(p.x * olcek, p.z * olcek)
		var yaw := 0.0
		var km = ana.get("kamera_mentesesi")
		if km != null and is_instance_valid(km):
			yaw = float(km.rotation.y)
		var ileri := Vector2(-sin(yaw), -cos(yaw))
		var yan := Vector2(-ileri.y, ileri.x)
		var tri := 11.0
		var p1 := opos + ileri * tri
		var p2 := opos - ileri * (tri * 0.6) + yan * (tri * 0.6)
		var p3 := opos - ileri * (tri * 0.6) - yan * (tri * 0.6)
		alan.draw_colored_polygon(PackedVector2Array([p1, p2, p3]), Palet.renk("koyu_mavi").lightened(0.1))
		alan.draw_arc(opos, tri + 3.0, 0.0, TAU, 24, Color(0.88, 0.9, 0.95), 1.5)
