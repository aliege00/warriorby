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

# --- FAZ A: ivme ve yavaşlama (anında durma / anında hızlanma yok) ---
const ACCELERATION := 11.0         # m/s²: hedef hıza çıkma ivmesi
const DECELERATION := 14.0         # m/s²: dururken yavaşlama
const HAVADA_IVME_ORANI := 0.35    # havadayken daha az yön kontrolü

# --- FAZ A: adım ve kamera sarsıntısı (hızla uyumlu) ---
const ADIM_UZUNLUGU := 1.15        # bir adımda alınan yol (metre)
const KAMERA_BOB := 0.035          # baş sarsıntısı yüksekliği (metre)
const KAMERA_YAN_SALINIM := 0.018  # yan salınım (metre)

# --- FAZ A: ayak IK (zemine raycast) ---
const AYAK_IK_ACIK := true         # zemine göre ayak/kamera yüksekliği
const AYAK_ARALIGI := 0.22         # iki ayağın yan açıklığı (metre)
const AYAK_IK_YUMUSATMA := 12.0    # yumuşatma hızı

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
# --- FAZ A: geri itme çok küçük. En fazla yarım metre kaydırır. ---
const KNOCKBACK_GUCU := 5.0        # güç / sönüm = yaklaşık 0.5 m
const ITME_SONUM := 10.0           # itmenin sönme hızı
const BLOK_ITME := 1.2             # blokta çok küçük geri itilme
const PARLAMA_SURESI := 0.12       # beyaz parlamanın süresi (saniye)
const OLU_BEKLEME := 1.2           # ölünce yeniden doğma süresi (saniye)

# --- FAZ E: zemin takibi ve küçük basamaklar ---
const BASAMAK_YUKSEKLIGI := 0.35   # bu kadar yükseklikteki basamak otomatik çıkar
const EGIM_SINIRI := 48.0          # derece: bundan dik yüzeyde kayar
const ZEMINE_YAPISMA := 0.5        # metre: bayırdan inerken yere yapış
const GOVDE_YARICAP := 0.4         # metre: kapsül yarıçapı (basamak denemesi)

# --- FAZ A: STAMINA (dayanıklılık) ayarları ---
# Stamina SADECE koşmayı etkiler. Kılıç savurma ve blok harcamaz.
const MAKS_DAYANIKLILIK := 100.0
const KOSMA_HARCAMA := 9.0         # koşarken saniyede harcanan
const DAYANIKLILIK_DOLMA := 16.0   # durunca saniyede dolan
const DOLMA_GECIKME := 0.5         # harcamadan sonra dolma gecikmesi (saniye)
const KOSMA_YENIDEN_GECIKME := 0.6 # stamina bitince koşma ne kadar kilitli
const BLOK_HASAR_ORANI := 0.25     # blokta hasarın ne kadarı geçer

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

# --- FAZ A: yumuşak hareket, adım ve zemin durumu ---
var _hiz_vektor := Vector3.ZERO    # yumuşatılmış yatay hız
var _adinim_faz := 0.0             # adım salınımı (radyan)
var _bob_y := 0.0                  # baş sarsıntısı (metre)
var _bob_x := 0.0                  # yan salınım (metre)
var _kamera_taban_y := KAMERA_Y_AYAKTA
var _zemin_farki := 0.0            # ayakların altındaki zemin farkı
var _kosma_kilidi := 0.0           # stamina bitince kısa kilit


