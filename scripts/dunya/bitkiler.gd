extends RefCounted
class_name Bitkiler
# ============================================================
# FAZ 4: RUZGARDA SALLANAN CIM VE AGACLAR
#
# Hepsi kodla uretilir. Yapraklar ve cimler ruzgar.gdshader
# kullanir; tepe noktalari ruzgarda hafifce salinir.
# Agac govdeleri fizikseldir (icine girilmez).
# ============================================================

const RUZGAR_SHADER := preload("res://shaders/ruzgar.gdshader")
const CIM_SAYISI := 70
const TOHUM := 4242


# --- Hepsini olustur ---
static func olustur(ebeveyn: Node) -> void:
	_cimleri_olustur(ebeveyn)
	_agaclari_olustur(ebeveyn)


# --- FAZ 8: genis dunyaya tek bir agac koymak icin disariya acik ---
static func agac_ekle(ebeveyn: Node, konum: Vector3) -> void:
	var rastgele := RandomNumberGenerator.new()
	rastgele.seed = int(absf(konum.x) * 31.0 + absf(konum.z) * 17.0) + 1
	_agac_ekle(ebeveyn, konum, rastgele)


# ============================================================
# CIM: her tutam uc capraz duzlemden olusur.
# ============================================================
static func _cimleri_olustur(ebeveyn: Node) -> void:
	var rastgele := RandomNumberGenerator.new()
	rastgele.seed = TOHUM
	var kok := Node3D.new()
	kok.name = "Cimler"
	kok.add_to_group("cimler")
	ebeveyn.add_child(kok)

	# FAZ C: cim 200 m'lik dunyaya yayilir. Patika, koy ve
	# buyuk kulenin uzerine cim konmaz.
	var yerlesti := 0
	var deneme := 0
	while yerlesti < CIM_SAYISI and deneme < 900:
		deneme += 1
		var x := rastgele.randf_range(-90.0, 90.0)
		var z := rastgele.randf_range(-95.0, 70.0)
		# Dogdugumuz yerin cevresini bos birak.
		if Vector2(x, z).length() < 5.0:
			continue
		# Patika koridoru bos kalsin.
		if absf(x) < 4.0 and z < 9.0 and z > -73.0:
			continue
		# Koyun icini bos birak.
		if z < -4.0 and z > -62.0 and absf(x) < 17.0:
			continue
		# Buyuk kulenin ve rampanin cevresini bos birak.
		if Vector2(x, z).distance_to(Vector2(0.0, -82.0)) < 18.0:
			continue
		_tutam_ekle(kok, Vector3(x, 0.0, z), rastgele)
		yerlesti += 1


static func _tutam_ekle(ebeveyn: Node, konum: Vector3,
		rastgele: RandomNumberGenerator) -> void:
	var tutam := Node3D.new()
	tutam.position = konum
	tutam.rotation_degrees.y = rastgele.randf_range(0.0, 360.0)
	ebeveyn.add_child(tutam)

	# Yesilin tonu her tutamda biraz farkli olsun.
	var renk := Color(
		rastgele.randf_range(0.18, 0.30),
		rastgele.randf_range(0.38, 0.55),
		rastgele.randf_range(0.12, 0.22))
	var malzeme := ShaderMaterial.new()
	malzeme.shader = RUZGAR_SHADER
	malzeme.set_shader_parameter("renk", renk)
	malzeme.set_shader_parameter("salinim", rastgele.randf_range(0.06, 0.12))
	malzeme.set_shader_parameter("hiz", rastgele.randf_range(1.2, 2.0))
	malzeme.set_shader_parameter("boy", 0.85)

	for i in 3:
		var duzlem := PlaneMesh.new()
		duzlem.size = Vector2(0.5, 0.85)
		var parca := MeshInstance3D.new()
		parca.mesh = duzlem
		parca.position.y = 0.42
		parca.rotation_degrees.y = float(i) * 60.0
		parca.material_override = malzeme
		tutam.add_child(parca)


# ============================================================
# AGAC: govde (fizik) + iki yaprak kumesi (ruzgarda salinir).
# ============================================================
static func _agaclari_olustur(ebeveyn: Node) -> void:
	# FAZ C: baslangic cevresindeki sabit agaclar.
	# Yolun, koyun ve kulenin onunu kapatmaz.
	var yerler := [
		Vector3(12.0, 0.0, 6.0), Vector3(-12.0, 0.0, 9.0),
		Vector3(17.0, 0.0, 13.0), Vector3(-17.0, 0.0, 15.0),
	]
	var rastgele := RandomNumberGenerator.new()
	rastgele.seed = TOHUM + 1
	for yer in yerler:
		_agac_ekle(ebeveyn, yer, rastgele)


static func _agac_ekle(ebeveyn: Node, konum: Vector3,
		rastgele: RandomNumberGenerator) -> void:
	var agac := Node3D.new()
	agac.name = "Agac"
	agac.add_to_group("agaclar")
	agac.position = konum
	agac.add_to_group("agaclar")
	ebeveyn.add_child(agac)

	# 1) Govde: fiziksel silindir + ahsap doku
	var govde_boyu := rastgele.randf_range(2.4, 3.2)
	var govde := StaticBody3D.new()
	var sekil := CylinderShape3D.new()
	sekil.radius = 0.26
	sekil.height = govde_boyu
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position.y = govde_boyu * 0.5
	govde.add_child(carpisma)

	var silindir := CylinderMesh.new()
	silindir.top_radius = 0.18
	silindir.bottom_radius = 0.28
	silindir.height = govde_boyu
	silindir.radial_segments = 8
	var govde_mesh := MeshInstance3D.new()
	govde_mesh.mesh = silindir
	govde_mesh.position.y = govde_boyu * 0.5
	govde_mesh.material_override = Dokular.ahsap()
	govde.add_child(govde_mesh)
	agac.add_child(govde)

	# 2) Yapraklar: iki kure, ruzgar shader'i
	var yaprak_renk := Color(
		rastgele.randf_range(0.16, 0.24),
		rastgele.randf_range(0.32, 0.44),
		rastgele.randf_range(0.12, 0.18))
	var malzeme := ShaderMaterial.new()
	malzeme.shader = RUZGAR_SHADER
	malzeme.set_shader_parameter("renk", yaprak_renk)
	malzeme.set_shader_parameter("salinim", 0.10)
	malzeme.set_shader_parameter("hiz", 0.9)
	malzeme.set_shader_parameter("boy", 1.1)

	for i in 2:
		var kure := SphereMesh.new()
		kure.radius = 1.35 - float(i) * 0.22
		kure.height = kure.radius * 2.0
		kure.radial_segments = 10
		kure.rings = 5
		var yaprak := MeshInstance3D.new()
		yaprak.mesh = kure
		yaprak.position = Vector3(
			rastgele.randf_range(-0.25, 0.25),
			govde_boyu + 0.9 + float(i) * 0.55,
			rastgele.randf_range(-0.25, 0.25))
		yaprak.material_override = malzeme
		agac.add_child(yaprak)
