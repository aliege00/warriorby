extends CharacterBody3D
# ============================================================
# FAZ B: KÖYLÜ
# Yumuşak, doğru oranlı insan modeli kullanır (InsanModeli).
# Şimdilik sadece görünür ve kendi çevresinde yavaşça dolaşır.
# Konuşma ve ilişkiler FAZ D'de eklenecek.
#
# Hepsi yetişkindir. Erkek, kadın, genç ve yaşlı çeşitleri vardır.
# Yürüme, nefes ve baş çevirme animasyonları kodla üretilir.
# ============================================================

const INSAN_MODELI := preload("res://scripts/karakter/insan_modeli.gd")
const LOWPOLY := preload("res://scripts/modeller/lowpoly_insa.gd")

const YERCEKIMI := 9.8
const YURUME_HIZI := 1.15          # köylü yavaş yürür (m/s)
const IVME := 6.0
const DONUS_HIZI := 5.0
const GEZME_YARICAP := 6.0          # evinin çevresinde ne kadar dolaşır
const BEKLEME_SURESI := 3.5         # kaç saniyede yeni hedef seçer
const BAKIS_MENZILI := 4.0          # oyuncuya bu mesafede döner
# FAZ E: uzaktaki köylünün animasyonu seyrek, çok uzaktaki donar.
const ANIM_SEYREK_MESAFE := 25.0
const DONMA_MESAFE := 58.0
# FAZ F: köylü günlük programı (saat aralıkları).
const IS_BASLANGIC := 9.5            # işe gidiş
const IS_BITIS := 17.0              # işten dönüş
const UYKU_SAATI := 21.0            # eve çekilme
const UYANMA_SAATI := 6.5
var _anim_sayaci := 0
# FAZ OPT: cizilmeyen koylu icin fizik ve animasyon durur (buyuk kazanc).
var uzak := false
# FAZ OPT: animasyon yazimi mesafeye gore seyreltilir. Yakindaki koylu
# her fizik karesinde, orta uzakliktaki 2, uzaktaki 3 karede bir yazar.
const YAKIN_ANIM := 8.0            # bundan yakinsa her kare
const ORTA_ANIM := 22.0            # bundan yakinsa 2 karede bir
# FAZ OPT: oyuncudan uzak, ama hala gorunen koylu her 3 karede bir
# calisir (dusmandaki ayni yontem). Gecen sure biriktirilir; hiz ve
# animasyon yavaslamaz.
const UZAK_MESAFE := 20.0          # bundan uzak koylu seyrek calisir
const UZAK_ARALIK := 3             # her 3 fizik karesinde bir kez
const DURMA_HIZ2 := 0.0004         # hiz karesi bunun altindaysa duruyor
var _anim_delta := 0.0             # birlestirilmis delta
var _oyuncu_uzaklik := 999.0
var _seyrek := 0                   # seyrek calisma sayaci
var _seyrek_calisma := 0           # tam calisan kare sayisi (olcum icin)
var _seyrek_kare := false          # bu kare seyrek calisma mi?

# --- Ayarlar: main.gd doldurur ---
var cinsiyet := 0                   # 0 erkek, 1 kadın
var yas := 1                        # 0 genç, 1 yetişkin, 2 yaşlı
var elbise := Color(0.32, 0.27, 0.48)
var ten := Color(0.58, 0.43, 0.32)
var sac := Color(0.14, 0.10, 0.07)
# FAZ G: 0 ise üreteç cinsiyete göre seçer (kadın 0.93, erkek ± %5).
var boy := 0.0
# FAZ G: kıyafet katmanı (tunik, gomlek, etek, elbise, gecelik,
# koy, onluk, zirh).
var giyim := "tunik"
var zirh_rengi := Color(0.56, 0.58, 0.64)     # nöbetçi zırhı rengi
# FAZ G: prosedürel jest. "" ise normal duruş.
var jest_adi := ""
var _jest_sure := 0.0
var hedef: Node3D = null            # oyuncu (yakınsa yüzünü döner)
# FAZ F: günlük program. main.gd saat kaynağını ve noktaları verir.
var saat_kaynagi: Node = null        # gun_dongusu düğümü
var programli := true                # muhtar programlı değildir
var ev_noktasi := Vector3.ZERO
var is_noktasi := Vector3.ZERO
var toplanma_noktasi := Vector3.ZERO
var _program_saat := -1.0

# --- FAZ D: konuşma ve dostluk ---
var ad := "Köylü"                   # görünen ad
var no := 0                         # kaçıncı köylü (0..4)
var dostluk := 0                    # eski gösterim: güven ve sevginin ortalaması
var konusuyor := false              # konuşma açıkken durur

# --- FAZ D2: ilişki puanları (0 - 100) ---
var kisi := 0                       # 0 utangaç, 1 sert, 2 neşeli
var guven := 20.0                   # güven puanı
var sevgi := 10.0                   # sevgi puanı
var mutluluk := 50.0
var ofke := 0.0
var korku := 0.0
var hoslanma := 10.0
var yakinlik := 0.0
var guven_tavan := 20.0             # görülen en yüksek güven (kırık güven yavaş toparlanır)
var etki_gecmisi: Dictionary = {}   # kategori -> {zaman, sayac}
var son_yanitlar: Array = []        # tekrar etmemek için son yanıtlar
var hatiralar: Array = []           # oyuncunun son yaptıkları (kategori)
var dusunuyor := false              # niyet analizi sürerken başını eğer

# --- Model düğümleri ---
var _koken: Node3D
var _govde: Node3D
var _bas: Node3D
var _omuz_sag: Node3D
var _omuz_sol: Node3D
var _dirsek_sag: Node3D
var _dirsek_sol: Node3D
var _kalca_sag: Node3D
var _kalca_sol: Node3D
var _diz_sag: Node3D
var _diz_sol: Node3D

# --- Durum ---
var _ev := Vector3.ZERO
var _hedef_konum := Vector3.ZERO
var _bekleme := 0.0
var _faz := 0.0
var _zaman := 0.0
var _yuruyor := false


func _ready() -> void:
	add_to_group("koyluler")
	_ev = global_position
	_hedef_konum = _ev
	_bekleme = randf_range(0.0, BEKLEME_SURESI)

	# 1) Fizik: kapsül gövde (oyuncu içinden geçemez).
	# Kadın 0.93, erkek ± %5; yaşlı biraz kısa.
	var etkin_boy := boy
	if etkin_boy <= 0.01:
		etkin_boy = 0.93 if cinsiyet == 1 else 1.0
	var sekil := CapsuleShape3D.new()
	sekil.radius = 0.32
	sekil.height = 1.7 * etkin_boy
	var carpisma := CollisionShape3D.new()
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, 0.85 * etkin_boy, 0.0)
	add_child(carpisma)

	# 2) FAZ G: açısal, katmanlı kıyafetli insan modeli.
	var sonuc: Dictionary = INSAN_MODELI.olustur(self, {
		"zirhli": giyim == "zirh",
		"kask": false,
		"pelerin": false,
		"cinsiyet": cinsiyet,
		"yas": yas,
		"elbise": elbise,
		"ten": ten,
		"sac": sac,
		"giyim": giyim,
		"zirh": zirh_rengi,
		"boy": boy,
		"tohum": no + 1,
	})
	_koken = sonuc["koken"]
	_govde = sonuc["govde"]
	_bas = sonuc["bas"]
	_omuz_sag = sonuc["omuz_sag"]
	_omuz_sol = sonuc["omuz_sol"]
	_dirsek_sag = sonuc["dirsek_sag"]
	_dirsek_sol = sonuc["dirsek_sol"]
	_kalca_sag = sonuc["kalca_sag"]
	_kalca_sol = sonuc["kalca_sol"]
	_diz_sag = sonuc["diz_sag"]
	_diz_sol = sonuc["diz_sol"]
	_koken.rotation.y = randf_range(0.0, TAU)
	# Uzak köylüyü main.gd toptan gizler. Parça bazında görüş
	# mesafesi kullanılmaz; yoksa gövdenin bazı parçaları erken
	# kaybolur ve karakter içi boş görünür.

	# 3) Gözler: küçük koyu noktalar.
	var goz := StandardMaterial3D.new()
	goz.albedo_color = Color(0.08, 0.07, 0.06)
	goz.roughness = 0.4
	for x: float in [-0.042, 0.042]:
		# FAZ N: hazır küre yerine açısal, düz yüzlü göz.
		var mesh := LOWPOLY.kure_mesh(0.012, 6, 3)
		var parca := MeshInstance3D.new()
		parca.mesh = mesh
		parca.position = Vector3(x, 0.075, -0.096)
		parca.material_override = goz
		_bas.add_child(parca)


