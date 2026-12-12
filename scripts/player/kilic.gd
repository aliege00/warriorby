extends Node3D
# ============================================================
# FAZ 1: SERBEST KILIC KONTROLCUSU (oyuncu ve dusman ayni kodu kullanir)
#
# KILIC JOYSTICK'i kilici dogrudan hareket ettirir:
#   - Joystick konumu, kameranin (ya da gogsum) onundeki sanal bir
#     duzlemde kilic UCUNUN hedef noktasini belirler.
#   - Kilic hedefe aninda gitmez: yay-sonumleyici (spring-damper)
#     ile agirlikli hareket eder. KILIC_AGIRLIK agirligi belirler.
#   - Bicak, hareket yonune doner. El ve kol iki-kemik IK ile
#     kilici takip eder (oyuncuda gorunur kollar).
#   - Birakinca kilic hazir durusa doner.
#
# CARPISMA:
#   - Kilic kinematik bir CharacterBody3D'dir ve move_and_collide
#     ile hareket eder. Duvara, zemine, govdeye veya dusman kilicina
#     carparsa durur, icinden gecmez, saplanmaz.
#   - Ayrica ucun onune isin atilir; uc duvarin icine giremez.
#
# HASAR:
#   - Bicak hizli hareket ederken uc boyunca ornekler alinir.
#   - Hasar = TABAN * hiz faktoru. Yavas surtme neredeyse sifirdir.
#   - Ayni savurmada bir hedefe bir kez hasar verilir.
#   - Bolge carpani savunan tarafta uygulanir (kafa 1.5, govde 1.0,
#     kol/bacak 0.7).
#
# KILIC-KILIC:
#   - Iki kilic fiziksel olarak birbirinin icinden gecemez.
#   - Temasta ikisi de geri teper, dayaniklilik duser, efekt cikar.
#
# PARRY:
#   - Kilic, gelen vurusa dogru hizli hareket ediyorsa ve vurus
#     yolunu kesiyorsa "parry" olur; dusman sendeler.
# ============================================================

signal temas(konum: Vector3, tur: String)     # "carpisma" / "blok"
signal isabet(konum: Vector3, agir: bool)     # govdeye vurdu

# --- Hasar ve hiz ---
const HASAR_TABAN := 20.0          # esik hizindaki hasar
const HIZ_ESIK := 2.0              # bu hizin altinda hasar neredeyse yok
const HIZ_TAM := 9.0               # tam hasar hizi
const HASAR_HIZ_CARPAN := 1.6      # en hizli vurusun carpani
const VURUS_YARICAP := 0.22        # hasar kuresinin yaricapi (metre)
const TARAMA_ADIMI := 0.14         # iki hasar ornegi arasi en fazla mesafe

# --- Yay-sonumleyici (kilicin agirligi) ---
const KILIC_AGIRLIK := 150.0       # yay sertligi (buyuk = daha sert)
const KILIC_SONUM := 20.0          # sonum (buyuk = daha az salinim)
const AGIRLIK_SINIRI := 2.6        # yorgunken sertlik en fazla bu kadar duser
const UC_Z_MIN := -2.30            # ucun en uzak noktasi (yerel z)
const UC_Z_MAX := -0.55            # ucun en yakin noktasi (yerel z)
const UC_Y_MIN := -0.85
const UC_Y_MAX := 0.75
# FAZ F: kılıç kınındayken ucun durduğu yer (kalçanın yanı).
const KIN_UC := Vector3(0.40, -0.78, -1.05)

# --- Dayaniklilik ---
const DAYANIKLILIK_HARCAMA := 2.40 # saniyede, tam hizda (oran)
const BLOK_MALIYETI := 8.0         # kilic-kilic temasinda

