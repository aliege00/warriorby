extends CharacterBody3D
# ============================================================
# 3. ADIM: Oyuncu hareketi (yürüme, koşma, eğilme).
# Bu script "Oyuncu" düğümüne main.gd içinde takılır.
#   - Joystick yönüne göre yürür
#   - Joystick'i sonuna kadar itersen koşar
#   - Eğil düğmesi: yavaşlar, kapsül kısalır, kamera iner
#   - Sadece GovdeMesh hareket yönüne döner; kamera dönmez
# ============================================================

# --- Hızlar ---
const YURUME_HIZI := 3.2           # metre / saniye
const KOSMA_HIZI := 6.2            # joystick sona itilince
const EGIK_HIZ := 1.3              # eğikken
const KOSMA_ESIGI := 0.75          # joystick bu değeri geçerse koşar

# --- Diğer ayarlar ---
const DONUS_HIZI := 12.0           # gövde görselinin dönme hızı
const YERCEKIMI := 9.8             # aşağı çekim
const OLU_BOLGE := 0.15            # joystick merkezindeki ölü bölge

# --- Eğilme ölçüleri ---
const BOY_AYAKTA := 1.8            # ayakta toplam boy (metre)
const BOY_EGIK := 1.0              # eğikken toplam boy (metre)
const KAMERA_Y_AYAKTA := 1.5       # kameranın ayakta yüksekliği
const KAMERA_Y_EGIK := 0.9         # kameranın eğikken yüksekliği
const EGILME_HIZI := 8.0           # eğilip kalkma hızı (saniyedeki oran)

# --- main.gd bu referansları doldurur ---
var joystick = null                # yon özelliği olan düğüm
var egil_dugmesi = null            # egik özelliği olan düğüm
var kamera_mentesesi: Node3D = null
var govde_mesh: Node3D = null
var carpisma: CollisionShape3D = null

var _egik_oran := 0.0              # 0 = ayakta, 1 = tamamen eğik


func _physics_process(delta: float) -> void:
	# 1) Eğilme durumunu yumuşak bir değere çevir
	var egilmek := false
	if egil_dugmesi != null:
		egilmek = egil_dugmesi.egik
	_egik_oran = move_toward(_egik_oran, 1.0 if egilmek else 0.0, EGILME_HIZI * delta)
	_boyu_guncelle()

	# 2) Yerçekimi: havadaysa aşağı düş
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= YERCEKIMI * delta

	# 3) Joystick girişini oku
	var giris := Vector2.ZERO
	if joystick != null:
		giris = joystick.yon
	if giris.length() < OLU_BOLGE:
		giris = Vector2.ZERO       # merkezdeyken titremeyi yok say
	else:
		giris = giris.limit_length(1.0)

	# 4) Hız seç: eğik > koşma > yürüme
	var hiz := YURUME_HIZI
	if egilmek:
		hiz = EGIK_HIZ                   # eğikken koşma yok
	elif giris.length() >= KOSMA_ESIGI:
		hiz = KOSMA_HIZI

	# 5) Kameranın baktığı yöne göre dünya yönünü bul
	var yaw := 0.0
	if kamera_mentesesi != null:
		yaw = kamera_mentesesi.rotation.y
	var ileri := Vector3(-sin(yaw), 0.0, -cos(yaw))   # kameranın önü
	var sag := Vector3(cos(yaw), 0.0, -sin(yaw))      # kameranın sağı
	var yon3 := (ileri * giris.y + sag * giris.x).normalized()

	# 6) Hızı yaz ve hareket ettir
	velocity.x = yon3.x * hiz * giris.length()
	velocity.z = yon3.z * hiz * giris.length()
	move_and_slide()

	# 7) SADECE görsel gövde yürüyüş yönüne dönsün.
	#    Kamera KameraMentesesi'nin altında olduğu için ondan etkilenmez.
	if yon3.length() > 0.01 and govde_mesh != null:
		var hedef_aci := atan2(-yon3.x, -yon3.z)   # -Z ön kabulüne göre açı
		govde_mesh.rotation.y = lerp_angle(
			govde_mesh.rotation.y,
			hedef_aci,
			clampf(DONUS_HIZI * delta, 0.0, 1.0)
		)


# --- Eğilme: kapsülü, görseli ve kamerayı birlikte kısalt ---
func _boyu_guncelle() -> void:
	var boy := lerpf(BOY_AYAKTA, BOY_EGIK, _egik_oran)

	# 1) Fizik kapsülü. Merkez, boyun yarısı kadar yukarıda kalır.
	if carpisma != null and carpisma.shape is CapsuleShape3D:
		var sekil := carpisma.shape as CapsuleShape3D
		sekil.height = boy
		carpisma.position.y = boy * 0.5

	# 2) Görsel gövde: dikeyde küçülür, ayaklar yerde kalır.
	if govde_mesh != null:
		var oran := boy / BOY_AYAKTA
		govde_mesh.scale = Vector3(1.0, oran, 1.0)
		govde_mesh.position.y = BOY_AYAKTA * 0.5 * oran

	# 3) Kamera menteşesi alçalır.
	if kamera_mentesesi != null:
		kamera_mentesesi.position.y = lerpf(KAMERA_Y_AYAKTA, KAMERA_Y_EGIK, _egik_oran)
