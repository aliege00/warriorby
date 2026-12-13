extends RefCounted
class_name CimAlani
# ============================================================
# FAZ E: MULTIMESH CIM
#
# Cim, parca parca (chunk) MultiMeshInstance3D olarak cizilir.
# Yalnizca oyuncuya yakin chunk'lar gorunur (CIM_MESAFESI).
# Patika ve bina altinda cim yoktur.
#
# Her tutam iki capraz duzlemdir; doku alpha scissor ile kesilir.
# Yogunluk Ayarlar'dan degisir (0.0 - 1.5).
# ============================================================

const CIM_SHADER := preload("res://shaders/cim.gdshader")

const CHUNK_BOYU := 20.0
const ALAN_SOL := Vector2(-80.0, -100.0)   # x, z baslangic
const ALAN_BOYU := Vector2(160.0, 140.0)   # x, z boyut
const CIM_MESAFESI := 45.0                  # bu mesafedeki chunk'lar cizilir
const TUTAM_BASI := 90                      # chunk basina tutam (yogunluk 1)
const VARSAYILAN_YOGUNLUK := 1.0

static var _chunklar: Array = []            # {dugum, merkez}
static var _kok: Node3D = null
static var _mesafe := CIM_MESAFESI
static var _son_merkez := Vector2i(999999, 999999)
static var _ilk_guncelleme := true
static var _malzeme: ShaderMaterial = null


# --- Butun cim alanini kur ---
# yollar: [{a: Vector2, b: Vector2, yari: float}]
# binalar: [{konum: Vector2, yaricap: float}]
static func olustur(ebeveyn: Node, yollar: Array, binalar: Array,
		yogunluk: float = VARSAYILAN_YOGUNLUK) -> Node3D:
	_chunklar.clear()
	_malzeme = null
	_ilk_guncelleme = true
	_son_merkez = Vector2i(999999, 999999)
	if ebeveyn == null:
		return null
	_kok = Node3D.new()
	_kok.name = "CimAlani"
	_kok.add_to_group("cimler")
	ebeveyn.add_child(_kok)

	var oran := clampf(yogunluk, 0.0, 1.5)
	if oran <= 0.01:
		return _kok

	var doku := _cim_dokusu()
	var malzeme := ShaderMaterial.new()
	malzeme.shader = CIM_SHADER
	malzeme.set_shader_parameter("doku", doku)
	malzeme.set_shader_parameter("salinim", 0.05)
	malzeme.set_shader_parameter("hiz", 1.0)
	malzeme.set_shader_parameter("boy", 0.5)
	malzeme.set_shader_parameter("oyuncu_konum", Vector3.ZERO)
	malzeme.set_shader_parameter("oyuncu_yon", Vector2.ZERO)
	malzeme.set_shader_parameter("oyuncu_hiz", 0.0)
	malzeme.set_shader_parameter("etki_yaricap", 2.2)
	_malzeme = malzeme

	var tutam_mesh := _tutam_meshi()
	var sutun := int(ceil(ALAN_BOYU.x / CHUNK_BOYU))
	var satir := int(ceil(ALAN_BOYU.y / CHUNK_BOYU))
	var tohum := 7311

	for sx in sutun:
		for sz in satir:
			var merkez := Vector2(
				ALAN_SOL.x + (float(sx) + 0.5) * CHUNK_BOYU,
				ALAN_SOL.y + (float(sz) + 0.5) * CHUNK_BOYU)
			var adet := int(float(TUTAM_BASI) * oran)
			var yerlesen := 0
			var rastgele := RandomNumberGenerator.new()
			rastgele.seed = tohum + sx * 977 + sz * 131
			var donusumler: Array[Transform3D] = []
			var renkler: Array[Color] = []
			var deneme := 0
			while yerlesen < adet and deneme < adet * 5:
				deneme += 1
				var x := merkez.x + rastgele.randf_range(-CHUNK_BOYU * 0.5,
					CHUNK_BOYU * 0.5)
				var z := merkez.y + rastgele.randf_range(-CHUNK_BOYU * 0.5,
					CHUNK_BOYU * 0.5)
				if _yasak(x, z, yollar, binalar):
					continue
				var olcek := rastgele.randf_range(0.75, 1.25)
				var boy := rastgele.randf_range(0.7, 1.15)
				var basis := Basis(Vector3.UP,
					rastgele.randf_range(0.0, TAU)).scaled(
					Vector3(olcek, boy, olcek))
				donusumler.append(Transform3D(basis, Vector3(x, 0.0, z)))
				var yesil := Palet.ton("yosun", int(x * 17.0 + z * 31.0), 0.07)
				yesil = yesil.lightened(rastgele.randf_range(-0.05, 0.10))
				renkler.append(yesil)
				yerlesen += 1

			if donusumler.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = tutam_mesh
			mm.instance_count = donusumler.size()
			for i in donusumler.size():
				mm.set_instance_transform(i, donusumler[i])
				mm.set_instance_color(i, renkler[i])
			var dugum := MultiMeshInstance3D.new()
			dugum.name = "Cim_%d_%d" % [sx, sz]
			dugum.multimesh = mm
			dugum.material_override = malzeme
			dugum.visibility_range_end = CIM_MESAFESI + 8.0
			dugum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_kok.add_child(dugum)
			_chunklar.append({"dugum": dugum, "merkez": merkez})

	guncelle(Vector3.ZERO)
	return _kok


