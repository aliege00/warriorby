extends StaticBody3D
const LOWPOLY := preload("res://scripts/modeller/lowpoly_insa.gd")
# ============================================================
# FAZ A: KAPI
# Ahşap kapı, taş çerçeve ve basamaklar. Hepsi çarpışmalıdır.
# Oyuncu yaklaşınca kapı yumuşak bir animasyonla açılır,
# uzaklaşınca kapanır. Kapı içinden geçilebilir.
# main.gd bu düğümü kulelerin önüne koyar.
# ============================================================

const GENISLIK := 1.8            # kapı kanadının genişliği (metre)
const YUKSEKLIK := 2.4           # kapının yüksekliği (metre)
const KALINLIK := 0.14           # kanadın kalınlığı (metre)
const ACILMA_ACISI := -105.0     # kapı dışarı doğru kaç derece açılır
const ACILMA_HIZI := 3.2         # açılma / kapanma hızı (oran / saniye)
const ALGILAMA_MENZILI := 3.2    # oyuncu bu kadar yaklaşınca açılır

const TAS_RENK := Color(0.42, 0.41, 0.38)
const AHSAP_RENK := Color(0.32, 0.21, 0.13)
const DEMIR_RENK := Color(0.22, 0.22, 0.23)

var hedef: Node3D = null         # oyuncu (main.gd yazar)
var _mentese: Node3D
var _acik_oran := 0.0            # 0 = kapalı, 1 = tam açık
var _hedef_oran := 0.0


func _ready() -> void:
	add_to_group("kapilar")

	# 1) Taş çerçeve: iki yan sütun ve üst kiriş. Çarpışmalıdır.
	_cerceve_parcasi(Vector3(-(GENISLIK * 0.5 + 0.22), YUKSEKLIK * 0.5, 0.0),
		Vector3(0.34, YUKSEKLIK + 0.5, 0.5))
	_cerceve_parcasi(Vector3(GENISLIK * 0.5 + 0.22, YUKSEKLIK * 0.5, 0.0),
		Vector3(0.34, YUKSEKLIK + 0.5, 0.5))
	_cerceve_parcasi(Vector3(0.0, YUKSEKLIK + 0.3, 0.0),
		Vector3(GENISLIK + 0.8, 0.5, 0.55))

	# 2) Kapı kanadı. Menteşe sol kenarda döner.
	_mentese = Node3D.new()
	_mentese.name = "Mentese"
	_mentese.position = Vector3(-GENISLIK * 0.5, 0.0, 0.0)
	add_child(_mentese)

	var kanat := MeshInstance3D.new()
	kanat.name = "Kanat"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(GENISLIK, YUKSEKLIK, KALINLIK)
	kanat.mesh = mesh
	kanat.position = Vector3(GENISLIK * 0.5, YUKSEKLIK * 0.5, 0.0)
	kanat.material_override = _mat(AHSAP_RENK, 0.0, 0.85)
	_mentese.add_child(kanat)

	# Demir kuşaklar ve tokmak (süs, çarpışma kanadın kendisinde).
	for y in [0.55, 1.55, 2.15]:
		var kusak := MeshInstance3D.new()
		var kusak_mesh := BoxMesh.new()
		kusak_mesh.size = Vector3(GENISLIK - 0.12, 0.09, KALINLIK + 0.04)
		kusak.mesh = kusak_mesh
		kusak.position = Vector3(GENISLIK * 0.5, float(y), 0.0)
		kusak.material_override = _mat(DEMIR_RENK, 0.7, 0.5)
		_mentese.add_child(kusak)

	var tokmak := MeshInstance3D.new()
	var tokmak_mesh := LOWPOLY.kure_mesh(0.06, 6, 3)
	tokmak.mesh = tokmak_mesh
	tokmak.position = Vector3(GENISLIK - 0.22, 1.05, KALINLIK * 0.6)
	tokmak.material_override = _mat(DEMIR_RENK, 0.8, 0.4)
	_mentese.add_child(tokmak)

	# Kapı kanadının çarpışması menteşenin altında: kapı açılınca kayar.
	var carpisma := CollisionShape3D.new()
	var sekil := BoxShape3D.new()
	sekil.size = Vector3(GENISLIK, YUKSEKLIK, KALINLIK)
	carpisma.shape = sekil
	carpisma.position = Vector3(GENISLIK * 0.5, YUKSEKLIK * 0.5, 0.0)
	_mentese.add_child(carpisma)

	# 3) Basamaklar (çarpışmalı taş).
	for i in 3:
		var basamak := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(GENISLIK + 1.2, 0.16, 0.45)
		basamak.mesh = bm
		basamak.position = Vector3(0.0, 0.08 + 0.16 * float(i),
			0.55 + 0.45 * float(2 - i))
		basamak.material_override = _mat(TAS_RENK, 0.0, 0.9)
		add_child(basamak)

		var bas_carpisma := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(GENISLIK + 1.2, 0.16 * float(i + 1), 0.45)
		bas_carpisma.shape = bs
		bas_carpisma.position = Vector3(0.0, 0.08 * float(i + 1),
			0.55 + 0.45 * float(2 - i))
		add_child(bas_carpisma)


func _process(delta: float) -> void:
	# Oyuncu yakınsa aç, uzaksa kapat.
	_hedef_oran = 0.0
	if hedef != null and is_instance_valid(hedef):
		var fark := hedef.global_position - global_position
		fark.y = 0.0
		if fark.length() <= ALGILAMA_MENZILI:
			_hedef_oran = 1.0

	_acik_oran = move_toward(_acik_oran, _hedef_oran, ACILMA_HIZI * delta)
	if _mentese != null:
		_mentese.rotation.y = deg_to_rad(ACILMA_ACISI) * _acik_oran


# --- Taş çerçeve parçası: görsel + çarpışma ---
func _cerceve_parcasi(konum: Vector3, boyut: Vector3) -> void:
	var parca := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = boyut
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = _mat(TAS_RENK, 0.0, 0.9)
	add_child(parca)

	var carpisma := CollisionShape3D.new()
	var sekil := BoxShape3D.new()
	sekil.size = boyut
	carpisma.shape = sekil
	carpisma.position = konum
	add_child(carpisma)


func _mat(renk: Color, metalik: float, puruzluluk: float) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.metallic = metalik
	malzeme.roughness = puruzluluk
	return malzeme
