extends RefCounted
class_name Bitkiler
# ============================================================
# FAZ E: AGACLAR (MULTIMESH)
#
# Cim artik CimAlani'nda. Burada yalnizca agaclar var:
#   - Her agac icin bir carpisma govdesi (ince silindir)
#   - Butun govdeler TEK MultiMesh, butun yapraklar TEK MultiMesh
#   - Her agac farkli boy, donus ve yaprak rengi alir (simetri yok)
# Agaclar once toplanir, sonra agaclari_olustur() ile cizilir.
# ============================================================

const RUZGAR_SHADER := preload("res://shaders/ruzgar.gdshader")
const TOHUM := 4242

static var _bekleyen: Array = []


# --- Baslangic agaclarini siraya koy (cim ayri cagrilir) ---
static func olustur(_ebeveyn: Node) -> void:
	_bekleyen.clear()
	var yerler := [
		Vector3(12.0, 0.0, 6.0), Vector3(-12.0, 0.0, 9.0),
		Vector3(17.0, 0.0, 13.0), Vector3(-17.0, 0.0, 15.0),
	]
	for yer in yerler:
		agac_ekle(null, yer)


# --- Tek agac istegi (hemen cizilmez, sonra toplu cizilir) ---
static func agac_ekle(_ebeveyn: Node, konum: Vector3) -> void:
	_bekleyen.append(konum)


# --- Butun agaclari iki MultiMesh olarak ciz ---
static func agaclari_olustur(ebeveyn: Node) -> void:
	if ebeveyn == null or _bekleyen.is_empty():
		return
	var kok := Node3D.new()
	kok.name = "Agaclar"
	kok.add_to_group("agaclar")
	ebeveyn.add_child(kok)

	var govde_mesh := CylinderMesh.new()
	govde_mesh.top_radius = 0.19
	govde_mesh.bottom_radius = 0.30
	govde_mesh.height = 1.0
	govde_mesh.radial_segments = 12
	govde_mesh.rings = 2

	var yaprak_mesh := SphereMesh.new()
	yaprak_mesh.radius = 1.0
	yaprak_mesh.height = 2.0
	yaprak_mesh.radial_segments = 12
	yaprak_mesh.rings = 6

	var govde_mm := MultiMesh.new()
	govde_mm.transform_format = MultiMesh.TRANSFORM_3D
	govde_mm.mesh = govde_mesh
	govde_mm.instance_count = _bekleyen.size()

	var yaprak_mm := MultiMesh.new()
	yaprak_mm.transform_format = MultiMesh.TRANSFORM_3D
	yaprak_mm.use_colors = true
	yaprak_mm.mesh = yaprak_mesh
	yaprak_mm.instance_count = _bekleyen.size() * 2

	var rastgele := RandomNumberGenerator.new()
	rastgele.seed = TOHUM + 1
	for i in _bekleyen.size():
		var konum: Vector3 = _bekleyen[i]
		rastgele.seed = int(absf(konum.x) * 31.0 + absf(konum.z) * 17.0) + 1
		var govde_boyu := rastgele.randf_range(2.4, 3.2)
		var kalinlik := rastgele.randf_range(0.85, 1.15)
		var yatay_donus := rastgele.randf_range(0.0, TAU)

		# 1) Govde: taban y=0, boy kadar yukari.
		var govde_basis := Basis(Vector3.UP, yatay_donus).scaled(
			Vector3(kalinlik, govde_boyu, kalinlik))
		govde_mm.set_instance_transform(i,
			Transform3D(govde_basis, konum + Vector3.UP * govde_boyu * 0.5))

		# 2) Yapraklar: iki duzensiz kume, asimetrik konum.
		var renk := Palet.ton("yosun", int(konum.x * 13.0 + konum.z * 29.0), 0.09)
		for j in 2:
			var yaricap := (1.45 - float(j) * 0.28) * kalinlik
			var basis := Basis(Vector3.UP,
				rastgele.randf_range(0.0, TAU)).scaled(Vector3(
				yaricap * rastgele.randf_range(0.9, 1.25),
				yaricap * rastgele.randf_range(0.75, 1.05),
				yaricap * rastgele.randf_range(0.9, 1.25)))
			var konum2 := konum + Vector3(
				rastgele.randf_range(-0.35, 0.35) * kalinlik,
				govde_boyu + 0.85 + float(j) * 0.55,
				rastgele.randf_range(-0.35, 0.35) * kalinlik)
			yaprak_mm.set_instance_transform(i * 2 + j,
				Transform3D(basis, konum2))
			yaprak_mm.set_instance_color(i * 2 + j,
				renk.lightened(float(j) * 0.04))

		# 3) Carpisma: ince silindir (oyuncu icinden gecemez).
		var govde := StaticBody3D.new()
		govde.name = "AgacGovde"
		var sekil := CylinderShape3D.new()
		sekil.radius = 0.26 * kalinlik
		sekil.height = govde_boyu
		var carpisma := CollisionShape3D.new()
		carpisma.shape = sekil
		carpisma.position = Vector3(0.0, govde_boyu * 0.5, 0.0)
		govde.position = konum
		govde.add_child(carpisma)
		kok.add_child(govde)

	# Govde MultiMesh.
	var govde_dugum := MultiMeshInstance3D.new()
	govde_dugum.name = "AgacGovdeleri"
	govde_dugum.multimesh = govde_mm
	govde_dugum.material_override = Dokular.ahsap()
	govde_dugum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# FAZ OPT: gorus mesafesinde yumusak silinme.
	govde_dugum.visibility_range_end = 140.0
	govde_dugum.visibility_range_end_margin = 20.0
	govde_dugum.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	kok.add_child(govde_dugum)

	# Yaprak MultiMesh: ruzgar shader'i.
	var malzeme := ShaderMaterial.new()
	malzeme.shader = RUZGAR_SHADER
	malzeme.set_shader_parameter("renk", Color.WHITE)
	malzeme.set_shader_parameter("salinim", 0.07)
	malzeme.set_shader_parameter("hiz", 0.7)
	malzeme.set_shader_parameter("boy", 1.1)
	var yaprak_dugum := MultiMeshInstance3D.new()
	yaprak_dugum.name = "AgacYapraklari"
	yaprak_dugum.multimesh = yaprak_mm
	yaprak_dugum.material_override = malzeme
	yaprak_dugum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	yaprak_dugum.visibility_range_end = 140.0
	yaprak_dugum.visibility_range_end_margin = 20.0
	yaprak_dugum.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	kok.add_child(yaprak_dugum)

	_bekleyen.clear()


static func agac_sayisi() -> int:
	return _bekleyen.size()