# --- FAZ OPT: cizilmeyen koyluyu uyut / uyandir ---
# main.gd her 0.4 saniyede yalnizca en yakin koyluleri cizer. Cizilmeyen
# koylu icin fizik ve animasyon bosuna calismasin.
func uzak_ayarla(deger: bool) -> void:
	if uzak == deger:
		return
	uzak = deger
	set_physics_process(not uzak)
	if uzak:
		velocity = Vector3.ZERO


# FAZ OPT: animasyon bu karede yazilsin mi?
# Uzak koylu daha seyrek yazar; boylece telefon gereksiz düğüm
# yazimi yapmaz. Birikmis delta verilir, animasyon hizi ayni kalir.
func _animasyon_uygula() -> void:
	var aralik := 1
	# Seyrek karede delta zaten 3 kat; ikinci bir seyreltme yapilmaz.
	if not konusuyor and not _seyrek_kare:
		if _oyuncu_uzaklik > ORTA_ANIM:
			aralik = 3
		elif _oyuncu_uzaklik > YAKIN_ANIM:
			aralik = 2
	if aralik > 1 and _anim_sayaci % aralik != 0:
		return
	var d := _anim_delta
	_anim_delta = 0.0
	_animasyon(d)


func _physics_process(delta: float) -> void:
	_oyuncu_uzaklik = 999.0
	if hedef != null and is_instance_valid(hedef) and not konusuyor:
		_oyuncu_uzaklik = global_position.distance_to(hedef.global_position)
	# FAZ E: çok uzaktaki köylü hareket etmez (hız için).
	if _oyuncu_uzaklik > DONMA_MESAFE:
		return
	# FAZ OPT: oyuncudan uzaksa her 3 karede bir çalış.
	# Geçen süre delta ile telafi edilir.
	_seyrek_kare = false
	if _oyuncu_uzaklik > UZAK_MESAFE:
		_seyrek += 1
		if _seyrek % UZAK_ARALIK != 0:
			return
		delta *= float(UZAK_ARALIK)
		_seyrek_kare = true
	_seyrek_calisma += 1

	_anim_sayaci += 1
	_anim_delta += delta
	_zaman += delta

	# FAZ D2: duygular yavaşça yatışır.
	ofke = maxf(0.0, ofke - 0.20 * delta)
	korku = maxf(0.0, korku - 0.08 * delta)
	mutluluk = move_toward(mutluluk, 50.0, 0.06 * delta)



	# 0) FAZ D: konuşma sırasında dur ve oyuncuya dön.
	if konusuyor:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= YERCEKIMI * delta
		else:
			velocity.y = 0.0
		# FAZ OPT: duran koylu icin fizik adimi atlanir.
		if not _duruyor():
			move_and_slide()
		if hedef != null and is_instance_valid(hedef):
			_yuzle(hedef.global_position, delta)
		_animasyon_uygula()
		return

	# 1) Yerçekimi.
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= YERCEKIMI * delta

	# 2) Gezinme. FAZ F: programlı köylü günün saatine göre yer değiştirir.
	if programli:
		_program_guncelle()
	else:
		_bekleme -= delta
		if _bekleme <= 0.0:
			_bekleme = BEKLEME_SURESI + randf_range(0.0, 3.0)
			var aci := randf_range(0.0, TAU)
			var uzak := randf_range(1.5, GEZME_YARICAP)
			_hedef_konum = _ev + Vector3(cos(aci) * uzak, 0.0, sin(aci) * uzak)

	var fark := _hedef_konum - global_position
	fark.y = 0.0
	var mesafe := fark.length()
	var istek := Vector3.ZERO
	if mesafe > 0.4:
		istek = fark.normalized() * YURUME_HIZI
	velocity.x = move_toward(velocity.x, istek.x, IVME * delta)
	velocity.z = move_toward(velocity.z, istek.z, IVME * delta)
	# FAZ OPT: duran koylu icin fizik adimi atlanir. Yerde ve hizsiz
	# koylu move_and_slide cagirmaz; kare suresi duser.
	if not _duruyor():
		move_and_slide()

	_yuruyor = Vector2(velocity.x, velocity.z).length() > 0.2

	# 3) Yön: yürürken gittiği yöne, dururken oyuncuya bakar.
	if _yuruyor:
		_yuzle(global_position + Vector3(velocity.x, 0.0, velocity.z), delta)
	elif hedef != null and is_instance_valid(hedef):
		var oyuncu_fark := hedef.global_position - global_position
		oyuncu_fark.y = 0.0
		if oyuncu_fark.length() < BAKIS_MENZILI:
			_yuzle(hedef.global_position, delta)

	_animasyon_uygula()


# --- FAZ OPT: govde yerinde ve hizsiz mi? ---
func _duruyor() -> bool:
	return is_on_floor() and velocity.length_squared() < DURMA_HIZ2


# --- FAZ F: günlük program ---
# Sabah evde, gündüz işte, akşam meydanda, gece evde.
func _program_guncelle() -> void:
	var saat := 12.0
	if saat_kaynagi != null and is_instance_valid(saat_kaynagi):
		saat = float(saat_kaynagi.call("saat"))
	if absf(saat - _program_saat) < 0.35:
		return
	_program_saat = saat
	if saat < UYANMA_SAATI or saat >= UYKU_SAATI:
		_hedef_konum = ev_noktasi
	elif saat < IS_BASLANGIC:
		_hedef_konum = ev_noktasi
	elif saat < IS_BITIS:
		_hedef_konum = is_noktasi
	else:
		_hedef_konum = toplanma_noktasi


# --- FAZ D: dostluk puanı ekle (0 - 100 arası) ---
func dostluk_ekle(puan: int) -> void:
	dostluk = clampi(dostluk + puan, 0, 100)


# --- Gövdeyi bir noktaya yavaşça çevir ---
func _yuzle(konum: Vector3, delta: float) -> void:
	var fark := konum - global_position
	fark.y = 0.0
	if fark.length() < 0.05:
		return
	var aci := atan2(-fark.x, -fark.z)
	_koken.rotation.y = lerp_angle(_koken.rotation.y, aci,
		minf(1.0, DONUS_HIZI * delta))


# --- FAZ G: prosedürel jest başlat (konuşma, gülme, utanma...) ---
func jest(ad: String, sure: float = 2.5) -> void:
	jest_adi = ad
	_jest_sure = sure


func jest_bitir() -> void:
	jest_adi = ""
	_jest_sure = 0.0


