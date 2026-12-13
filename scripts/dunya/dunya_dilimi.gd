extends RefCounted
# ============================================================
# FAZ F: 3 x 3 KM HARİTA İÇİN PARÇA (CHUNK) YÜKLEME
#
# Dünya 3 km x 3 km'dir. Her yerde ağaç ve kaya olması ağırdır.
# Bu yüzden süsler 100 m'lik parçalar hâlinde üretilir:
#   - Oyuncunun çevresindeki parçalar yüklenir.
#   - Uzaktaki parçalar bellekten silinir.
#   - Aynı tohum aynı parçayı verir; ağaçlar yer değiştirmez.
# Patika, evler, köy meydanı ve kule çevresi boş bırakılır.
# ============================================================

const CHUNK_BOYU := 100.0
# FAZ OPT: görüş mesafesi. Bu mesafeden uzak ağaç, kaya ve çalı
# yumuşakça silinir; kesik kenar görünmez. main.gd yazar.
const GORUS_MESAFESI := 140.0
# FAZ OPT: yukleme yaricapi gorus mesafesiyle ayni. Parca, en yakin
# noktasi GORUS_MESAFESI'ne girdiginde yuklenir. Boylece agaclar tam
# sisin icinde (görünmezken) olusur; sinira ani giris olmaz.
const YUKLEME_MESAFESI := GORUS_MESAFESI
# Silme esigi: parca merkezi bu mesafeyi asinca silinir. Pay, sinirda
# yukle/sil titremesi olmasin diye bir parca boyu kadardir.
const BOSALTMA_MESAFESI := GORUS_MESAFESI + CHUNK_BOYU
const AGAC_SAYISI := 6               # parça başına ağaç denemesi
const KAYA_SAYISI := 1
# FAZ G: ağaçlar birbirinin içine girmesin diye en az bu kadar
# uzakta dururlar. Yoksa iki ağaç üst üste binip "bozuk" görünüyordu.
const AGAC_ARALIK := 3.6
const KAYA_ARALIK := 2.2
const AGAC_DENEME := 8               # yer bulmak için en fazla deneme
# FAZ G: ağaç çarpışmaları yalnızca oyuncunun yakınındaki parçalarda
# tutulur. Böylece telefonda boşuna fizik gövdesi taşınmaz.
# Bu yarıçaptaki her ağacın çarpışması kesin vardır.
const CARPISMA_MESAFESI := 60.0
const YAPRAK_KUMESI := 2             # her ağaçta iki yaprak kümesi
const TOHUM := 7331
const YARIM_DUNYA := 1500.0          # 3 km haritanın yarısı
const RUZGAR_SHADER := preload("res://shaders/ruzgar.gdshader")
const DETAYLAR := preload("res://scripts/dunya/detaylar.gd")

static var _kok: Node3D = null
static var _yuklu: Dictionary = {}    # Vector2i -> Node3D
static var _son_merkez := Vector2i(999999, 999999)
static var _gorus := GORUS_MESAFESI
static var _ilk_guncelleme := true
static var _yollar: Array = []
static var _binalar: Array = []
static var _boy_paketi: Dictionary = {}


# --- Sistemi kur. yollar ve binalar çimdeki gibi sözlük listesidir. ---
static func kur(ebeveyn: Node, yollar: Array, binalar: Array) -> void:
	temizle()
	if ebeveyn == null:
		return
	_kok = Node3D.new()
	_kok.name = "DunyaParcalari"
	_kok.add_to_group("dunya_parcalari")
	ebeveyn.add_child(_kok)
	_yollar = yollar.duplicate()
	_binalar = binalar.duplicate()
	_son_merkez = Vector2i(999999, 999999)
	_ilk_guncelleme = true
	_meshleri_hazirla()


