extends CharacterBody3D
# ============================================================
# 4. ADIM: Basit düşman.
#   - Oyuncuya doğru yürür
#   - Yakına gelince vurur (oyuncunun canını azaltır)
#   - Vuruş alınca kırmızı/beyaz parlar ve geri iter
#   - Canı bitince yan yatar ve kaybolur
#   - Başının üstünde can barı vardır (kameraya döner)
# ============================================================

# --- Ayarlar: bu sayıları değiştirebilirsin ---
const MAKS_CAN := 100.0
const HIZ := 2.2                # Yürüme hızı (metre/saniye)
const YERCEKIMI := 9.8
const VURUS_MENZILI := 1.7      # Bu mesafeye girince vurur (metre)
const VURUS_HASARI := 12.0
const GORUS_MENZILI := 11.0     # Oyuncu bundan uzaksa düşman yerinde bekler (metre)
const DUSEY_MENZIL := 2.2       # Kat farkı bundan fazlaysa bekle (kule için)
const KENAR_BAKIS := 0.95       # Önüne bu kadar ileride zemin arar (metre)
const KENAR_DERINLIK := 1.5     # Zemini bu kadar aşağıda arar (metre)
const KENAR_ADIM := 0.45        # Öndeki zemin bundan fazla alçaksa adım atmaz
const VURUS_BEKLEME := 1.3      # İki vuruş arası süre (saniye)
const ITME_GUCU := 4.5          # Vuruş alınca geri itilme
const ITME_SONUM := 8.0         # İtmenin sönme hızı
const PARLAMA_SURESI := 0.12    # Vuruşta parlamanın süresi (saniye)
const OLU_SURESI := 1.5         # Öldükten sonra kaybolma süresi (saniye)

# --- main.gd bu referansları doldurur ---
var hedef: CharacterBody3D = null    # Oyuncu
var kamera: Camera3D = null          # Can barını kameraya döndürmek için

var can := MAKS_CAN

var _bekleme := 0.0
var _itme := Vector3.ZERO
var _parlama := 0.0
var _olu := false
var _olu_sayac := 0.0

var _mesh: MeshInstance3D
var _malzeme: StandardMaterial3D
var _temel_rengi := Color(0.35, 0.3, 0.6)   # mor gövde
var _bari: Node3D
var _bar_dolgu: MeshInstance3D


func _ready() -> void:
	# 1) Fizik kapsülü. Orijin ayak hizasında.
	var sekil := CapsuleShape3D.new()
	sekil.radius = 0.4
	sekil.height = 1.7
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, 0.85, 0.0)
	add_child(carpisma)

	# 2) Görsel kapsül
	var kapsul := CapsuleMesh.new()
	kapsul.radius = 0.4
	kapsul.height = 1.7
	_mesh = MeshInstance3D.new()
	_mesh.name = "DusmanMesh"
	_mesh.mesh = kapsul
	_mesh.position = Vector3(0.0, 0.85, 0.0)
	_malzeme = StandardMaterial3D.new()
	_malzeme.albedo_color = _temel_rengi
	_mesh.material_override = _malzeme
	add_child(_mesh)

	# 3) Sarı göz: ön tarafı gösterir (-Z ön)
	var goz_mesh := BoxMesh.new()
	goz_mesh.size = Vector3(0.22, 0.1, 0.1)
	var goz := MeshInstance3D.new()
	goz.mesh = goz_mesh
	goz.position = Vector3(0.0, 1.25, -0.36)
	var goz_malzeme := StandardMaterial3D.new()
	goz_malzeme.albedo_color = Color(1.0, 0.9, 0.2)
	goz.material_override = goz_malzeme
	_mesh.add_child(goz)

	# 4) Baş üstü can barı
	_bari_olustur()


# --- Baş üstü can barı: iki ince kutu ---
func _bari_olustur() -> void:
	_bari = Node3D.new()
	_bari.name = "CanBari"
	_bari.position = Vector3(0.0, 2.2, 0.0)
	add_child(_bari)

	# Arka plan (koyu)
	var arka_mesh := BoxMesh.new()
	arka_mesh.size = Vector3(0.9, 0.14, 0.02)
	var arka := MeshInstance3D.new()
	arka.mesh = arka_mesh
	arka.material_override = _isiksiz_malzeme(Color(0.05, 0.05, 0.05))
	_bari.add_child(arka)

	# Dolgu (kırmızı). Genişliği can oranına göre değişir.
	var dolgu_mesh := BoxMesh.new()
	dolgu_mesh.size = Vector3(0.86, 0.08, 0.03)
	_bar_dolgu = MeshInstance3D.new()
	_bar_dolgu.mesh = dolgu_mesh
	_bar_dolgu.position = Vector3(0.0, 0.0, 0.02)
	_bar_dolgu.material_override = _isiksiz_malzeme(Color(0.9, 0.15, 0.15))
	_bari.add_child(_bar_dolgu)


# --- Işıktan etkilenmeyen parlak malzeme ---
func _isiksiz_malzeme(renk: Color) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return malzeme


