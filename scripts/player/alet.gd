extends RefCounted
class_name Alet
# ============================================================
# FAZ G: KILIÇ VE ALET MODELLERİ
#
# Bütün aletler aynı tutuş noktasını kullanır: modelin başlangıcı
# (0,0,0) kabza merkezidir, kesici uç +Y yönündedir. Böylece
# kilic.gd içindeki aynı kontrolcü kılıç, balta, kazma ve çekici
# aynı şekilde savurur.
#
# Modeller düşük poligonludur (açısal, PS1 tarzı). Kılıç yassıdır,
# kan oluğu, çapraz siper, saplık ve topuz vardır. Kın ayrıdır.
# ============================================================

const ALETLER := ["kilic", "balta", "kazma", "cekic"]

# Her aletin tutuştan uca uzunluğu (metre).
const UZUNLUK := {
	"kilic": 0.95,
	"balta": 0.88,
	"kazma": 0.88,
	"cekic": 0.78,
}

# Kılıç ölçüleri.
const BICAK_BOY := 0.90            # kabzadan uca kadar kesici kısım
const BICAK_KALINLIK := 0.012
const BICAK_GENISLIK := 0.075
const OLUK_GENISLIK := 0.016
const SIPER_GENISLIK := 0.30


# --- Aletin modelini kur. Düğüm +Y yönünde uzanır. ---
static func model(ad: String) -> Node3D:
	var kok := Node3D.new()
	kok.name = "Alet_" + ad
	var metal := _malzeme(Color(0.74, 0.77, 0.84), 0.9, 0.22)
	var metal_koyu := _malzeme(Color(0.46, 0.49, 0.55), 0.85, 0.35)
	var altin := _malzeme(Color(0.78, 0.62, 0.26), 0.9, 0.32)
	var deri := _malzeme(Color(0.24, 0.13, 0.08), 0.0, 0.85)
	var ahsap := _malzeme(Color(0.42, 0.30, 0.18), 0.0, 0.8)
	match ad:
		"balta":
			_balta(kok, metal, ahsap, deri)
		"kazma":
			_kazma(kok, metal, ahsap, deri)
		"cekic":
			_cekic(kok, metal, ahsap, deri)
		_:
			_kilic(kok, metal, metal_koyu, altin, deri)
	return kok


# --- Yassı kılıç, kan oluğu, çapraz siper, saplık, topuz ---
static func _kilic(kok: Node3D, metal: Material, metal_koyu: Material,
		altin: Material, deri: Material) -> void:
	# Topuz (açısal).
	_kutu(kok, Vector3(0.065, 0.055, 0.065), Vector3(0.0, -0.205, 0.0), altin)
	# Saplık: 6 kenarlı deri.
	_silindir(kok, 0.026, 0.030, 0.185, Vector3(0.0, -0.10, 0.0), deri, 6)
	for i in 4:
		_silindir(kok, 0.032, 0.032, 0.010,
			Vector3(0.0, -0.16 + float(i) * 0.042, 0.0), altin, 6)
	# Çapraz siper: iki kanat, hafif yukarı eğik.
	_kutu(kok, Vector3(0.10, 0.045, 0.045), Vector3(0.0, 0.005, 0.0), altin)
	for isaret: float in [-1.0, 1.0]:
		var kanat := _kutu(kok, Vector3(SIPER_GENISLIK * 0.42, 0.032, 0.038),
			Vector3(isaret * SIPER_GENISLIK * 0.29, 0.012, 0.0), altin)
		kanat.rotation_degrees.z = isaret * 8.0
		_kutu(kok, Vector3(0.030, 0.040, 0.040),
			Vector3(isaret * SIPER_GENISLIK * 0.5, 0.020, 0.0), altin)
	# Bıçak: yassı, keskin kenarlı.
	_kutu(kok, Vector3(BICAK_GENISLIK, BICAK_BOY, BICAK_KALINLIK),
		Vector3(0.0, 0.045 + BICAK_BOY * 0.5, 0.0), metal)
	# Kan oluğu: ortada ince koyu çizgi.
	_kutu(kok, Vector3(OLUK_GENISLIK, BICAK_BOY * 0.86, BICAK_KALINLIK + 0.001),
		Vector3(0.0, 0.045 + BICAK_BOY * 0.46, 0.0), metal_koyu)
	# Keskin kenarlar (ince çıkıntı).
	for isaret: float in [-1.0, 1.0]:
		var kenar := _kutu(kok, Vector3(0.010, BICAK_BOY * 0.92, 0.008),
			Vector3(isaret * (BICAK_GENISLIK * 0.5 - 0.003),
				0.045 + BICAK_BOY * 0.46, 0.0), metal)
		kenar.rotation_degrees.z = isaret * 2.0
	# Sivri uç: 4 kenarlı piramit.
	var uc := CylinderMesh.new()
	uc.top_radius = 0.0
	uc.bottom_radius = BICAK_GENISLIK * 0.48
	uc.height = 0.13
	uc.radial_segments = 4
	uc.rings = 1
	var uc_dugum := _parca(kok, uc, Vector3(0.0, 0.045 + BICAK_BOY + 0.055, 0.0), metal)
	uc_dugum.rotation_degrees.y = 45.0
	uc_dugum.scale.z = 0.25