# --- Temas ---
const PARRY_HIZ := 3.2             # parry icin gereken bicak hizi
const TEMAS_BEKLEME := 0.22        # iki temas efekti arasi en az sure
const BICAK_ADIM := 3.0            # move_and_collide icin en fazla adim (m)
const ISIN_KISALTMA := 0.08        # uc duvara bu kadar yaklasir

# --- Sahip (kilici tutan) ve rakip ---
var sahip: CharacterBody3D = null  # oyuncu ya da dusman
var rakip: CharacterBody3D = null  # dusman modunda vurulacak oyuncu
var kamera: Node3D = null          # oyuncuda bakis yonu
var dusman_tarafi := false         # true ise hasar rakip oyuncuya gider
var kol_ik := true                 # gorunur kollar cizilsin mi?
var cinsiyet := 0                 # FAZ 9: 0 erkek, 1 kız (kol rengi)
var yon := Vector2.ZERO            # joystick / yapay zeka girisini (x,y)
var kinli := false                 # FAZ F: kılıç kınında mı? (sadece oyuncu)

# --- Kilicin sekli ve durusu (main/dusman degistirebilir) ---
var uc_temel := Vector3(0.55, -0.42, -1.35)   # hazir durusta ucun yeri (sag alt)
var omuz_noktasi := Vector3(0.26, -0.22, -0.30)
var yatay := 0.62                  # joystick'in yatay etkisi (metre)
var dusey := 0.50                  # joystick'in dikey etkisi (metre)
var kilic_uzunluk := 0.95          # kabzadan uca (metre)
var agirlik := 0.0                 # 0 = hafif, 1 = cok agir (yorgun)
var ek_agirlik := 0.0              # FAZ 6: oyuncunun ayarladigi ek agirlik
var hasar_carpani := 1.0           # dusman tipine gore hasar olcegi

# --- Ic durum ---
var _bicak_govde: CharacterBody3D = null
var _uc_yerel := Vector3.ZERO      # ucun yeri (bu dugumun yerel uzayi)
var _uc_hiz := Vector3.ZERO        # ucun hizi (yerel)
var _uc_onceki := Vector3.ZERO
var _savurma_hizi := 0.0           # bicak ucunun dunya hizi (m/s)
var _noktalar: Array[Vector3] = [] # gecen karedeki bicak noktalari
var _vurulanlar: Array = []        # bu savurmada hasar alan govdeler
var _temas_bekleme := 0.0
var _parry_bekleme := 0.0
var _istisna_kuruldu := false
var _zaman := 0.0

# --- Gorunur kollar (yalnizca oyuncuda) ---
var _sag_ust: MeshInstance3D
var _sag_on: MeshInstance3D
var _sol_ust: MeshInstance3D
var _sol_on: MeshInstance3D
var _sag_el: MeshInstance3D
var _sol_el: MeshInstance3D
var _kol_malzeme: StandardMaterial3D
var _el_malzeme: StandardMaterial3D
var _omuz_sag_yerel := Vector3(0.24, -0.20, -0.30)
var _omuz_sol_yerel := Vector3(-0.20, -0.22, -0.34)
const UST_KOL := 0.28
const ON_KOL := 0.28


func _ready() -> void:
	add_to_group("kiliclar")

	# 1) Kinematik bicak govdesi. move_and_collide bunu hareket ettirir.
	_bicak_govde = CharacterBody3D.new()
	_bicak_govde.name = "BicakGovde"
	_bicak_govde.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_bicak_govde.collision_layer = 8 if dusman_tarafi else 4
	_bicak_govde.collision_mask = (1 | 4) if dusman_tarafi else (1 | 8)
	_bicak_govde.set_meta("kilic_sahibi", self)
	add_child(_bicak_govde)

	var sekil := CapsuleShape3D.new()
	sekil.radius = 0.05
	sekil.height = 0.92
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, 0.50, 0.0)
	_bicak_govde.add_child(carpisma)

	# 2) Kilic modeli
	_kilic_modeli(_bicak_govde)

	# 3) Goz hizasindan baslayan hazir durus
	_uc_yerel = uc_temel
	_uc_onceki = uc_temel
	var baslangic := _hilt_hesapla(_uc_yerel)
	var bas_el: Vector3 = baslangic["el"]
	var bas_yon: Vector3 = baslangic["yon"]
	# Yerel yon, dunyaya cevrilmeli (kamera/dusman dondugunde dogru).
	var dunya := (global_transform.basis * bas_yon).normalized()
	_bicak_govde.global_position = to_global(bas_el)
	_bicak_govde.global_transform = Transform3D(_yon_basis(dunya),
		_bicak_govde.global_position)
	_noktalari_al()

	# 4) Oyuncu kollari (iki kemik IK)
	if kol_ik:
		_kollari_olustur()


