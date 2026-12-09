extends Node3D
# ============================================================
# 1. ADIM: Zemin, ışık, kamera ve oyuncu kodla oluşturulur.
# Bütün nesneler _ready() içinde kodla üretilir.
# Editörde elle bir şey kurmana gerek yok.
# ============================================================

# --- Ayarlar: bu sayıları istediğin zaman değiştirebilirsin ---
const ZEMIN_BOYU := 60.0        # Zeminin bir kenarının uzunluğu (metre)
const OYUNCU_BOYU := 1.8        # Oyuncu kapsülünün toplam boyu (metre)
const OYUNCU_YARICAP := 0.4     # Oyuncu kapsülünün yarıçapı (metre)

# Kameranın oyuncuya göre konumu (oyuncunun içindeki yerel koordinat)
const KAMERA_KONUM := Vector3(0.0, 0.6, 3.5)   # arkada ve yukarıda
const KAMERA_EGIM := -12.0                     # kaç derece aşağı baksın

var oyuncu: CharacterBody3D     # Oyuncu gövdesi (2. adımda burada hareket edeceğiz)


func _ready() -> void:
	_ortam_olustur()              # Gökyüzü + ortam ışığı
	_zemin_olustur()              # Yürünebilir zemin
	_isik_olustur()               # Güneş (yönlü ışık)
	oyuncu = _oyuncu_olustur()    # Kapsül oyuncu
	_kamera_olustur(oyuncu)       # Oyuncuya bağlı kamera menteşesi
	_isaret_kutulari_olustur()    # Yönü görmek için 3 renkli kutu
	print("1. Adım hazır")


# --- Yardımcı: tek renkli, basit bir malzeme üretir ---
func _renkli_malzeme(renk: Color) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	return malzeme


# --- Gökyüzü ve ortam ışığı (sahne siyah olmasın diye) ---
func _ortam_olustur() -> void:
	var ortam := Environment.new()
	ortam.background_mode = Environment.BG_SKY          # Arka plan = gökyüzü
	var gokyuzu := Sky.new()
	gokyuzu.sky_material = ProceduralSkyMaterial.new()   # Hazır gökyüzü malzemesi
	ortam.sky = gokyuzu
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ortam.ambient_light_energy = 0.6                     # Gölgeler tamamen karanlık olmasın

	var dunya := WorldEnvironment.new()
	dunya.name = "Ortam"
	dunya.environment = ortam
	add_child(dunya)


# --- Zemin: görünen kutu + fizik gövdesi ---
func _zemin_olustur() -> void:
	var zemin := StaticBody3D.new()    # Hareket etmeyen fizik gövdesi
	zemin.name = "Zemin"

	# Fizik şekli. Merkez y = -0.5 olduğu için üst yüzey tam y = 0 olur.
	var sekil := BoxShape3D.new()
	sekil.size = Vector3(ZEMIN_BOYU, 1.0, ZEMIN_BOYU)
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, -0.5, 0.0)
	zemin.add_child(carpisma)

	# Görsel kutu (fizik şekliyle aynı boyutta)
	var kutu_mesh := BoxMesh.new()
	kutu_mesh.size = sekil.size
	var yuzey := MeshInstance3D.new()
	yuzey.mesh = kutu_mesh
	yuzey.position = Vector3(0.0, -0.5, 0.0)
	yuzey.material_override = _renkli_malzeme(Color(0.35, 0.5, 0.3))   # yeşil çim
	zemin.add_child(yuzey)

	add_child(zemin)


# --- Güneş ışığı ---
func _isik_olustur() -> void:
	var gunes := DirectionalLight3D.new()
	gunes.name = "Gunes"
	gunes.rotation_degrees = Vector3(-50.0, -35.0, 0.0)   # Eğik güneş açısı
	gunes.light_energy = 1.2
	gunes.shadow_enabled = true                           # Gölgeler açık
	add_child(gunes)


# --- Oyuncu: CharacterBody3D + kapsül çarpışma + kapsül görsel ---
func _oyuncu_olustur() -> CharacterBody3D:
	var govde := CharacterBody3D.new()
	govde.name = "Oyuncu"
	# Orijin ayak hizasında. Ayaklar yerde olsun diye y = 0.1.
	govde.position = Vector3(0.0, 0.1, 0.0)

	# 1) Fizik şekli (kapsül). Merkezi yarım boy yukarıda.
	var sekil := CapsuleShape3D.new()
	sekil.radius = OYUNCU_YARICAP
	sekil.height = OYUNCU_BOYU
	var carpisma := CollisionShape3D.new()
	carpisma.name = "Carpisma"
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, OYUNCU_BOYU * 0.5, 0.0)
	govde.add_child(carpisma)

	# 2) Görsel kapsül. 2. adımda yürüyüş yönüne SADECE bu düğüm dönecek.
	var kapsul_mesh := CapsuleMesh.new()
	kapsul_mesh.radius = OYUNCU_YARICAP
	kapsul_mesh.height = OYUNCU_BOYU
	var govde_mesh := MeshInstance3D.new()
	govde_mesh.name = "GovdeMesh"
	govde_mesh.mesh = kapsul_mesh
	govde_mesh.position = Vector3(0.0, OYUNCU_BOYU * 0.5, 0.0)
	govde_mesh.material_override = _renkli_malzeme(Color(0.75, 0.2, 0.2))   # kırmızı
	govde.add_child(govde_mesh)

	# 3) Sarı "burun": ön tarafı gösterir. GovdeMesh'in ÇOCUĞU.
	#    GovdeMesh dönünce burun da onunla döner.
	var burun_mesh := BoxMesh.new()
	burun_mesh.size = Vector3(0.15, 0.15, 0.35)
	var burun := MeshInstance3D.new()
	burun.name = "Burun"
	burun.mesh = burun_mesh
	burun.position = Vector3(0.0, 0.55, -0.42)     # -Z = ön
	burun.material_override = _renkli_malzeme(Color(1.0, 0.9, 0.2))         # sarı
	govde_mesh.add_child(burun)

	add_child(govde)
	return govde


# --- Kamera: oyuncunun içindeki "menteşe" düğümüne bağlı ---
func _kamera_olustur(hedef: Node3D) -> void:
	# 2. adımda bu menteşeyi sağdan kaydırma ile döndüreceğiz.
	var mentese := Node3D.new()
	mentese.name = "KameraMentesesi"
	mentese.position = Vector3(0.0, 1.5, 0.0)      # omuz hizası
	hedef.add_child(mentese)

	var kamera := Camera3D.new()
	kamera.name = "Kamera"
	kamera.position = KAMERA_KONUM                  # oyuncunun arkasında ve yukarısında
	kamera.rotation_degrees = Vector3(KAMERA_EGIM, 0.0, 0.0)   # hafif aşağı bak
	kamera.fov = 70.0
	kamera.current = true                           # Etkin kamera bu
	mentese.add_child(kamera)


# --- Yönü ve hareketi görebilmen için 3 renkli kutu ---
func _isaret_kutulari_olustur() -> void:
	_kutu_olustur(Vector3(4.0, 0.5, -6.0), Vector3(1.0, 1.0, 1.0), Color(0.3, 0.45, 0.9))    # küçük mavi
	_kutu_olustur(Vector3(-5.0, 1.0, -3.0), Vector3(2.0, 2.0, 2.0), Color(0.9, 0.6, 0.2))    # büyük turuncu
	_kutu_olustur(Vector3(0.0, 1.5, -12.0), Vector3(1.0, 3.0, 1.0), Color(0.6, 0.3, 0.8))    # uzun mor


# --- Tek bir kutu: fizik + görsel ---
func _kutu_olustur(konum: Vector3, boyut: Vector3, renk: Color) -> void:
	var kutu := StaticBody3D.new()
	kutu.position = konum

	var sekil := BoxShape3D.new()
	sekil.size = boyut
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	kutu.add_child(carpisma)

	var kutu_mesh := BoxMesh.new()
	kutu_mesh.size = boyut
	var yuzey := MeshInstance3D.new()
	yuzey.mesh = kutu_mesh
	yuzey.material_override = _renkli_malzeme(renk)
	kutu.add_child(yuzey)

	add_child(kutu)