func _ready() -> void:
	_baslangic_konum = global_position
	# FAZ E: toprak ve taş üstünde titremesiz yürüyüş.
	floor_snap_length = ZEMINE_YAPISMA
	floor_max_angle = deg_to_rad(EGIM_SINIRI)
	floor_stop_on_slope = true
	floor_constant_speed = true
	slide_on_ceiling = true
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
	# Stamina bitince koşma kısa süre kapalı kalır.
	if _kosma_kilidi > 0.0:
		_kosma_kilidi = maxf(_kosma_kilidi - delta, 0.0)
	var kosuyor: bool = kosma_acik and dayaniklilik > 0.0 and _kosma_kilidi <= 0.0
	if kosma_acik and dayaniklilik <= 0.0 and _kosma_kilidi <= 0.0:
		_kosma_kilidi = KOSMA_YENIDEN_GECIKME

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

	# FAZ E: küçük taş basamaklarını otomatik çık.
	if is_on_floor() and guc > OLU_BOLGE and yon3.length() > 0.01:
		_basamak_dene(yon3)

	# 7) Hız: hedef hıza ivmeyle yaklaş (anında durma / anında hızlanma yok).
	#    Yürürken hız SADECE YURUME_HIZI'dir; joystick itişi bunu artırmaz.
	var hedef_hiz := yon3 * hiz * guc
	var ivme := ACCELERATION
	if hedef_hiz.length() < 0.01:
		ivme = DECELERATION            # giriş yok: yumuşak dur
	elif not is_on_floor():
		ivme = ACCELERATION * HAVADA_IVME_ORANI
	_hiz_vektor.x = move_toward(_hiz_vektor.x, hedef_hiz.x, ivme * delta)
	_hiz_vektor.z = move_toward(_hiz_vektor.z, hedef_hiz.z, ivme * delta)
	velocity.x = _hiz_vektor.x + _itme.x
	velocity.z = _hiz_vektor.z + _itme.z
	_itme = _itme.move_toward(Vector3.ZERO, ITME_SONUM * delta)
	move_and_slide()

	# 7b) Stamina: SADECE koşma harcar, durunca dolar.
	_dayaniklilik_guncelle(delta, giris, egilmek, siperde, kosuyor)

	# 7c) Adım salınımı (hızla uyumlu) ve ayak IK.
	_adim_guncelle(delta)

	# 8) SADECE görsel gövde yürüyüş yönüne dönsün.
	#    Kamera KameraMentesesi'nin altında olduğu için ondan etkilenmez.
	if yon3.length() > 0.01 and govde_mesh != null:
		var hedef_aci := atan2(-yon3.x, -yon3.z)   # -Z ön kabulüne göre açı
		govde_mesh.rotation.y = lerp_angle(
			govde_mesh.rotation.y,
			hedef_aci,
			clampf(DONUS_HIZI * delta, 0.0, 1.0)
		)


# --- FAZ E: küçük basamak çıkma ---
# Yol tıkalıysa kısa bir yukarı deneme yapar. Yükseklik
# BASAMAK_YUKSEKLIGI'ndan fazlaysa geçemez (duvar sayılır).
func _basamak_dene(yon: Vector3) -> void:
	var adim := yon.normalized() * (GOVDE_YARICAP + 0.08)
	if not test_move(global_transform, adim):
		return
	var yukari := Vector3.UP * BASAMAK_YUKSEKLIGI
	var deneme := global_transform.translated(yukari)
	if test_move(deneme, adim):
		return
	global_position = deneme.origin + adim * 0.55
	velocity.y = 0.0


# --- FAZ A: Stamina sadece koşarken azalır, durunca dolar. ---
func _dayaniklilik_guncelle(delta: float, giris: Vector2, egilmek: bool,
		_siperde: bool, kosuyor: bool) -> void:
	var hareket := giris.length() > OLU_BOLGE
	if kosuyor and hareket and not egilmek:
		dayaniklilik = maxf(dayaniklilik - KOSMA_HARCAMA * delta, 0.0)
		_dolma_bekleme = DOLMA_GECIKME
		dayaniklilik_degisti.emit(dayaniklilik, MAKS_DAYANIKLILIK)
		return

	# Koşma yok: kısa gecikmeden sonra doldur.
	if _dolma_bekleme > 0.0:
		_dolma_bekleme = maxf(_dolma_bekleme - delta, 0.0)
		return
	if dayaniklilik < MAKS_DAYANIKLILIK:
		dayaniklilik = minf(dayaniklilik + DAYANIKLILIK_DOLMA * delta,
			MAKS_DAYANIKLILIK)
		dayaniklilik_degisti.emit(dayaniklilik, MAKS_DAYANIKLILIK)


# --- FAZ A: kılıç ve blok artık stamina harcamaz. ---
# Fonksiyon eski çağrılar bozulmasın diye duruyor; her zaman true döner.
func dayaniklilik_harca(_miktar: float = 0.0) -> bool:
	return true


# --- Kılıç bu oranı okur (0 = ayakta, 1 = tamamen eğik) ---
func egik_orani() -> float:
	return _egik_oran