# ============================================================
# MODEL: kilic (kabza merkezi = govde merkezi, bicak +Y)
# ============================================================
func _kilic_modeli(ebeveyn: Node3D) -> void:
	var govde := Node3D.new()
	govde.name = "Kilic"
	ebeveyn.add_child(govde)

	var metal := _malzeme(Color(0.74, 0.77, 0.84), 0.9, 0.2)
	var metal_koyu := _malzeme(Color(0.48, 0.51, 0.57), 0.85, 0.35)
	var altin := _malzeme(Color(0.87, 0.69, 0.27), 1.0, 0.3)
	var deri := _malzeme(Color(0.24, 0.13, 0.08), 0.0, 0.85)

	# Topuz ve halka
	var topuz := _kure(govde, 0.052, Vector3(0.0, -0.165, 0.0), altin)
	topuz.scale = Vector3(1.0, 0.85, 1.0)
	_silindir(govde, 0.03, 0.035, 0.02, Vector3(0.0, -0.135, 0.0), altin)

	# Deri kabza + altin halkalar
	_silindir(govde, 0.027, 0.03, 0.20, Vector3(0.0, -0.03, 0.0), deri)
	for i in 4:
		var y: float = -0.115 + float(i) * 0.048
		_silindir(govde, 0.032, 0.032, 0.012, Vector3(0.0, y, 0.0), altin)

	# Capraz siper (iki kanat)
	_kutu(govde, Vector3(0.13, 0.05, 0.075), Vector3(0.0, 0.09, 0.0), altin)
	for yon_isaret: float in [-1.0, 1.0]:
		var kanat := _kutu(govde, Vector3(0.10, 0.038, 0.062),
			Vector3(yon_isaret * 0.105, 0.085, 0.0), altin)
		kanat.rotation_degrees.z = yon_isaret * 9.0
		_kure(govde, 0.026, Vector3(yon_isaret * 0.155, 0.075, 0.0), altin)

	# Bicak: uzun celik + keskin kenarlar
	_kutu(govde, Vector3(0.078, 0.66, 0.024), Vector3(0.0, 0.455, 0.0), metal)
	for yon_isaret: float in [-1.0, 1.0]:
		var kenar := _kutu(govde, Vector3(0.012, 0.64, 0.016),
			Vector3(yon_isaret * 0.039, 0.45, 0.0), metal)
		kenar.rotation_degrees.z = yon_isaret * 4.0

	# Kan olugu
	_kutu(govde, Vector3(0.018, 0.58, 0.027), Vector3(0.0, 0.44, 0.0), metal_koyu)

	# Sivri uc
	var uc := CylinderMesh.new()
	uc.top_radius = 0.0
	uc.bottom_radius = 0.042
	uc.height = 0.19
	uc.radial_segments = 4
	uc.rings = 1
	var uc_mesh := MeshInstance3D.new()
	uc_mesh.mesh = uc
	uc_mesh.position = Vector3(0.0, 0.875, 0.0)
	uc_mesh.rotation_degrees.y = 45.0
	uc_mesh.material_override = metal
	govde.add_child(uc_mesh)


