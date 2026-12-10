extends CharacterBody3D
# ============================================================
# 4. ADIM: Oyuncu hareketi (yürüme, koşma, eğilme) + can.
# FAZ 1 (yeni kontrol): Joystick SADECE yürüme hızı verir; tam itişte
# bile koşmaz. Koşma yalnızca KOŞ düğmesiyle olur.
# Bu script "Oyuncu" düğümüne main.gd içinde takılır.
#   - Joystick yönüne göre yürür
#   - KOŞ düğmesi açıksa koşar
#   - Eğil düğmesi: yavaşlar, kapsül kısalır, kamera iner
#   - Sadece GovdeMesh hareket yönüne döner; kamera dönmez
#   - Vuruş alınca: can azalır, kısa süre beyaz parlar,
#     geri itilir ve 1 saniye dokunulmaz olur
#   - Can biterse kısa süre sonra başlangıç yerinde doğar
# ============================================================

signal can_degisti(mevcut: float, maksimum: float)
signal dayaniklilik_degisti(mevcut: float, maksimum: float)
signal savunma(tur: String, konum: Vector3)   # "parry", "blok", "kirildi"

# --- Birinci şahıs ---
# true: kamera gözde, oyuncunun gövdesi görünmez.
const BIRINCI_SAHIS := true

# --- Hızlar ---
const YURUME_HIZI := 3.2           # metre / saniye (joystick tam itiş dahil)
const KOSMA_HIZI := 6.2            # yalnızca KOŞ düğmesiyle
const EGIK_HIZ := 1.3              # eğikken

# --- Diğer ayarlar ---
const DONUS_HIZI := 12.0           # gövde görselinin dönme hızı
const YERCEKIMI := 9.8             # aşağı çekim
const OLU_BOLGE := 0.15            # joystick merkezindeki ölü bölge

# --- Eğilme ölçüleri ---
const BOY_AYAKTA := 1.8            # ayakta toplam boy (metre)
const BOY_EGIK := 1.0              # eğikken toplam boy (metre)
const KAMERA_Y_AYAKTA := 1.6       # kameranın ayakta yüksekliği (göz hizası)
const KAMERA_Y_EGIK := 0.9         # kameranın eğikken yüksekliği
const EGILME_HIZI := 8.0           # eğilip kalkma hızı (saniyedeki oran)

# --- Can ve hasar ayarları ---
const MAKS_CAN := 100.0
const DOKUNULMAZLIK_SURESI := 1.0  # vuruştan sonra dokunulmazlık (saniye)
const ITME_GUCU := 5.0             # vuruşta geri itilme
const ITME_SONUM := 6.0            # itmenin sönme hızı
const PARLAMA_SURESI := 0.12       # beyaz parlamanın süresi (saniye)
const OLU_BEKLEME := 1.2           # ölünce yeniden doğma süresi (saniye)

# --- Dayanıklılık (stamina) ayarları ---
const MAKS_DAYANIKLILIK := 100.0
const KOSMA_HARCAMA := 9.0         # koşarken saniyede harcanan (yavaş biter)
const SIPER_HARCAMA := 6.0         # blok tutarken saniyede harcanan
const DAYANIKLILIK_DOLMA := 16.0   # durunca saniyede dolan
const DOLMA_GECIKME := 0.5         # harcamadan sonra dolma gecikmesi (saniye)
const SIPER_HIZ_ORANI := 0.55      # blok tutarken hız çarpanı

# --- FAZ 2: gelen vuruşu karşılama ---
const BLOK_HASAR_ORANI := 0.25     # blokta hasarın ne kadarı geçer
const BLOK_MALIYET := 10.0         # blok başına dayanıklılık
const PARRY_MALIYET := 6.0         # parry başına dayanıklılık
const BLOK_ITME := 2.6             # blokta geri itilme

# --- main.gd bu referansları doldurur ---
var joystick = null                # yon özelliği olan düğüm
var egil_dugmesi = null            # egik özelliği olan düğüm
var siper_dugmesi = null           # siper özelliği olan düğüm
var kosma_dugmesi = null           # acik özelliği olan düğüm
var kilic = null                   # savunma kararını sorar
var kamera_mentesesi: Node3D = null
var govde_mesh: Node3D = null
var carpisma: CollisionShape3D = null

var can := MAKS_CAN
var dayaniklilik := MAKS_DAYANIKLILIK
var _dolma_bekleme := 0.0          # harcamadan sonra dolma gecikmesi

var _egik_oran := 0.0              # 0 = ayakta, 1 = tamamen eğik
var _dokunulmazlik := 0.0          # > 0 ise hasar almaz
var _itme := Vector3.ZERO          # vuruştan gelen geri itme
var _parlama := 0.0                # > 0 ise gövde beyaz
var _olu := false
var _olu_sayac := 0.0
var _baslangic_konum := Vector3.ZERO
var _govde_rengi := Color(0.75, 0.2, 0.2)
var _govde_malzemesi: StandardMaterial3D = null


func _ready() -> void:
	_baslangic_konum = global_position
	# Birinci şahısta kendi gövdemiz görünmez (kılıç ve eller görünür).
	if govde_mesh != null and BIRINCI_SAHIS:
		govde_mesh.visible = false
	# Gövdenin normal rengini sakla (parlamadan sonra geri dönmek için)
	if govde_mesh != null and govde_mesh is MeshInstance3D:
		var mesh := govde_mesh as MeshInstance3D
		if mesh.material_override is StandardMaterial3D:
			_govde_malzemesi = mesh.material_override as StandardMaterial3D
			_govde_rengi = _govde_malzemesi.albedo_color


func _physics_process(delta: float) -> void:
	# 0) Ölmüşse hareket etme, sayaç bitince yeniden doğ
	if _olu:
		_olu_sayac -= delta
		if _olu_sayac <= 0.0:
			_yeniden_dog()
		return

	# 1) Eğilme durumunu yumuşak bir değere çevir
	var egilmek := false
	if egil_dugmesi != null:
		egilmek = egil_dugmesi.egik
	_egik_oran = move_toward(_egik_oran, 1.0 if egilmek else 0.0, EGILME_HIZI * delta)
	_boyu_guncelle()

	# 2) Dokunulmazlık ve parlama sayaçları
	if _dokunulmazlik > 0.0:
		_dokunulmazlik = maxf(_dokunulmazlik - delta, 0.0)
	_parlama_guncelle(delta)

	# 3) Yerçekimi: havadaysa aşağı düş
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= YERCEKIMI * delta

	# 4) Joystick girişini oku
	var giris := Vector2.ZERO
	if joystick != null:
		giris = joystick.yon
	if giris.length() < OLU_BOLGE:
		giris = Vector2.ZERO       # merkezdeyken titremeyi yok say
	else:
		giris = giris.limit_length(1.0)

	# 5) Blok artık düğmeyle değil, serbest kılıç konumuyla yapılır.
	#    (Kılıcı gelen vuruşun yoluna tutmak yeterli.)
	var siperde := false

	# 5b) Koşma YALNIZCA KOŞ düğmesiyle (joystick tam itiş koşmaz).
	var kosma_acik := false
	if kosma_dugmesi != null:
		kosma_acik = kosma_dugmesi.acik
	var kosuyor: bool = kosma_acik and dayaniklilik > 0.0

	# 5c) Hız seç: eğik > koşma > yürüme.
	var hiz := YURUME_HIZI
	if egilmek:
		hiz = EGIK_HIZ                   # eğikken koşma yok
	elif kosuyor:
		hiz = KOSMA_HIZI

	# 5d) KOŞ düğmesi açıkken joystick'i az itsen de tam hızla koş.
	var guc := giris.length()
	if kosma_acik and not egilmek and guc > OLU_BOLGE:
		guc = 1.0

	# 6) Kameranın baktığı yöne göre dünya yönünü bul
	var yaw := 0.0
	if kamera_mentesesi != null:
		yaw = kamera_mentesesi.rotation.y
	var ileri := Vector3(-sin(yaw), 0.0, -cos(yaw))   # kameranın önü
	var sag := Vector3(cos(yaw), 0.0, -sin(yaw))      # kameranın sağı
	var yon3 := (ileri * giris.y + sag * giris.x).normalized()

	# 7) Hızı yaz ve hareket ettir (geri itme de eklenir).
	#    Yürürken hız SADECE YURUME_HIZI'dir; joystick itişi bunu artırmaz.
	velocity.x = yon3.x * hiz * guc + _itme.x
	velocity.z = yon3.z * hiz * guc + _itme.z
	_itme = _itme.move_toward(Vector3.ZERO, ITME_SONUM * delta)
	move_and_slide()

	# 7b) Dayanıklılık: koşma ve blok harcar, durunca dolar.
	_dayaniklilik_guncelle(delta, giris, egilmek, siperde, kosuyor)

	# 8) SADECE görsel gövde yürüyüş yönüne dönsün.
	#    Kamera KameraMentesesi'nin altında olduğu için ondan etkilenmez.
	if yon3.length() > 0.01 and govde_mesh != null:
		var hedef_aci := atan2(-yon3.x, -yon3.z)   # -Z ön kabulüne göre açı
		govde_mesh.rotation.y = lerp_angle(
			govde_mesh.rotation.y,
			hedef_aci,
			clampf(DONUS_HIZI * delta, 0.0, 1.0)
		)


