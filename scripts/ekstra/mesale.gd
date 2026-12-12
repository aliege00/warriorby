extends Node3D
# ============================================================
# FAZ 7: DÜNYA MEŞALESİ (süs)
#
# Ahşap direk + demir kase + turuncu alev + titreyen ışık.
# Alev saniyede birkaç kez hafifçe büyüyüp küçülür; ışık da
# aynı ritimde parlar. Oyuncuya çarpışması yoktur.
# ============================================================

var _alev: MeshInstance3D
var _isik: OmniLight3D
var _zaman := 0.0
var _temel_enerji := 1.8


func _ready() -> void:
	# 1) Ahşap direk
	var direk := CylinderMesh.new()
	direk.top_radius = 0.07
	direk.bottom_radius = 0.11
	direk.height = 1.5
	var direk_mesh := MeshInstance3D.new()
	direk_mesh.mesh = direk
	direk_mesh.position = Vector3(0.0, 0.75, 0.0)
	direk_mesh.material_override = Dokular.ahsap()
	add_child(direk_mesh)

	# 2) Demir kase
	var kase := CylinderMesh.new()
	kase.top_radius = 0.24
	kase.bottom_radius = 0.13
	kase.height = 0.24
	var kase_mesh := MeshInstance3D.new()
	kase_mesh.mesh = kase
	kase_mesh.position = Vector3(0.0, 1.55, 0.0)
	var demir := StandardMaterial3D.new()
	demir.albedo_color = Color(0.22, 0.21, 0.20)
	demir.metallic = 0.9
	demir.roughness = 0.45
	kase_mesh.material_override = demir
	add_child(kase_mesh)

	# 3) Alev: turuncu, kendi ışığı olan küre
	var alev_mesh := SphereMesh.new()
	alev_mesh.radius = 0.18
	alev_mesh.height = 0.55
	alev_mesh.radial_segments = 12
	alev_mesh.rings = 6
	_alev = MeshInstance3D.new()
	_alev.mesh = alev_mesh
	_alev.position = Vector3(0.0, 1.82, 0.0)
	var alev_malzeme := StandardMaterial3D.new()
	alev_malzeme.albedo_color = Color(1.0, 0.55, 0.15)
	alev_malzeme.emission_enabled = true
	alev_malzeme.emission = Color(1.0, 0.55, 0.18)
	alev_malzeme.emission_energy_multiplier = 3.5
	alev_malzeme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_alev.material_override = alev_malzeme
	add_child(_alev)

	# 4) Işık
	_isik = OmniLight3D.new()
	_isik.position = Vector3(0.0, 1.95, 0.0)
	_isik.light_color = Color(1.0, 0.62, 0.28)
	_isik.omni_range = 5.5
	_isik.light_energy = _temel_enerji
	_isik.shadow_enabled = false
	add_child(_isik)


func _process(delta: float) -> void:
	_zaman += delta
	# İki farklı hızda salınım: düzensiz alev titremesi
	var titreme := 0.85 + sin(_zaman * 11.0) * 0.08 + sin(_zaman * 23.0) * 0.05
	if _isik != null:
		_isik.light_energy = _temel_enerji * titreme
	if _alev != null:
		_alev.scale = Vector3(titreme, 0.9 + sin(_zaman * 7.0) * 0.12, titreme)
