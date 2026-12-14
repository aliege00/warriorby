extends RefCounted
class_name InsanModeli
# ============================================================
# FAZ G: ORTAK AÇISAL İNSAN ÜRETECİ
#
# Bütün köylüler, düşmanlar ve oyuncu kolları aynı üreteçten gelir.
# Kapsül yoktur: gövde, baş, kol ve bacaklar az yüzlü (açısal)
# kutular ve 6-8 kenarlı silindirlerden kurulur. PS1 görünümüne
# uyar. Parçalar ayrı ayrı durur; eklem düğümleri korunur
# (omuz, dirsek, el, kalça, diz) ki animasyon aynı iskeleti kullansın.
#
# Oranlar gerçekçidir: kafa 1/7.5 boy, omuz-bel-kalça oranı
# cinsiyete göre değişir. Bütün karakterler yetişkindir.
# Kadınlar oyuncu boyunun yaklaşık %93'ü kadardır.
# Erkekler oyuncu boyundadır (± %5).
#
# Kıyafet katman katmandır: tunik, gömlek, etek, elbise, gecelik,
# köy kıyafeti, iş önlüğü ve zırh. Renk ve parça çalışma anında
# değişebilir (kiyafet_renk / kiyafet_goster).
#
# assets/models/karakterler/ içinde aynı adlı .glb varsa onu
# kullanmak için glb_yukle() hazırdır; yoksa üreteç kullanılır.
# ============================================================

const BOY := 1.80               # oyuncu boyu (metre), ölçek tabanı
const KALCA_Y := 0.94           # kalça düğümünün yerden yüksekliği
const OMUZ_Y := 0.50            # omzun kalçaya göre yüksekliği
const UST_KOL := 0.31           # omuz -> dirsek
const ON_KOL := 0.29            # dirsek -> el
const UYLUK := 0.44             # kalça -> diz
const KAVAL := 0.41             # diz -> ayak
const KADIN_BOY := 0.93         # kadın / oyuncu boy oranı
const ERKEK_BOY_MIN := 0.95
const ERKEK_BOY_MAX := 1.05
const GLB_KLASOR := "res://assets/models/karakterler/"
const LOWPOLY := preload("res://scripts/modeller/lowpoly_insa.gd")
const KARAKTER_URETICI := preload("res://scripts/karakter/karakter_uretici.gd")

const GIYIMLER := ["tunik", "gomlek", "etek", "elbise", "gecelik",
	"koy", "onluk", "zirh"]