# ============================================================
# OYUNCU KOLLARI: omuz -> dirsek -> el (iki kemik IK)
# ============================================================
func _kollari_olustur() -> void:
	# FAZ 9: kız karakterde kol rengi değişir.
	var zincir_renk := Color(0.42, 0.44, 0.5)
	var deri_renk := Color(0.27, 0.19, 0.14)
	if cinsiyet == 1:
		zincir_renk = Color(0.58, 0.5, 0.62)
		deri_renk = Color(0.38, 0.26, 0.22)
	_kol_malzeme = _malzeme(zincir_renk, 0.85, 0.45)
	_el_malzeme = _malzeme(deri_renk, 0.0, 0.75)
	_sag_ust = _kol_mesh(_kol_malzeme)
	_sag_on = _kol_mesh(_kol_malzeme)
	_sol_ust = _kol_mesh(_kol_malzeme)
	_sol_on = _kol_mesh(_kol_malzeme)
	_sag_el = _el_mesh(_el_malzeme)
	_sol_el = _el_mesh(_el_malzeme)


# --- FAZ 9: kız/erkek kol rengini çalışma anında uygula ---
func karakter_ayarla(yeni: int) -> void:
	cinsiyet = yeni
	if _kol_malzeme == null or _el_malzeme == null:
		return
	var zincir_renk := Color(0.42, 0.44, 0.5)
	var deri_renk := Color(0.27, 0.19, 0.14)
	if cinsiyet == 1:
		zincir_renk = Color(0.58, 0.5, 0.62)
		deri_renk = Color(0.38, 0.26, 0.22)
	_kol_malzeme.albedo_color = zincir_renk
	_el_malzeme.albedo_color = deri_renk


