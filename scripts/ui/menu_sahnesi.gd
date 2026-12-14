extends Node3D
# ============================================================
# FAZ 5: Ana menünün arkasındaki CANLI 3D kale sahnesi.
# - Taş kale duvarı, iki kule, ahşap kapı, mazgallar
# - Meşaleler: alev küresi + turuncu ışık; hafif titrer
# - Gece ışığı ve sis
# - Kamera kalenin önünde ÇOK YAVAŞ döner
# Resim dosyası gerekmez; her şey kodla kurulur.
# ============================================================

const DONME_HIZI := 0.055            # saniyede radyan (yavaş dönüş)
const KAMERA_YARICAP := 16.0         # kameranın merkeze uzaklığı (metre)
const KAMERA_YUKSEKLIK := 4.2        # kameranın yerden yüksekliği
const BAKIS_NOKTASI := Vector3(0.0, 4.6, -6.0)

var kamera: Camera3D
var _aci := -0.65                    # kameranın başlangıç açısı
var _zaman := 0.0
var _alevler: Array[MeshInstance3D] = []
var _isiklar: Array[OmniLight3D] = []


func _ready() -> void:
	add_to_group("menu_kale")
	_ortam_olustur()
	_zemin_olustur()
	_kale_olustur()
	# Dört meşale: kale kapısının iki yanı ve iki kulenin önü.
	_mesale(Vector3(-3.2, 3.0, -4.6))
	_mesale(Vector3(3.2, 3.0, -4.6))
	_mesale(Vector3(-9.5, 3.2, -3.5))
	_mesale(Vector3(9.5, 3.2, -3.5))
	_kamera_olustur()


# --- Gece gökyüzü, sis ve ay ışığı ---
func _ortam_olustur() -> void:
	var cevre := Environment.new()
	cevre.background_mode = Environment.BG_COLOR
	cevre.background_color = Color(0.02, 0.03, 0.06)
	cevre.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cevre.ambient_light_color = Color(0.24, 0.31, 0.52)
	cevre.ambient_light_energy = 0.55
	# Sis: ufuk taş duvarı yumuşakça yutar.
	cevre.fog_enabled = true
	cevre.fog_light_color = Color(0.09, 0.12, 0.19)
	cevre.fog_density = 0.035
	cevre.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# FAZ M: Mobile'da glow kapali; parlak alev mat kalir.
	cevre.glow_enabled = false
	cevre.ssao_enabled = false
	cevre.ssil_enabled = false
	cevre.ssr_enabled = false
	cevre.sdfgi_enabled = false
	cevre.volumetric_fog_enabled = false

	var dunya := WorldEnvironment.new()
	dunya.name = "MenuOrtam"
	dunya.environment = cevre
	add_child(dunya)

	var ay := DirectionalLight3D.new()
	ay.name = "Ay"
	ay.rotation_degrees = Vector3(-38.0, 155.0, 0.0)
	ay.light_color = Color(0.55, 0.66, 1.0)
	ay.light_energy = 0.5
	ay.shadow_enabled = true
	add_child(ay)


# --- Toprak zemin ---
func _zemin_olustur() -> void:
	var duzlem := PlaneMesh.new()
	duzlem.size = Vector2(80.0, 80.0)
	var yuzey := MeshInstance3D.new()
	yuzey.name = "MenuZemin"
	yuzey.mesh = duzlem
	yuzey.material_override = Dokular.toprak()
	add_child(yuzey)


# --- Kale: duvar, iki kule, kapı, mazgallar, basamaklar ---
func _kale_olustur() -> void:
	var tas := Dokular.tas()
	var tas_koyu := Dokular.tas(true)

	# 1) Ana duvar. Kapı için ortada 4.4 m boşluk bırakılır.
	#    Sol ve sağ parça ayrı kutudur.
	_kutu(Vector3(-7.8, 3.5, -6.0), Vector3(11.6, 7.0, 1.6), tas, "DuvarSol")
	_kutu(Vector3(7.8, 3.5, -6.0), Vector3(11.6, 7.0, 1.6), tas, "DuvarSag")
	#    Kapının üstündeki taş kiriş.
	_kutu(Vector3(0.0, 5.75, -6.0), Vector3(4.0, 2.5, 1.6), tas, "KapiKirisi")

	# 2) Duvarın üstündeki mazgallar (diş diş taşlar).
	var x := -13.0
	while x <= 13.0:
		if absf(x) > 2.4:                     # kapının üstü açık kalsın
			_kutu(Vector3(x, 7.45, -6.0), Vector3(1.1, 0.9, 1.6), tas_koyu, "Mazgal")
		x += 2.2

	# 3) İki kule (gövde + koni çatı + mazgal halkası).
	for yon in [-1.0, 1.0]:
		var kule_x: float = 10.6 * yon
		_silindir(Vector3(kule_x, 6.5, -6.0), 2.0, 2.5, 13.0, tas, "Kule")
		# Koni çatı (koyu ahşap rengi).
		var koni := CylinderMesh.new()
		koni.top_radius = 0.0
		koni.bottom_radius = 2.9
		koni.height = 3.4
		var cati := MeshInstance3D.new()
		cati.mesh = koni
		cati.position = Vector3(kule_x, 14.7, -6.0)
		cati.material_override = _duz_renk(Color(0.24, 0.12, 0.10))
		add_child(cati)
		# Kule tepesinde küçük mazgallar.
		for i in 8:
			var a := TAU * float(i) / 8.0
			_kutu(Vector3(kule_x + cos(a) * 2.3, 13.35, -6.0 + sin(a) * 2.3),
				Vector3(0.7, 0.9, 0.7), tas_koyu, "KuleMazgal")

	# 4) Ahşap kapı kanatları ve demir kuşak.
	for yon in [-1.0, 1.0]:
		_kutu(Vector3(1.05 * yon, 2.2, -5.1), Vector3(2.0, 4.4, 0.28),
			Dokular.ahsap(), "KapiKanadi")
		_kutu(Vector3(1.05 * yon, 3.4, -4.95), Vector3(1.9, 0.16, 0.1),
			Dokular.metal(), "KapiKusagi")

	# 5) Kapının önündeki taş basamaklar.
	_kutu(Vector3(0.0, 0.14, -3.4), Vector3(6.2, 0.28, 1.4), tas_koyu, "Basamak")
	_kutu(Vector3(0.0, 0.28, -4.1), Vector3(5.0, 0.28, 1.0), tas_koyu, "Basamak")
	_kutu(Vector3(0.0, 0.42, -4.8), Vector3(4.0, 0.28, 0.8), tas_koyu, "Basamak")