# --- Oyuncuya göre parçaları yükle / boşalt ---
static func guncelle(oyuncu_konum: Vector3) -> void:
	if _kok == null or not is_instance_valid(_kok):
		return
	var merkez := Vector2i(
		int(floor(oyuncu_konum.x / CHUNK_BOYU)),
		int(floor(oyuncu_konum.z / CHUNK_BOYU)))

	# FAZ OPT: yukleme ve silme her karede taranir. Eskiden yalnizca
	# oyuncu yeni bir 100 m'lik parçaya girince taranirdi; bu yuzden
	# parca gorus mesafesinin icinde (100 m'de) yuklenip ani belirirdi.
	_son_merkez = merkez
	_ilk_guncelleme = false
	var yaricap := int(ceil(YUKLEME_MESAFESI / CHUNK_BOYU)) + 1

	# Yeni parçaları yükle.
	for dx in range(-yaricap, yaricap + 1):
		for dz in range(-yaricap, yaricap + 1):
			var koord := Vector2i(merkez.x + dx, merkez.y + dz)
			if _yuklu.has(koord):
				continue
			var parca_merkez := Vector2(
				(float(koord.x) + 0.5) * CHUNK_BOYU,
				(float(koord.y) + 0.5) * CHUNK_BOYU)
			# Dünyanın dışında parça üretme.
			if absf(parca_merkez.x) > YARIM_DUNYA \
					or absf(parca_merkez.y) > YARIM_DUNYA:
				continue
			# FAZ OPT: parcanin en yakin noktasi olculur (merkez degil).
			# Yoksa merkez 200 m'deyken icindeki agaclar 140 m'de
			# gorunur ve bosuna yuklu kalirdi.
			if _en_yakin_mesafe(oyuncu_konum, koord) > YUKLEME_MESAFESI:
				continue
			_yuklu[koord] = _parca_olustur(koord)

	# Uzak parçaları sil.
	var silinecek: Array = []
	for koord in _yuklu.keys():
		var merkez2 := Vector2(
			(float(koord.x) + 0.5) * CHUNK_BOYU,
			(float(koord.y) + 0.5) * CHUNK_BOYU)
		var oyuncu_xz2 := Vector2(oyuncu_konum.x, oyuncu_konum.z)
		if oyuncu_xz2.distance_to(merkez2) > BOSALTMA_MESAFESI:
			silinecek.append(koord)
	for koord in silinecek:
		var dugum: Node3D = _yuklu.get(koord)
		_yuklu.erase(koord)
		if dugum != null and is_instance_valid(dugum):
			dugum.queue_free()

	# FAZ G: çarpışmaları yalnızca yakın parçalarda tut.
	_carpismalari_guncelle(oyuncu_konum)


# --- FAZ OPT: oyuncudan parcanin en yakin noktasina uzaklik ---
static func _en_yakin_mesafe(oyuncu_konum: Vector3, koord: Vector2i) -> float:
	var parca_merkez := Vector2(
		(float(koord.x) + 0.5) * CHUNK_BOYU,
		(float(koord.y) + 0.5) * CHUNK_BOYU)
	var dx := maxf(absf(oyuncu_konum.x - parca_merkez.x) - CHUNK_BOYU * 0.5,
		0.0)
	var dz := maxf(absf(oyuncu_konum.z - parca_merkez.y) - CHUNK_BOYU * 0.5,
		0.0)
	return Vector2(dx, dz).length()


# --- Test için: yuklu parca koordinatlari ---
static func yuklu_koordlar() -> Array:
	return _yuklu.keys()


static func parca_sayisi() -> int:
	return _yuklu.size()


# --- FAZ G: çarpışma gövdesi olan parça sayısı (test için) ---
static func carpismali_parca_sayisi() -> int:
	var toplam := 0
	for dugum in _yuklu.values():
		if dugum != null and is_instance_valid(dugum) and _carpisma_govdesi(dugum) != null:
			toplam += 1
	return toplam


# --- FAZ G: yüklü parçalardaki ağaç çarpışmalarının sayısı (test için) ---
static func agac_carpisma_sayisi() -> int:
	var toplam := 0
	for dugum in _yuklu.values():
		if dugum == null or not is_instance_valid(dugum):
			continue
		for alt in dugum.get_children():
			if alt is StaticBody3D:
				toplam += alt.get_child_count()
	return toplam


