extends Node3D
# ============================================================
# FAZ 1 + FAZ 2: Birinci şahıs kılıç, eller ve kılıç savaşı.
#
# Bu düğüm KAMERANIN çocuğudur (KameraEgik). Böylece kılıç hep
# ekranın sağ altında durur ve kamerayla birlikte döner.
#
# FAZ 1:
#   - Kılıç ve iki el kodla üretilir: topuz, deri kabza, altın
#     çapraz siper, kan oluğu olan bıçak, sivri uç, eldivenli eller.
#   - Duruşlar: nefes, yürüme salınımı, koşma eğimi, eğilme.
#   - Vuruşlar: sağa, sola, yukarıdan aşağı, saplama, ağır.
#   - Siper (blok).
#
# FAZ 2:
#   - Vuruş üç evreli: kurulma, vuruş, toparlanma.
#   - Bıçak boyunca üç nokta (dip, orta, uç) her fizik karesinde
#     taranır. Önceki konumdan yeni konuma örnek alınır, böylece
#     hızlı savurmada vuruş kaçmaz. Aynı savurmada hedefe bir kez
#     hasar verilir.
#   - Kılıç-kılıç teması: iki kılıç da savruluyorsa ikisi de geri
#     teper. Blok tutarken gelen kılıç seker.
#   - Parry: siper son 0.2 saniye içinde basıldıysa düşman sendeler.
# ============================================================

# --- Hasar ve menzil ---
const HASAR_HAFIF := 22.0        # hafif vuruşun hasarı
const HASAR_AGIR := 42.0         # ağır vuruşun hasarı
const MENZIL_YAKIN := 1.25       # taramanın ilk noktası (metre)
const MENZIL_UZAK := 1.95        # taramanın ikinci noktası (metre)
const VURUS_YARICAP := 0.62      # hasar küresinin yarıçapı (metre)
const TARAMA_ADIMI := 0.20       # iki örnek arası en fazla mesafe (metre)

# --- Dayanıklılık maliyetleri (FAZ 2: biraz daha yavaş bitsin) ---
const MALIYET_HAFIF := 6.0
const MALIYET_AGIR := 16.0

# --- Duruşlar: açı (derece) ve konum (metre, kamera uzayı) ---
const TEMEL_ACI := Vector3(-28.0, -12.0, -22.0)
const TEMEL_KONUM := Vector3(0.30, -0.30, -0.55)
const SIPER_ACI := Vector3(-74.0, 4.0, 58.0)
const SIPER_KONUM := Vector3(0.12, -0.24, -0.46)

# --- Hareket salınımı ---
const NEFES_HIZI := 1.7          # bekleme nefesinin hızı
const NEFES_ACI := 0.9           # nefes salınımı (derece)
const YURUME_SALINIM := 2.4      # yürürken sallanma (derece)
const YURUME_HIZI_SALINIM := 9.0 # sallanma hızı
const KOSMA_EGIM := 7.0          # koşarken kılıcın öne eğilmesi (derece)
const EGIK_ALCALMA := 0.13       # eğilirken kılıcın alçalması (metre)

# --- Kılıç-kılıç teması ---
const PARRY_PENCERESI := 0.2     # siper bu kadar önce basıldıysa parry (saniye)
const TEMAS_BEKLEME := 0.25      # iki temas efekti arası en az süre (saniye)
const GERI_TEPME_SURESI := 0.22  # kılıç geri teperken geçen süre (saniye)

# --- Vuruş verileri ---
# "hazirlik": kurulma açısı, "vurus": çarpma açısı
# "yandan": hasar noktasının sağa/sola kayması (metre)
const VURUSLAR := {
	"sag": {
		"hazirlik": Vector3(-22.0, -70.0, -38.0),
		"vurus": Vector3(-8.0, 58.0, 36.0),
		"hazirlik_suresi": 0.09,
		"vurus_suresi": 0.13,
		"toparlanma_suresi": 0.26,
		"hasar": HASAR_HAFIF,
		"maliyet": MALIYET_HAFIF,
		"yandan": 0.35,
	},
	"sol": {
		"hazirlik": Vector3(-22.0, 68.0, 38.0),
		"vurus": Vector3(-8.0, -62.0, -36.0),
		"hazirlik_suresi": 0.09,
		"vurus_suresi": 0.13,
		"toparlanma_suresi": 0.26,
		"hasar": HASAR_HAFIF,
		"maliyet": MALIYET_HAFIF,
		"yandan": -0.35,
	},
	"asagi": {
		"hazirlik": Vector3(-92.0, -4.0, -8.0),
		"vurus": Vector3(52.0, 2.0, 12.0),
		"hazirlik_suresi": 0.12,
		"vurus_suresi": 0.13,
		"toparlanma_suresi": 0.28,
		"hasar": HASAR_HAFIF,
		"maliyet": MALIYET_HAFIF,
		"yandan": 0.0,
	},
	"saplama": {
		"hazirlik": Vector3(-4.0, -16.0, -14.0),
		"vurus": Vector3(-86.0, -2.0, -4.0),
		"hazirlik_suresi": 0.11,
		"vurus_suresi": 0.10,
		"toparlanma_suresi": 0.28,
		"hasar": HASAR_HAFIF,
		"maliyet": MALIYET_HAFIF,
		"yandan": 0.0,
	},
	"agir": {
		"hazirlik": Vector3(-112.0, -6.0, -6.0),
		"vurus": Vector3(58.0, 4.0, 14.0),
		"hazirlik_suresi": 0.30,
		"vurus_suresi": 0.15,
		"toparlanma_suresi": 0.42,
		"hasar": HASAR_AGIR,
		"maliyet": MALIYET_AGIR,
		"yandan": 0.0,
	},
}

# --- Sinyaller (main.gd efektleri bunlara bağlar) ---
signal temas(konum: Vector3, tur: String)     # "carpisma" veya "blok"
signal isabet(konum: Vector3, agir: bool)     # gövdeye vuruş

# --- main.gd bu referansları doldurur ---
var oyuncu: CharacterBody3D = null     # hasar ve dayanıklılık için
var kamera: Node3D = null              # baktığımız yön (KameraEgik)

var _taban: Node3D            # kılıç + eller: duruş burada döner
var _vurus_suruyor := false   # tween sürüyor mu?
var _siper := false           # SİPER düğmesi basılı mı?
var _mevcut_aci := TEMEL_ACI
var _mevcut_konum := TEMEL_KONUM
var _zaman := 0.0
var _vurulanlar: Array = []   # bu savurmada hasar alan gövdeler

# --- FAZ 2: tarama ve temas ---
var _bicak_noktalari: Array[Node3D] = []     # bıçak üzerindeki 3 nokta
var _onceki_noktalar: Array[Vector3] = []    # geçen fizik karesindeki yerleri
var _hasar_acik := false                     # sadece vuruş evresinde hasar
var _bu_vurus_hasari := HASAR_HAFIF
var _bicak_alani: Area3D
var _siper_zaman := -999.0                   # blok basıldığı an (saniye)
var _temas_bekleme := 0.0
var _tween: Tween = null


func _ready() -> void:
	_taban = Node3D.new()
	_taban.name = "KilicTaban"
	_taban.position = TEMEL_KONUM
	_taban.rotation_degrees = TEMEL_ACI
	add_child(_taban)

	_kilic_modeli()
	_elleri_olustur()

	# Bıçak noktalarının ilk yerlerini kaydet (ilk karede sıçrama olmasın).
	_noktalari_guncelle()
	_onceki_noktalar = _nokta_kopyasi()


# ============================================================
# MODEL: kılıç
# Kabza merkezi (0,0,0). Bıçak +Y yönüne bakar.
# ============================================================
func _kilic_modeli() -> void:
	var govde := Node3D.new()
	govde.name = "Kilic"
	_taban.add_child(govde)

	var metal := _malzeme(Color(0.74, 0.77, 0.84), 0.9, 0.2)     # parlak çelik
	var metal_koyu := _malzeme(Color(0.48, 0.51, 0.57), 0.85, 0.35)  # oluk
	var altin := _malzeme(Color(0.87, 0.69, 0.27), 1.0, 0.3)     # çapraz siper
	var deri := _malzeme(Color(0.24, 0.13, 0.08), 0.0, 0.85)     # kabza

	# 1) Topuz (kabzanın altındaki ağırlık): küre + küçük halka
	var topuz := _kure(govde, 0.052, Vector3(0.0, -0.165, 0.0), altin)
	topuz.scale = Vector3(1.0, 0.85, 1.0)
	_silindir(govde, 0.03, 0.035, 0.02, Vector3(0.0, -0.135, 0.0), altin)

	# 2) Kabza: deri kaplı, üstünde altın halkalar
	_silindir(govde, 0.027, 0.03, 0.20, Vector3(0.0, -0.03, 0.0), deri)
	for i in 4:
		var y: float = -0.115 + float(i) * 0.048
		_silindir(govde, 0.032, 0.032, 0.012, Vector3(0.0, y, 0.0), altin)

	# 3) Çapraz siper: ortada kalın, uçlarda ince iki kanat
	_kutu(govde, Vector3(0.13, 0.05, 0.075), Vector3(0.0, 0.09, 0.0), altin)
	for yon: float in [-1.0, 1.0]:
		var kanat := _kutu(govde, Vector3(0.10, 0.038, 0.062),
			Vector3(yon * 0.105, 0.085, 0.0), altin)
		kanat.rotation_degrees.z = yon * 9.0
		# Kanat ucundaki küçük topuz
		_kure(govde, 0.026, Vector3(yon * 0.155, 0.075, 0.0), altin)

	# 4) Bıçak gövdesi: uzun, hafif daralan çelik
	_kutu(govde, Vector3(0.078, 0.66, 0.024), Vector3(0.0, 0.455, 0.0), metal)
	# 4b) Bıçağın keskin kenarları (ince, parlak şeritler)
	for yon: float in [-1.0, 1.0]:
		var kenar := _kutu(govde, Vector3(0.012, 0.64, 0.016),
			Vector3(yon * 0.039, 0.45, 0.0), metal)
		kenar.rotation_degrees.z = yon * 4.0

	# 5) Kan oluğu: bıçağın ortasındaki koyu, ince çukur
	_kutu(govde, Vector3(0.018, 0.58, 0.027), Vector3(0.0, 0.44, 0.0), metal_koyu)

	# 6) Sivri uç: dört yüzlü piramit
	var uc := CylinderMesh.new()
	uc.top_radius = 0.0
	uc.bottom_radius = 0.042
	uc.height = 0.19
	uc.radial_segments = 4
	uc.rings = 1
	var uc_mesh := MeshInstance3D.new()
	uc_mesh.mesh = uc
	uc_mesh.position = Vector3(0.0, 0.875, 0.0)
	uc_mesh.rotation_degrees.y = 45.0
	uc_mesh.material_override = metal
	govde.add_child(uc_mesh)

	# 7) FAZ 2: bıçak boyunca üç tarama noktası (dip, orta, uç)
	for y: float in [0.22, 0.55, 0.95]:
		var nokta := Marker3D.new()
		nokta.position = Vector3(0.0, y, 0.0)
		govde.add_child(nokta)
		_bicak_noktalari.append(nokta)

	# 8) FAZ 2: kılıç-kılıç teması için alan (Area3D).
	#    Katman 3 (değer 4) = oyuncu kılıcı, maskesi 4 (değer 8) = düşman kılıcı.
	#    Böylece sadece düşman kılıçlarını algılar, gövdelere takılmaz.
	_bicak_alani = Area3D.new()
	_bicak_alani.name = "BicakAlani"
	_bicak_alani.collision_layer = 4
	_bicak_alani.collision_mask = 8
	_bicak_alani.monitoring = true
	var sekil := CapsuleShape3D.new()
	sekil.radius = 0.09
	sekil.height = 0.80
	var alan_sekli := CollisionShape3D.new()
	alan_sekli.shape = sekil
	alan_sekli.position = Vector3(0.0, 0.52, 0.0)
	_bicak_alani.add_child(alan_sekli)
	_bicak_alani.area_entered.connect(_kilic_temasi)
	govde.add_child(_bicak_alani)


# ============================================================
# MODEL: iki el ve kollar
# ============================================================
func _elleri_olustur() -> void:
	var eller := Node3D.new()
	eller.name = "Eller"
	_taban.add_child(eller)

	# Deri eldiven ve zırh kolu renkleri
	var eldiven := _malzeme(Color(0.27, 0.19, 0.14), 0.0, 0.7)
	var deri_koyu := _malzeme(Color(0.18, 0.12, 0.09), 0.0, 0.8)
	var zincir := _malzeme(Color(0.42, 0.44, 0.5), 0.85, 0.45)

	# 1) Sağ el: kabzayı üstten kavrar
	_el(eller, 0.0, -0.015, eldiven, deri_koyu)
	# 2) Sol el: kabzanın altında, topuzun üstünde
	_el(eller, 0.0, -0.115, eldiven, deri_koyu)

	# 3) Kollar: elden ekranın altına doğru inen zırh parçaları
	var sag_kol := _kutu(eller, Vector3(0.10, 0.34, 0.11),
		Vector3(0.06, -0.21, 0.10), zincir)
	sag_kol.rotation_degrees = Vector3(28.0, 0.0, -16.0)
	var sag_bilek := _kutu(eller, Vector3(0.085, 0.09, 0.095),
		Vector3(0.02, -0.075, 0.045), zincir)
	sag_bilek.rotation_degrees = Vector3(20.0, 0.0, -8.0)

	var sol_kol := _kutu(eller, Vector3(0.10, 0.36, 0.11),
		Vector3(-0.06, -0.30, 0.12), zincir)
	sol_kol.rotation_degrees = Vector3(34.0, 0.0, 18.0)


# --- Tek bir el: avuç + dört parmak + başparmak ---
func _el(ebeveyn: Node3D, x: float, y: float, malzeme: StandardMaterial3D,
		koyu: StandardMaterial3D) -> void:
	# Avuç (kabzanın arkasında)
	_kutu(ebeveyn, Vector3(0.085, 0.105, 0.075), Vector3(x, y, 0.045), malzeme)
	# Dört parmak: kabzayı önden sarar
	for i in 4:
		var py: float = y + 0.036 - float(i) * 0.026
		var parmak := _kutu(ebeveyn, Vector3(0.078, 0.02, 0.06),
			Vector3(x, py, -0.012), malzeme)
		parmak.rotation_degrees.x = -8.0
	# Boğum çizgileri (koyu)
	_kutu(ebeveyn, Vector3(0.088, 0.012, 0.012), Vector3(x, y + 0.02, 0.02), koyu)
	# Başparmak
	var basparmak := _kutu(ebeveyn, Vector3(0.026, 0.07, 0.028),
		Vector3(x - 0.045, y + 0.01, 0.0), malzeme)
	basparmak.rotation_degrees.z = 24.0


# --- Yardımcı: tek renkli metalik malzeme ---
func _malzeme(renk: Color, metalik: float, puruzluluk: float) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.metallic = metalik
	malzeme.roughness = puruzluluk
	return malzeme


# --- Yardımcı: kutu parça ---
func _kutu(ebeveyn: Node3D, boyut: Vector3, konum: Vector3,
		malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = boyut
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca


# --- Yardımcı: silindir parça ---
func _silindir(ebeveyn: Node3D, ust: float, alt: float, boy: float,
		konum: Vector3, malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = ust
	mesh.bottom_radius = alt
	mesh.height = boy
	mesh.radial_segments = 12
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca


# --- Yardımcı: küre parça ---
func _kure(ebeveyn: Node3D, yaricap: float, konum: Vector3,
		malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = yaricap
	mesh.height = yaricap * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca


# ============================================================
# VURUŞ: kurulma -> vuruş -> toparlanma
# yon: "sag", "sol", "asagi", "saplama" veya "agir"
# ============================================================
func saldir(yon: String = "sag", agir: bool = false) -> void:
	if _vurus_suruyor or _siper:
		return

	var anahtar := "agir" if agir else yon
	if not VURUSLAR.has(anahtar):
		anahtar = "sag"
	var veri: Dictionary = VURUSLAR[anahtar]

	# Dayanıklılık yetmezse vuruş olmaz, sadece yorgun bir sallanma olur.
	var maliyet: float = float(veri["maliyet"])
	if oyuncu != null and not bool(oyuncu.call("dayaniklilik_harca", maliyet)):
		_yorgun_salla()
		return

	_vurus_suruyor = true
	_vurulanlar.clear()
	_bu_vurus_hasari = float(veri["hasar"])

	var hazirlik: Vector3 = veri["hazirlik"]
	var vurus: Vector3 = veri["vurus"]
	var hazirlik_suresi: float = float(veri["hazirlik_suresi"])
	var vurus_suresi: float = float(veri["vurus_suresi"])
	var toparlanma: float = float(veri["toparlanma_suresi"])

	_tween = create_tween()
	# 1) Kurulma: kılıç geriye/yanına çekilir (oyuncu vuruşu görsün)
	_tween.tween_property(_taban, "rotation_degrees", hazirlik, hazirlik_suresi) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# 2) Vuruş evresi açılır: bıçak taraması burada çalışır.
	_tween.tween_callback(_hasar_ac.bind(true))
	_tween.tween_property(_taban, "rotation_degrees", vurus, vurus_suresi) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3) Vuruş evresi kapanır (hasar artık verilmez).
	_tween.tween_callback(_hasar_ac.bind(false))
	# 4) Toparlanma: kılıç yavaşça duruşa döner
	_tween.tween_property(_taban, "rotation_degrees", TEMEL_ACI, toparlanma) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_vurus_bitti)


# --- Bıçak taramasını aç/kapat ---
func _hasar_ac(acik: bool) -> void:
	_hasar_acik = acik
	if acik:
		# Önceki noktaları şimdiki yere eşitle: ilk karede sahte vuruş olmasın.
		_noktalari_guncelle()
		_onceki_noktalar = _nokta_kopyasi()


# --- Tween bitince duruşu devral ---
func _vurus_bitti() -> void:
	_vurus_suruyor = false
	_hasar_acik = false
	_mevcut_aci = _taban.rotation_degrees
	_mevcut_konum = _taban.position


# --- Dayanıklılık yokken kısa bir sallanma (vuruş yok) ---
func _yorgun_salla() -> void:
	if _vurus_suruyor:
		return
	_vurus_suruyor = true
	_tween = create_tween()
	_tween.tween_property(_taban, "rotation_degrees",
		TEMEL_ACI + Vector3(-6.0, 0.0, 10.0), 0.10)
	_tween.tween_property(_taban, "rotation_degrees", TEMEL_ACI, 0.22)
	_tween.tween_callback(_vurus_bitti)


# ============================================================
# SİPER (blok) ve PARRY
# ============================================================
func siper_ayarla(aktif: bool) -> void:
	if aktif and not _siper:
		_siper_zaman = Time.get_ticks_msec() / 1000.0   # parry penceresi başlar
	_siper = aktif


func siperde_mi() -> bool:
	return _siper


# --- Gelen vuruşa cevap: "parry", "blok" veya "yok" ---
# Oyuncu scripti düşman vuruşu anında bunu sorar.
func savunma_karari() -> String:
	if not _siper:
		return "yok"
	var gecen := Time.get_ticks_msec() / 1000.0 - _siper_zaman
	if gecen <= PARRY_PENCERESI:
		return "parry"
	return "blok"


# ============================================================
# KILIÇ-KILIÇ TEMASI
# ============================================================
func _kilic_temasi(alan: Area3D) -> void:
	if _temas_bekleme > 0.0:
		return
	var sahip = alan.get_meta("sahip", null)
	if sahip == null:
		return

	var nokta := alan.global_position

	if _hasar_acik:
		# İki kılıç da savruluyor: ikisi de geri teper.
		_temas_bekleme = TEMAS_BEKLEME
		temas.emit(nokta, "carpisma")
		_geri_tepme()
		if sahip.has_method("geri_tepme"):
			sahip.call("geri_tepme")
	elif _siper:
		# Blok tutarken kılıç sekti.
		_temas_bekleme = TEMAS_BEKLEME
		temas.emit(nokta, "blok")
		if sahip.has_method("geri_tepme"):
			sahip.call("geri_tepme")


# --- Kılıç geri tepme: savurmayı kes, kılıcı geri çek ---
func _geri_tepme() -> void:
	_hasar_acik = false
	_vurus_suruyor = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_taban, "rotation_degrees",
		TEMEL_ACI + Vector3(-18.0, 0.0, -12.0), GERI_TEPME_SURESI * 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_taban, "rotation_degrees", TEMEL_ACI,
		GERI_TEPME_SURESI * 0.5)
	_tween.tween_callback(_vurus_bitti)


# --- Efekt için bıçak ucunun yeri ---
func uc_konumu() -> Vector3:
	if _bicak_noktalari.is_empty():
		return global_position
	return _bicak_noktalari[_bicak_noktalari.size() - 1].global_position


# ============================================================
# HER KARE: duruş, nefes, yürüme salınımı, koşma eğimi
# ============================================================
func _process(delta: float) -> void:
	_zaman += delta
	if _temas_bekleme > 0.0:
		_temas_bekleme = maxf(_temas_bekleme - delta, 0.0)

	# Tween sürerken duruşu biz yazmayalım (çakışma olmasın).
	if _vurus_suruyor:
		return

	# 1) Hedef duruş: siper açıksa yukarı kalkar.
	var hedef_aci := TEMEL_ACI
	var hedef_konum := TEMEL_KONUM
	if _siper:
		hedef_aci = SIPER_ACI
		hedef_konum = SIPER_KONUM

	# 2) Yumuşak geçiş (ani zıplama olmasın)
	var yumusaklik: float = minf(1.0, 12.0 * delta)
	_mevcut_aci = _mevcut_aci.lerp(hedef_aci, yumusaklik)
	_mevcut_konum = _mevcut_konum.lerp(hedef_konum, yumusaklik)

	# 3) Oyuncunun hızı ve eğilme oranı
	var hiz := 0.0
	var egik := 0.0
	if oyuncu != null:
		hiz = Vector2(oyuncu.velocity.x, oyuncu.velocity.z).length()
		egik = float(oyuncu.call("egik_orani"))
	var hiz_orani: float = clampf(hiz / 6.2, 0.0, 1.0)
	var kosuyor := hiz > 4.5

	# 4) Nefes + yürüme salınımı (derece)
	var nefes: float = sin(_zaman * NEFES_HIZI) * NEFES_ACI
	var salinim: float = sin(_zaman * YURUME_HIZI_SALINIM) * YURUME_SALINIM * hiz_orani
	var salinim_y: float = cos(_zaman * YURUME_HIZI_SALINIM * 2.0) * 0.008 * hiz_orani

	# 5) Koşarken kılıç öne ve aşağı eğilir.
	var kosma_egim := -KOSMA_EGIM if kosuyor else 0.0

	# 6) Eğilirken kılıç alçalır.
	var alcalma := -EGIK_ALCALMA * egik

	_taban.rotation_degrees = _mevcut_aci + Vector3(nefes + kosma_egim, 0.0, salinim)
	_taban.position = _mevcut_konum + Vector3(0.0, alcalma + salinim_y, 0.0)


# ============================================================
# HER FİZİK KARESİ: bıçak boyunca tarama
# ============================================================
func _physics_process(_delta: float) -> void:
	_noktalari_guncelle()
	if _hasar_acik and oyuncu != null:
		_bicak_tarama()
	_onceki_noktalar = _nokta_kopyasi()


func _noktalari_guncelle() -> void:
	for n in _bicak_noktalari:
		n.force_update_transform()


func _nokta_kopyasi() -> Array[Vector3]:
	var liste: Array[Vector3] = []
	for n in _bicak_noktalari:
		liste.append(n.global_position)
	return liste


# --- Bıçağın geçtiği yolda küre taraması ---
# Önceki yerden şimdiki yere TARAMA_ADIMI aralıkla örnek alır.
# Böylece hızlı savurmada hasar kaçmaz.
func _bicak_tarama() -> void:
	for i in _bicak_noktalari.size():
		var simdi: Vector3 = _bicak_noktalari[i].global_position
		var onceki: Vector3 = _onceki_noktalar[i] if i < _onceki_noktalar.size() else simdi
		var mesafe := onceki.distance_to(simdi)
		if mesafe < 0.001:
			_kure_tara(simdi)
			continue
		var adim := maxf(1.0, ceilf(mesafe / TARAMA_ADIMI))
		for j in int(adim) + 1:
			var oran := float(j) / adim
			_kure_tara(onceki.lerp(simdi, oran))


# --- Tek bir noktada küre taraması ---
func _kure_tara(nokta: Vector3) -> void:
	var uzay := oyuncu.get_world_3d().direct_space_state
	var kure := SphereShape3D.new()
	kure.radius = VURUS_YARICAP

	var sorgu := PhysicsShapeQueryParameters3D.new()
	sorgu.shape = kure
	sorgu.transform = Transform3D(Basis(), nokta)
	sorgu.collide_with_bodies = true
	sorgu.collide_with_areas = false

	var sonuclar := uzay.intersect_shape(sorgu, 8)
	for sonuc in sonuclar:
		var govde = sonuc.get("collider")
		if govde == null or govde == oyuncu:
			continue
		# Aynı savurmada aynı hedefe ikinci kez hasar verme.
		if _vurulanlar.has(govde):
			continue
		if govde.has_method("hasar_al"):
			_vurulanlar.append(govde)
			govde.call("hasar_al", _bu_vurus_hasari, oyuncu.global_position, nokta)
			isabet.emit(nokta, _bu_vurus_hasari >= HASAR_AGIR)