# --- Basit kutu (görsel) ---
func _kutu(konum: Vector3, boyut: Vector3, malzeme: Material, ad: String) -> MeshInstance3D:
	var kutu_mesh := BoxMesh.new()
	kutu_mesh.size = boyut
	var yuzey := MeshInstance3D.new()
	yuzey.name = ad
	yuzey.mesh = kutu_mesh
	yuzey.position = konum
	yuzey.material_override = malzeme
	add_child(yuzey)
	return yuzey


# --- Silindir (kule gövdesi) ---
func _silindir(konum: Vector3, alt: float, ust: float, yukseklik: float,
		malzeme: Material, ad: String) -> MeshInstance3D:
	var sil := CylinderMesh.new()
	sil.bottom_radius = alt
	sil.top_radius = ust
	sil.height = yukseklik
	var yuzey := MeshInstance3D.new()
	yuzey.name = ad
	yuzey.mesh = sil
	yuzey.position = konum
	yuzey.material_override = malzeme
	add_child(yuzey)
	return yuzey


# --- Meşale: demir direk, kase, alev ve turuncu ışık ---
func _mesale(konum: Vector3) -> void:
	# Direk
	_silindir(konum + Vector3(0.0, 0.15, 0.0), 0.07, 0.05, 0.8,
		Dokular.metal(), "MesaleDirek")
	# Kase
	_silindir(konum + Vector3(0.0, 0.6, 0.0), 0.12, 0.24, 0.22,
		Dokular.metal(), "MesaleKase")

	# Alev: turuncu, parlayan küre.
	var alev_mesh := SphereMesh.new()
	alev_mesh.radius = 0.17
	alev_mesh.height = 0.5
	var alev_malzeme := StandardMaterial3D.new()
	alev_malzeme.albedo_color = Color(1.0, 0.55, 0.15)
	alev_malzeme.emission_enabled = true
	alev_malzeme.emission = Color(1.0, 0.5, 0.12)
	alev_malzeme.emission_energy_multiplier = 4.0
	var alev := MeshInstance3D.new()
	alev.name = "Alev"
	alev.mesh = alev_mesh
	alev.position = konum + Vector3(0.0, 0.78, 0.0)
	alev.material_override = alev_malzeme
	alev.add_to_group("menu_mesale")
	add_child(alev)
	_alevler.append(alev)

	# Turuncu ışık: kapıyı ve duvarı aydınlatır.
	var isik := OmniLight3D.new()
	isik.name = "MesaleIsigi"
	isik.light_color = Color(1.0, 0.6, 0.25)
	isik.light_energy = 2.4
	isik.omni_range = 9.0
	isik.position = konum + Vector3(0.0, 0.9, 0.0)
	add_child(isik)
	_isiklar.append(isik)


# --- Kamera: kalenin önünde yavaşça döner ---
func _kamera_olustur() -> void:
	kamera = Camera3D.new()
	kamera.name = "MenuKamera"
	kamera.fov = 58.0
	kamera.far = 150.0
	kamera.current = true
	add_child(kamera)
	_yerlestir()


func _yerlestir() -> void:
	kamera.position = Vector3(
		sin(_aci) * KAMERA_YARICAP,
		KAMERA_YUKSEKLIK,
		cos(_aci) * KAMERA_YARICAP)
	kamera.look_at(BAKIS_NOKTASI, Vector3.UP)


# --- Her kare: dönüş, alev ve ışık titremesi ---
func _process(delta: float) -> void:
	_zaman += delta
	_aci += DONME_HIZI * delta
	_yerlestir()

	for i in _alevler.size():
		# Alev hafifçe uzayıp kısalır.
		var salinim := 0.85 + 0.22 * sin(_zaman * 9.0 + float(i) * 1.7)
		_alevler[i].scale = Vector3(1.0, salinim, 1.0)

	for i in _isiklar.size():
		# Işık gücü hafifçe titrer (canlı ateş hissi).
		var titrek := 0.85 + 0.15 * sin(_zaman * 11.0 + float(i) * 2.3)
		_isiklar[i].light_energy = 2.4 * titrek


# --- Tek renkli basit malzeme ---
func _duz_renk(renk: Color) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	return malzeme