# --- Dayanıklılık: harcama ve dolma ---
func _dayaniklilik_guncelle(delta: float, giris: Vector2, egilmek: bool,
		siperde: bool, kosuyor: bool) -> void:
	var harcama := 0.0
	var hareket := giris.length() > OLU_BOLGE
	if kosuyor and hareket and not egilmek:
		harcama += KOSMA_HARCAMA
	if siperde:
		harcama += SIPER_HARCAMA

	if harcama > 0.0:
		dayaniklilik = maxf(dayaniklilik - harcama * delta, 0.0)
		_dolma_bekleme = DOLMA_GECIKME
		dayaniklilik_degisti.emit(dayaniklilik, MAKS_DAYANIKLILIK)
		return

	# Harcama yok: kısa gecikmeden sonra doldur.
	if _dolma_bekleme > 0.0:
		_dolma_bekleme = maxf(_dolma_bekleme - delta, 0.0)
		return
	if dayaniklilik < MAKS_DAYANIKLILIK:
		dayaniklilik = minf(dayaniklilik + DAYANIKLILIK_DOLMA * delta,
			MAKS_DAYANIKLILIK)
		dayaniklilik_degisti.emit(dayaniklilik, MAKS_DAYANIKLILIK)


# --- Kılıç vuruşu dayanıklılık harcar. Yetmezse false döner. ---
func dayaniklilik_harca(miktar: float) -> bool:
	if dayaniklilik < miktar:
		return false
	dayaniklilik = maxf(dayaniklilik - miktar, 0.0)
	_dolma_bekleme = DOLMA_GECIKME
	dayaniklilik_degisti.emit(dayaniklilik, MAKS_DAYANIKLILIK)
	return true


# --- Kılıç bu oranı okur (0 = ayakta, 1 = tamamen eğik) ---
func egik_orani() -> float:
	return _egik_oran


# --- Serbest kılıç yorgunluğu okur (0 = bitti, 1 = dolu) ---
func dayaniklilik_orani() -> float:
	return clampf(dayaniklilik / MAKS_DAYANIKLILIK, 0.0, 1.0)


# ============================================================
# FAZ 2: Düşman kılıcı inerken çağrılır.
# Dönen değer: "parry", "blok", "kirildi" veya "isabet".
# ============================================================
func saldiri_geldi(hasar: float, kaynak_konum: Vector3) -> String:
	if _olu or _dokunulmazlik > 0.0:
		return "yok"

	var karar := "yok"
	if kilic != null:
		karar = str(kilic.call("savunma_karari", kaynak_konum))

	# Parry: siper hemen önce basıldı, düşman sendeler.
	if karar == "parry":
		if not dayaniklilik_harca(PARRY_MALIYET):
			hasar_al(hasar, kaynak_konum)
			return "kirildi"
		_geri_it(kaynak_konum)
		savunma.emit("parry", kaynak_konum)
		return "parry"

	# Blok: hasarın çoğu engellenir, dayanıklılık düşer.
	if karar == "blok":
		if not dayaniklilik_harca(BLOK_MALIYET):
			hasar_al(hasar, kaynak_konum)
			savunma.emit("kirildi", kaynak_konum)
			return "kirildi"
		hasar_al(hasar * BLOK_HASAR_ORANI, kaynak_konum)
		savunma.emit("blok", kaynak_konum)
		return "blok"

	# Savunma yok: normal hasar.
	hasar_al(hasar, kaynak_konum)
	return "isabet"


# --- Blokta hafif geri itilme ---
func _geri_it(kaynak_konum: Vector3) -> void:
	var yon := global_position - kaynak_konum
	yon.y = 0.0
	if yon.length() < 0.01:
		yon = Vector3.BACK
	_itme = yon.normalized() * BLOK_ITME


# --- Vuruş alınca çağrılır (düşman bu fonksiyonu çağırır) ---
func hasar_al(miktar: float, kaynak_konum: Vector3) -> void:
	if _olu or _dokunulmazlik > 0.0:
		return

	can = maxf(can - miktar, 0.0)
	_dokunulmazlik = DOKUNULMAZLIK_SURESI
	_parlama = PARLAMA_SURESI
	can_degisti.emit(can, MAKS_CAN)

	# Kaynaktan uzağa it
	var yon := global_position - kaynak_konum
	yon.y = 0.0
	if yon.length() < 0.01:
		yon = Vector3.BACK
	_itme = yon.normalized() * ITME_GUCU

	if can <= 0.0:
		_ol()


# --- Kısa süre beyaz parla ---
func _parlama_guncelle(delta: float) -> void:
	if _parlama <= 0.0 or _govde_malzemesi == null:
		return
	_parlama = maxf(_parlama - delta, 0.0)
	if _parlama > 0.0:
		_govde_malzemesi.albedo_color = Color(1.0, 1.0, 1.0)
	else:
		_govde_malzemesi.albedo_color = _govde_rengi


# --- Ölüm: kısa süre bekle, sonra başlangıçta doğ ---
func _ol() -> void:
	_olu = true
	_olu_sayac = OLU_BEKLEME
	_itme = Vector3.ZERO
	velocity = Vector3.ZERO
	if govde_mesh != null and not BIRINCI_SAHIS:
		govde_mesh.visible = false


func _yeniden_dog() -> void:
	_olu = false
	can = MAKS_CAN
	_dokunulmazlik = 1.5
	global_position = _baslangic_konum
	_itme = Vector3.ZERO
	velocity = Vector3.ZERO
	dayaniklilik = MAKS_DAYANIKLILIK
	_dolma_bekleme = 0.0
	if govde_mesh != null and not BIRINCI_SAHIS:
		govde_mesh.visible = true
	can_degisti.emit(can, MAKS_CAN)
	dayaniklilik_degisti.emit(dayaniklilik, MAKS_DAYANIKLILIK)


# --- FAZ 7: iksir can verir ---
func can_artir(miktar: float) -> void:
	if _olu or miktar <= 0.0:
		return
	can = minf(can + miktar, MAKS_CAN)
	can_degisti.emit(can, MAKS_CAN)


# --- Kayıttan yükleme: yeri ve canı geri getir (7. Adım) ---
func durumu_yukle(konum: Vector3, yeni_can: float) -> void:
	_olu = false
	_olu_sayac = 0.0
	_dokunulmazlik = 1.0              # yükler yüklemez vurulma
	_itme = Vector3.ZERO
	velocity = Vector3.ZERO
	global_position = konum
	can = clampf(yeni_can, 1.0, MAKS_CAN)   # can 0 kalmasın
	dayaniklilik = MAKS_DAYANIKLILIK
	_dolma_bekleme = 0.0
	if govde_mesh != null and not BIRINCI_SAHIS:
		govde_mesh.visible = true
	can_degisti.emit(can, MAKS_CAN)
	dayaniklilik_degisti.emit(dayaniklilik, MAKS_DAYANIKLILIK)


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