# --- Modeli kur. Dönen sözlükte eklem düğümleri ve kıyafet var. ---
static func olustur(ebeveyn: Node3D, ayar: Dictionary = {}) -> Dictionary:
	var zirhli: bool = bool(ayar.get("zirhli", false))
	var kask: bool = bool(ayar.get("kask", zirhli))
	var pelerin: bool = bool(ayar.get("pelerin", zirhli))
	var sovalye: bool = bool(ayar.get("sovalye", false))
	var cinsiyet: int = clampi(int(ayar.get("cinsiyet", 0)), 0, 1)
	var yas: int = clampi(int(ayar.get("yas", 1)), 0, 2)
	var giyim: String = str(ayar.get("giyim", "zirh" if zirhli else "tunik"))
	if not GIYIMLER.has(giyim):
		giyim = "tunik"
	if giyim == "zirh":
		zirhli = true
		kask = bool(ayar.get("kask", true))
	var elbise: Color = ayar.get("elbise", Color(0.32, 0.27, 0.48))
	var zirh_rengi: Color = ayar.get("zirh", Color(0.56, 0.58, 0.64))
	var ten_rengi: Color = ayar.get("ten", Color(0.58, 0.43, 0.32))
	var sac_rengi: Color = ayar.get("sac", Color(0.14, 0.10, 0.07))
	# Kadın oyuncunun %93'ü, erkek oyuncu boyu ± %5.
	var boy: float = float(ayar.get("boy", 0.0))
	if boy <= 0.01:
		if cinsiyet == 1:
			boy = KADIN_BOY
		else:
			var r := RandomNumberGenerator.new()
			r.seed = int(ayar.get("tohum", 7)) + yas * 31 + int(elbise.r * 255.0)
			boy = r.randf_range(ERKEK_BOY_MIN, ERKEK_BOY_MAX)
	if yas == 2:
		boy *= 0.97                            # yaşlılar biraz kısalır
		sac_rengi = Color(0.66, 0.64, 0.60)

	var kumas := _kopya(Dokular.kumas(elbise))
	var zirh := _kopya(Dokular.zirh(zirh_rengi))
	var deri := _kopya(Dokular.deri())
	var ten := _basit(ten_rengi, 0.0, 0.78)
	var sac := _basit(sac_rengi, 0.0, 0.95)
	var koyu := _basit(Color(0.10, 0.09, 0.08), 0.0, 0.9)
	# FAZ N: tek skinned gövde mesh'i için ortak malzeme.
	var karakter_mat := _kopya(Dokular.karakter())

	# --- Cinsiyete göre ölçüler ---
	var olcu := olculer(cinsiyet)
	var omuz_x: float = olcu["omuz_x"]
	var gogus_g: float = olcu["gogus"]
	var bel_g: float = olcu["bel"]
	var kalca_g: float = olcu["kalca"]

	var koken := Node3D.new()
	koken.name = "Koken"
	koken.scale = Vector3.ONE * boy
	ebeveyn.add_child(koken)

	# FAZ G: assets/models/karakterler/ içinde .glb varsa onu kullan.
	# İskelet yine kurulur; böylece animasyon ve eklemler çalışır.
	var glb: Node3D = null
	var model_adi := str(ayar.get("model", ""))
	if model_adi != "":
		glb = glb_yukle(model_adi)
	if glb != null:
		glb.name = "GlbModel"
		koken.add_child(glb)

	# --- Gövde (kalça düğümü) ---
	var govde := Node3D.new()
	govde.name = "Govde"
	govde.position = Vector3(0.0, KALCA_Y, 0.0)
	koken.add_child(govde)

	# Kalça: açısal blok.
	_kutu(govde, Vector3(kalca_g, 0.17, 0.20), Vector3(0.0, 0.01, 0.0), kumas)
	# Bel: daha dar blok (kadında ince).
	_kutu(govde, Vector3(bel_g, 0.18, 0.185), Vector3(0.0, 0.17, 0.0), kumas)
	# Göğüs: iki kademeli blok, omuzda genişler.
	_kutu(govde, Vector3(gogus_g * 0.9, 0.16, 0.19),
		Vector3(0.0, 0.32, 0.0), kumas)
	_kutu(govde, Vector3(gogus_g, 0.14, 0.20),
		Vector3(0.0, 0.45, 0.0), kumas if not zirhli else zirh)

	# Kıyafet katmanları (etek, önlük, zırh plakaları, pelerin).
	var kiyafet: Array = []
	_kiyafet_katmanlari(govde, giyim, cinsiyet, kumas, zirh, deri, kiyafet)

	# Kemer ve toka.
	_kutu(govde, Vector3(kalca_g + 0.015, 0.055, 0.20),
		Vector3(0.0, 0.075, 0.0), deri)
	_kutu(govde, Vector3(0.045, 0.04, 0.014), Vector3(0.0, 0.075, -0.105), zirh)

	# Pelerin: sırtta açısal kumaş.
	if pelerin:
		var pelerin_mesh := _kutu(govde, Vector3(gogus_g + 0.10, 0.72, 0.022),
			Vector3(0.0, 0.10, 0.115), kumas)
		pelerin_mesh.rotation_degrees.x = -5.0
		pelerin_mesh.name = "Pelerin"
		kiyafet.append(pelerin_mesh)

	# Boyun (6 kenarlı).
	_silindir(govde, 0.056, 0.062, 0.10, Vector3(0.0, 0.585, 0.0), ten, 6)

	# --- Baş ---
	var bas := Node3D.new()
	bas.name = "Bas"
	bas.position = Vector3(0.0, 0.63, 0.0)
	govde.add_child(bas)
	# 8 yüzlü kafa: PS1'e uygun açısal.
	_kure(bas, Vector3(0.098, 0.118, 0.098), Vector3(0.0, 0.105, 0.0), ten, 10, 5)
	# Yanaklar: hafif çıkıntı.
	for x: float in [-0.072, 0.072]:
		_kutu(bas, Vector3(0.028, 0.055, 0.026), Vector3(x, 0.062, -0.072), ten)

	# Gözler: kadın daha büyük ve parlak, erkek daha küçük.
	var goz_boy := 0.016 if cinsiyet == 1 else 0.013
	var goz_mat := _basit(Color(0.10, 0.08, 0.06), 0.0, 0.35)
	for x: float in [-0.040, 0.040]:
		var goz := _kure(bas, Vector3(goz_boy, goz_boy, goz_boy * 0.6),
			Vector3(x, 0.105, -0.092), goz_mat, 8, 4)
		goz.name = "Goz"
	# Kadınlara hafif kirpik (ince çizgi).
	if cinsiyet == 1:
		for x: float in [-0.040, 0.040]:
			_kutu(bas, Vector3(0.026, 0.006, 0.006),
				Vector3(x, 0.118, -0.098), sac)
	# Erkeklere belirgin çene (zaten var, biraz güçlendir).
	if cinsiyet == 0:
		_kutu(bas, Vector3(0.10, 0.03, 0.03), Vector3(0.0, -0.012, -0.095), ten)
	# Çene çıkıntısı: daha belirgin.
	_kutu(bas, Vector3(0.085, 0.055, 0.045), Vector3(0.0, 0.012, -0.085), ten)
	# Çene: dar blok.
	_kutu(bas, Vector3(0.115, 0.075, 0.10), Vector3(0.0, 0.035, -0.012), ten)
	# Burun ve kulaklar.
	_kutu(bas, Vector3(0.026, 0.045, 0.030), Vector3(0.0, 0.09, -0.10), ten)
	for x: float in [-0.098, 0.098]:
		_kutu(bas, Vector3(0.018, 0.045, 0.030), Vector3(x, 0.10, 0.0), ten)

	if kask:
		_sovalye_kask(bas, zirh, sovalye)
	else:
		_sac(bas, sac, cinsiyet, yas)

	# --- Kollar ---
	var sag := _kol(govde, omuz_x, OMUZ_Y, zirhli, zirh, kumas, ten, deri)
	var sol := _kol(govde, -omuz_x, OMUZ_Y, zirhli, zirh, kumas, ten, deri)

	# --- Bacaklar ---
	var bacak_sag := _bacak(govde, kalca_g * 0.38, zirhli, zirh, kumas, deri)
	var bacak_sol := _bacak(govde, -kalca_g * 0.38, zirhli, zirh, kumas, deri)

	# --- FAZ N: ortak iskelet + tek skinned mesh ---
	var iskelet_verisi: Dictionary = {}
	if glb == null:
		var kemikler := [
			{"ad": "govde", "ebeveyn": -1, "dugum": govde},
			{"ad": "bas", "ebeveyn": 0, "dugum": bas},
			{"ad": "omuz_sag", "ebeveyn": 0, "dugum": sag["omuz"]},
			{"ad": "dirsek_sag", "ebeveyn": 2, "dugum": sag["dirsek"]},
			{"ad": "el_sag", "ebeveyn": 3, "dugum": sag["el"]},
			{"ad": "omuz_sol", "ebeveyn": 0, "dugum": sol["omuz"]},
			{"ad": "dirsek_sol", "ebeveyn": 5, "dugum": sol["dirsek"]},
			{"ad": "el_sol", "ebeveyn": 6, "dugum": sol["el"]},
			{"ad": "kalca_sag", "ebeveyn": 0, "dugum": bacak_sag["kalca"]},
			{"ad": "diz_sag", "ebeveyn": 8, "dugum": bacak_sag["diz"]},
			{"ad": "kalca_sol", "ebeveyn": 0, "dugum": bacak_sol["kalca"]},
			{"ad": "diz_sol", "ebeveyn": 10, "dugum": bacak_sol["diz"]},
		]
		iskelet_verisi = KARAKTER_URETICI.birlestir(koken, kemikler,
			["Etek", "Onluk", "Pelerin", "OmuzZirhi", "Kask"],
			karakter_mat)
	else:
		# GLB yüklendiyse üreteç görünmez olur (iskelet yine durur).
		_gorunumu_gizle(koken)

	return {
		"koken": koken,
		"govde": govde,
		"bas": bas,
		"omuz_sag": sag["omuz"],
		"dirsek_sag": sag["dirsek"],
		"el_sag": sag["el"],
		"omuz_sol": sol["omuz"],
		"dirsek_sol": sol["dirsek"],
		"el_sol": sol["el"],
		"kalca_sag": bacak_sag["kalca"],
		"diz_sag": bacak_sag["diz"],
		"kalca_sol": bacak_sol["kalca"],
		"diz_sol": bacak_sol["diz"],
		"boy": boy,
		"giyim": giyim,
		"kiyafet_dugumleri": kiyafet,
		"kumas": kumas,
		"zirh": zirh,
		"deri": deri,
		"ten": ten,
		"sac": sac,
		"malzemeler": [karakter_mat, zirh, ten, deri],
		"glb": glb,
		"iskelet": iskelet_verisi.get("iskelet", null),
		"mesh": iskelet_verisi.get("mesh", null),
		"ucgen": int(iskelet_verisi.get("ucgen", 0)),
	}


# --- Cinsiyete göre gövde ölçüleri (test için ayrı, saf fonksiyon) ---
# Erkek: geniş omuz, dar kalça. Kadın: dar omuz, belirgin bel, geniş
# kalça. Abartı yok; yalnızca doğal silüet.
static func olculer(cinsiyet: int) -> Dictionary:
	if cinsiyet == 1:
		# Kadın: dar omuz, ince bel, geniş kalça, daha narin.
		return {"omuz_x": 0.15, "gogus": 0.29, "bel": 0.20, "kalca": 0.325}
	# Erkek: geniş omuz, dar kalça, V silüet.
	return {"omuz_x": 0.205, "gogus": 0.35, "bel": 0.26, "kalca": 0.285}


# --- Üreteç parçalarını gizle (GLB varsa) ---
static func _gorunumu_gizle(dugum: Node) -> void:
	for cocuk in dugum.get_children():
		if cocuk is MeshInstance3D:
			(cocuk as MeshInstance3D).visible = false
		else:
			_gorunumu_gizle(cocuk)


# ============================================================
# KIYAFET KATMANLARI
# ============================================================
static func _kiyafet_katmanlari(govde: Node3D, giyim: String, cinsiyet: int,
		kumas: Material, zirh: Material, deri: Material, liste: Array) -> void:
	var etek_boy := 0.0
	match giyim:
		"etek":
			etek_boy = 0.48
			_kutu(govde, Vector3(0.24, 0.20, 0.20), Vector3(0.0, 0.35, 0.0), kumas)
		"elbise":
			etek_boy = 0.66
		"gecelik":
			etek_boy = 0.74
		"tunik", "koy", "onluk", "gomlek":
			etek_boy = 0.34
		"zirh":
			# Zırh plakaları: göğüs, sırt, omuz ve kalça.
			_kutu(govde, Vector3(0.30, 0.30, 0.055),
				Vector3(0.0, 0.40, -0.10), zirh)
			_kutu(govde, Vector3(0.28, 0.26, 0.045),
				Vector3(0.0, 0.38, 0.10), zirh)
			_kutu(govde, Vector3(0.32, 0.10, 0.21),
				Vector3(0.0, 0.05, 0.0), zirh)
			for x: float in [-0.17, 0.17]:
				var omuz := _kutu(govde, Vector3(0.13, 0.09, 0.16),
					Vector3(x, 0.53, 0.0), zirh)
				omuz.rotation_degrees.z = -18.0 * signf(x)
				omuz.name = "OmuzZirhi"
			# Önlük plakaları (tasset).
			_kutu(govde, Vector3(0.20, 0.16, 0.03),
				Vector3(0.0, -0.06, -0.10), zirh)
	# Tunik/gömlek kıvrımları (kumaşta hafif dikey çizgiler).
	if giyim != "zirh":
		for i in 2:
			_kutu(govde, Vector3(0.018, 0.30, 0.012),
				Vector3(-0.03 + float(i) * 0.06, 0.22, -0.105), kumas)

	if etek_boy > 0.0:
		# Etek: aşağı doğru genişleyen 8 kenarlı silindir.
		var ust := 0.16 if cinsiyet == 1 else 0.17
		var alt := ust + 0.10
		if giyim == "gecelik" or giyim == "elbise":
			alt = ust + 0.14
		var etek := _silindir(govde, ust, alt, etek_boy,
			Vector3(0.0, -etek_boy * 0.5 + 0.06, 0.0), kumas, 10)
		# Etek kıvrımları (3 kat).
		for i in 3:
			var aci := float(i) * 120.0
			var kivrim := _kutu(govde, Vector3(0.025, etek_boy * 0.85, 0.03),
				Vector3(sin(deg_to_rad(aci)) * (ust + 0.02),
					-etek_boy * 0.42 + 0.06,
					cos(deg_to_rad(aci)) * (ust + 0.02)), kumas)
			kivrim.rotation_degrees.y = aci
		etek.name = "Etek"
		liste.append(etek)
	if giyim == "onluk":
		# İş önlüğü: göğüsten eteğe uzanan deri parça.
		var onluk := _kutu(govde, Vector3(0.22, 0.52, 0.020),
			Vector3(0.0, 0.16, -0.105), deri)
		onluk.name = "Onluk"
		liste.append(onluk)
		_kutu(govde, Vector3(0.02, 0.20, 0.02),
			Vector3(0.09, 0.47, -0.10), deri)
	if giyim == "gomlek":
		# Gömlek yakası.
		_kutu(govde, Vector3(0.12, 0.06, 0.10), Vector3(0.0, 0.55, -0.02), kumas)


# --- Miğfer: kapalı yüz, ince görüş yarığı, burun siperi ---
static func _sovalye_kask(bas: Node3D, zirh: Material, sovalye: bool) -> void:
	var migfer := Node3D.new()
	migfer.name = "Kask"
	bas.add_child(migfer)
	_kutu(migfer, Vector3(0.235, 0.20, 0.235), Vector3(0.0, 0.115, 0.0), zirh)
	# Tepe: açısal piramit.
	var tepe := LOWPOLY.piramit_mesh(0.135, 0.09, 4)
	_parca(migfer, tepe, Vector3(0.0, 0.255, 0.0), zirh)
	# Görüş yarığı: koyu ince blok.
	var koyu := _basit(Color(0.05, 0.05, 0.06), 0.0, 0.9)
	_kutu(migfer, Vector3(0.20, 0.022, 0.015), Vector3(0.0, 0.13, -0.122), koyu)
	# Burun siperi ve yanak plakaları.
	_kutu(migfer, Vector3(0.030, 0.13, 0.030), Vector3(0.0, 0.055, -0.125), zirh)
	for x: float in [-0.10, 0.10]:
		_kutu(migfer, Vector3(0.030, 0.14, 0.10), Vector3(x, 0.05, -0.07), zirh)
	if sovalye:
		# Şövalye sorgucu.
		_kutu(migfer, Vector3(0.018, 0.10, 0.16), Vector3(0.0, 0.30, 0.0), zirh)