# --- FAZ G: çarpışma verileri (konum, yarıçap, boy). Test için. ---
static func agac_carpisma_verileri() -> Array:
	var liste: Array = []
	for dugum in _yuklu.values():
		if dugum == null or not is_instance_valid(dugum):
			continue
		var govde := _carpisma_govdesi(dugum)
		if govde != null:
			liste.append_array(govde.get_meta("agaclar", []))
	return liste


# --- FAZ G: parçanın çarpışma gövdesini bul ---
static func _carpisma_govdesi(parca: Node) -> Node3D:
	for alt in parca.get_children():
		if alt is StaticBody3D and not alt.is_queued_for_deletion():
			return alt
	return null


# --- FAZ G: yakın parçalarda çarpışmayı kur, uzakta kaldır ---
static func _carpismalari_guncelle(oyuncu_konum: Vector3) -> void:
	var oyuncu_xz := Vector2(oyuncu_konum.x, oyuncu_konum.z)
	var sinir := CARPISMA_MESAFESI + CHUNK_BOYU * 0.8
	for koord in _yuklu.keys():
		var parca: Node3D = _yuklu[koord]
		if parca == null or not is_instance_valid(parca):
			continue
		var merkez := Vector2(
			(float(koord.x) + 0.5) * CHUNK_BOYU,
			(float(koord.y) + 0.5) * CHUNK_BOYU)
		var mevcut := _carpisma_govdesi(parca)
		if oyuncu_xz.distance_to(merkez) <= sinir:
			if mevcut == null:
				_carpisma_olustur(parca)
		elif mevcut != null:
			mevcut.queue_free()


# --- FAZ G: bir parçanın ağaç çarpışmalarını oluştur ---
static func _carpisma_olustur(parca: Node3D) -> void:
	var veriler: Array = parca.get_meta("agac_carpismasi", [])
	if veriler.is_empty():
		return
	var govde := StaticBody3D.new()
	govde.name = "AgacCarpismasi"
	govde.add_to_group("agac_carpismalari")
	govde.set_meta("agaclar", veriler)
	for veri in veriler:
		var sekil := CylinderShape3D.new()
		sekil.radius = float(veri["yaricap"])
		sekil.height = float(veri["boy"])
		var dugum := CollisionShape3D.new()
		dugum.shape = sekil
		dugum.position = veri["konum"]
		govde.add_child(dugum)
	parca.add_child(govde)


static func temizle() -> void:
	if _kok != null and is_instance_valid(_kok):
		_kok.queue_free()
	_kok = null
	_yuklu.clear()
	_son_merkez = Vector2i(999999, 999999)
	_ilk_guncelleme = true


# --- Bir parça: ağaç gövdeleri, yaprakları ve kayalar (MultiMesh) ---
static func _parca_olustur(koord: Vector2i) -> Node3D:
	_meshleri_hazirla()
	var parca := Node3D.new()
	parca.name = "Parca_%d_%d" % [koord.x, koord.y]
	_kok.add_child(parca)

	var r := RandomNumberGenerator.new()
	r.seed = TOHUM + koord.x * 977 + koord.y * 131
	var taban := Vector2(float(koord.x) * CHUNK_BOYU, float(koord.y) * CHUNK_BOYU)

	var govde_donusum: Array[Transform3D] = []
	var yaprak_donusum: Array[Transform3D] = []
	var yaprak_renk: Array[Color] = []
	var kaya_donusum: Array[Transform3D] = []
	var dolu: Array[Vector2] = []       # bu parçadaki ağaç ve kaya yerleri

	# FAZ G: ağaç çarpışmaları burada toplanır; fizik gövdesi yalnızca
	# oyuncu yakındayken kurulur (bkz. _carpismalari_guncelle).
	var carpisma_verileri: Array = []

	# Ağaçlar.
	for i in AGAC_SAYISI:
		var nokta := taban
		var bulundu := false
		for deneme in AGAC_DENEME:
			nokta = taban + Vector2(
				r.randf_range(4.0, CHUNK_BOYU - 4.0),
				r.randf_range(4.0, CHUNK_BOYU - 4.0))
			if _yasak(nokta):
				continue
			if _cok_yakin(nokta, dolu, AGAC_ARALIK):
				continue
			bulundu = true
			break
		if not bulundu:
			continue
		dolu.append(nokta)
		var govde_boyu := r.randf_range(2.3, 3.4)
		var kalinlik := r.randf_range(0.8, 1.2)
		var yer := Vector3(nokta.x, 0.0, nokta.y)
		govde_donusum.append(Transform3D(
			Basis(Vector3.UP, r.randf_range(0.0, TAU)).scaled(
				Vector3(kalinlik, govde_boyu, kalinlik)),
			yer + Vector3.UP * govde_boyu * 0.5))

		# İki yaprak kümesi: taç daha dolgun durur (tek küre "bozuk" görünüyordu).
		for j in YAPRAK_KUMESI:
			var yaricap := (1.45 - float(j) * 0.30) * r.randf_range(0.9, 1.15)
			yaprak_donusum.append(Transform3D(
				Basis(Vector3.UP, r.randf_range(0.0, TAU)).scaled(
					Vector3(yaricap, yaricap * 0.85, yaricap)),
				Vector3(
					nokta.x + r.randf_range(-0.25, 0.25) * kalinlik,
					govde_boyu + 0.85 + float(j) * 0.5,
					nokta.y + r.randf_range(-0.25, 0.25) * kalinlik)))
			yaprak_renk.append(Palet.ton("yosun",
				int(nokta.x + nokta.y) + j * 7, 0.09))

		# Gövde çarpışması: görünen gövdeye uygun ince silindir.
		carpisma_verileri.append({
			"konum": Vector3(nokta.x, govde_boyu * 0.5, nokta.y),
			"yaricap": 0.30 * kalinlik,
			"boy": govde_boyu,
		})

	# Kayalar.
	for i in KAYA_SAYISI:
		var nokta := taban
		var bulundu := false
		for deneme in AGAC_DENEME:
			nokta = taban + Vector2(
				r.randf_range(6.0, CHUNK_BOYU - 6.0),
				r.randf_range(6.0, CHUNK_BOYU - 6.0))
			if _yasak(nokta):
				continue
			if _cok_yakin(nokta, dolu, KAYA_ARALIK):
				continue
			bulundu = true
			break
		if not bulundu:
			continue
		dolu.append(nokta)
		var boy := r.randf_range(0.9, 2.0)
		kaya_donusum.append(Transform3D(
			Basis(Vector3.UP, r.randf_range(0.0, TAU)).scaled(
				Vector3(boy, boy * 0.7, boy)),
			Vector3(nokta.x, boy * 0.25, nokta.y)))

	parca.set_meta("agac_carpismasi", carpisma_verileri)

	if not govde_donusum.is_empty():
		var mm := _multimesh(_boy_paketi["govde"], govde_donusum)
		var dugum := MultiMeshInstance3D.new()
		dugum.multimesh = mm
		dugum.material_override = _boy_paketi["govde_malzeme"]
		_gorunum_araligi(dugum)
		dugum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parca.add_child(dugum)

	if not yaprak_donusum.is_empty():
		var mm2 := _multimesh(_boy_paketi["yaprak"], yaprak_donusum, yaprak_renk)
		var dugum2 := MultiMeshInstance3D.new()
		dugum2.multimesh = mm2
		dugum2.material_override = _boy_paketi["yaprak_malzeme"]
		_gorunum_araligi(dugum2)
		dugum2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parca.add_child(dugum2)

	if not kaya_donusum.is_empty():
		var mm3 := _multimesh(_boy_paketi["kaya"], kaya_donusum)
		var dugum3 := MultiMeshInstance3D.new()
		dugum3.multimesh = mm3
		dugum3.material_override = _boy_paketi["kaya_malzeme"]
		_gorunum_araligi(dugum3)
		parca.add_child(dugum3)

	return parca