func _kol_mesh(malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.055
	mesh.bottom_radius = 0.048
	mesh.height = 1.0
	mesh.radial_segments = 8
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.material_override = malzeme
	add_child(parca)
	return parca


func _el_mesh(malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.085, 0.10, 0.075)
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.material_override = malzeme
	add_child(parca)
	return parca


# --- El hedeflerini IK ile cozup kollari ciz ---
func _kollar_guncelle(delta: float) -> void:
	if not kol_ik or _sag_ust == null:
		return
	var veri := _hilt_hesapla(_uc_yerel)
	var el: Vector3 = veri["el"]
	var yon_v: Vector3 = veri["yon"]

	# Kilic biraz sallanirken bile el hedefi yumusak takip etsin.
	var sag_el := _ik_coz(_omuz_sag_yerel, el, yon_v)
	var sol_hedef := el - yon_v * 0.11
	var sol_el := _ik_coz(_omuz_sol_yerel, sol_hedef, yon_v)

	_kemik_ciz(_sag_ust, _omuz_sag_yerel, sag_el[0])
	_kemik_ciz(_sag_on, sag_el[0], sag_el[1])
	_kemik_ciz(_sol_ust, _omuz_sol_yerel, sol_el[0])
	_kemik_ciz(_sol_on, sol_el[0], sol_el[1])

	_el_yerlestir(_sag_el, sag_el[1], yon_v)
	_el_yerlestir(_sol_el, sol_el[1], yon_v)


# --- Iki kemik IK: dirsek yerini bul (hepsi yerel uzayda) ---
func _ik_coz(omuz: Vector3, hedef: Vector3, dir: Vector3) -> Array:
	var fark := hedef - omuz
	var d := fark.length()
	var en_uzun := UST_KOL + ON_KOL - 0.02
	if d > en_uzun:
		fark = fark.normalized() * en_uzun
		hedef = omuz + fark
		d = en_uzun
	if d < 0.12:
		fark = dir * 0.12
		hedef = omuz + fark
		d = 0.12
	var yon_v := fark / d
	# Dirsek, koldan asagi ve disa dogru bukulur.
	var bukum := Vector3.DOWN - yon_v * yon_v.dot(Vector3.DOWN)
	var buk := Vector3.UP
	if bukum.length() < 0.01:
		buk = yon_v.cross(Vector3.RIGHT)
		if buk.length() < 0.01:
			buk = yon_v.cross(Vector3.UP)
		buk = buk.normalized()
	else:
		buk = bukum.normalized()
	var a := (UST_KOL * UST_KOL - ON_KOL * ON_KOL + d * d) / (2.0 * d)
	a = clampf(a, 0.0, d)
	var h := sqrt(maxf(UST_KOL * UST_KOL - a * a, 0.0))
	var dirsek := omuz + yon_v * a + buk * h
	return [dirsek, hedef]


# --- Bir kemiği iki nokta arasına ger ---
func _kemik_ciz(mesh: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	if mesh == null:
		return
	var fark := b - a
	var uzunluk := fark.length()
	if uzunluk < 0.001:
		return
	var y := fark / uzunluk
	var ref := Vector3.UP
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	var basis := Basis(x, y, z).scaled(Vector3(1.0, uzunluk, 1.0))
	mesh.transform = Transform3D(basis, (a + b) * 0.5)


func _el_yerlestir(mesh: MeshInstance3D, yer: Vector3, dir: Vector3) -> void:
	if mesh == null:
		return
	var basis := _yon_basis(dir)
	mesh.transform = Transform3D(basis, yer)


# ============================================================
# HER FIZIK KARESI: yay, hareket, carpisma, hasar
# ============================================================
func _physics_process(delta: float) -> void:
	_zaman += delta
	_istisna_kur()
	if _temas_bekleme > 0.0:
		_temas_bekleme = maxf(_temas_bekleme - delta, 0.0)
	if _parry_bekleme > 0.0:
		_parry_bekleme = maxf(_parry_bekleme - delta, 0.0)

	_yay_guncelle(delta)
	_bicak_tasi(delta)
	_ucu_sinirla()
	_hasar_tara(delta)

	if kol_ik:
		_kollar_guncelle(delta)


# --- Kolu tutan govde ile carpismayi kapat ---
func _istisna_kur() -> void:
	if _istisna_kuruldu or _bicak_govde == null:
		return
	if sahip != null and is_instance_valid(sahip):
		_bicak_govde.add_collision_exception_with(sahip)
		_istisna_kuruldu = true


# --- Yay-sonumleyici: uc hedefe agirlikli yaklasir ---
func _yay_guncelle(delta: float) -> void:
	# FAZ F: kılıç kınındaysa girişi yok say, kalçada dursun.
	var hedef := uc_temel
	if kinli and not dusman_tarafi:
		hedef = KIN_UC
	else:
		hedef += Vector3(yon.x * yatay, yon.y * dusey, 0.0)
	hedef.z = clampf(hedef.z, UC_Z_MIN, UC_Z_MAX)
	hedef.y = clampf(hedef.y, UC_Y_MIN, UC_Y_MAX)

	var sertlik := KILIC_AGIRLIK / (1.0 + agirlik * AGIRLIK_SINIRI)
	var fark := hedef - _uc_yerel
	var ivme := fark * sertlik - _uc_hiz * KILIC_SONUM
	_uc_hiz += ivme * delta
	_uc_yerel += _uc_hiz * delta

	# Asiri hizlanmayi engelle (savurma deli gibi olmasin).
	_uc_hiz = _uc_hiz.limit_length(14.0)


# --- Ucun ve kabzanin yerini hesapla (yerel uzay) ---
func _hilt_hesapla(uc: Vector3) -> Dictionary:
	var yon_v := (uc - omuz_noktasi).normalized()
	var el := uc - yon_v * kilic_uzunluk
	# Kabza cok geriye kacarsa kilici one al.
	if el.z > -0.28:
		var eksik := el.z + 0.28
		el.z -= eksik
		uc.z -= eksik
		yon_v = (uc - omuz_noktasi).normalized()
		el = uc - yon_v * kilic_uzunluk
	return {"el": el, "yon": yon_v, "uc": uc}


# --- Bicak govdesini move_and_collide ile hedefe tasi ---
func _bicak_tasi(_delta: float) -> void:
	if _bicak_govde == null:
		return
	var veri := _hilt_hesapla(_uc_yerel)
	var el: Vector3 = veri["el"]
	var yon_v: Vector3 = veri["yon"]
	var hedef_global := to_global(el)

	var fark := hedef_global - _bicak_govde.global_position
	var adim := fark.limit_length(BICAK_ADIM)
	if adim.length() > 0.0005:
		var sonuc: KinematicCollision3D = _bicak_govde.move_and_collide(
			adim, false, 0.01)
		if sonuc != null:
			_carpisma_isle(sonuc)

	# Bicak her zaman hareket yonune bakar. Yerel yon once dunyaya
	# cevrilir; yoksa kamera/dusman donunce bicak ters yone bakardi.
	var dunya_yon := (global_transform.basis * yon_v).normalized()
	_bicak_govde.global_transform = Transform3D(
		_yon_basis(dunya_yon), _bicak_govde.global_position)


# --- Uc duvara/govdeye girmesin: isin ile kisalt ---
func _ucu_sinirla() -> void:
	var dusman_govde: CollisionObject3D = null
	if rakip != null:
		dusman_govde = rakip
	var baslangic := global_position
	var hedef := to_global(_uc_yerel)
	var uzay := get_world_3d().direct_space_state
	var haric: Array[RID] = []
	if sahip != null:
		haric.append(sahip.get_rid())
	var sorgu := PhysicsRayQueryParameters3D.create(baslangic, hedef, 1, haric)
	var sonuc: Dictionary = uzay.intersect_ray(sorgu)
	if sonuc.is_empty():
		return
	var nokta: Vector3 = sonuc["position"]
	# Uc, duvara degmeden once dursun.
	var dir := (hedef - baslangic).normalized()
	var yeni_uc := nokta - dir * ISIN_KISALTMA
	_uc_yerel = to_local(yeni_uc)
	_uc_hiz *= 0.4


# --- Fiziksel carpisma: kilic-kilic ya da govde ---
func _carpisma_isle(sonuc: KinematicCollision3D) -> void:
	var govde := sonuc.get_collider()
	if govde == null:
		return
	if not govde.has_meta("kilic_sahibi"):
		return
	var karsi = govde.get_meta("kilic_sahibi")
	if karsi == null or karsi == self:
		return
	if _temas_bekleme > 0.0:
		return
	_temas_bekleme = TEMAS_BEKLEME
	var nokta := sonuc.get_position()
		# Iki kilic da geri teper.
	geri_tepme()
	if karsi.has_method("geri_tepme"):
		karsi.call("geri_tepme")
	if sahip != null and sahip.has_method("dayaniklilik_harca"):
		sahip.call("dayaniklilik_harca", BLOK_MALIYETI)
	temas.emit(nokta, "carpisma")


# ============================================================
# HASAR TARAMASI
# ============================================================
func _noktalari_al() -> Array[Vector3]:
	var dir := _bicak_govde.global_transform.basis.y.normalized()
	var taban := _bicak_govde.global_position
	return [
		taban + dir * 0.22,
		taban + dir * 0.55,
		taban + dir * 0.92,
	]


func _hasar_tara(delta: float) -> void:
	if _bicak_govde == null:
		return
	# FAZ F: kılıç kınındayken hasar vermez.
	if kinli:
		_savurma_hizi = 0.0
		_noktalar = _noktalari_al()
		return
	var simdi := _noktalari_al()
	var hiz := 0.0
	if _noktalar.size() == 3:
		hiz = simdi[2].distance_to(_noktalar[2]) / maxf(delta, 0.001)
	_savurma_hizi = lerpf(_savurma_hizi, hiz, 0.55)

	# Savurma bitti: ayni hedefe yeniden hasar verilebilir.
	if _savurma_hizi < HIZ_ESIK * 0.6:
		_vurulanlar.clear()

	if _savurma_hizi >= HIZ_ESIK:
		_hasar_uygula(simdi)
		_dayaniklilik_harca_hiz(_savurma_hizi, delta)

	_noktalar = simdi


func _hasar_uygula(simdi: Array[Vector3]) -> void:
	var uzay := get_world_3d().direct_space_state
	var kure := SphereShape3D.new()
	kure.radius = VURUS_YARICAP
	var sorgu := PhysicsShapeQueryParameters3D.new()
	sorgu.shape = kure
	sorgu.collision_mask = 1
	sorgu.collide_with_areas = false
	var haric: Array[RID] = []
	if sahip != null:
		haric.append(sahip.get_rid())
	sorgu.exclude = haric

	var faktor := clampf(
		(_savurma_hizi - HIZ_ESIK) / (HIZ_TAM - HIZ_ESIK), 0.0, 1.0) \
		* HASAR_HIZ_CARPAN
	if faktor <= 0.02:
		return
	var hasar := HASAR_TABAN * faktor * hasar_carpani

	for i in simdi.size():
		var onceki: Vector3 = _noktalar[i] if i < _noktalar.size() else simdi[i]
		var mesafe := onceki.distance_to(simdi[i])
		var adim := maxf(1.0, ceilf(mesafe / TARAMA_ADIMI))
		for j in int(adim) + 1:
			var nokta := onceki.lerp(simdi[i], float(j) / adim)
			sorgu.transform = Transform3D(Basis(), nokta)
			var sonuclar := uzay.intersect_shape(sorgu, 6)
			for sonuc in sonuclar:
				_hedefe_vur(sonuc.get("collider"), hasar, nokta)


func _hedefe_vur(govde: Object, hasar: float, nokta: Vector3) -> void:
	if govde == null or govde == sahip:
		return
	if _vurulanlar.has(govde):
		return

	# Dusman kilici yalnizca oyuncuyu hedef alir.
	if dusman_tarafi:
		if rakip == null or govde != rakip:
			return
		if not rakip.has_method("saldiri_geldi"):
			return
		_vurulanlar.append(govde)
		var cevap := str(rakip.call("saldiri_geldi", hasar, sahip.global_position))
		if cevap == "parry" or cevap == "blok":
			if sahip.has_method("savunuldu"):
				sahip.call("savunuldu", cevap)
		isabet.emit(nokta, hasar >= HASAR_TABAN)
		return

	# Oyuncu kilici: hasar_al olan her govde (dusman gövdesi).
	if not govde.has_method("hasar_al"):
		return
	_vurulanlar.append(govde)
	govde.call("hasar_al", hasar, sahip.global_position, nokta)
	isabet.emit(nokta, hasar >= HASAR_TABAN * 1.1)


# --- Hizli savurma dayaniklilik harcar ---
func _dayaniklilik_harca_hiz(hiz: float, delta: float) -> void:
	if sahip == null or not sahip.has_method("dayaniklilik_harca"):
		return
	var oran := clampf(hiz / HIZ_TAM, 0.0, 1.0)
	sahip.call("dayaniklilik_harca", DAYANIKLILIK_HARCAMA * delta * oran)
	# Yorgunsa kilic agirlasir.
	if sahip.has_method("dayaniklilik_orani"):
		var kalan := float(sahip.call("dayaniklilik_orani"))
		agirlik = clampf(1.0 - kalan * 1.6 + ek_agirlik, 0.0, 1.0)


# ============================================================
# SAVUNMA: blok ve parry
# ============================================================
# Gelen vurus yolunu kesiyor muyuz?
func savunma_karari(kaynak: Vector3) -> String:
	if sahip == null or _bicak_govde == null:
		return "yok"
	var gogus := sahip.global_position + Vector3(0.0, 1.3, 0.0)
	var fark := kaynak - sahip.global_position
	fark.y = 0.0
	if fark.length() < 0.01:
		return "yok"
	fark = fark.normalized()
	var ucf := uc_konumu() - gogus
	var ileri := ucf.dot(fark)
	var yan := (ucf - fark * ileri).length()
	# Kilic gercekten vurus yolunun uzerinde mi? (sag alttaki hazir
	# durus kendiliginden blok yapmaz; kilici kaldirmak gerekir.)
	if ileri < 0.12 or ileri > 1.55 or yan > 0.55:
		return "yok"

	var dir := _bicak_govde.global_transform.basis.y.normalized()
	if _parry_bekleme <= 0.0 and _savurma_hizi >= PARRY_HIZ \
			and dir.dot(fark) > 0.15:
		_parry_bekleme = 0.4
		return "parry"
	return "blok"


func blokta_mi() -> bool:
	if sahip == null:
		return false
	var gogus := sahip.global_position + Vector3(0.0, 1.3, 0.0)
	var ucf := uc_konumu() - gogus
	if ucf.length() > 1.5:
		return false
	# Uc, govdenin onunde mi?
	var ileri := -sahip.global_transform.basis.z
	return ucf.normalized().dot(ileri) > -0.2


# --- Kilic-kilic temasinda geri tep ---
func geri_tepme() -> void:
	if _bicak_govde == null:
		return
	var dir := _bicak_govde.global_transform.basis.y.normalized()
	_uc_hiz -= dir * 2.2
	_temas_bekleme = maxf(_temas_bekleme, 0.12)


# ============================================================
# DISARIYA BILGI
# ============================================================
func uc_konumu() -> Vector3:
	if _bicak_govde == null:
		return global_position
	var dir := _bicak_govde.global_transform.basis.y.normalized()
	return _bicak_govde.global_position + dir * kilic_uzunluk


func el_konumu() -> Vector3:
	if _bicak_govde == null:
		return global_position
	return _bicak_govde.global_position


func bicak_yonu() -> Vector3:
	if _bicak_govde == null:
		return Vector3.FORWARD
	return _bicak_govde.global_transform.basis.y.normalized()


# --- FAZ F: kılıcı kınına koy ---
func kilici_kinla() -> void:
	if dusman_tarafi:
		return
	kinli = true
	yon = Vector2.ZERO
	_vurulanlar.clear()
	_savurma_hizi = 0.0


# --- FAZ F: kılıcı kınından çek ---
func kilici_cek() -> void:
	kinli = false


# --- FAZ F: kılıç kınında mı? ---
func kinli_mi() -> bool:
	return kinli


func savurma_hizi() -> float:
	return _savurma_hizi


# ============================================================
# KUCUK PARCA YARDIMCILARI
# ============================================================
func _yon_basis(yon_v: Vector3) -> Basis:
	var y := yon_v.normalized()
	if y.length() < 0.001:
		y = Vector3.UP
	var ref := Vector3.UP
	if absf(y.dot(ref)) > 0.95:
		ref = Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


func _malzeme(renk: Color, metalik: float, puruzluluk: float) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.metallic = metalik
	malzeme.roughness = puruzluluk
	return malzeme


func _kutu(ebeveyn: Node3D, boyut: Vector3, konum: Vector3,
		malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = boyut
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca


func _silindir(ebeveyn: Node3D, ust: float, alt: float, boy: float,
		konum: Vector3, malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = ust
	mesh.bottom_radius = alt
	mesh.height = boy
	mesh.radial_segments = 12
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca


func _kure(ebeveyn: Node3D, yaricap: float, konum: Vector3,
		malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = yaricap
	mesh.height = yaricap * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca
