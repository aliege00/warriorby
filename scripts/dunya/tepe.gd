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
		mesh.radial_segments = 8
		mesh.rings = 4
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
		mesh.radial_segments = 10
		mesh.rings = 2
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = Vector3(yer.x, yukseklik * 0.5, yer.z)
		mi.material_override = tas
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 1200.0
		kok.add_child(mi)

	# 3) Küçük tümsekler: araziye doğal dalgalanma verir.
	var bump_konumlari := [
		Vector3(-18.0, 0.0, -8.0), Vector3(24.0, 0.0, -12.0),
		Vector3(-28.0, 0.0, 22.0), Vector3(32.0, 0.0, 18.0),
		Vector3(-10.0, 0.0, 38.0), Vector3(14.0, 0.0, 42.0),
		Vector3(-40.0, 0.0, -30.0), Vector3(44.0, 0.0, -28.0),
		Vector3(8.0, 0.0, -52.0), Vector3(-12.0, 0.0, -58.0),
		Vector3(55.0, 0.0, 8.0), Vector3(-58.0, 0.0, 12.0),
	]
	for i in bump_konumlari.size():
		var yer: Vector3 = bump_konumlari[i]
		var r := RandomNumberGenerator.new()
		r.seed = TOHUM + 2000 + i * 13
		var yaricap := r.randf_range(2.0, 4.5)
		var yukseklik := r.randf_range(0.4, 1.1)
		var mesh := SphereMesh.new()
		mesh.radius = yaricap
		mesh.height = yukseklik * 2.0
		mesh.radial_segments = 8
		mesh.rings = 3
		var mi2 := MeshInstance3D.new()
		mi2.mesh = mesh
		mi2.position = Vector3(yer.x, yukseklik * 0.3, yer.z)
		mi2.scale = Vector3(1.0, yukseklik / yaricap, 1.0)
		mi2.material_override = toprak
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# FAZ OPT: gorus mesafesinde yumusak silinme.
		mi2.visibility_range_end = 140.0
		mi2.visibility_range_end_margin = 20.0
		mi2.visibility_range_fade_mode = \
			GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		kok.add_child(mi2)