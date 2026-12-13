extends Area3D
class_name Topla
# ============================================================
# FAZ 7: TOPLANABİLİR EŞYA (altın ve can iksiri)
#
# Düşman ölünce dünyaya düşer. Oyuncu üstüne gelince toplanır.
#   tur = "altin"  -> altın sayısı artar
#   tur = "iksir"  -> oyuncunun canı artar
# main.gd "toplandi" sinyalini dinler.
# ============================================================

signal toplandi(tur: String, deger: float)

var tur := "altin"
var deger := 1.0

var _mesh: MeshInstance3D
var _zaman := 0.0
var _alindi := false

static var _havuz: Array[Area3D] = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1                  # yalnızca oyuncu gövdesi
	monitoring = true

	var sekil := SphereShape3D.new()
	sekil.radius = 0.75
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	add_child(carpisma)

	_mesh = MeshInstance3D.new()
	_mesh.name = "Model"
	add_child(_mesh)
	_model_olustur()
	body_entered.connect(_giris)
	# FAZ H: Ağaç ve maden kendi eşyasını düşürür. Bu eşyalar da
	# oyuna bağlanmalı; yoksa envantere girmez. Ana sahne
	# "oyun_kontrol" grubundadır.
	if toplandi.get_connections().is_empty():
		var kontrol := get_tree().get_first_node_in_group("oyun_kontrol")
		if kontrol != null and kontrol.has_method("_toplandi"):
			toplandi.connect(Callable(kontrol, "_toplandi"))


# --- Görsel: altın = altın para, iksir = kırmızı şişe ---
func _model_olustur() -> void:
	if tur == "odun":
		# FAZ H: kesilmiş ağaçtan düşen kütükler.
		var ahsap := _malzeme(Color(0.42, 0.29, 0.16), 0.7)
		for i in 2:
			var kutuk := CylinderMesh.new()
			kutuk.top_radius = 0.09
			kutuk.bottom_radius = 0.10
			kutuk.height = 0.42
			kutuk.radial_segments = 6
			var parca := MeshInstance3D.new()
			parca.mesh = kutuk
			parca.position = Vector3(-0.06 + float(i) * 0.12, 0.0, 0.0)
			parca.rotation_degrees.z = 90.0
			parca.material_override = ahsap
			_mesh.add_child(parca)
		_mesh.position = Vector3(0.0, 0.55, 0.0)
	elif tur == "cevher":
		# FAZ H: madenden düşen cevher parçası.
		var tas := BoxMesh.new()
		tas.size = Vector3(0.28, 0.24, 0.26)
		_mesh.mesh = tas
		_mesh.material_override = _malzeme(Color(0.40, 0.38, 0.35), 0.65)
		var damar := BoxMesh.new()
		damar.size = Vector3(0.10, 0.10, 0.10)
		var parca2 := MeshInstance3D.new()
		parca2.mesh = damar
		parca2.position = Vector3(0.08, 0.10, -0.10)
		parca2.material_override = _malzeme(Color(0.60, 0.36, 0.16), 0.4)
		_mesh.add_child(parca2)
		_mesh.position = Vector3(0.0, 0.55, 0.0)
	elif tur == "iksir":
		var sis := CapsuleMesh.new()
		sis.radius = 0.13
		sis.height = 0.34
		_mesh.mesh = sis
		_mesh.material_override = _malzeme(Color(0.85, 0.12, 0.12), 0.5)
		var boyun := CylinderMesh.new()
		boyun.top_radius = 0.05
		boyun.bottom_radius = 0.07
		boyun.height = 0.10
		var boyun_mesh := MeshInstance3D.new()
		boyun_mesh.mesh = boyun
		boyun_mesh.position = Vector3(0.0, 0.2, 0.0)
		boyun_mesh.material_override = _malzeme(Color(0.92, 0.85, 0.7), 0.9)
		_mesh.add_child(boyun_mesh)
		_mesh.position = Vector3(0.0, 0.75, 0.0)
	else:
		var para := CylinderMesh.new()
		para.top_radius = 0.16
		para.bottom_radius = 0.16
		para.height = 0.035
		para.radial_segments = 12
		_mesh.mesh = para
		_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_mesh.material_override = _malzeme(Color(1.0, 0.82, 0.25), 0.3)
		_mesh.position = Vector3(0.0, 0.75, 0.0)


func _malzeme(renk: Color, puruzluluk: float) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.metallic = 0.85
	malzeme.roughness = puruzluluk
	malzeme.emission_enabled = true
	malzeme.emission = renk
	malzeme.emission_energy_multiplier = 0.6
	return malzeme


static func al(tur: String, deger: float, konum: Vector3,
		ebeveyn: Node) -> Area3D:
	var esya: Area3D
	if _havuz.is_empty():
		esya = load("res://scripts/ekstra/topla.gd").new()
	else:
		esya = _havuz.pop_back() as Area3D
	if esya.get_parent() != null:
		esya.get_parent().remove_child(esya)
	if not esya.is_inside_tree():
		ebeveyn.add_child(esya)
	if esya.has_method("_hazirla"):
		esya.call("_hazirla", tur, deger)
	esya.position = konum
	esya.visible = true
	esya.set_process(true)
	return esya


func _hazirla(yeni_tur: String, yeni_deger: float) -> void:
	tur = yeni_tur
	deger = yeni_deger
	_alindi = false
	_zaman = 0.0
	if _mesh != null:
		_mesh.rotation = Vector3.ZERO
		_mesh.position = Vector3.ZERO
	_temizle_model()
	_model_olustur()


func _temizle_model() -> void:
	if _mesh == null:
		return
	for c in _mesh.get_children():
		c.queue_free()
	_mesh.mesh = null


func _havuza_ekle(dugum: Node) -> void:
	if not is_instance_valid(dugum):
		return
	visible = false
	set_process(false)
	if get_parent() != null:
		get_parent().remove_child(self)
	if not _havuz.has(self):
		_havuz.append(self)


func _process(delta: float) -> void:
	_zaman += delta
	if _mesh == null:
		return
	# Hafif dönme ve yukarı-aşağı yüzme: eşya göze çarpsın.
	if tur == "iksir":
		_mesh.rotation.y += delta * 1.6
	else:
		_mesh.rotation.y += delta * 2.4
	_mesh.position.y = 0.75 + sin(_zaman * 2.5) * 0.08


# --- Oyuncu alana girdi ---
func _giris(govde: Node3D) -> void:
	if _alindi:
		return
	if not govde.has_method("can_artir") and not govde.has_method("hasar_al"):
		return
	# Yalnızca oyuncu toplar (düşmanlar değil).
	if not govde.has_method("egik_orani"):
		return
	_alindi = true
	toplandi.emit(tur, deger)
	_havuza_ekle(self)
