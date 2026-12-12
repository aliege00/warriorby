extends RefCounted
class_name Tepe
# ============================================================
# TEPE / DAĞ ÜRETİCİ
#
# Düz arazi "yapmacık" durmasın diye kodla üretilen tepeler ve
# uzak dağlar. Hepsi düşük poligonlu ve tek malzemeli. Çarpışma
# yoktur (performans); sadece görsel süs.
# ============================================================

const TOHUM := 91827


# --- Tepeleri ve dağları kur ---
static func olustur(ebeveyn: Node) -> void:
	if ebeveyn == null:
		return
	var kok := Node3D.new()
	kok.name = "Tepeler"
	kok.add_to_group("tepeler")
	ebeveyn.add_child(kok)

	var tas := Dokular.tas(true)
	var toprak := Dokular.toprak()

	# 1) Yakın tepeler: alçak, yuvarlak kubbeler.
	var tepe_konumlari := [
		Vector3(-45.0, 0.0, -12.0), Vector3(52.0, 0.0, -20.0),
		Vector3(-38.0, 0.0, 48.0), Vector3(48.0, 0.0, 42.0),
		Vector3(60.0, 0.0, -60.0), Vector3(-62.0, 0.0, -55.0),
		Vector3(20.0, 0.0, 70.0), Vector3(-25.0, 0.0, 65.0),
	]
	for i in tepe_konumlari.size():
		var yer: Vector3 = tepe_konumlari[i]
		var r := RandomNumberGenerator.new()
		r.seed = TOHUM + i * 17
		var yaricap := r.randf_range(6.0, 12.0)
		var yukseklik := r.randf_range(1.8, 3.6)
		# Kubbe: yarım küre benzeri (küre, yarısına kadar kesilmiş gibi).
		var mesh := SphereMesh.new()
		mesh.radius = yaricap
		mesh.height = yukseklik * 2.0
		mesh.radial_segments = 12
		mesh.rings = 6
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = Vector3(yer.x, yukseklik * 0.35, yer.z)
		mi.scale = Vector3(1.0, yukseklik / yaricap, 1.0)
		mi.material_override = toprak
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 260.0
		kok.add_child(mi)

	# 2) Uzak dağlar: büyük koniler, dünya kenarında.
	var dag_konumlari := [
		Vector3(-280.0, 0.0, -400.0), Vector3(320.0, 0.0, -360.0),
		Vector3(-300.0, 0.0, 300.0), Vector3(340.0, 0.0, 280.0),
		Vector3(0.0, 0.0, -1350.0), Vector3(-1200.0, 0.0, -900.0),
		Vector3(1100.0, 0.0, -1000.0),
	]
	for i in dag_konumlari.size():
		var yer: Vector3 = dag_konumlari[i]
		var r := RandomNumberGenerator.new()
		r.seed = TOHUM + 1000 + i * 31
		var taban := r.randf_range(35.0, 60.0)
		var yukseklik := r.randf_range(28.0, 52.0)
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.1
		mesh.bottom_radius = taban
		mesh.height = yukseklik
		mesh.radial_segments = 16
		mesh.rings = 2
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = Vector3(yer.x, yukseklik * 0.5, yer.z)
		mi.material_override = tas
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 1200.0
		kok.add_child(mi)