extends CharacterBody3D
# ============================================================
# 2. ADIM: Oyuncu hareketi.
# Bu script "Oyuncu" düğümüne main.gd içinde takılır.
#   - Joystick yönüne göre yürür
#   - Yön, KAMERANIN BAKTIĞI tarafa göre hesaplanır
#   - Sadece GovdeMesh hareket yönüne döner; kamera dönmez
# ============================================================

const YURUME_HIZI := 3.2           # metre / saniye
const DONUS_HIZI := 12.0           # gövde görselinin dönme hızı
const YERCEKIMI := 9.8             # aşağı çekim
const OLU_BOLGE := 0.15            # joystick merkezindeki ölü bölge

# main.gd bu üç referansı doldurur
var joystick = null                # yon özelliği olan düğüm
var kamera_mentesesi: Node3D = null
var govde_mesh: Node3D = null


func _physics_process(delta: float) -> void:
	# 1) Yerçekimi: havadaysa aşağı düş
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= YERCEKIMI * delta

	# 2) Joystick girişini oku
	var giris := Vector2.ZERO
	if joystick != null:
		giris = joystick.yon
	if giris.length() < OLU_BOLGE:
		giris = Vector2.ZERO       # merkezdeyken titremeyi yok say
	else:
		giris = giris.limit_length(1.0)

	# 3) Kameranın baktığı yöne göre dünya yönünü bul
	var yaw := 0.0
	if kamera_mentesesi != null:
		yaw = kamera_mentesesi.rotation.y
	var ileri := Vector3(-sin(yaw), 0.0, -cos(yaw))   # kameranın önü
	var sag := Vector3(cos(yaw), 0.0, -sin(yaw))      # kameranın sağı
	var yon3 := (ileri * giris.y + sag * giris.x).normalized()

	# 4) Hızı yaz ve hareket ettir
	velocity.x = yon3.x * YURUME_HIZI * giris.length()
	velocity.z = yon3.z * YURUME_HIZI * giris.length()
	move_and_slide()

	# 5) SADECE görsel gövde yürüyüş yönüne dönsün.
	#    Kamera KameraMentesesi'nin altında olduğu için ondan etkilenmez.
	if yon3.length() > 0.01 and govde_mesh != null:
		var hedef_aci := atan2(-yon3.x, -yon3.z)   # -Z ön kabulüne göre açı
		govde_mesh.rotation.y = lerp_angle(
			govde_mesh.rotation.y,
			hedef_aci,
			clampf(DONUS_HIZI * delta, 0.0, 1.0)
		)
