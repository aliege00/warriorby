extends StaticBody3D
# ============================================================
# FAZ H: KESİLEBİLİR AĞAÇ
#
# Baltayla (kılıçla aynı serbest savurma mekaniği) vurulur.
# Ağacın canı vuruş hızına göre azalır. Can bitince ağaç devrilir,
# yerine kütükler düşer. Bir süre sonra yeniden büyür.
#
# hasar_al(hasar, kaynak, nokta) kılıç kontrolcüsünün çağırdığı
# ortak imzadır; bu yüzden ağaç da düşman gibi hasar alır.
# ============================================================

signal kesildi(konum: Vector3, adet: int)

const TOPLA := preload("res://scripts/ekstra/topla.gd")
const CAN := 60.0
const YENIDEN_DOGRAMA := 25.0      # saniye
const ODUN_ADET := 3

var can := CAN
var _devrildi := false
var _govde_mesh: MeshInstance3D
var _yaprak_mesh: MeshInstance3D


func _ready() -> void:
	add_to_group("kesilebilir_agaclar")
	collision_layer = 1
	collision_mask = 0

	var sekil := CylinderShape3D.new()
	sekil.radius = 0.30
	sekil.height = 3.0
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, 1.5, 0.0)
	add_child(carpisma)

	var ahsap := _malzeme(Color(0.36, 0.25, 0.14))
	var yaprak := _malzeme(Color(0.24, 0.36, 0.16))
	_govde_mesh = _silindir(0.20, 0.28, 3.0, Vector3(0.0, 1.5, 0.0), ahsap)
	_yaprak_mesh = _silindir(0.1, 1.4, 1.6, Vector3(0.0, 3.2, 0.0), yaprak, 6)
	var ikinci := _silindir(0.1, 1.0, 1.2, Vector3(0.0, 4.0, 0.0), yaprak, 6)
	ikinci.name = "Yaprak2"


func _malzeme(renk: Color) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.roughness = 0.9
	return malzeme


func _silindir(ust: float, alt: float, boy: float, konum: Vector3,
		malzeme: Material, kenar: int = 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = ust
	mesh.bottom_radius = alt
	mesh.height = boy
	mesh.radial_segments = kenar
	mesh.rings = 1
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	add_child(parca)
	return parca


# --- Kılıç / balta vuruşu ---
func hasar_al(hasar: float, _kaynak: Vector3 = Vector3.ZERO,
		_nokta: Vector3 = Vector3.ZERO) -> void:
	if _devrildi or hasar <= 0.0:
		return
	can -= hasar
	if can <= 0.0:
		_devir()


# --- Ağaç devrilir, kütükler düşer, sonra yeniden büyür ---
func _devir() -> void:
	_devrildi = true
	can = 0.0
	var tween := create_tween()
	tween.tween_property(self, "rotation_degrees:z", 78.0, 0.7) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	kesildi.emit(global_position, ODUN_ADET)
	for i in ODUN_ADET:
		var esya := TOPLA.new()
		esya.set("tur", "odun")
		esya.set("deger", 1.0)
		esya.position = global_position + Vector3(
			-0.5 + float(i) * 0.5, 0.2, 0.4)
		get_parent().add_child(esya)
	# Bir süre sonra ağaç yeniden doğar.
	await get_tree().create_timer(YENIDEN_DOGRAMA).timeout
	if not is_instance_valid(self):
		return
	_devrildi = false
	can = CAN
	rotation_degrees.z = 0.0
