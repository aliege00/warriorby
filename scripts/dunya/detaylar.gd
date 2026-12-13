extends RefCounted
class_name Detaylar
# ============================================================
# FAZ E: KUCUK ORTAM DETAYLARI
#
# Dunya duz ve bos kalmasin diye kodla uretilen kucuk nesneler:
# varil, sandik, odun yigini, cali, cit, kaya.
# Hepsi az poligonlu ve acisaldir. Renkler tek paletten gelir.
# Cogu carpismasizdir (hiz icin); sadece buyuk variller carpisir.
# ============================================================

const VARIL_YERLERI := [
	Vector2(-13.2, -12.0), Vector2(13.8, -16.0), Vector2(-12.6, -25.0),
	Vector2(14.0, -30.0), Vector2(9.0, -50.0), Vector2(-9.5, -52.0),
	Vector2(13.0, -58.0), Vector2(-3.0, -10.0),
]
const SANDIK_YERLERI := [
	Vector2(-7.5, -14.0), Vector2(7.5, -38.5), Vector2(4.5, -24.0),
	Vector2(-4.0, -44.0), Vector2(11.0, -6.5),
]
const ODUN_YERLERI := [
	Vector2(15.5, -9.0), Vector2(-15.0, -18.0), Vector2(15.0, -37.0),
	Vector2(-15.5, -47.0), Vector2(8.0, -62.0),
]
const CALI_YERLERI := [
	Vector2(20.0, -4.0), Vector2(-20.0, -8.0), Vector2(22.0, -26.0),
	Vector2(-23.0, -32.0), Vector2(19.0, -47.0), Vector2(-19.0, -55.0),
	Vector2(4.0, 12.0), Vector2(-8.0, 14.0), Vector2(30.0, 10.0),
	Vector2(-32.0, -6.0), Vector2(28.0, -64.0), Vector2(-28.0, -70.0),
	# FAZ OPT: orman kenarlarında daha çok çalı.
	Vector2(44.0, -18.0), Vector2(-46.0, -20.0), Vector2(52.0, -48.0),
	Vector2(-54.0, -52.0), Vector2(40.0, 18.0), Vector2(-42.0, 16.0),
	Vector2(64.0, -6.0), Vector2(-66.0, -4.0), Vector2(60.0, -76.0),
	Vector2(-62.0, -80.0), Vector2(18.0, 34.0), Vector2(-20.0, 32.0),
]
const CIT_YERLERI := [
	Vector2(-20.0, -3.0), Vector2(-23.0, -16.0), Vector2(-26.0, -30.0),
	Vector2(20.0, -40.0), Vector2(23.0, -53.0),
]


static func olustur(ebeveyn: Node) -> void:
	if ebeveyn == null:
		return
	var kok := Node3D.new()
	kok.name = "Detaylar"
	kok.add_to_group("detaylar")
	ebeveyn.add_child(kok)

	for i in VARIL_YERLERI.size():
		_varil(kok, VARIL_YERLERI[i], 1200 + i)
	for i in SANDIK_YERLERI.size():
		_sandik(kok, SANDIK_YERLERI[i], 2200 + i)
	for i in ODUN_YERLERI.size():
		_odun_yigini(kok, ODUN_YERLERI[i], 3300 + i)
	for i in CALI_YERLERI.size():
		_cali(kok, CALI_YERLERI[i], 4400 + i)
	_citleri_olustur(kok)


