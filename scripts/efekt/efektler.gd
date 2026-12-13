extends Node3D
# ============================================================
# FAZ 2: Savaş efektleri.
#
# - kivilcim(): kılıç temasında çıkan kıvılcımlar (CPUParticles3D)
# - toz(): gövdeye vuruşta çıkan toz bulutu
# - cinlama(): metal "çınk" sesi (AudioStreamGenerator ile sentezlenir,
#   ses dosyası yoktur; birkaç uyumsuz sinüs + kısa gürültü)
# - hitstop(): 0.06 saniyelik zaman yavaşlatma
#
# Bu düğüm 3B dünyanın içinde durur (SubViewport).
# ============================================================

const HITSTOP_ORANI := 0.06     # zamanın yavaşlama oranı
const SES_KARISIM := 22050      # ses örnekleme hızı (Hz)
const SES_SURE := 0.30          # çınlama uzunluğu (saniye)

var _oynatici: AudioStreamPlayer
var _calma: AudioStreamGeneratorPlayback = null
var _kalan := 0                 # üretilecek kare sayısı
var _t := 0.0                   # ses zamanı (saniye)
var _hitstop_bitis := 0        # hit-stop bitiş anı (milisaniye, gerçek zaman)
var _hitstop_orani := HITSTOP_ORANI   # FAZ 7: yavaşlık oranı
var _havuz: Array[CPUParticles3D] = []   # FAZ OPT: parçacık havuzu


func _ready() -> void:
	# --- 1) Metal sesi için üretici ---
	_oynatici = AudioStreamPlayer.new()
	var akis := AudioStreamGenerator.new()
	akis.mix_rate = SES_KARISIM
	akis.buffer_length = 0.4
	_oynatici.stream = akis
	add_child(_oynatici)
	_oynatici.play()
	_calma = _oynatici.get_stream_playback() as AudioStreamGeneratorPlayback


# ============================================================
# PARÇACIK HAVUZU (FAZ OPT)
# ============================================================
func _parca_al() -> CPUParticles3D:
	if _havuz.is_empty():
		return CPUParticles3D.new()
	var parca := _havuz.pop_back() as CPUParticles3D
	parca.visible = true
	return parca


func _havuza_ekle(parca: CPUParticles3D) -> void:
	if not is_instance_valid(parca):
		return
	parca.emitting = false
	parca.visible = false
	if parca.get_parent() == self:
		remove_child(parca)
	if not _havuz.has(parca):
		_havuz.append(parca)


# ============================================================
# KIVILCIM: kılıç temas noktasında kısa parlak izler
# ============================================================
func kivilcim(nokta: Vector3, yon: Vector3 = Vector3.UP) -> void:
	var parca := _parca_al()
	parca.one_shot = true
	parca.amount = 18
	parca.lifetime = 0.32
	parca.direction = yon.normalized()
	parca.spread = 60.0
	parca.initial_velocity_min = 2.0
	parca.initial_velocity_max = 5.5
	parca.gravity = Vector3(0.0, -9.8, 0.0)
	parca.scale_amount_min = 0.015
	parca.scale_amount_max = 0.045
	parca.color = Color(1.0, 0.85, 0.4)

	var kure := SphereMesh.new()
	kure.radius = 1.0
	kure.height = 2.0
	kure.radial_segments = 6
	kure.rings = 3
	parca.mesh = kure

	var malzeme := StandardMaterial3D.new()
	malzeme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malzeme.albedo_color = Color(1.0, 0.9, 0.5)
	malzeme.emission_enabled = true
	malzeme.emission = Color(1.0, 0.7, 0.2)
	malzeme.emission_energy_multiplier = 3.0
	parca.material_override = malzeme

	parca.position = nokta
	add_child(parca)
	parca.emitting = true
	_temizle(parca, 1.2)


# ============================================================
# TOZ: gövdeye vuruşta kısa toz bulutu (kan yok)
# ============================================================
func toz(nokta: Vector3) -> void:
	var parca := _parca_al()
	parca.one_shot = true
	parca.amount = 14
	parca.lifetime = 0.5
	parca.direction = Vector3.UP
	parca.spread = 75.0
	parca.initial_velocity_min = 0.6
	parca.initial_velocity_max = 2.0
	parca.gravity = Vector3(0.0, 0.6, 0.0)
	parca.scale_amount_min = 0.06
	parca.scale_amount_max = 0.16
	parca.color = Color(0.7, 0.65, 0.55, 0.8)

	var kure := SphereMesh.new()
	kure.radius = 1.0
	kure.height = 2.0
	kure.radial_segments = 8
	kure.rings = 5
	parca.mesh = kure

	var malzeme := StandardMaterial3D.new()
	malzeme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malzeme.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malzeme.albedo_color = Color(0.72, 0.68, 0.58, 0.75)
	parca.material_override = malzeme

	parca.position = nokta
	add_child(parca)
	parca.emitting = true
	_temizle(parca, 1.4)


# ============================================================
# KAN: gövdeye vuruşta çıkan kısa kan sıçraması
# ============================================================
func kan(nokta: Vector3) -> void:
	var parca := _parca_al()
	parca.one_shot = true
	parca.amount = 12
	parca.lifetime = 0.45
	parca.direction = Vector3.UP
	parca.spread = 55.0
	parca.initial_velocity_min = 1.0
	parca.initial_velocity_max = 2.8
	parca.gravity = Vector3(0.0, -9.8, 0.0)
	parca.scale_amount_min = 0.03
	parca.scale_amount_max = 0.09
	parca.color = Color(0.42, 0.12, 0.10, 0.9)

	var kure := SphereMesh.new()
	kure.radius = 1.0
	kure.height = 2.0
	kure.radial_segments = 6
	kure.rings = 3
	parca.mesh = kure

	var malzeme := StandardMaterial3D.new()
	malzeme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malzeme.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malzeme.albedo_color = Color(0.45, 0.12, 0.10, 0.85)
	parca.material_override = malzeme

	parca.position = nokta
	add_child(parca)
	parca.emitting = true
	_temizle(parca, 1.2)


# --- Parçacık düğümünü kısa süre sonra sil ---
func _temizle(dugum: Node, saniye: float) -> void:
	var zaman := get_tree().create_timer(saniye, false)
	zaman.timeout.connect(func() -> void:
		if is_instance_valid(dugum) and dugum is CPUParticles3D:
			_havuza_ekle(dugum as CPUParticles3D)
	)


# ============================================================
# METAL SESİ: "çınk"
# Birkaç uyumsuz sinüs (metal tınısı) + başta kısa gürültü.
# ============================================================
func cinlama() -> void:
	if _calma == null:
		return   # ses aygıtı yoksa (headless) sessiz geç
	_kalan = int(SES_KARISIM * SES_SURE)
	_t = 0.0


func _process(_delta: float) -> void:
	# Hit-stop bitişi gerçek saatle ölçülür (oyun yavaşken de doğru çalışır).
	if _hitstop_bitis > 0 and Time.get_ticks_msec() >= _hitstop_bitis:
		_hitstop_bitis = 0
		_hitstop_orani = HITSTOP_ORANI
		Engine.time_scale = 1.0

	if _calma == null or _kalan <= 0:
		return
	var yer := _calma.get_frames_available()
	if yer <= 0:
		return
	var kare := mini(yer, _kalan)
	var tampon := PackedVector2Array()
	for i in kare:
		var zarf: float = exp(-_t * 9.0)
		var ses := 0.0
		ses += sin(TAU * 1430.0 * _t) * 0.38
		ses += sin(TAU * 2310.0 * _t) * 0.26
		ses += sin(TAU * 3190.0 * _t) * 0.17
		ses += sin(TAU * 4370.0 * _t) * 0.11
		# İlk 8 milisaniyede kısa gürültü: çarpma tıkırtısı
		if _t < 0.008:
			ses += randf_range(-1.0, 1.0) * 0.5
		ses *= zarf * 0.45
		tampon.append(Vector2(ses, ses))
		_t += 1.0 / float(SES_KARISIM)
		_kalan -= 1
	_calma.push_buffer(tampon)


# ============================================================
# HIT-STOP: kısa süre zamanı yavaşlat
# ============================================================
func hitstop(sure: float = 0.06) -> void:
	_hitstop_orani = HITSTOP_ORANI
	Engine.time_scale = _hitstop_orani
	var bitis := Time.get_ticks_msec() + int(sure * 1000.0)
	if bitis > _hitstop_bitis:
		_hitstop_bitis = bitis


# ============================================================
# FAZ 7: YAVAŞLAT (parry ağır çekimi)
# hitstop'un daha yumuşak hâli; aynı sayacı kullanır.
# ============================================================
func yavaslat(oran: float = 0.25, sure: float = 0.3) -> void:
	_hitstop_orani = clampf(oran, 0.05, 1.0)
	Engine.time_scale = _hitstop_orani
	var bitis := Time.get_ticks_msec() + int(sure * 1000.0)
	if bitis > _hitstop_bitis:
		_hitstop_bitis = bitis
