extends Node3D
# ============================================================
# FAZ H: İŞ YERİ
#
# Köyün çevresindeki çalışma yerlerini kurar:
#   "odun"    -> odun kırma alanı (kütük, balta tahtası, odun yığını)
#   "maden"   -> maden girişi (kaya kemer, destekler, cevher damarları)
#   "dukkan"  -> dükkân tezgâhı (raflar, tente, kasa)
#   "demirci" -> demirci ocağı (örs, ocak, körük)
#
# Yalnızca görsel ve konum sağlar. İşin kuralları (ücret, mesai,
# beceri) Ekonomi sınıfındadır; bu düğüm onları çağırmaz.
# Mesai saati: 9:00 - 17:00 (Ekonomi.MESAI_*).
# ============================================================

const EKONOMI := preload("res://scripts/ekonomi/ekonomi.gd")
const LOWPOLY := preload("res://scripts/modeller/lowpoly_insa.gd")
const EKRAN_MESAFE := 2.6          # oyuncu bu kadar yaklaşınca çalışır

var tur := "odun"
var isim := "İş yeri"


func _ready() -> void:
	isim = str(EKONOMI.IS_ADLARI.get(tur, tur))
	_model_olustur()


func _model_olustur() -> void:
	match tur:
		"odun":
			_odun_alani()
		"maden":
			_maden_girisi()
		"dukkan":
			_dukkan_tezgahi()
		"demirci":
			_demirci_ocagi()
		_:
			_odun_alani()


# --- Ortak malzemeler ---
func _malzeme(renk: Color, metalik: float = 0.0,
		puruzluluk: float = 0.85) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.metallic = metalik
	malzeme.roughness = puruzluluk
	return malzeme