# ============================================================
# VARIL: 8 kenarli govde + iki demir çember
# ============================================================
static func _varil(ebeveyn: Node3D, yer: Vector2, tohum: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var varil := Node3D.new()
	varil.name = "Varil"
	varil.position = Vector3(yer.x, 0.0, yer.y)
	varil.rotation_degrees.y = r.randf_range(0.0, 360.0)
	ebeveyn.add_child(varil)

	var renk := Palet.ton("ahsap", tohum, 0.08)
	var govde := CylinderMesh.new()
	govde.top_radius = 0.30
	govde.bottom_radius = 0.26
	govde.height = 0.9
	govde.radial_segments = 12
	govde.rings = 2
	var govde_mesh := MeshInstance3D.new()
	govde_mesh.mesh = govde
	govde_mesh.position.y = 0.45
	govde_mesh.material_override = Dokular.ahsap_renk(renk)
	varil.add_child(govde_mesh)

	var demir := Dokular.metal()
	for y in [0.18, 0.72]:
		var cember := CylinderMesh.new()
		cember.top_radius = 0.315
		cember.bottom_radius = 0.315
		cember.height = 0.07
		cember.radial_segments = 12
		var cember_mesh := MeshInstance3D.new()
		cember_mesh.mesh = cember
		cember_mesh.position.y = y
		cember_mesh.material_override = demir
		varil.add_child(cember_mesh)

	# Ust kapak.
	var kapak := CylinderMesh.new()
	kapak.top_radius = 0.24
	kapak.bottom_radius = 0.24
	kapak.height = 0.05
	kapak.radial_segments = 12
	var kapak_mesh := MeshInstance3D.new()
	kapak_mesh.mesh = kapak
	kapak_mesh.position.y = 0.91
	kapak_mesh.material_override = Dokular.ahsap_renk(renk.darkened(0.1))
	varil.add_child(kapak_mesh)

	# Çarpışma: sadece gövde.
	var govde_fizik := StaticBody3D.new()
	var sekil := CylinderShape3D.new()
	sekil.radius = 0.31
	sekil.height = 0.9
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position.y = 0.45
	govde_fizik.add_child(carpisma)
	varil.add_child(govde_fizik)


# ============================================================
# SANDIK: tahta kutu + çıtalar + demir köşe
# ============================================================
static func _sandik(ebeveyn: Node3D, yer: Vector2, tohum: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var sandik := Node3D.new()
	sandik.name = "Sandik"
	sandik.position = Vector3(yer.x, 0.0, yer.y)
	sandik.rotation_degrees.y = r.randf_range(-25.0, 25.0)
	ebeveyn.add_child(sandik)

	var boy := Vector3(0.95, 0.6, 0.65)
	_parca(sandik, Vector3(0.0, boy.y * 0.5, 0.0), boy,
		Dokular.ahsap_renk(Palet.ton("ahsap", tohum, 0.09)))
	# Kapak çıtaları.
	var cit_renk := Dokular.ahsap_renk(Palet.ton("ahsap_koyu", tohum + 7, 0.05))
	for x in [-0.3, 0.0, 0.3]:
		_parca(sandik, Vector3(x, boy.y + 0.03, 0.0),
			Vector3(0.08, 0.06, boy.z + 0.04), cit_renk)
	# Demir köşe şeritleri.
	for sx in [-1.0, 1.0]:
		_parca(sandik, Vector3(sx * (boy.x * 0.5 - 0.03), boy.y * 0.5, 0.0),
			Vector3(0.06, boy.y + 0.02, boy.z + 0.03), Dokular.metal())


# ============================================================
# ODUN YIGINI: yan yana yatık kütükler
# ============================================================
static func _odun_yigini(ebeveyn: Node3D, yer: Vector2, tohum: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var yigin := Node3D.new()
	yigin.name = "Odun"
	yigin.position = Vector3(yer.x, 0.0, yer.y)
	yigin.rotation_degrees.y = r.randf_range(0.0, 360.0)
	ebeveyn.add_child(yigin)

	var ahsap := Dokular.ahsap_renk(Palet.ton("ahsap", tohum, 0.07))
	var kesik := Dokular.ahsap_renk(Palet.ton("toprak_acik", tohum + 3, 0.05))
	for satir in 3:
		var adet := 3 - satir
		for i in adet:
			var kutuk := CylinderMesh.new()
			kutuk.top_radius = 0.13
			kutuk.bottom_radius = 0.13
			kutuk.height = 1.1
			kutuk.radial_segments = 8
			kutuk.rings = 2
			var parca := MeshInstance3D.new()
			parca.mesh = kutuk
			parca.rotation_degrees.z = 90.0
			parca.rotation_degrees.y = r.randf_range(-4.0, 4.0)
			parca.position = Vector3(
				float(satir) * 0.02,
				0.14 + float(satir) * 0.23,
				(float(i) - float(adet - 1) * 0.5) * 0.27)
			parca.material_override = ahsap if i % 2 == 0 else kesik
			yigin.add_child(parca)


# ============================================================
# CALI: az poligonlu, duzensiz yaprak kumesi
# ============================================================
static func _cali(ebeveyn: Node3D, yer: Vector2, tohum: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var cali := Node3D.new()
	cali.name = "Cali"
	var boy := r.randf_range(0.7, 1.2)
	cali.position = Vector3(yer.x, 0.0, yer.y)
	cali.rotation_degrees.y = r.randf_range(0.0, 360.0)
	ebeveyn.add_child(cali)

	var renk := Palet.ton("yosun_koyu", tohum, 0.06)
	for i in 3:
		var kume := SphereMesh.new()
		kume.radius = boy * r.randf_range(0.35, 0.55)
		kume.height = kume.radius * 1.6
		kume.radial_segments = 8
		kume.rings = 5
		var parca := MeshInstance3D.new()
		parca.mesh = kume
		parca.position = Vector3(
			r.randf_range(-0.25, 0.25) * boy,
			kume.radius * 0.8 + float(i) * boy * 0.12,
			r.randf_range(-0.25, 0.25) * boy)
		parca.rotation_degrees = Vector3(
			r.randf_range(-15.0, 15.0), r.randf_range(0.0, 360.0),
			r.randf_range(-15.0, 15.0))
		parca.material_override = Dokular.kumas(renk.lightened(float(i) * 0.03))
		cali.add_child(parca)


# ============================================================
# CIT: butun citler iki MultiMesh icinde (direk + cita)
# ============================================================
static func _citleri_olustur(ebeveyn: Node3D) -> void:
	var boy := 2.6
	var direk_mm := MultiMesh.new()
	direk_mm.transform_format = MultiMesh.TRANSFORM_3D
	var direk_mesh := BoxMesh.new()
	direk_mesh.size = Vector3(0.12, 1.1, 0.12)
	direk_mm.mesh = direk_mesh
	direk_mm.instance_count = CIT_YERLERI.size() * 3

	var cita_mm := MultiMesh.new()
	cita_mm.transform_format = MultiMesh.TRANSFORM_3D
	var cita_mesh := BoxMesh.new()
	cita_mesh.size = Vector3(boy + 0.12, 0.09, 0.07)
	cita_mm.mesh = cita_mesh
	cita_mm.instance_count = CIT_YERLERI.size() * 2

	var direk_sira := 0
	var cita_sira := 0
	for i in CIT_YERLERI.size():
		var yer: Vector2 = CIT_YERLERI[i]
		var r := RandomNumberGenerator.new()
		r.seed = 5500 + i
		var kok := Transform3D(Basis(Vector3.UP,
			deg_to_rad(r.randf_range(-20.0, 20.0))), Vector3(yer.x, 0.0, yer.y))
		for x in [0.0, boy * 0.5, boy]:
			direk_mm.set_instance_transform(direk_sira,
				kok * Transform3D(Basis(), Vector3(x, 0.55, 0.0)))
			direk_sira += 1
		for y in [0.4, 0.85]:
			cita_mm.set_instance_transform(cita_sira,
				kok * Transform3D(Basis(), Vector3(boy * 0.5, y, 0.0)))
			cita_sira += 1

	var ahsap := Dokular.ahsap_renk(Palet.ton("ahsap", 5500, 0.06))
	for mm in [direk_mm, cita_mm]:
		var dugum := MultiMeshInstance3D.new()
		dugum.name = "Cit"
		dugum.multimesh = mm
		dugum.material_override = ahsap
		dugum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		dugum.visibility_range_end = 90.0
		ebeveyn.add_child(dugum)


# ============================================================
# KAYA: acisal, az yuzlu mesh (MultiMesh icin)
# ============================================================
static func kaya_meshi() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ust := Vector3(0.0, 0.9, 0.0)
	var alt := Vector3(0.0, -0.7, 0.0)
	var cevre := [
		Vector3(0.9, 0.05, 0.15), Vector3(0.15, 0.1, 0.8),
		Vector3(-0.75, 0.0, 0.45), Vector3(-0.6, -0.1, -0.55),
		Vector3(0.3, 0.15, -0.8),
	]
	# Ust yuzler.
	for i in cevre.size():
		var a: Vector3 = cevre[i]
		var b: Vector3 = cevre[(i + 1) % cevre.size()]
		_ucgen(st, ust, a, b)
	# Alt yuzler (ters yon).
	for i in cevre.size():
		var a: Vector3 = cevre[i]
		var b: Vector3 = cevre[(i + 1) % cevre.size()]
		_ucgen(st, alt, b, a)
	return st.commit()


static func _ucgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Her ucgenin kendi normali: acisal, duz golgeleme.
	var normal := (b - a).cross(c - a).normalized()
	st.set_normal(normal)
	st.add_vertex(a)
	st.set_normal(normal)
	st.add_vertex(b)
	st.set_normal(normal)
	st.add_vertex(c)


# --- Görsel parça (çarpışmasız) ---
static func _parca(ebeveyn: Node, konum: Vector3, boyut: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var kutu := BoxMesh.new()
	kutu.size = boyut
	var parca := MeshInstance3D.new()
	parca.mesh = kutu
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca
