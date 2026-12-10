extends CharacterBody3D
# ============================================================
# FAZ 3: Düşman yapay zekası ve akıcı hareket.
#
# Bu dosya düşmanın beyni, gövdesi ve animasyonudur.
# Hepsi kodla üretilir; editörde elle sahne kurulmaz.
#
# 1) İNSANSI MODEL
#    Kafa, miğfer, gövde, göğüs plakası, iki kol (omuz + dirsek),
#    iki bacak (kalça + diz), ayaklar ve elde kılıç ya da mızrak.
#    Her eklem ayrı bir düğümdür; animasyon bu düğümleri döndürür.
#
# 2) PROSEDÜREL ANİMASYON (hazır animasyon dosyası yok)
#    - Yürüme: bacaklar salınır, kollar karşı salınır, gövde hafifçe iner.
#    - Nefes: dururken gövde çok az kabarır.
#    - Duruşlar: saldırı, blok, sendeleme, yerde yatma.
#    Her kare hedef açıya yumuşakça yaklaşılır; hareket akıcı olur.
#
# 3) DURUM MAKİNESİ
#    bekleme, devriye, farketme, kovalama, yana (strafe),
#    hazirlik, vurus, toparlanma, blok, geri, sendele, yerde, olum
#
# 4) SIRAYA GİRME
#    Aynı anda en fazla 2 düşman saldırır. Diğerleri yan yan dolaşır.
#
# 5) UYUM SAĞLAMA
#    Düşman vuruş yedikçe "_uyum" artar. Uyum arttıkça blok yapma
#    olasılığı artar ve vuruş yiyince geri çekilir.
#
# 6) DÜŞMAN TİPLERİ
#    asker: dengeli, hızlı kombo
#    agir: yavaş, çok can, güçlü vuruş, çok blok
#    mizrakci: uzun menzil, saplama, üçlü kombo
# ============================================================

# --- Tipler ve ayarları. Buradaki sayıları değiştirebilirsin. ---
const TIP_ASKER := "asker"
const TIP_AGIR := "agir"
const TIP_MIZRAKCI := "mizrakci"

const TIPLER := {
	"asker": {
		"can": 100.0,
		"hiz": 2.6,          # yürüme hızı (metre/saniye)
		"ivme": 14.0,        # hızlanma/yavaşlama (akıcı hareket)
		"hasar": 12.0,
		"menzil": 1.9,       # bu mesafede vurur
		"ideal": 1.8,        # durmak istediği mesafe
		"bekleme": 1.15,     # iki saldırı arası bekleme
		"hazirlik": 0.42,    # kılıcı kaldırma süresi
		"vurus": 0.15,       # savurma süresi
		"toparlanma": 0.30,
		"kombo": 2,          # en fazla kaç vuruşluk zincir
		"kombo_sans": 0.45,  # zincire devam olasılığı
		"blok_sans": 0.30,   # blok yapma olasılığı
		"savurma": true,     # true: kılıç savurur, false: mızrak saplar
		"renk": Color(0.34, 0.28, 0.52),    # tunik (mor)
		"zirh": Color(0.55, 0.57, 0.63),    # zırh (çelik)
	},
	"agir": {
		"can": 160.0,
		"hiz": 1.9,
		"ivme": 10.0,
		"hasar": 20.0,
		"menzil": 2.0,
		"ideal": 1.7,
		"bekleme": 1.7,
		"hazirlik": 0.62,    # yavaş ama güçlü
		"vurus": 0.18,
		"toparlanma": 0.45,
		"kombo": 1,
		"kombo_sans": 0.0,
		"blok_sans": 0.55,
		"savurma": true,
		"renk": Color(0.42, 0.20, 0.18),    # koyu kızıl
		"zirh": Color(0.38, 0.34, 0.30),    # koyu demir
	},
	"mizrakci": {
		"can": 85.0,
		"hiz": 2.3,
		"ivme": 13.0,
		"hasar": 14.0,
		"menzil": 2.9,       # mızrak uzun: erken vurur
		"ideal": 2.5,
		"bekleme": 1.3,
		"hazirlik": 0.38,
		"vurus": 0.14,
		"toparlanma": 0.34,
		"kombo": 3,
		"kombo_sans": 0.60,
		"blok_sans": 0.15,
		"savurma": false,
		"renk": Color(0.24, 0.38, 0.30),    # yeşil tunik
		"zirh": Color(0.50, 0.55, 0.50),
	},
}

# --- Genel ayarlar ---
const YERCEKIMI := 9.8
const GORUS_MENZILI := 13.0       # oyuncuyu bu mesafede fark eder
const GORUS_ACISI := 0.15         # ön konisi (ileri yön ile nokta çarpımı)
const DUSEY_MENZIL := 2.2         # kat farkı fazlaysa bekle (kule)
const KENAR_BAKIS := 0.95         # önüne bu kadar ileride zemin arar
const KENAR_DERINLIK := 1.5
const KENAR_ADIM := 0.45          # zemin bundan fazla alçaksa adım atmaz
const ITME_GUCU := 4.5            # vuruş alınca geri itilme
const ITME_SONUM := 8.0
const PARLAMA_SURESI := 0.12      # vuruşta beyaz parlama
const OLU_SURESI := 3.0           # ölümden sonra kaybolma süresi
const YERE_DUSME_SURE := 1.4      # ağır vuruşta yerde kalma
const TOPAL_SURE := 5.0           # bacak vuruşundan sonra topallama
const TOPAL_HIZ_ORANI := 0.55
const AGIR_ESIK := 35.0           # bu hasar ve üstü düşürür
const KAFA_CARPAN := 1.5
const BACAK_CARPAN := 0.7

# --- Blok ve uyum sağlama ---
const BLOK_SURE := 0.7            # kalkan kaç saniye kalkık kalır
const BLOK_ARALIK := 3.5          # iki blok arası en az süre
const BLOK_HASAR_ORANI := 0.25    # blokta hasarın geçen kısmı
const UYUM_ARTIS := 0.18          # her vuruşta uyum artışı
const UYUM_SONUM := 0.045         # uyumun saniyede azalması
const UYUM_BLOK := 0.45           # uyumun bloğa katkısı

# --- Saldırı sırası ---
const SALDIRAN_SAYISI := 2        # aynı anda en fazla kaç düşman saldırır
const SENDELE_SURE := 1.6         # parry sonrası uzun açık kalma
const GERI_TEPME_SURE := 0.6      # kılıç çarpışması sonrası geri tepme

# --- main.gd bu referansları doldurur ---
var hedef: CharacterBody3D = null    # oyuncu
var kamera: Camera3D = null          # can barını kameraya döndürmek için
var efektler: Node3D = null          # FAZ 2 efektleri (kıvılcım, ses)
var tip := TIP_ASKER                 # düşman tipi (main.gd seçer)

var can := 100.0

# --- Model parçaları ---
var _koken: Node3D                    # bütün model (yön döner)
var _govde: Node3D                    # gövde (nefes, eğilme)
var _bas: Node3D
var _omuz_sag: Node3D
var _omuz_sol: Node3D
var _dirsek_sag: Node3D
var _dirsek_sol: Node3D
var _el_sag: Node3D
var _kalca_sag: Node3D
var _kalca_sol: Node3D
var _diz_sag: Node3D
var _diz_sol: Node3D
var _silahl: Node3D                   # kılıç ya da mızrak
var _kilic_alani: Area3D              # kılıç-kılıç teması
var _bari: Node3D
var _bar_dolgu: MeshInstance3D
var _goz_malzeme: StandardMaterial3D
var _parlayanlar: Array[StandardMaterial3D] = []
var _parlayan_renkler: Array[Color] = []

# --- Durum ---
var _ayar: Dictionary = TIPLER[TIP_ASKER]
var _durum := "bekleme"
var _durum_sayac := 0.0
var _dusunme_sayac := 0.0
var _bekleme := 0.0
var _uyum := 0.0                     # 0 = hiç uyum yok, 1 = tam uyum
var _blok_sayac := 0.0               # bloğun tekrar dolması için sayaç
var _karsi_hazir := false            # bloktan sonra karşı vuruş isteği
var _saldiri_hakki := false          # saldırı sırası bu düşmanda mı?
var _kombo_kalan := 0
var _vuruldu := false                # bu savurmada hasar verildi mi?
var _fark_etti := false              # oyuncuyu gördü mü?
var _yon_yan := 1.0                  # strafe yönü (+1 / -1)
var _dusmus := 0.0                   # > 0 ise yerde
var _topal := 0.0
var _itme := Vector3.ZERO
var _zaman := 0.0
var _yurume_faz := 0.0
var _parlama := 0.0
var _olu := false
var _olu_sayac := 0.0
var _ev := Vector3.ZERO              # doğduğu yer (devriye merkezi)
var _devriye_hedef := Vector3.ZERO
var _devriye_bekle := 0.0


func _ready() -> void:
	# Tip ayarlarını oku (main.gd tipi _ready'den önce yazar).
	if TIPLER.has(tip):
		_ayar = TIPLER[tip]
	else:
		tip = TIP_ASKER
		_ayar = TIPLER[TIP_ASKER]
	can = float(_ayar["can"])
	_ev = global_position
	_devriye_hedef = _ev
	add_to_group("dusmanlar")

	# 1) Fizik kapsülü. Orijin ayak hizasında.
	var sekil := CapsuleShape3D.new()
	sekil.radius = 0.4
	sekil.height = 1.7
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, 0.85, 0.0)
	add_child(carpisma)

	# 2) İnsansı model
	_model_olustur()

	# 3) Baş üstü can barı
	_bari_olustur()


# ============================================================
# MODEL: insansı düşman
# Boy 1.7 m. Orijin ayak hizasında.
# ============================================================
func _model_olustur() -> void:
	var tunik := _malzeme(Color(0.34, 0.28, 0.52), 0.0, 0.85)
	var zirh := _malzeme(Color(0.55, 0.57, 0.63), 0.6, 0.45)
	var deri := _malzeme(Color(0.24, 0.14, 0.09), 0.0, 0.8)
	var ten := _malzeme(Color(0.72, 0.56, 0.44), 0.0, 0.7)
	if _ayar.has("renk"):
		tunik.albedo_color = _ayar["renk"]
	if _ayar.has("zirh"):
		zirh.albedo_color = _ayar["zirh"]
	_parlayanlar.append(tunik)
	_parlayan_renkler.append(tunik.albedo_color)
	_parlayanlar.append(zirh)
	_parlayan_renkler.append(zirh.albedo_color)

	_koken = Node3D.new()
	_koken.name = "Koken"
	add_child(_koken)

	# --- Gövde: kalça hizasından başlar ---
	_govde = Node3D.new()
	_govde.name = "Govde"
	_govde.position = Vector3(0.0, 0.92, 0.0)
	_koken.add_child(_govde)

	# Göğüs kafesi (zırh) ve tunik eteği
	_kutu(_govde, Vector3(0.46, 0.56, 0.30), Vector3(0.0, 0.30, 0.0), zirh)
	_kutu(_govde, Vector3(0.42, 0.34, 0.06), Vector3(0.0, 0.32, -0.16), zirh)
	_kutu(_govde, Vector3(0.48, 0.24, 0.32), Vector3(0.0, 0.02, 0.0), tunik)
	# Omuz zırhı
	_kutu(_govde, Vector3(0.17, 0.13, 0.22), Vector3(0.27, 0.53, 0.0), zirh)
	_kutu(_govde, Vector3(0.17, 0.13, 0.22), Vector3(-0.27, 0.53, 0.0), zirh)

	# --- Baş ve miğfer ---
	_bas = Node3D.new()
	_bas.name = "Bas"
	_bas.position = Vector3(0.0, 0.68, 0.0)
	_govde.add_child(_bas)
	_kure(_bas, 0.145, Vector3(0.0, 0.07, 0.0), ten)
	_kutu(_bas, Vector3(0.33, 0.20, 0.33), Vector3(0.0, 0.16, 0.0), zirh)   # miğfer
	_kutu(_bas, Vector3(0.30, 0.05, 0.34), Vector3(0.0, 0.055, 0.0), zirh)  # siperlik

	# Gözler: kızgın sarı. Fark edince kırmızıya döner.
	_goz_malzeme = StandardMaterial3D.new()
	_goz_malzeme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_goz_malzeme.albedo_color = Color(1.0, 0.9, 0.2)
	for x: float in [-0.075, 0.075]:
		_kutu(_bas, Vector3(0.07, 0.045, 0.03),
			Vector3(x, 0.08, -0.145), _goz_malzeme)

	# --- Kollar: omuz -> dirsek -> el ---
	_omuz_sag = Node3D.new()
	_omuz_sag.name = "OmuzSag"
	_omuz_sag.position = Vector3(0.30, 0.50, 0.0)
	_govde.add_child(_omuz_sag)
	_kutu(_omuz_sag, Vector3(0.15, 0.32, 0.16), Vector3(0.0, -0.16, 0.0), zirh)
	_dirsek_sag = Node3D.new()
	_dirsek_sag.position = Vector3(0.0, -0.32, 0.0)
	_omuz_sag.add_child(_dirsek_sag)
	_kutu(_dirsek_sag, Vector3(0.13, 0.30, 0.14), Vector3(0.0, -0.15, 0.0), tunik)
	_el_sag = Node3D.new()
	_el_sag.name = "ElSag"
	_el_sag.position = Vector3(0.0, -0.30, 0.0)
	_dirsek_sag.add_child(_el_sag)
	_kutu(_el_sag, Vector3(0.12, 0.13, 0.13), Vector3(0.0, -0.04, 0.0), deri)

	_omuz_sol = Node3D.new()
	_omuz_sol.name = "OmuzSol"
	_omuz_sol.position = Vector3(-0.30, 0.50, 0.0)
	_govde.add_child(_omuz_sol)
	_kutu(_omuz_sol, Vector3(0.15, 0.32, 0.16), Vector3(0.0, -0.16, 0.0), zirh)
	_dirsek_sol = Node3D.new()
	_dirsek_sol.position = Vector3(0.0, -0.32, 0.0)
	_omuz_sol.add_child(_dirsek_sol)
	_kutu(_dirsek_sol, Vector3(0.13, 0.30, 0.14), Vector3(0.0, -0.15, 0.0), tunik)
	_kutu(_dirsek_sol, Vector3(0.12, 0.13, 0.13), Vector3(0.0, -0.32, 0.0), deri)

	# --- Bacaklar: kalça -> diz -> ayak ---
	_kalca_sag = Node3D.new()
	_kalca_sag.name = "KalcaSag"
	_kalca_sag.position = Vector3(0.13, 0.0, 0.0)
	_govde.add_child(_kalca_sag)
	_kutu(_kalca_sag, Vector3(0.17, 0.42, 0.19), Vector3(0.0, -0.21, 0.0), tunik)
	_diz_sag = Node3D.new()
	_diz_sag.position = Vector3(0.0, -0.42, 0.0)
	_kalca_sag.add_child(_diz_sag)
	_kutu(_diz_sag, Vector3(0.15, 0.40, 0.17), Vector3(0.0, -0.20, 0.0), zirh)
	_kutu(_diz_sag, Vector3(0.17, 0.10, 0.30), Vector3(0.0, -0.42, -0.06), deri)

	_kalca_sol = Node3D.new()
	_kalca_sol.name = "KalcaSol"
	_kalca_sol.position = Vector3(-0.13, 0.0, 0.0)
	_govde.add_child(_kalca_sol)
	_kutu(_kalca_sol, Vector3(0.17, 0.42, 0.19), Vector3(0.0, -0.21, 0.0), tunik)
	_diz_sol = Node3D.new()
	_diz_sol.position = Vector3(0.0, -0.42, 0.0)
	_kalca_sol.add_child(_diz_sol)
	_kutu(_diz_sol, Vector3(0.15, 0.40, 0.17), Vector3(0.0, -0.20, 0.0), zirh)
	_kutu(_diz_sol, Vector3(0.17, 0.10, 0.30), Vector3(0.0, -0.42, -0.06), deri)

	# --- Silah ---
	_silah_olustur(_el_sag)


# --- Kılıç ya da mızrak (elde durur) ---
# Bıçak/uç -Z yönüne bakar (modelin önü).
func _silah_olustur(ebeveyn: Node3D) -> void:
	_silahl = Node3D.new()
	_silahl.name = "Silah"
	_silahl.position = Vector3(0.0, -0.04, 0.0)
	_silahl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ebeveyn.add_child(_silahl)

	var metal := _malzeme(Color(0.62, 0.65, 0.72), 0.9, 0.25)
	var deri := _malzeme(Color(0.22, 0.14, 0.10), 0.0, 0.85)
	var tahta := _malzeme(Color(0.35, 0.24, 0.15), 0.0, 0.8)

	if bool(_ayar["savurma"]):
		# --- Kılıç: kabza, çapraz siper, bıçak, uç ---
		_silindir(_silahl, 0.028, 0.028, 0.18, Vector3(0.0, -0.06, 0.0), deri)
		_kutu(_silahl, Vector3(0.24, 0.04, 0.06), Vector3(0.0, 0.04, 0.0), metal)
		_kutu(_silahl, Vector3(0.07, 0.68, 0.022), Vector3(0.0, 0.42, 0.0), metal)
		var uc := CylinderMesh.new()
		uc.top_radius = 0.0
		uc.bottom_radius = 0.042
		uc.height = 0.18
		uc.radial_segments = 4
		var uc_mesh := MeshInstance3D.new()
		uc_mesh.mesh = uc
		uc_mesh.position = Vector3(0.0, 0.85, 0.0)
		uc_mesh.rotation_degrees.y = 45.0
		uc_mesh.material_override = metal
		_silahl.add_child(uc_mesh)
		_temas_alani(-0.09, 0.55, 0.05, 0.85)
	else:
		# --- Mızrak: uzun ahşap sap + demir uç ---
		_silindir(_silahl, 0.028, 0.032, 2.10, Vector3(0.0, 0.55, 0.0), tahta)
		_silindir(_silahl, 0.034, 0.034, 0.10, Vector3(0.0, -0.45, 0.0), metal)
		var mizrak_ucu := CylinderMesh.new()
		mizrak_ucu.top_radius = 0.0
		mizrak_ucu.bottom_radius = 0.055
		mizrak_ucu.height = 0.30
		mizrak_ucu.radial_segments = 4
		var ucu_mesh := MeshInstance3D.new()
		ucu_mesh.mesh = mizrak_ucu
		ucu_mesh.position = Vector3(0.0, 1.72, 0.0)
		ucu_mesh.material_override = metal
		_silahl.add_child(ucu_mesh)
		_temas_alani(-0.09, 1.15, 0.06, 1.9)


# --- Kılıç-kılıç teması alanı ---
# Katman 4 (değer 8) = düşman silahı, maskesi 3 (değer 4) = oyuncu kılıcı.
func _temas_alani(y: float, boy: float, yaricap: float, _uzunluk: float) -> void:
	_kilic_alani = Area3D.new()
	_kilic_alani.name = "KilicAlani"
	_kilic_alani.collision_layer = 8
	_kilic_alani.collision_mask = 4
	_kilic_alani.monitoring = true
	var sekil := CapsuleShape3D.new()
	sekil.radius = yaricap
	sekil.height = boy
	var parca := CollisionShape3D.new()
	parca.shape = sekil
	parca.position = Vector3(0.0, y + boy * 0.5, 0.0)
	_kilic_alani.add_child(parca)
	_kilic_alani.set_meta("sahip", self)
	_silahl.add_child(_kilic_alani)


# --- Baş üstü can barı ---
func _bari_olustur() -> void:
	_bari = Node3D.new()
	_bari.name = "CanBari"
	_bari.position = Vector3(0.0, 2.05, 0.0)
	add_child(_bari)

	var arka_mesh := BoxMesh.new()
	arka_mesh.size = Vector3(0.9, 0.14, 0.02)
	var arka := MeshInstance3D.new()
	arka.mesh = arka_mesh
	arka.material_override = _isiksiz_malzeme(Color(0.05, 0.05, 0.05))
	_bari.add_child(arka)

	var dolgu_mesh := BoxMesh.new()
	dolgu_mesh.size = Vector3(0.86, 0.08, 0.03)
	_bar_dolgu = MeshInstance3D.new()
	_bar_dolgu.mesh = dolgu_mesh
	_bar_dolgu.position = Vector3(0.0, 0.0, 0.02)
	_bar_dolgu.material_override = _isiksiz_malzeme(Color(0.9, 0.15, 0.15))
	_bari.add_child(_bar_dolgu)
	_bar_guncelle()


# ============================================================
# HER FİZİK KARESİ
# ============================================================
func _physics_process(delta: float) -> void:
	# 0) Ölmüşse yere yıkıl ve kaybol.
	if _olu:
		_olum_guncelle(delta)
		return

	_zaman += delta
	_parlama_guncelle(delta)
	# Uyum yavaşça azalır: düşman sakinleşir.
	_uyum = maxf(_uyum - UYUM_SONUM * delta, 0.0)
	_blok_sayac = maxf(_blok_sayac - delta, 0.0)
	_bekleme = maxf(_bekleme - delta, 0.0)
	if _topal > 0.0:
		_topal = maxf(_topal - delta, 0.0)

	# 1) Yerçekimi
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= YERCEKIMI * delta

	# 2) Yerde yatıyor (ağır vuruş)
	if _dusmus > 0.0:
		_dusmus = maxf(_dusmus - delta, 0.0)
		_hiz_uygula(delta, Vector3.ZERO)
		_koken.rotation_degrees.z = lerpf(_koken.rotation_degrees.z, 80.0,
			minf(1.0, 7.0 * delta))
		move_and_slide()
		_bar_yonlendir()
		if _dusmus <= 0.0:
			_koken.rotation_degrees.z = 0.0
			_durum = "bekleme"
		return

	# 3) Beyin: durum makinesi hedef hızı verir.
	var istek := _durum_guncelle(delta)

	# 4) Akıcı hız: hedef hıza ivmeyle yaklaş (ani durup kalkma yok).
	_hiz_uygula(delta, istek)
	move_and_slide()

	# 5) Yön, animasyon, can barı
	_donus(delta)
	_animasyon_guncelle(delta)
	_bar_yonlendir()


# --- İvmeli hız uygulama ---
func _hiz_uygula(delta: float, istek: Vector3) -> void:
	var ivme: float = float(_ayar["ivme"])
	velocity.x = move_toward(velocity.x, istek.x, ivme * delta)
	velocity.z = move_toward(velocity.z, istek.z, ivme * delta)
	# Geri itme ekle ve söndür.
	velocity.x += _itme.x
	velocity.z += _itme.z
	_itme = _itme.move_toward(Vector3.ZERO, ITME_SONUM * delta)


# ============================================================
# DURUM MAKİNESİ
# Her kare çağrılır, gitmek istediği hızı döndürür.
# ============================================================
func _durum_guncelle(delta: float) -> Vector3:
	_durum_sayac = maxf(_durum_sayac - delta, 0.0)

	match _durum:
		"farketme":
			_yuzle(delta)
			if _durum_sayac <= 0.0:
				_durum = "kovalama"
				_dusunme_sayac = 0.0
			return Vector3.ZERO

		"hazirlik":
			_yuzle(delta)
			if _durum_sayac <= 0.0:
				_durum_baslat("vurus", float(_ayar["vurus"]))
				_vuruldu = false
			return Vector3.ZERO

		"vurus":
			_yuzle(delta)
			# Çarpma savurmanın ortasında olur (kılıç görünür şekilde iner).
			if not _vuruldu and _durum_sayac <= float(_ayar["vurus"]) * 0.62:
				_vuruldu = true
				_oyuncuya_vur()
			if _durum_sayac <= 0.0:
				_durum_baslat("toparlanma", float(_ayar["toparlanma"]))
			return Vector3.ZERO

		"toparlanma":
			_yuzle(delta)
			if _durum_sayac <= 0.0:
				_toparlanma_bitti()
			return Vector3.ZERO

		"blok":
			_yuzle(delta)
			if _durum_sayac <= 0.0:
				_blok_bitti()
			return Vector3.ZERO

		"sendele":
			if _durum_sayac <= 0.0:
				_durum = "bekleme"
				_dusunme_sayac = 0.0
			return Vector3.ZERO

	return _serbest_hareket(delta)


# --- Serbest durumlar: bekleme, devriye, kovalama, yana, geri ---
func _serbest_hareket(delta: float) -> Vector3:
	if hedef == null:
		return _evine_don(delta)

	var fark := hedef.global_position - global_position
	var dusey := absf(fark.y)
	fark.y = 0.0
	var mesafe := fark.length()
	var yon := Vector3.FORWARD
	if mesafe > 0.01:
		yon = fark.normalized()

	# Başka kattaysa ya da çok uzaksa: yerine dön.
	if dusey > DUSEY_MENZIL or mesafe > GORUS_MENZILI:
		_fark_etti = false
		_goz_rengi(Color(1.0, 0.9, 0.2))
		return _evine_don(delta)

	# Oyuncuyu ilk kez fark etme: kısa bir duraklama.
	if not _fark_etti:
		if _onde_mi(yon):
			_fark_etti = true
			_goz_rengi(Color(1.0, 0.25, 0.2))
			_durum_baslat("farketme", 0.55)
			return Vector3.ZERO
		return _evine_don(delta)

	# Karar: saldır, blok yap, yan yan dolan ya da kovala.
	_dusunme_sayac -= delta
	if _dusunme_sayac <= 0.0:
		_dusunme_sayac = randf_range(0.22, 0.40)
		_karar_ver(mesafe, yon)

	match _durum:
		"yana":
			var yan := Vector3(-yon.z, 0.0, yon.x) * _yon_yan
			var hiz := _hiz() * 0.75
			var istek := yan * hiz
			# Çok yaklaşırsa biraz geri açılır.
			if mesafe < float(_ayar["ideal"]) * 0.7:
				istek -= yon * hiz * 0.6
			if not _zemin_var(istek.normalized() if istek.length() > 0.01 else yon):
				istek = Vector3.ZERO
			return istek
		"geri":
			var geri := -yon * _hiz() * 0.8
			if not _zemin_var(geri.normalized()):
				return Vector3.ZERO
			return geri
		"kovalama":
			if not _zemin_var(yon):
				return Vector3.ZERO
			return yon * _hiz()
	return Vector3.ZERO


# --- Saldırı, blok ya da dolaşma kararı ---
func _karar_ver(mesafe: float, yon: Vector3) -> void:
	var menzil: float = float(_ayar["menzil"])
	var ideal: float = float(_ayar["ideal"])

	# Blok: uyum sağladıysa kalkanı kaldırır.
	if mesafe < menzil + 0.9 and _blok_sayac <= 0.0 and randf() < _blok_sansi():
		_durum_baslat("blok", BLOK_SURE)
		_blok_sayac = BLOK_ARALIK
		return

	# Menzil dışındaysa mesafeyi kapat.
	if mesafe > menzil:
		# Tam sınırdaysa ve sıra doluysa olduğu yerde dolan.
		if mesafe <= ideal and not _saldiri_izni():
			_durum = "yana"
			_yon_yan = 1.0 if randf() < 0.5 else -1.0
			return
		_durum = "kovalama"
		return

	# Menzilde: sıra varsa saldır, yoksa saldıranları sıkıştırmadan dolan.
	if _bekleme <= 0.0 and _saldiri_izni():
		_kombo_kalan = int(_ayar["kombo"])
		_saldir_baslat()
		return
	_durum = "yana"
	_yon_yan = 1.0 if randf() < 0.5 else -1.0


# --- Saldırı sırası: aynı anda en fazla SALDIRAN_SAYISI düşman ---
func _saldiri_izni() -> bool:
	var sayi := 0
	for d in get_tree().get_nodes_in_group("dusmanlar"):
		if d == self or not is_instance_valid(d):
			continue
		if bool(d.get("_saldiri_hakki")):
			sayi += 1
	return sayi < SALDIRAN_SAYISI


func _saldir_baslat() -> void:
	_saldiri_hakki = true
	_vuruldu = false
	_durum_baslat("hazirlik", float(_ayar["hazirlik"]))


# --- Savurma bitti: kombo devam eder ya da sıra bırakılır ---
func _toparlanma_bitti() -> void:
	if _kombo_kalan > 1 and _hedef_yakin(1.2) \
			and randf() < float(_ayar["kombo_sans"]):
		_kombo_kalan -= 1
		_vuruldu = false
		_durum_baslat("hazirlik", float(_ayar["hazirlik"]) * 0.62)
		return
	_kombo_kalan = 0
	_saldiri_hakki = false
	_bekleme = float(_ayar["bekleme"])
	_durum = "yana" if randf() < 0.6 else "bekleme"


# --- Blok bitti: uygun ise karşı vuruş ---
func _blok_bitti() -> void:
	if _karsi_hazir and _hedef_yakin(1.0) and _saldiri_izni():
		_karsi_hazir = false
		_kombo_kalan = 1
		_saldir_baslat()
		return
	_karsi_hazir = false
	_durum = "bekleme"
	_dusunme_sayac = 0.0


# --- Bir saldırı evresini başlat ---
func _durum_baslat(yeni: String, sure: float) -> void:
	_durum = yeni
	_durum_sayac = sure
	match yeni:
		"hazirlik":
			_saldiri_hakki = true
		"blok":
			_karsi_hazir = false


# --- Doğduğu yere dön (kule bekçisi kattan düşmesin) ---
func _evine_don(delta: float) -> Vector3:
	if _durum == "devriye":
		_durum = "bekleme"
	var fark := _ev - global_position
	fark.y = 0.0
	if fark.length() < 0.6:
		# Yerinde küçük devriye: ara sıra yeni bir noktaya yürü.
		_devriye_bekle -= delta
		if _devriye_bekle <= 0.0:
			_devriye_bekle = randf_range(2.0, 4.5)
			var yon := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
			if yon.length() > 0.1:
				yon = yon.normalized() * randf_range(0.8, 2.2)
				if _zemin_var(yon.normalized()):
					_devriye_hedef = _ev + yon
		return Vector3.ZERO
	var yon := fark.normalized()
	if not _zemin_var(yon):
		return Vector3.ZERO
	_durum = "devriye"
	_yuzle_konum(_ev, delta)
	return yon * _hiz() * 0.7


# --- Sen oyuncuya dönük müsün? (ön koni) ---
func _onde_mi(yon: Vector3) -> bool:
	var ileri := -global_transform.basis.z
	ileri.y = 0.0
	if ileri.length() < 0.01:
		return true
	return ileri.normalized().dot(yon) > GORUS_ACISI


# --- Oyuncuya dön (yumuşak) ---
func _yuzle(delta: float) -> void:
	if hedef == null:
		return
	_yuzle_konum(hedef.global_position, delta)


func _yuzle_konum(konum: Vector3, delta: float) -> void:
	var fark := konum - global_position
	fark.y = 0.0
	if fark.length() < 0.05:
		return
	var aci := atan2(-fark.x, -fark.z)
	_koken.rotation.y = lerp_angle(_koken.rotation.y, aci,
		minf(1.0, 9.0 * delta))


# --- Görsel gövde hareket yönüne dönsün ---
func _donus(delta: float) -> void:
	var hiz := Vector2(velocity.x, velocity.z).length()
	if hiz < 0.3 or hedef == null:
		return
	# Sadece takip ederken hareket yönüne dön; savaşta oyuncuya bakar.
	if _durum == "kovalama" or _durum == "devriye":
		var yon := Vector3(velocity.x, 0.0, velocity.z)
		_yuzle_konum(global_position + yon, delta)


# ============================================================
# ANİMASYON: hedef açılara yumuşak yaklaşma
# ============================================================
func _animasyon_guncelle(delta: float) -> void:
	if _koken == null:
		return

	var hiz := Vector2(velocity.x, velocity.z).length()
	var oran: float = clampf(hiz / 2.6, 0.0, 1.0)
	if hiz > 0.15:
		_yurume_faz += delta * (4.0 + hiz * 2.2)

	# 1) Yürüme salınımı
	var bacak_sol: float = sin(_yurume_faz) * 32.0 * oran
	var bacak_sag: float = -bacak_sol
	var kol_sol: float = -bacak_sol * 0.65
	var kol_sag: float = bacak_sol * 0.30
	var salinim: float = absf(sin(_yurume_faz)) * 0.04 * oran

	# 2) Temel duruş: savaş duruşu, kollar hafif önde
	var sag := Vector3(-24.0 + kol_sag, 0.0, -14.0)
	var sol := Vector3(-14.0 + kol_sol, 0.0, 10.0)
	var dsag := Vector3(-48.0, 0.0, 0.0)
	var dsol := Vector3(-34.0, 0.0, 0.0)
	var gov := Vector3(sin(_zaman * 1.7) * 1.2, 0.0, 0.0)
	var bas := Vector3(0.0, 0.0, 0.0)
	var anim_hiz := 10.0

	# 3) Duruma göre duruş
	match _durum:
		"farketme":
			bas = Vector3(-12.0, 0.0, 0.0)
			gov += Vector3(-5.0, 0.0, 0.0)
		"hazirlik":
			anim_hiz = 9.0
			if bool(_ayar["savurma"]):
				sag = Vector3(-148.0, 0.0, 24.0)
				dsag = Vector3(-34.0, 0.0, 0.0)
			else:
				sag = Vector3(-6.0, 0.0, -22.0)
				dsag = Vector3(-104.0, 0.0, 0.0)
			sol = Vector3(-34.0, 0.0, 18.0)
			dsol = Vector3(-62.0, 0.0, 0.0)
			gov = Vector3(-6.0, -20.0, 0.0)
		"vurus":
			anim_hiz = 32.0
			if bool(_ayar["savurma"]):
				sag = Vector3(42.0, 0.0, -8.0)
				dsag = Vector3(-8.0, 0.0, 0.0)
			else:
				sag = Vector3(-80.0, 0.0, -6.0)
				dsag = Vector3(-2.0, 0.0, 0.0)
			sol = Vector3(-18.0, 0.0, 14.0)
			dsol = Vector3(-38.0, 0.0, 0.0)
			gov = Vector3(4.0, 22.0, 0.0)
		"blok":
			sag = Vector3(-98.0, 0.0, -34.0)
			dsag = Vector3(-76.0, 0.0, 0.0)
			sol = Vector3(-72.0, 0.0, 22.0)
			dsol = Vector3(-58.0, 0.0, 0.0)
			gov = Vector3(-4.0, 0.0, 0.0)
		"sendele":
			sag = Vector3(-8.0, 0.0, -34.0)
			dsag = Vector3(-18.0, 0.0, 0.0)
			sol = Vector3(-6.0, 0.0, 30.0)
			dsol = Vector3(-16.0, 0.0, 0.0)
			gov = Vector3(15.0, 0.0, 0.0)
			bas = Vector3(-14.0, 0.0, 0.0)
		"geri":
			sag = Vector3(-34.0, 0.0, -20.0)
			gov = Vector3(-8.0, 0.0, 0.0)

	# 4) Yumuşak uygulama
	var k: float = minf(1.0, anim_hiz * delta)
	_omuz_sag.rotation_degrees = _omuz_sag.rotation_degrees.lerp(sag, k)
	_omuz_sol.rotation_degrees = _omuz_sol.rotation_degrees.lerp(sol, k)
	_dirsek_sag.rotation_degrees = _dirsek_sag.rotation_degrees.lerp(dsag, k)
	_dirsek_sol.rotation_degrees = _dirsek_sol.rotation_degrees.lerp(dsol, k)
	_govde.rotation_degrees = _govde.rotation_degrees.lerp(gov, k)
	_bas.rotation_degrees = _bas.rotation_degrees.lerp(bas, k)

	# 5) Bacaklar ve dizler
	var diz_sol: float = maxf(0.0, sin(_yurume_faz + 0.5)) * 30.0 * oran
	var diz_sag: float = maxf(0.0, sin(_yurume_faz + 3.6)) * 30.0 * oran
	_kalca_sol.rotation_degrees.x = lerpf(_kalca_sol.rotation_degrees.x, bacak_sol, k)
	_kalca_sag.rotation_degrees.x = lerpf(_kalca_sag.rotation_degrees.x, bacak_sag, k)
	_diz_sol.rotation_degrees.x = lerpf(_diz_sol.rotation_degrees.x, diz_sol, k)
	_diz_sag.rotation_degrees.x = lerpf(_diz_sag.rotation_degrees.x, diz_sag, k)

	# 6) Gövde inip kalkar (adım atışı)
	_govde.position.y = lerpf(_govde.position.y, 0.92 + salinim + 0.015, k)


# ============================================================
# SAVAŞ: hasar verme, hasar alma, blok
# ============================================================
# --- Kılıç indi: oyuncunun savunmasına sor ---
func _oyuncuya_vur() -> void:
	if hedef == null:
		return
	var fark := hedef.global_position - global_position
	fark.y = 0.0
	if fark.length() > float(_ayar["menzil"]) * 1.5:
		return

	var sonuc := "isabet"
	if hedef.has_method("saldiri_geldi"):
		sonuc = str(hedef.call("saldiri_geldi", float(_ayar["hasar"]),
			global_position))
	match sonuc:
		"parry":
			# Oyuncu tam zamanında blokladı: uzun süre açık kalır.
			_karsi_hazir = false
			_sendele(SENDELE_SURE)
		"blok":
			_karsi_hazir = false
			_sendele(GERI_TEPME_SURE)


# --- Vuruş alınca çağrılır (oyuncunun kılıcı bu fonksiyonu bulur) ---
func hasar_al(miktar: float, kaynak_konum: Vector3,
		vurus_noktasi: Vector3 = Vector3.ZERO) -> void:
	if _olu:
		return

	# 1) Hasar bölgesi çarpanı: kafa x1.5, gövde x1.0, bacak/kol x0.7
	var carpan := 1.0
	if vurus_noktasi != Vector3.ZERO:
		var yukseklik := vurus_noktasi.y - global_position.y
		if yukseklik > 1.45:
			carpan = KAFA_CARPAN
		elif yukseklik < 0.75:
			carpan = BACAK_CARPAN
	var gercek := miktar * carpan

	# 2) Blok: silah kalkıksa hasarın çoğu engellenir.
	if _durum == "blok":
		can = maxf(can - gercek * BLOK_HASAR_ORANI, 0.0)
		_parlama = PARLAMA_SURESI
		_uyum = minf(1.0, _uyum + UYUM_ARTIS * 0.5)
		_karsi_hazir = true
		_itme_ver(kaynak_konum, ITME_GUCU * 0.5)
		_efekt_kivilcim(vurus_noktasi)
		_bar_guncelle()
		if can <= 0.0:
			_ol()
		return

	# 3) Normal hasar
	can = maxf(can - gercek, 0.0)
	_parlama = PARLAMA_SURESI
	_saldiri_hakki = false
	_kombo_kalan = 0
	# Uyum: düşman vuruş yedikçe daha dikkatli olur.
	_uyum = minf(1.0, _uyum + UYUM_ARTIS)
	_itme_ver(kaynak_konum, ITME_GUCU)

	# 4) Bacak vuruşu: bir süre topallar.
	if carpan < 1.0:
		_topal = TOPAL_SURE

	# 5) Ağır vuruş: yere düşer.
	if miktar >= AGIR_ESIK and can > 0.0:
		_dusmus = YERE_DUSME_SURE
		_durum = "yerde"
		_bar_guncelle()
		return

	# 6) Uyum sağladıysa geri çekilir, yoksa sendeler.
	if can > 0.0:
		if _uyum >= 0.45 and randf() < 0.6:
			_durum_baslat("geri", 0.55)
		else:
			_sendele(0.22)

	_bar_guncelle()
	if can <= 0.0:
		_ol()


# --- Geri itme ---
func _itme_ver(kaynak: Vector3, guc: float) -> void:
	var yon := global_position - kaynak
	yon.y = 0.0
	if yon.length() < 0.01:
		yon = Vector3.BACK
	_itme = yon.normalized() * guc


# --- Blokta kıvılcım ve ses ---
func _efekt_kivilcim(nokta: Vector3) -> void:
	if efektler == null:
		return
	var yer := nokta
	if yer == Vector3.ZERO:
		yer = global_position + Vector3(0.0, 1.1, 0.0)
	efektler.call("kivilcim", yer)
	efektler.call("cinlama")


# --- Sendele: kollar düşer, gövde geriye yatar ---
func _sendele(sure: float) -> void:
	if _olu or _dusmus > 0.0:
		return
	_saldiri_hakki = false
	_durum = "sendele"
	_durum_sayac = sure


# --- Kılıç-kılıç çarpışması: geri tep (oyuncunun kılıcı çağırır) ---
func geri_tepme() -> void:
	if _olu or _dusmus > 0.0:
		return
	_sendele(GERI_TEPME_SURE)


# ============================================================
# YARDIMCILAR
# ============================================================
func _hiz() -> float:
	var temel: float = float(_ayar["hiz"])
	if _topal > 0.0:
		temel *= TOPAL_HIZ_ORANI
	return temel


# --- Uyum blok olasılığını artırır ---
func _blok_sansi() -> float:
	return clampf(float(_ayar["blok_sans"]) + _uyum * UYUM_BLOK, 0.0, 0.95)


func _hedef_yakin(ek: float) -> bool:
	if hedef == null:
		return false
	var fark := hedef.global_position - global_position
	fark.y = 0.0
	return fark.length() <= float(_ayar["menzil"]) + ek


# --- Önünde yürünecek zemin var mı? (uçurumdan düşmesin) ---
func _zemin_var(yon: Vector3) -> bool:
	if yon.length() < 0.01:
		return false
	var uzay := get_world_3d().direct_space_state
	var baslangic := global_position + yon.normalized() * KENAR_BAKIS \
		+ Vector3(0.0, 0.5, 0.0)
	var bitis := baslangic + Vector3(0.0, -KENAR_DERINLIK, 0.0)
	var haric: Array[RID] = [get_rid()]
	if hedef != null:
		haric.append(hedef.get_rid())
	var sorgu := PhysicsRayQueryParameters3D.create(baslangic, bitis, 1, haric)
	var sonuc: Dictionary = uzay.intersect_ray(sorgu)
	if sonuc.is_empty():
		return false
	var zemin_y: float = sonuc["position"].y
	return zemin_y >= global_position.y - KENAR_ADIM


# --- Can barı ---
func _bar_guncelle() -> void:
	if _bar_dolgu == null:
		return
	var oran: float = clampf(can / float(_ayar["can"]), 0.0, 1.0)
	_bar_dolgu.scale.x = maxf(oran, 0.001)
	_bar_dolgu.position.x = -0.43 * (1.0 - oran)


func _bar_yonlendir() -> void:
	if kamera == null or _bari == null:
		return
	var bakis := Vector3(kamera.global_position.x, _bari.global_position.y,
		kamera.global_position.z)
	if bakis.distance_to(_bari.global_position) > 0.1:
		_bari.look_at(bakis, Vector3.UP)


# --- Vuruşta kısa süre beyaz parla ---
func _parlama_guncelle(delta: float) -> void:
	if _parlama <= 0.0:
		return
	_parlama = maxf(_parlama - delta, 0.0)
	for i in _parlayanlar.size():
		if _parlama > 0.0:
			_parlayanlar[i].albedo_color = Color(1.0, 1.0, 1.0)
		else:
			_parlayanlar[i].albedo_color = _parlayan_renkler[i]


# --- Göz rengi: sakin sarı, öfkeli kırmızı ---
func _goz_rengi(renk: Color) -> void:
	if _goz_malzeme != null:
		_goz_malzeme.albedo_color = renk


# ============================================================
# ÖLÜM
# ============================================================
func _ol() -> void:
	_olu = true
	_olu_sayac = 0.0
	_saldiri_hakki = false
	_kombo_kalan = 0
	_itme = Vector3.ZERO
	velocity = Vector3.ZERO
	if _bari != null:
		_bari.visible = false
	if _kilic_alani != null:
		_kilic_alani.monitoring = false
		_kilic_alani.set_deferred("monitorable", false)
	_goz_rengi(Color(0.25, 0.25, 0.25))
	# Artık çarpışmasın ve kılıç taramasına hedef olmasın.
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)


func _olum_guncelle(delta: float) -> void:
	_olu_sayac += delta
	_koken.rotation_degrees.z = lerpf(_koken.rotation_degrees.z, -82.0,
		minf(1.0, 5.0 * delta))
	if _olu_sayac > OLU_SURESI - 1.0:
		position.y -= delta * 0.45
	if _olu_sayac >= OLU_SURESI:
		queue_free()


# ============================================================
# KÜÇÜK PARÇA YARDIMCILARI
# ============================================================
func _malzeme(renk: Color, metalik: float, puruzluluk: float) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.metallic = metalik
	malzeme.roughness = puruzluluk
	return malzeme


func _isiksiz_malzeme(renk: Color) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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


func _kure(ebeveyn: Node3D, yaricap: float, konum: Vector3,
		malzeme: StandardMaterial3D) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = yaricap
	mesh.height = yaricap * 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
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
	mesh.radial_segments = 8
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca
