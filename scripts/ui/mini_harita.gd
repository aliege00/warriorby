extends Control
# ============================================================
# FAZ A: MİNİ HARİTA
# Sağ üstte küçük, yukarıdan bakan harita.
#   1) Altta gerçek 3B görüntü: ortogonal (orthogonal) SubViewport
#      kamerası oyuncunun üstünde durur, kuzey yukarı bakar.
#   2) Üstte 2B katman: kule işaretleri ve oyuncunun yön oku.
# Harita oyunla birlikte döner değil; kuzey hep yukarıdadır.
# ============================================================

const BOY := 210.0               # mini haritanın kenarı (piksel)
const ODAK_MESAFE := 70.0        # kameranın gördüğü alan (metre)
const PIKSEL_BOYUT := Vector2i(256, 256)
const KAMERA_YUKSEKLIK := 80.0   # kameranın oyuncunun üstündeki yüksekliği
const OK_BOYU := 11.0            # oyuncu yön oku (piksel)

const RENK_CERCEVE := Color(0.55, 0.52, 0.45, 0.75)
const RENK_KULE := Color(0.85, 0.72, 0.4)
const RENK_KULE_BITTI := Color(0.55, 0.68, 0.42)
const RENK_OK := Color(0.92, 0.9, 0.84)
const RENK_BASLANGIC := Color(0.6, 0.68, 0.78)
const RENK_KOY := Color(0.62, 0.55, 0.38)

var ana: Node = null             # main.gd referansı
var _gorunum: SubViewport
var _kamera: Camera3D
var _resim: TextureRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("mini_harita")
	custom_minimum_size = Vector2(BOY, BOY)
	clip_contents = true

	# 1) 3B görüntüyü çizen küçük ekran.
	_gorunum = SubViewport.new()
	_gorunum.name = "MiniDunya"
	_gorunum.size = PIKSEL_BOYUT
	_gorunum.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_gorunum.handle_input_locally = false
	_gorunum.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_gorunum)

	# 2) Yukarıdan bakan ortogonal kamera.
	_kamera = Camera3D.new()
	_kamera.name = "MiniKamera"
	_kamera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_kamera.size = ODAK_MESAFE
	_kamera.near = 0.05
	_kamera.far = 200.0
	_kamera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_kamera.current = true
	_gorunum.add_child(_kamera)

	# 3) Görüntüyü gösteren resim.
	_resim = TextureRect.new()
	_resim.name = "MiniResim"
	_resim.texture = _gorunum.get_texture()
	_resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_resim.stretch_mode = TextureRect.STRETCH_SCALE
	_resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_resim)


# --- Ana sahne dünyasını mini haritaya bağla (main.gd çağırır) ---
func kur(dunya: SubViewport) -> void:
	if dunya == null or _gorunum == null:
		return
	_gorunum.world_3d = dunya.world_3d


func _process(_delta: float) -> void:
	if ana == null or not is_instance_valid(ana):
		return
	var oyuncu = ana.get("oyuncu")
	if oyuncu == null or not is_instance_valid(oyuncu):
		return
	if _kamera != null:
		var p = oyuncu.global_position
		_kamera.global_position = Vector3(p.x, p.y + KAMERA_YUKSEKLIK, p.z)
	queue_redraw()


func _draw() -> void:
	# İnce çerçeve ve hafif karartma.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.045, 0.05, 0.35), true)
	draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)),
		RENK_CERCEVE, false, 2.0)

	if ana == null or not is_instance_valid(ana):
		return
	var oyuncu = ana.get("oyuncu")
	if oyuncu == null or not is_instance_valid(oyuncu):
		return

	var merkez := size * 0.5
	var olcek: float = size.x / ODAK_MESAFE
	var p: Vector3 = oyuncu.global_position

	# 1) Kule işaretleri.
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
			var fark := Vector2(konum.x - p.x, konum.y - p.z) * olcek
			var pos := merkez + fark
			if pos.x < 4.0 or pos.y < 4.0 or pos.x > size.x - 4.0 or pos.y > size.y - 4.0:
				continue
			var renk := RENK_KULE
			if tamam is Array and i < tamam.size() and bool(tamam[i]):
				renk = RENK_KULE_BITTI
			draw_rect(Rect2(pos - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), renk, true)
			draw_rect(Rect2(pos - Vector2(3.5, 3.5), Vector2(7.0, 7.0)),
				Color(0.1, 0.1, 0.1, 0.8), false, 1.0)

	# 2) FAZ F: köy merkezi.
	var koy = ana.call("harita_koy") if ana.has_method("harita_koy") else null
	if koy is Vector2:
		var koy_pos := merkez + Vector2(koy.x - p.x, koy.y - p.z) * olcek
		if koy_pos.x > 6.0 and koy_pos.y > 6.0 \
				and koy_pos.x < size.x - 6.0 and koy_pos.y < size.y - 6.0:
			draw_circle(koy_pos, 6.0, RENK_KOY)
			draw_arc(koy_pos, 10.0, 0.0, TAU, 20, RENK_KOY, 1.5, true)

	# 3) Başlangıç noktası.
	var bas := merkez + Vector2(-p.x, -p.z) * olcek
	if bas.x > 4.0 and bas.y > 4.0 and bas.x < size.x - 4.0 and bas.y < size.y - 4.0:
		draw_circle(bas, 3.0, RENK_BASLANGIC)
		draw_arc(bas, 6.0, 0.0, TAU, 16, RENK_BASLANGIC, 1.0, true)

	# 4) Oyuncunun yön oku (kuzey yukarı).
	var yaw := 0.0
	var km = ana.get("kamera_mentesesi")
	if km != null and is_instance_valid(km):
		yaw = float(km.rotation.y)
	var ileri := Vector2(-sin(yaw), -cos(yaw))
	var yan := Vector2(-ileri.y, ileri.x)
	var p1 := merkez + ileri * OK_BOYU
	var p2 := merkez - ileri * (OK_BOYU * 0.55) + yan * (OK_BOYU * 0.55)
	var p3 := merkez - ileri * (OK_BOYU * 0.55) - yan * (OK_BOYU * 0.55)
	draw_colored_polygon(PackedVector2Array([p1, p2, p3]), RENK_OK)
	draw_arc(merkez, OK_BOYU + 3.0, 0.0, TAU, 24, Color(0.2, 0.2, 0.2, 0.5), 1.0, true)