func _physics_process(delta: float) -> void:
	# 1) Ölmüşse: yavaşça yere gömül ve kaybol
	if _olu:
		_olu_sayac -= delta
		position.y -= delta * 0.6
		if _olu_sayac <= 0.0:
			queue_free()
		return

	# 2) Yerçekimi
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= YERCEKIMI * delta

	# 3) Parlama ve bekleme sayaçları
	_parlama_guncelle(delta)
	if _bekleme > 0.0:
		_bekleme = maxf(_bekleme - delta, 0.0)

	# 4) Oyuncuya doğru yürü ya da vur
	if hedef != null:
		var fark := hedef.global_position - global_position
		# Kat farkı (kule): oyuncu başka kattaysa bekle.
		var dusey := absf(fark.y)
		fark.y = 0.0
		var mesafe := fark.length()
		var yon := fark.normalized() if mesafe > 0.01 else Vector3.ZERO

		if mesafe > GORUS_MENZILI or dusey > DUSEY_MENZIL:
			# Uzakta: yerinde bekle (kule bekçisi kattan düşmesin).
			velocity.x = 0.0
			velocity.z = 0.0
		elif mesafe > VURUS_MENZILI:
			if _zemin_var(yon):
				velocity.x = yon.x * HIZ
				velocity.z = yon.z * HIZ
			else:
				# Önü boşluk: uçurumun kenarında dur (kattan düşmesin).
				velocity.x = 0.0
				velocity.z = 0.0
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			if _bekleme <= 0.0:
				_bekleme = VURUS_BEKLEME
				hedef.hasar_al(VURUS_HASARI, global_position)

		# Gövde oyuncuya dönsün (sadece görsel)
		if yon.length() > 0.01:
			_mesh.rotation.y = atan2(-yon.x, -yon.z)

	# 5) Geri itme ekle ve söndür
	velocity.x += _itme.x
	velocity.z += _itme.z
	_itme = _itme.move_toward(Vector3.ZERO, ITME_SONUM * delta)

	move_and_slide()

	# 6) Can barı kameraya dönsün (dik kalsın)
	if kamera != null and _bari != null:
		var bakis := Vector3(kamera.global_position.x, _bari.global_position.y, kamera.global_position.z)
		if bakis.distance_to(_bari.global_position) > 0.1:
			_bari.look_at(bakis, Vector3.UP)


# --- Önünde yürünecek zemin var mı? ---
# Ayak hizasından bir adım ileriye, aşağıya doğru ışın gönderir.
# Işın zemine değerse önü doludur. Boşluğa düşerse önü uçurumdur.
func _zemin_var(yon: Vector3) -> bool:
	if yon.length() < 0.01:
		return false
	var uzay := get_world_3d().direct_space_state
	var baslangic := global_position + yon.normalized() * KENAR_BAKIS + Vector3(0.0, 0.5, 0.0)
	var bitis := baslangic + Vector3(0.0, -KENAR_DERINLIK, 0.0)
	# Kendini ve oyuncuyu ışından çıkar.
	var haric: Array[RID] = [get_rid()]
	if hedef != null:
		haric.append(hedef.get_rid())
	var sorgu := PhysicsRayQueryParameters3D.create(baslangic, bitis, 1, haric)
	var sonuc: Dictionary = uzay.intersect_ray(sorgu)
	if sonuc.is_empty():
		return false
	# Zemin çok aşağıdaysa (uçurum ya da bir kat aşağı) dur.
	var zemin_y: float = sonuc["position"].y
	return zemin_y >= global_position.y - KENAR_ADIM


# --- Vuruş alınca çağrılır (kılıç bu fonksiyonu bulur) ---
func hasar_al(miktar: float, kaynak_konum: Vector3) -> void:
	if _olu:
		return

	can = maxf(can - miktar, 0.0)
	_parlama = PARLAMA_SURESI

	# Oyuncudan uzağa it
	var yon := global_position - kaynak_konum
	yon.y = 0.0
	if yon.length() < 0.01:
		yon = Vector3.BACK
	_itme = yon.normalized() * ITME_GUCU

	_bar_guncelle()

	if can <= 0.0:
		_ol()


# --- Can barının dolgusunu can oranına göre kısalt ---
func _bar_guncelle() -> void:
	if _bar_dolgu == null:
		return
	var oran := can / MAKS_CAN
	_bar_dolgu.scale.x = maxf(oran, 0.001)
	# Sol kenar sabit kalsın diye dolguyu sola kaydır
	_bar_dolgu.position.x = -0.43 * (1.0 - oran)


# --- Vuruşta kısa süre beyaz parla ---
func _parlama_guncelle(delta: float) -> void:
	if _parlama <= 0.0:
		return
	_parlama = maxf(_parlama - delta, 0.0)
	if _parlama > 0.0:
		_malzeme.albedo_color = Color(1.0, 1.0, 1.0)
	else:
		_malzeme.albedo_color = _temel_rengi


# --- Ölüm ---
func _ol() -> void:
	_olu = true
	_olu_sayac = OLU_SURESI
	_itme = Vector3.ZERO
	velocity = Vector3.ZERO
	_malzeme.albedo_color = _temel_rengi
	_mesh.rotation.z = deg_to_rad(80.0)   # yan yat
	if _bari != null:
		_bari.visible = false
	# Artık çarpışmasın
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
