extends Node3D
# ============================================================
# 4. ADIM: Kılıç ve vuruş.
# Bu düğüm oyuncunun ÇOCUĞUDUR (GovdeMesh'in değil).
# Böylece eğilince kılıç ezilmez.
#   - Her karede GovdeMesh'in dönüşünü kopyalar (önü hep aynı kalır)
#   - saldir() çağrılınca kılıç aşağı doğru savrulur
#   - Savurmanın ortasında bir kez vuruş kontrolü yapar
#   - Vuruş: oyuncunun önünde bir küre içindeki düşmanlara hasar verir
# ============================================================

# --- Vuruş ayarları: bu sayıları değiştirebilirsin ---
const HASAR := 25.0             # Bir vuruşun hasarı
const MENZIL := 1.3             # Vuruş noktası önden ne kadar uzakta (metre)
const YARICAP := 1.1            # Vuruş küresinin yarıçapı (metre)
const VURUS_SURESI := 0.35      # Bir savurmanın toplam süresi (saniye)
const VURUS_ANI := 0.30         # Savurmanın kaçıncı oranında hasar verilir
const BEKLEME_SURESI := 0.15    # Savurma bitince ek bekleme (saniye)

# --- main.gd bu referansları doldurur ---
var oyuncu: CharacterBody3D = null
var govde_mesh: Node3D = null

var _mentese: Node3D            # Kılıcın döndüğü kol
var _vurus_zamani := -1.0       # -1 = savurmuyor
var _bekleme := 0.0             # Yeni vuruş için bekleme
var _vurdu := false             # Bu savurmada hasar verildi mi


func _ready() -> void:
	_mentese = Node3D.new()
	_mentese.name = "KilicMentesesi"
	_mentese.position = Vector3(0.45, 1.05, 0.0)   # sağ el hizası
	_mentese.rotation_degrees = Vector3(-15.0, 0.0, 0.0)
	add_child(_mentese)

	# 1) Sap (kahverengi)
	_parca_ekle(Vector3(0.07, 0.24, 0.07), Vector3(0.0, 0.0, 0.0), Color(0.35, 0.2, 0.1))
	# 2) Koruma (altın sarısı)
	_parca_ekle(Vector3(0.32, 0.06, 0.09), Vector3(0.0, 0.14, 0.0), Color(0.9, 0.75, 0.2))
	# 3) Keskin ağız (açık gri)
	_parca_ekle(Vector3(0.07, 0.85, 0.07), Vector3(0.0, 0.6, 0.0), Color(0.8, 0.82, 0.85))


# --- Kılıcın bir parçasını üretir ---
func _parca_ekle(boyut: Vector3, konum: Vector3, renk: Color) -> void:
	var kutu := BoxMesh.new()
	kutu.size = boyut
	var parca := MeshInstance3D.new()
	parca.mesh = kutu
	parca.position = konum
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	parca.material_override = malzeme
	_mentese.add_child(parca)


# --- Düğme bu fonksiyonu çağırır ---
func saldir() -> void:
	if _bekleme > 0.0 or _vurus_zamani >= 0.0:
		return
	_vurus_zamani = 0.0
	_vurdu = false
	_bekleme = VURUS_SURESI + BEKLEME_SURESI


func _process(delta: float) -> void:
	# 1) Kılıç, gövdenin baktığı yöne dönsün.
	if govde_mesh != null:
		rotation.y = govde_mesh.rotation.y

	# 2) Bekleme sayacı
	if _bekleme > 0.0:
		_bekleme = maxf(_bekleme - delta, 0.0)

	# 3) Savurma animasyonu
	if _vurus_zamani < 0.0:
		return
	_vurus_zamani += delta
	var oran := _vurus_zamani / VURUS_SURESI

	if oran >= 1.0:
		# Savurma bitti: kılıç başlangıç açısına döner
		_vurus_zamani = -1.0
		_mentese.rotation_degrees = Vector3(-15.0, 0.0, 0.0)
		return

	# İlk %45'te hızlıca aşağı iner, sonra yavaşça geri kalkar.
	var aci := -15.0
	if oran < 0.45:
		aci = lerpf(-15.0, 85.0, oran / 0.45)
	else:
		aci = lerpf(85.0, -15.0, (oran - 0.45) / 0.55)
	_mentese.rotation_degrees = Vector3(aci, 0.0, 0.0)

	# 4) Savurmanın ortasında bir kez hasar ver
	if not _vurdu and oran >= VURUS_ANI:
		_vurdu = true
		_vur()


# --- Öndeki küre içindeki düşmanlara hasar ver ---
func _vur() -> void:
	if oyuncu == null:
		return

	# Kılıcın baktığı yön (kılıç düğümünün dönüşü)
	var yaw := rotation.y
	var ileri := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var nokta := oyuncu.global_position + Vector3(0.0, 1.0, 0.0) + ileri * MENZIL

	# Fizik dünyasında bu noktada bir küre ara
	var uzay := oyuncu.get_world_3d().direct_space_state
	var kure := SphereShape3D.new()
	kure.radius = YARICAP
	var sorgu := PhysicsShapeQueryParameters3D.new()
	sorgu.shape = kure
	sorgu.transform = Transform3D(Basis(), nokta)
	sorgu.collide_with_bodies = true
	sorgu.collide_with_areas = false

	var sonuclar := uzay.intersect_shape(sorgu, 8)
	for sonuc in sonuclar:
		var govde = sonuc.get("collider")
		if govde == null or govde == oyuncu:
			continue
		# Sadece hasar_al fonksiyonu olan nesneler (düşmanlar) hasar alır.
		if govde.has_method("hasar_al"):
			govde.hasar_al(HASAR, oyuncu.global_position)