# --- FAZ OPT: görüş mesafesini ayarla (grafik ayarı değişince) ---
static func gorus_ayarla(mesafe: float) -> void:
	_gorus = clampf(mesafe, 60.0, 400.0)
	for parca in _yuklu.values():
		if parca == null or not is_instance_valid(parca):
			continue
		for cocuk in parca.get_children():
			if cocuk is MultiMeshInstance3D \
					and cocuk.visibility_range_end > 0.0:
				_gorunum_araligi(cocuk)


# --- FAZ OPT: mesafe sınırı + yumuşak silinme ---
static func _gorunum_araligi(dugum: GeometryInstance3D) -> void:
	dugum.visibility_range_end = _gorus
	dugum.visibility_range_end_margin = 20.0
	dugum.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


static func _multimesh(mesh: Mesh, donusumler: Array[Transform3D],
		renkler: Array[Color] = []) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	# use_colors, örnek sayısı yazılmadan ÖNCE ayarlanmalı.
	if not renkler.is_empty():
		mm.use_colors = true
	mm.instance_count = donusumler.size()
	for i in donusumler.size():
		mm.set_instance_transform(i, donusumler[i])
		if not renkler.is_empty() and i < renkler.size():
			mm.set_instance_color(i, renkler[i])
	return mm


# --- Meshler ve malzemeler bir kez hazırlanır ---
static func _meshleri_hazirla() -> void:
	if not _boy_paketi.is_empty():
		return
	var govde := CylinderMesh.new()
	govde.top_radius = 0.18
	govde.bottom_radius = 0.28
	govde.height = 1.0
	govde.radial_segments = 8
	govde.rings = 2
	var yaprak := SphereMesh.new()
	yaprak.radius = 1.0
	yaprak.height = 2.0
	yaprak.radial_segments = 12
	yaprak.rings = 6

	var yaprak_malzeme := ShaderMaterial.new()
	yaprak_malzeme.shader = RUZGAR_SHADER
	yaprak_malzeme.set_shader_parameter("renk", Color.WHITE)
	yaprak_malzeme.set_shader_parameter("salinim", 0.10)
	yaprak_malzeme.set_shader_parameter("hiz", 0.9)
	# Taç 3 m'ye kadar büyür; boy da ona göre büyük olmalı, yoksa
	# yapraklar tabandan kesilip kaymış gibi görünür.
	yaprak_malzeme.set_shader_parameter("boy", 2.4)

	_boy_paketi = {
		"govde": govde,
		"yaprak": yaprak,
		"kaya": DETAYLAR.kaya_meshi(),
		"govde_malzeme": Dokular.ahsap(),
		"yaprak_malzeme": yaprak_malzeme,
		"kaya_malzeme": Dokular.tas(true),
	}


# --- Patika, bina, başlangıç ve kule çevresi boş kalsın ---
static func _yasak(nokta: Vector2) -> bool:
	if absf(nokta.x) > YARIM_DUNYA - 20.0 or absf(nokta.y) > YARIM_DUNYA - 20.0:
		return true
	if nokta.length() < 14.0:
		return true
	# Kule çevresi.
	if nokta.distance_to(Vector2(0.0, -800.0)) < 26.0:
		return true
	for yol in _yollar:
		var a: Vector2 = yol["a"]
		var b: Vector2 = yol["b"]
		var yari: float = yol["yari"]
		if _nokta_cizgi_mesafesi(nokta, a, b) < yari + 4.0:
			return true
	for bina in _binalar:
		var konum: Vector2 = bina["konum"]
		var yaricap: float = bina["yaricap"]
		if nokta.distance_to(konum) < yaricap + 3.0:
			return true
	return false


# --- Yeni ağaç eski ağaca / kayaya çok yakın mı? ---
static func _cok_yakin(nokta: Vector2, yerler: Array, aralik: float) -> bool:
	for eski in yerler:
		if nokta.distance_to(eski) < aralik:
			return true
	return false


static func _nokta_cizgi_mesafesi(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var uzunluk_kare := ab.length_squared()
	if uzunluk_kare < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / uzunluk_kare, 0.0, 1.0)
	return p.distance_to(a + ab * t)