func _kutu(boyut: Vector3, konum: Vector3, malzeme: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = boyut
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	add_child(parca)
	return parca


func _silindir(ust: float, alt: float, boy: float, konum: Vector3,
		malzeme: Material, kenar: int = 8) -> MeshInstance3D:
	# FAZ N: hazır CylinderMesh yerine açısal prizma.
	var mesh := LOWPOLY.prizma_mesh(ust, alt, boy, clampi(kenar, 3, 8))
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	add_child(parca)
	return parca


# --- Odun kırma alanı ---
func _odun_alani() -> void:
	var ahsap := _malzeme(Color(0.40, 0.28, 0.16))
	var ahsap_koyu := _malzeme(Color(0.30, 0.20, 0.11))
	var demir := _malzeme(Color(0.55, 0.56, 0.58), 0.8, 0.35)
	# Kütük (odun kırma kütüğü).
	_silindir(0.34, 0.38, 0.55, Vector3(0.0, 0.27, 0.0), ahsap_koyu, 10)
	# Yere saplı balta.
	var sap := _kutu(Vector3(0.05, 0.75, 0.05),
		Vector3(0.45, 0.37, -0.1), ahsap)
	sap.rotation_degrees.z = -18.0
	_kutu(Vector3(0.20, 0.13, 0.04), Vector3(0.55, 0.72, -0.1), demir)
	# Yığılmış odunlar.
	for i in 6:
		var x := -0.9 + float(i % 3) * 0.18
		var y := 0.09 + float(i / 3) * 0.17
		_silindir(0.07, 0.075, 0.7,
			Vector3(x - 0.6, y, 0.5), ahsap, 6).rotation_degrees.z = 90.0


# --- Maden girişi ---
func _maden_girisi() -> void:
	var tas := _malzeme(Color(0.42, 0.41, 0.39))
	var tas_koyu := _malzeme(Color(0.16, 0.15, 0.14))
	var ahsap := _malzeme(Color(0.35, 0.24, 0.13))
	# Kaya öbeği.
	for i in 3:
		_kutu(Vector3(2.4 + float(i) * 0.4, 2.6, 1.6),
			Vector3(-1.2 + float(i) * 1.2, 1.3, -0.8), tas)
	# Karanlık giriş.
	_kutu(Vector3(1.4, 1.9, 0.4), Vector3(0.0, 0.95, -0.15), tas_koyu)
	# Ahşap destekler.
	for x: float in [-0.85, 0.85]:
		_kutu(Vector3(0.16, 2.0, 0.16), Vector3(x, 1.0, 0.0), ahsap)
	_kutu(Vector3(2.0, 0.16, 0.16), Vector3(0.0, 2.0, 0.0), ahsap)
	# Cevher parçaları (görsel).
	var bakir := _malzeme(Color(0.55, 0.33, 0.18), 0.6, 0.5)
	for i in 4:
		_kutu(Vector3(0.22, 0.22, 0.22),
			Vector3(-0.6 + float(i) * 0.4, 0.15, 0.55), bakir)


# --- Dükkân tezgâhı ---
func _dukkan_tezgahi() -> void:
	var ahsap := _malzeme(Color(0.42, 0.29, 0.16))
	var kumas := _malzeme(Color(0.46, 0.26, 0.22))
	# Tezgâh.
	_kutu(Vector3(2.0, 0.9, 0.7), Vector3(0.0, 0.45, 0.0), ahsap)
	_kutu(Vector3(2.1, 0.08, 0.8), Vector3(0.0, 0.92, 0.0), ahsap)
	# Tente (çizgili kumaş).
	for i in 2:
		_kutu(Vector3(2.0, 0.08, 0.9),
			Vector3(0.0, 2.2, 0.2 + float(i) * 0.45), kumas)
	# Raflar ve mallar.
	for x: float in [-0.75, 0.75]:
		_kutu(Vector3(0.1, 2.2, 0.1), Vector3(x, 1.1, -0.3), ahsap)
	_kutu(Vector3(1.8, 0.08, 0.35), Vector3(0.0, 1.35, -0.3), ahsap)
	_kutu(Vector3(1.8, 0.08, 0.35), Vector3(0.0, 1.75, -0.3), ahsap)
	# Kasalar.
	for i in 3:
		_kutu(Vector3(0.24, 0.24, 0.24),
			Vector3(-0.5 + float(i) * 0.5, 1.47, -0.3), kumas)


# --- Demirci ocağı ---
func _demirci_ocagi() -> void:
	var tas := _malzeme(Color(0.40, 0.39, 0.37))
	var demir := _malzeme(Color(0.35, 0.36, 0.38), 0.7, 0.45)
	var kor := _malzeme(Color(0.85, 0.30, 0.08))
	kor.emission_enabled = true
	kor.emission = Color(0.9, 0.3, 0.05)
	kor.emission_energy_multiplier = 1.2
	# Ocak.
	_kutu(Vector3(1.1, 0.8, 0.8), Vector3(-0.7, 0.4, -0.2), tas)
	_kutu(Vector3(0.7, 0.18, 0.5), Vector3(-0.7, 0.86, -0.2), kor)
	# Örs.
	_kutu(Vector3(0.35, 0.35, 0.35), Vector3(0.5, 0.17, 0.0), demir)
	_kutu(Vector3(0.55, 0.18, 0.30), Vector3(0.5, 0.44, 0.0), demir)
	var boynuz := _kutu(Vector3(0.28, 0.10, 0.12),
		Vector3(0.86, 0.46, 0.0), demir)
	boynuz.rotation_degrees.z = -12.0
	# Su kovası ve kömür.
	_silindir(0.22, 0.20, 0.35, Vector3(1.1, 0.18, -0.4), demir, 8)
	_kutu(Vector3(0.35, 0.25, 0.35), Vector3(-0.2, 0.13, 0.5), tas)


# --- Oyuncu bu iş yerinin yakınında mı? ---
func yakinda_mi(oyuncu: Node3D) -> bool:
	if oyuncu == null or not is_instance_valid(oyuncu):
		return false
	var fark := oyuncu.global_position - global_position
	fark.y = 0.0
	return fark.length() <= EKRAN_MESAFE