# --- FAZ A: adım salınımı ve ayak IK ---
# Adım uzunluğu hıza bağlıdır. Ayaklar zemine raycast ile oturur;
# eğimde ve merdivende kamera havada kalmaz, zemine girmez.
func _adim_guncelle(delta: float) -> void:
	var yatay := Vector2(velocity.x - _itme.x, velocity.z - _itme.z).length()
	var yuruyor := yatay > 0.35 and is_on_floor()

	# 1) Adım fazı: bir tam salınım = iki adım.
	if yuruyor:
		var saniyedeki_adim := yatay / ADIM_UZUNLUGU
		_adinim_faz = fmod(_adinim_faz + saniyedeki_adim * TAU * delta, TAU)
		var siddet := clampf(yatay / YURUME_HIZI, 0.35, 1.7)
		_bob_y = -absf(sin(_adinim_faz)) * KAMERA_BOB * siddet   # adımda hafif iner
		_bob_x = cos(_adinim_faz * 0.5) * KAMERA_YAN_SALINIM * siddet
	else:
		_bob_y = move_toward(_bob_y, 0.0, delta * 0.12)
		_bob_x = move_toward(_bob_x, 0.0, delta * 0.08)

	# 2) Ayak IK: iki ayağın altındaki zemin yüksekliğini bul.
	var hedef_fark := 0.0
	if AYAK_IK_ACIK and is_on_floor():
		var sag_y := _zemin_yuksekligi(AYAK_ARALIGI)
		var sol_y := _zemin_yuksekligi(-AYAK_ARALIGI)
		if not is_nan(sag_y) and not is_nan(sol_y):
			hedef_fark = (sag_y + sol_y) * 0.5 - global_position.y
	_zemin_farki = lerpf(_zemin_farki, clampf(hedef_fark, -0.45, 0.45),
		clampf(AYAK_IK_YUMUSATMA * delta, 0.0, 1.0))

	# 3) Kamerayı uygula.
	if kamera_mentesesi != null:
		kamera_mentesesi.position.y = _kamera_taban_y + _zemin_farki + _bob_y
		kamera_mentesesi.position.x = _bob_x


# --- Bir ayağın altındaki zemin yüksekliği (yoksa NAN) ---
func _zemin_yuksekligi(yan_kayma: float) -> float:
	var uzay := get_world_3d().direct_space_state
	var bas := global_position + Vector3(yan_kayma, 1.1, 0.0)
	var son := global_position + Vector3(yan_kayma, -0.8, 0.0)
	var sorgu := PhysicsRayQueryParameters3D.create(bas, son, 1)
	var haric: Array[RID] = [get_rid()]
	sorgu.exclude = haric
	var sonuc := uzay.intersect_ray(sorgu)
	if sonuc.is_empty():
		return NAN
	return float(sonuc["position"].y)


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

	# Parry: kılıç doğru yerdeyse düşman sendeler. Stamina harcamaz.
	if karar == "parry":
		_geri_it(kaynak_konum)
		savunma.emit("parry", kaynak_konum)
		return "parry"

	# Blok: hasarın çoğu engellenir. Stamina harcamaz.
	if karar == "blok":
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

	# Kaynaktan uzağa it (çok küçük, fırlama yok)
	var yon := global_position - kaynak_konum
	yon.y = 0.0
	if yon.length() < 0.01:
		yon = Vector3.BACK
	_itme = yon.normalized() * KNOCKBACK_GUCU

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
	_hiz_vektor = Vector3.ZERO
	velocity = Vector3.ZERO
	if govde_mesh != null and not BIRINCI_SAHIS:
		govde_mesh.visible = false


func _yeniden_dog() -> void:
	_olu = false
	can = MAKS_CAN
	_dokunulmazlik = 1.5
	global_position = _baslangic_konum
	_itme = Vector3.ZERO
	_hiz_vektor = Vector3.ZERO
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
	_hiz_vektor = Vector3.ZERO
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

	# 3) Kamera menteşesi alçalır; bob ve ayak IK sonra eklenir.
	_kamera_taban_y = lerpf(KAMERA_Y_AYAKTA, KAMERA_Y_EGIK, _egik_oran)
	if kamera_mentesesi != null:
		kamera_mentesesi.position.y = _kamera_taban_y + _zemin_farki + _bob_y