# --- Chunk gorunurlugunu oyuncuya gore guncelle (her kare cagrilir) ---
# oyuncu_hiz_vektoru: oyuncunun hiz vektoru. Cim yalnizca yatay hiza
# egilir; dusey hiz (dusme, ziplama) cime egilme vermez.
static func guncelle(oyuncu_konum: Vector3,
		oyuncu_hiz_vektoru: Vector3 = Vector3.ZERO) -> void:
	if _chunklar.is_empty():
		return
	# Çim shader'ı oyuncuya her karede tepki verir.
	if _malzeme != null and is_instance_valid(_malzeme):
		_malzeme.set_shader_parameter("oyuncu_konum", oyuncu_konum)
		var yatay := Vector2(oyuncu_hiz_vektoru.x, oyuncu_hiz_vektoru.z)
		_malzeme.set_shader_parameter("oyuncu_hiz",
			clampf(yatay.length(), 0.0, 8.0))
		_malzeme.set_shader_parameter("oyuncu_yon",
			yatay.normalized() if yatay.length_squared() > 0.0001 else Vector2.ZERO)

	var merkez_koord := Vector2i(
		int(floor(oyuncu_konum.x / CHUNK_BOYU)),
		int(floor(oyuncu_konum.z / CHUNK_BOYU)))
	if not _ilk_guncelleme and merkez_koord == _son_merkez:
		return
	_son_merkez = merkez_koord
	_ilk_guncelleme = false
	var xz := Vector2(oyuncu_konum.x, oyuncu_konum.z)
	for veri in _chunklar:
		var dugum: Node3D = veri["dugum"]
		if dugum == null or not is_instance_valid(dugum):
			continue
		var merkez: Vector2 = veri["merkez"]
		dugum.visible = xz.distance_to(merkez) <= _mesafe + CHUNK_BOYU * 0.8


static func mesafe_ayarla(mesafe: float) -> void:
	_mesafe = clampf(mesafe, 15.0, 90.0)
	for veri in _chunklar:
		var dugum: Node3D = veri["dugum"]
		if dugum != null and is_instance_valid(dugum):
			dugum.visibility_range_end = _mesafe + 8.0


static func chunk_sayisi() -> int:
	return _chunklar.size()


static func malzeme() -> ShaderMaterial:
	return _malzeme


static func chunk_listesi() -> Array:
	return _chunklar


# --- Patika ve bina altinda cim olmasin ---
static func _yasak(x: float, z: float, yollar: Array, binalar: Array) -> bool:
	var nokta := Vector2(x, z)
	# Dogdugumuz yer bos kalsin.
	if nokta.length() < 3.0:
		return true
	for yol in yollar:
		var a: Vector2 = yol["a"]
		var b: Vector2 = yol["b"]
		var yari: float = yol["yari"]
		if _nokta_cizgi_mesafesi(nokta, a, b) < yari:
			return true
	for bina in binalar:
		var konum: Vector2 = bina["konum"]
		var yaricap: float = bina["yaricap"]
		if nokta.distance_to(konum) < yaricap:
			return true
	return false


static func _nokta_cizgi_mesafesi(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var uzunluk_kare := ab.length_squared()
	if uzunluk_kare < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / uzunluk_kare, 0.0, 1.0)
	return p.distance_to(a + ab * t)


# --- Iki capraz duzlemden cim tutami ---
static func _tutam_meshi() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_duzlem_ekle(st, 0.0)
	st.generate_normals()
	return st.commit()


static func _duzlem_ekle(st: SurfaceTool, aci: float) -> void:
	var yan := Vector3(-sin(aci), 0.0, cos(aci))
	var yari := 0.10
	var boy := 0.5
	var p0 := -yan * yari
	var p1 := yan * yari
	var p2 := yan * yari + Vector3.UP * boy
	var p3 := -yan * yari + Vector3.UP * boy
	var uv0 := Vector2(0.0, 1.0)
	var uv1 := Vector2(1.0, 1.0)
	var uv2 := Vector2(1.0, 0.0)
	var uv3 := Vector2(0.0, 0.0)
	_ucgen(st, p0, p1, p2, uv0, uv1, uv2)
	_ucgen(st, p0, p2, p3, uv0, uv2, uv3)


static func _ucgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	st.set_uv(uc)
	st.add_vertex(c)


# --- Prosedurel cim dokusu (saydam zemin + yesil yapraklar) ---
static func _cim_dokusu() -> ImageTexture:
	var boy := 32
	var resim := Image.create(boy, boy, false, Image.FORMAT_RGBA8)
	resim.fill(Color(0.0, 0.0, 0.0, 0.0))
	var r := RandomNumberGenerator.new()
	r.seed = 991
	for i in 9:
		var x0 := r.randi_range(5, boy - 6)
		var yukseklik := r.randi_range(16, 30)
		var egim := r.randf_range(-4.0, 4.0)
		var yesil := Palet.ton("yosun", 400 + i, 0.10).lightened(0.06)
		for y in range(boy - 1, boy - 1 - yukseklik, -1):
			var oran := float(boy - 1 - y) / float(yukseklik)
			var x := int(round(float(x0) + egim * oran))
			for w in 2:
				if x + w >= 0 and x + w < boy:
					resim.set_pixel(x + w, y, yesil)
	return ImageTexture.create_from_image(resim)
