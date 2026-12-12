extends StaticBody3D
# ============================================================
# FAZ H: CEVHER DAMARI
#
# Kazmayla vurulur (kılıçla aynı mekanik). Can bitince cevher
# düşürür; bir süre sonra damar yeniden dolar.
# ============================================================

signal kirildi(konum: Vector3, adet: int)

const TOPLA := preload("res://scripts/ekstra/topla.gd")
const CAN := 80.0
const YENIDEN_DOLMA := 20.0
const CEVHER_ADET := 2

var can := CAN
var _kirildi := false
var _govde: Node3D


func _ready() -> void:
	add_to_group("cevher_damarlari")
	collision_layer = 1
	collision_mask = 0

	var sekil := BoxShape3D.new()
	sekil.size = Vector3(1.2, 1.2, 1.0)
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, 0.6, 0.0)
	add_child(carpisma)

	_govde = Node3D.new()
	add_child(_govde)
	var tas := _malzeme(Color(0.38, 0.37, 0.35))
	var bakir := _malzeme(Color(0.58, 0.35, 0.17))
	# Açısal kaya.
	for i in 3:
		var parca := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.9 - float(i) * 0.18, 0.55, 0.8 - float(i) * 0.14)
		parca.mesh = mesh
		parca.position = Vector3(float(i) * 0.12, 0.30 + float(i) * 0.28, 0.0)
		parca.rotation_degrees.y = float(i) * 22.0
		parca.material_override = tas
		_govde.add_child(parca)
	# Cevher parçaları.
	for i in 5:
		var nokta := MeshInstance3D.new()
		var kutu := BoxMesh.new()
		kutu.size = Vector3(0.16, 0.16, 0.16)
		nokta.mesh = kutu
		nokta.position = Vector3(
			-0.4 + float(i % 3) * 0.32, 0.35 + float(i / 3) * 0.4, -0.35)
		nokta.material_override = bakir
		_govde.add_child(nokta)


func _malzeme(renk: Color) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.roughness = 0.75
	return malzeme


func hasar_al(hasar: float, _kaynak: Vector3 = Vector3.ZERO,
		_nokta: Vector3 = Vector3.ZERO) -> void:
	if _kirildi or hasar <= 0.0:
		return
	can -= hasar
	if can <= 0.0:
		_kir()


func _kir() -> void:
	_kirildi = true
	can = 0.0
	_govde.visible = false
	kirildi.emit(global_position, CEVHER_ADET)
	for i in CEVHER_ADET:
		var esya := TOPLA.new()
		esya.set("tur", "cevher")
		esya.set("deger", 1.0)
		esya.position = global_position + Vector3(
			-0.35 + float(i) * 0.7, 0.2, 0.5)
		get_parent().add_child(esya)
	await get_tree().create_timer(YENIDEN_DOLMA).timeout
	if not is_instance_valid(self):
		return
	_kirildi = false
	can = CAN
	_govde.visible = true