# --- Saç: açısal bloklar. Kadın ve yaşlıda uzun. ---
static func _sac(bas: Node3D, sac: Material, cinsiyet: int, yas: int) -> void:
	_kure(bas, Vector3(0.104, 0.09, 0.104), Vector3(0.0, 0.16, 0.008), sac, 8, 3)
	if cinsiyet == 1 or yas == 2:
		_kutu(bas, Vector3(0.20, 0.22, 0.075), Vector3(0.0, 0.06, 0.085), sac)
	if cinsiyet == 1:
		# Kadın: uzun saç - arka panel + yan tutamlar + topuz.
		_kutu(bas, Vector3(0.16, 0.26, 0.06), Vector3(0.0, 0.0, 0.10), sac)
		for x: float in [-0.095, 0.095]:
			_kutu(bas, Vector3(0.03, 0.20, 0.04), Vector3(x, 0.05, 0.095), sac)
		# Toplanmış saç: arkada küçük topuz.
		_kure(bas, Vector3(0.06, 0.07, 0.06), Vector3(0.0, 0.17, 0.13), sac, 6, 3)
	if yas == 2 and cinsiyet == 0:
		_kutu(bas, Vector3(0.12, 0.09, 0.045), Vector3(0.0, -0.005, -0.085), sac)


# --- Tek kol: omuz, dirsek, el (açısal) ---
static func _kol(govde: Node3D, x: float, y: float, zirhli: bool,
		zirh: Material, kumas: Material, ten: Material, deri: Material) -> Dictionary:
	var omuz := Node3D.new()
	omuz.name = "OmuzSag" if x > 0.0 else "OmuzSol"
	omuz.position = Vector3(x, y, 0.0)
	govde.add_child(omuz)
	# Omuz eklemi: 6 yüzlü top.
	_kure(omuz, Vector3(0.062, 0.062, 0.062), Vector3.ZERO,
		zirh if zirhli else kumas, 6, 3)
	# Üst kol: 6 kenarlı, aşağı doğru daralan.
	_silindir(omuz, 0.052, 0.045, UST_KOL, Vector3(0.0, -UST_KOL * 0.5, 0.0),
		zirh if zirhli else kumas, 6)
	var dirsek := Node3D.new()
	dirsek.name = "DirsekSag" if x > 0.0 else "DirsekSol"
	dirsek.position = Vector3(0.0, -UST_KOL, 0.0)
	omuz.add_child(dirsek)
	_kutu(dirsek, Vector3(0.085, 0.075, 0.085), Vector3.ZERO, ten)
	# Ön kol: ten rengi (kısa kollu kıyafet).
	_silindir(dirsek, 0.044, 0.036, ON_KOL, Vector3(0.0, -ON_KOL * 0.5, 0.0),
		zirh if zirhli else ten, 6)
	if zirhli:
		_silindir(dirsek, 0.055, 0.048, 0.12,
			Vector3(0.0, -ON_KOL * 0.72, 0.0), zirh, 6)
	var el := Node3D.new()
	el.name = "ElSag" if x > 0.0 else "ElSol"
	el.position = Vector3(0.0, -ON_KOL, 0.0)
	dirsek.add_child(el)
	# El: avuç + dört parmak + başparmak.
	_kutu(el, Vector3(0.072, 0.045, 0.062), Vector3(0.0, -0.012, -0.005), deri)
	for i in 4:
		_kutu(el, Vector3(0.013, 0.062, 0.016),
			Vector3(-0.026 + float(i) * 0.017, -0.062, -0.018), deri)
	# Başparmak.
	_kutu(el, Vector3(0.016, 0.040, 0.020), Vector3(0.040, -0.030, 0.005), deri)
	# Bilek.
	_silindir(dirsek, 0.038, 0.036, 0.04, Vector3(0.0, -ON_KOL + 0.02, 0.0), ten if not zirhli else zirh, 8)
	return {"omuz": omuz, "dirsek": dirsek, "el": el}


# --- Tek bacak: kalça, diz, ayak ---
static func _bacak(govde: Node3D, x: float, zirhli: bool, zirh: Material,
		kumas: Material, deri: Material) -> Dictionary:
	var kalca := Node3D.new()
	kalca.name = "KalcaSag" if x > 0.0 else "KalcaSol"
	kalca.position = Vector3(x, 0.0, 0.0)
	govde.add_child(kalca)
	_kutu(kalca, Vector3(0.13, 0.10, 0.14), Vector3.ZERO, kumas)
	# Uyluk: 6 kenarlı, dize doğru daralan.
	_silindir(kalca, 0.075, 0.060, UYLUK, Vector3(0.0, -UYLUK * 0.5, 0.0),
		zirh if zirhli else kumas, 6)
	var diz := Node3D.new()
	diz.name = "DizSag" if x > 0.0 else "DizSol"
	diz.position = Vector3(0.0, -UYLUK, 0.0)
	kalca.add_child(diz)
	_kutu(diz, Vector3(0.095, 0.07, 0.095), Vector3.ZERO, zirh if zirhli else kumas)
	_silindir(diz, 0.058, 0.045, KAVAL, Vector3(0.0, -KAVAL * 0.5, 0.0),
		zirh if zirhli else deri, 6)
	if zirhli:
		_kutu(diz, Vector3(0.075, 0.06, 0.035),
			Vector3(0.0, -0.03, -0.06), zirh)
	# Ayak: açısal bot + burun + topuk.
	_kutu(diz, Vector3(0.115, 0.08, 0.26),
		Vector3(0.0, -KAVAL - 0.005, -0.055), deri)
	_kutu(diz, Vector3(0.105, 0.055, 0.10),
		Vector3(0.0, -KAVAL - 0.025, -0.165), deri)
	_kutu(diz, Vector3(0.095, 0.065, 0.06),
		Vector3(0.0, -KAVAL + 0.01, 0.055), deri)
	return {"kalca": kalca, "diz": diz}


# ============================================================
# KIYAFET DEĞİŞTİRME
# ============================================================
# Bir kıyafet parçasının rengini değiştir: "kumas", "zirh", "deri".
static func kiyafet_renk(veri: Dictionary, parca: String, renk: Color) -> bool:
	if not veri.has(parca):
		return false
	var malzeme = veri[parca]
	if malzeme is StandardMaterial3D:
		(malzeme as StandardMaterial3D).albedo_color = renk
		return true
	if malzeme is ShaderMaterial:
		(malzeme as ShaderMaterial).set_shader_parameter("renk", renk)
		return true
	return false


# Bir kıyafet katmanını göster / gizle: "Etek", "Onluk", "Pelerin".
static func kiyafet_goster(veri: Dictionary, parca: String, acik: bool) -> bool:
	var bulundu := false
	for dugum in veri.get("kiyafet_dugumleri", []):
		if dugum == null or not is_instance_valid(dugum):
			continue
		if str(dugum.name) == parca or (parca == "pelerin" and str(dugum.name) == "Pelerin"):
			dugum.visible = acik
			bulundu = true
	return bulundu


# --- assets/models/karakterler/ içindeki .glb dosyasını yükle ---
# Dosya yoksa null döner; çağıran üretece devam eder.
static func glb_yukle(ad: String) -> Node3D:
	var yol := GLB_KLASOR + ad + ".glb"
	if not ResourceLoader.exists(yol):
		return null
	var sahne = load(yol)
	if sahne == null or not (sahne is PackedScene):
		return null
	var dugum = (sahne as PackedScene).instantiate()
	if dugum is Node3D:
		return dugum as Node3D
	if dugum != null:
		dugum.queue_free()
	return null


# ============================================================
# KÜÇÜK PARÇA YARDIMCILARI
# ============================================================
static func _kopya(malzeme: Material) -> Material:
	return malzeme.duplicate() as Material


static func _basit(renk: Color, metalik: float,
		puruzluluk: float) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.metallic = metalik
	malzeme.roughness = puruzluluk
	return malzeme


static func _parca(ebeveyn: Node3D, mesh: Mesh, konum: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca


static func _kutu(ebeveyn: Node3D, boyut: Vector3, konum: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = boyut
	return _parca(ebeveyn, mesh, konum, malzeme)


static func _silindir(ebeveyn: Node3D, ust: float, alt: float, boy: float,
		konum: Vector3, malzeme: Material,
		kenar: int = 6) -> MeshInstance3D:
	# FAZ N: hazır CylinderMesh yerine açısal prizma.
	var mesh := LOWPOLY.prizma_mesh(ust, alt, boy, clampi(kenar, 3, 8))
	return _parca(ebeveyn, mesh, konum, malzeme)


static func _kure(ebeveyn: Node3D, olcek: Vector3, konum: Vector3,
		malzeme: Material, kenar: int = 8, halka: int = 4) -> MeshInstance3D:
	# FAZ N: hazır SphereMesh yerine açısal, düz yüzlü küre.
	var mesh := LOWPOLY.kure_mesh(1.0, clampi(kenar, 6, 10),
		clampi(halka, 3, 5))
	var parca := _parca(ebeveyn, mesh, konum, malzeme)
	parca.scale = olcek
	return parca