# --- Yürüme, nefes ve baş hareketi ---
func _animasyon(delta: float) -> void:
	if _koken == null:
		return
	var hiz := Vector2(velocity.x, velocity.z).length()
	var oran: float = clampf(hiz / YURUME_HIZI, 0.0, 1.0)
	if hiz > 0.1:
		_faz += delta * (4.2 + hiz * 1.8)

	# FAZ D2: düşünürken başını hafifçe yana eğ.
	if _bas != null:
		var egik := 7.0 if dusunuyor else 0.0
		var kafa_k := minf(1.0, 9.0 * delta)
		_bas.rotation_degrees.z = lerpf(_bas.rotation_degrees.z, egik, kafa_k)

	var bacak: float = sin(_faz) * 28.0 * oran
	var kol: float = -bacak * 0.60
	# FAZ H: daha doğal adım - ikinci harmonik ve kalça salınımı.
	var kalca_sal: float = sin(_faz * 0.5) * 3.0 * (1.0 - oran * 0.3)
	var k: float = minf(1.0, 9.0 * delta)

	_kalca_sag.rotation_degrees.x = lerpf(_kalca_sag.rotation_degrees.x,
		bacak, k)
	_kalca_sol.rotation_degrees.x = lerpf(_kalca_sol.rotation_degrees.x,
		-bacak, k)
	_diz_sag.rotation_degrees.x = lerpf(_diz_sag.rotation_degrees.x,
		maxf(0.0, sin(_faz + 0.6)) * 20.0 * oran, k)
	_diz_sol.rotation_degrees.x = lerpf(_diz_sol.rotation_degrees.x,
		maxf(0.0, sin(_faz + 3.7)) * 20.0 * oran, k)

	# Kollar karşı salınır; dururken hafifçe önde durur.
	var omuz_sag := Vector3(-10.0 + kol, kalca_sal * 0.4, -6.0)
	var omuz_sol := Vector3(-10.0 - kol, -kalca_sal * 0.4, 6.0)
	_omuz_sag.rotation_degrees = _omuz_sag.rotation_degrees.lerp(omuz_sag, k)
	_omuz_sol.rotation_degrees = _omuz_sol.rotation_degrees.lerp(omuz_sol, k)
	_dirsek_sag.rotation_degrees.x = lerpf(_dirsek_sag.rotation_degrees.x,
		-18.0, k)
	_dirsek_sol.rotation_degrees.x = lerpf(_dirsek_sol.rotation_degrees.x,
		-18.0, k)

	# Gövde: adımda hafif iner, dururken nefes alır; yürüyüşte kalça döner.
	var nefes := sin(_zaman * 1.6) * 0.004
	var adim := absf(sin(_faz)) * 0.028 * oran
	_govde.position.y = 0.92 + nefes - adim
	_govde.rotation_degrees.y = lerpf(_govde.rotation_degrees.y, kalca_sal * 0.6, k)
	# Yaşlı köylü biraz öne eğik durur.
	_govde.rotation_degrees.x = lerpf(_govde.rotation_degrees.x,
		(6.0 if yas == 2 else 1.0), k)
	# Baş: hafif bob ve takip.
	if _bas != null:
		_bas.position.y = lerpf(_bas.position.y, 0.63 + nefes * 2.0 - adim * 0.5, k)

	# FAZ G: dururken ağırlık bir bacaktan diğerine geçer.
	var salinim := sin(_zaman * 0.8) * (1.0 - oran)
	_govde.rotation_degrees.z = lerpf(_govde.rotation_degrees.z,
		salinim * 1.6 + kalca_sal * 0.3, k)
	_govde.position.x = lerpf(_govde.position.x, salinim * 0.012, k)

	_jest_guncelle(delta, k)
	_bas_takip(delta, k)