# --- Balta: uzun ahşap sap, tek yüzlü demir baş ---
static func _balta(kok: Node3D, metal: Material, ahsap: Material,
		deri: Material) -> void:
	_silindir(kok, 0.026, 0.030, 0.86, Vector3(0.0, 0.28, 0.0), ahsap, 6)
	# Sap kavraması.
	_silindir(kok, 0.033, 0.033, 0.16, Vector3(0.0, -0.08, 0.0), deri, 6)
	# Demir baş: göz (sapı saran) + yelpaze gibi genişleyen ağız.
	_kutu(kok, Vector3(0.085, 0.13, 0.085), Vector3(0.0, 0.70, 0.0), metal)
	var agiz := _kutu(kok, Vector3(0.16, 0.20, 0.030),
		Vector3(0.115, 0.70, 0.0), metal)
	agiz.rotation_degrees.z = -12.0
	_kutu(kok, Vector3(0.06, 0.12, 0.022), Vector3(0.185, 0.72, 0.0), metal)


# --- Kazma: iki uçlu demir baş ---
static func _kazma(kok: Node3D, metal: Material, ahsap: Material,
		deri: Material) -> void:
	_silindir(kok, 0.025, 0.029, 0.86, Vector3(0.0, 0.28, 0.0), ahsap, 6)
	_silindir(kok, 0.032, 0.032, 0.15, Vector3(0.0, -0.08, 0.0), deri, 6)
	_kutu(kok, Vector3(0.075, 0.11, 0.075), Vector3(0.0, 0.70, 0.0), metal)
	# Sağa ve sola sivrilen iki uç, hafif kavisli.
	for isaret: float in [-1.0, 1.0]:
		var uc := CylinderMesh.new()
		uc.top_radius = 0.0
		uc.bottom_radius = 0.030
		uc.height = 0.36
		uc.radial_segments = 4
		uc.rings = 1
		var dugum := _parca(kok, uc, Vector3(isaret * 0.20, 0.72, 0.0), metal)
		dugum.rotation_degrees.z = isaret * 78.0


# --- Çekiç: demirci çekici, kısa sap, iki tokmak ---
static func _cekic(kok: Node3D, metal: Material, ahsap: Material,
		deri: Material) -> void:
	_silindir(kok, 0.024, 0.028, 0.62, Vector3(0.0, 0.16, 0.0), ahsap, 6)
	_silindir(kok, 0.031, 0.031, 0.14, Vector3(0.0, -0.08, 0.0), deri, 6)
	_kutu(kok, Vector3(0.22, 0.075, 0.075), Vector3(0.0, 0.52, 0.0), metal)
	_kutu(kok, Vector3(0.05, 0.10, 0.10), Vector3(0.0, 0.52, 0.0), metal)


# --- Kın ve kemer (oyuncunun kalçasında durur) ---
static func kin_modeli() -> Node3D:
	var kok := Node3D.new()
	kok.name = "Kin"
	var deri := _malzeme(Color(0.26, 0.16, 0.09), 0.0, 0.85)
	var metal := _malzeme(Color(0.55, 0.55, 0.58), 0.8, 0.4)
	# Kın: kılıcı örten yassı kutu.
	_kutu(kok, Vector3(0.075, 0.92, 0.045), Vector3(0.0, -0.46, 0.0), deri)
	_kutu(kok, Vector3(0.085, 0.045, 0.055), Vector3(0.0, -0.02, 0.0), metal)
	_kutu(kok, Vector3(0.065, 0.035, 0.045), Vector3(0.0, -0.90, 0.0), metal)
	# Kemer kayışı.
	_kutu(kok, Vector3(0.20, 0.05, 0.03), Vector3(0.0, 0.10, 0.0), deri)
	_kutu(kok, Vector3(0.05, 0.06, 0.06), Vector3(0.0, 0.10, 0.0), metal)
	return kok


# ============================================================
# KÜÇÜK PARÇA YARDIMCILARI
# ============================================================
static func _malzeme(renk: Color, metalik: float,
		puruzluluk: float) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.metallic = metalik
	malzeme.roughness = puruzluluk
	return malzeme


static func _parca(ebeveyn: Node3D, mesh: Mesh, konum: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca


static func _kutu(ebeveyn: Node3D, boyut: Vector3, konum: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = boyut
	return _parca(ebeveyn, mesh, konum, malzeme)


static func _silindir(ebeveyn: Node3D, ust: float, alt: float, boy: float,
		konum: Vector3, malzeme: Material, kenar: int = 6) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = ust
	mesh.bottom_radius = alt
	mesh.height = boy
	mesh.radial_segments = maxi(kenar, 6)
	mesh.rings = 1
	return _parca(ebeveyn, mesh, konum, malzeme)