# --- FAZ G: jest duruşları (kollar, baş, gövde) ---
func _jest_guncelle(delta: float, k: float) -> void:
	if _jest_sure > 0.0:
		_jest_sure -= delta
		if _jest_sure <= 0.0:
			jest_adi = ""
	if _omuz_sag == null or _omuz_sol == null:
		return
	var sag := Vector3(-10.0, 0.0, -6.0)
	var sol := Vector3(-10.0, 0.0, 6.0)
	var dirsek_sag := -18.0
	var dirsek_sol := -18.0
	var bas_x := 0.0
	match jest_adi:
		"konusma":
			sag = Vector3(-45.0 + sin(_zaman * 6.0) * 12.0, 0.0, -18.0)
			dirsek_sag = -55.0
			bas_x = sin(_zaman * 5.0) * 4.0
		"gulme":
			sag = Vector3(-30.0, 0.0, -26.0)
			sol = Vector3(-30.0, 0.0, 26.0)
			dirsek_sag = -70.0
			dirsek_sol = -70.0
			bas_x = -12.0 + sin(_zaman * 9.0) * 3.0
		"utanma":
			sag = Vector3(-25.0, 0.0, -4.0)
			sol = Vector3(-25.0, 0.0, 4.0)
			dirsek_sag = -100.0
			dirsek_sol = -100.0
			bas_x = 20.0
		"kirik":
			# Kollar göğüste kavuşur.
			sag = Vector3(-72.0, 28.0, 18.0)
			sol = Vector3(-72.0, -28.0, -18.0)
			dirsek_sag = -108.0
			dirsek_sol = -108.0
			bas_x = 4.0
		"sasirma":
			sag = Vector3(-160.0, 0.0, -10.0)
			sol = Vector3(-160.0, 0.0, 10.0)
			dirsek_sag = -20.0
			dirsek_sol = -20.0
			bas_x = -10.0
		"korku":
			sag = Vector3(-120.0, 0.0, -20.0)
			sol = Vector3(-120.0, 0.0, 20.0)
			dirsek_sag = -80.0
			dirsek_sol = -80.0
			bas_x = 12.0 + sin(_zaman * 20.0) * 2.0
		"denge":
			sag = Vector3(-80.0, 0.0, -45.0)
			sol = Vector3(-80.0, 0.0, 45.0)
			dirsek_sag = -30.0
			dirsek_sol = -30.0
		"sarilma":
			sag = Vector3(-75.0, 0.0, 18.0)
			sol = Vector3(-75.0, 0.0, -18.0)
			dirsek_sag = -55.0
			dirsek_sol = -55.0
			bas_x = -4.0
		"el_tutma":
			sag = Vector3(-70.0, 0.0, -8.0)
			dirsek_sag = -30.0
		"yemek":
			sag = Vector3(-60.0 + sin(_zaman * 5.0) * 18.0, 0.0, -10.0)
			dirsek_sag = -95.0
			bas_x = 6.0
		"uyuma":
			sag = Vector3(0.0, 0.0, -4.0)
			sol = Vector3(0.0, 0.0, 4.0)
			dirsek_sag = -20.0
			dirsek_sol = -20.0
			bas_x = 26.0
		"calisma":
			# Sırayla iner ve kalkar (odun, demir).
			var vurus := absf(sin(_zaman * 3.2))
			sag = Vector3(-95.0 + vurus * 60.0, 0.0, -12.0)
			dirsek_sag = -30.0
			bas_x = 8.0
	_omuz_sag.rotation_degrees = _omuz_sag.rotation_degrees.lerp(sag, k)
	_omuz_sol.rotation_degrees = _omuz_sol.rotation_degrees.lerp(sol, k)
	_dirsek_sag.rotation_degrees.x = lerpf(_dirsek_sag.rotation_degrees.x,
		dirsek_sag, k)
	_dirsek_sol.rotation_degrees.x = lerpf(_dirsek_sol.rotation_degrees.x,
		dirsek_sol, k)
	if _bas != null and jest_adi != "":
		_bas.rotation_degrees.x = lerpf(_bas.rotation_degrees.x, bas_x, k)


# --- FAZ G: başı oyuncuya çevir (gövde dönmeden look-at) ---
func _bas_takip(delta: float, k: float) -> void:
	if _bas == null:
		return
	if hedef == null or not is_instance_valid(hedef) or jest_adi != "":
		_bas.rotation_degrees.y = lerpf(_bas.rotation_degrees.y, 0.0,
			minf(1.0, 6.0 * delta))
		return
	var fark := hedef.global_position - global_position
	fark.y = 0.0
	if fark.length() > BAKIS_MENZILI or fark.length() < 0.2:
		_bas.rotation_degrees.y = lerpf(_bas.rotation_degrees.y, 0.0, k)
		return
	var istenen := atan2(-fark.x, -fark.z)
	var fark_aci := wrapf(istenen - _koken.rotation.y, -PI, PI)
	var aci := clampf(rad_to_deg(fark_aci), -55.0, 55.0)
	_bas.rotation_degrees.y = lerpf(_bas.rotation_degrees.y, aci, k)
