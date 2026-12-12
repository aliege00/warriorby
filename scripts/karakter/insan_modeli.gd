extends RefCounted
class_name InsanModeli
# ============================================================
# FAZ B: ORTAK İNSAN MODELİ
#
# Kutu görünümlü parçalar yerine yumuşak, doğru oranlı bir
# insan gövdesi kurar. Yuvarlak eklemler, kapsül kol ve bacaklar,
# küre göğüs, miğfer kubbesi, pelerin ve zırh plakaları vardır.
#
# Modelin tamamı kodla üretilir. Eklem düğümleri korunur
# (omuz, dirsek, el, kalça, diz); böylece hem düşman yapay zekası
# hem de köylü animasyonu aynı iskeleti kullanır.
#
# Hiçbir parça tek bir kapsül gövde değildir: boyun, omuz, göğüs,
# karın, kalça, uyluk, kaval, ayak, kol ve el ayrı ayrı durur.
# Bütün karakterler yetişkindir.
# ============================================================

const KALCA_Y := 0.92          # gövde düğümünün yerden yüksekliği
const OMUZ_Y := 0.50           # omzun gövdeye göre yüksekliği
const UST_KOL := 0.32          # omuz -> dirsek (metre)
const ON_KOL := 0.30           # dirsek -> el
const UYLUK := 0.42            # kalça -> diz
const KAVAL := 0.40            # diz -> ayak


# --- Modeli kur. Dönen sözlükte eklem düğümleri ve malzemeler var. ---
static func olustur(ebeveyn: Node3D, ayar: Dictionary = {}) -> Dictionary:
	var zirhli: bool = bool(ayar.get("zirhli", true))
	var kask: bool = bool(ayar.get("kask", zirhli))
	var pelerin: bool = bool(ayar.get("pelerin", zirhli))
	var cinsiyet: int = clampi(int(ayar.get("cinsiyet", 0)), 0, 1)
	var yas: int = clampi(int(ayar.get("yas", 1)), 0, 2)
	var elbise: Color = ayar.get("elbise", Color(0.32, 0.27, 0.48))
	var zirh_rengi: Color = ayar.get("zirh", Color(0.56, 0.58, 0.64))
	var ten_rengi: Color = ayar.get("ten", Color(0.58, 0.43, 0.32))
	var sac_rengi: Color = ayar.get("sac", Color(0.14, 0.10, 0.07))
	if yas == 2:
		sac_rengi = Color(0.62, 0.60, 0.56)     # yaşlı: kır saç
		if randi() % 2 == 0:
			sac_rengi = Color(0.70, 0.68, 0.64)

	var kumas := _kopya(Dokular.kumas(elbise))
	var zirh := _kopya(Dokular.zirh(zirh_rengi))
	var deri := _kopya(Dokular.deri())
	var ten := _basit(ten_rengi, 0.0, 0.78)
	var sac := _basit(sac_rengi, 0.0, 0.95)
	var koyu := _basit(Color(0.12, 0.11, 0.10), 0.0, 0.9)

	# Cinsiyet ve yaşa göre oranlar (hepsi yetişkin).
	var omuz_x := 0.30
	var kalca_x := 0.115
	var gogus_genis := 1.0
	if cinsiyet == 1:
		omuz_x = 0.265
		kalca_x = 0.128
		gogus_genis = 0.94
	if yas == 2:
		omuz_x *= 0.97

	var koken := Node3D.new()
	koken.name = "Koken"
	ebeveyn.add_child(koken)

	# --- Gövde (kalça düğümü) ---
	var govde := Node3D.new()
	govde.name = "Govde"
	govde.position = Vector3(0.0, KALCA_Y, 0.0)
	koken.add_child(govde)

	# Kalça ve karın: yuvarlak, kemerli bir gövde.
	_kure(govde, Vector3(0.20, 0.13, 0.15), Vector3(0.0, 0.02, 0.0), kumas)
	_kapsul(govde, 0.155, 0.36, Vector3(0.0, 0.17, 0.0), kumas,
		Vector3(1.0, 1.0, 0.78))
	# Göğüs kafesi: kapsül yumuşak bir gövde verir.
	_kapsul(govde, 0.185, 0.46, Vector3(0.0, 0.36, 0.0),
		zirh if zirhli else kumas,
		Vector3(gogus_genis, 1.0, 0.76))
	# Göğüs plakası: hafif kubbeli zırh. Zırhsızda tunik kumaşı.
	_kure(govde, Vector3(0.205 * gogus_genis, 0.20, 0.10),
		Vector3(0.0, 0.36, -0.115), zirh if zirhli else kumas)
	# Sırt plakası.
	_kure(govde, Vector3(0.19 * gogus_genis, 0.18, 0.07),
		Vector3(0.0, 0.37, 0.12), zirh if zirhli else kumas)

	# Tunik eteği: kalçayı örter.
	_silindir(govde, 0.17, 0.245, 0.30, Vector3(0.0, -0.05, 0.0), kumas)
	# Kemer ve toka.
	_silindir(govde, 0.192, 0.192, 0.065, Vector3(0.0, 0.03, 0.0), deri)
	_kure(govde, Vector3(0.035, 0.03, 0.015), Vector3(0.0, 0.03, -0.16), zirh)

	# Omuz zırhları (gövdeye bağlı; kolları takip etmez).
	if zirhli:
		for x: float in [-omuz_x, omuz_x]:
			_kure(govde, Vector3(0.115, 0.085, 0.115),
				Vector3(x, 0.53, 0.0), zirh)

	# Pelerin: sırtta, hafif eğik kumaş.
	if pelerin:
		var pelerin_mesh := _kutu(govde, Vector3(0.46, 0.68, 0.025),
			Vector3(0.0, 0.10, 0.185), kumas)
		pelerin_mesh.rotation_degrees.x = -5.0

	# Boyun.
	_silindir(govde, 0.058, 0.066, 0.11, Vector3(0.0, 0.625, 0.0), ten)

	# --- Baş ---
	var bas := Node3D.new()
	bas.name = "Bas"
	bas.position = Vector3(0.0, 0.68, 0.0)
	govde.add_child(bas)
	_kure(bas, Vector3(0.105, 0.125, 0.105), Vector3(0.0, 0.075, 0.0), ten)
	# Çene ve alın: yuvarlak yüz.
	_kure(bas, Vector3(0.075, 0.055, 0.075), Vector3(0.0, 0.025, -0.03), ten)

	if kask:
		# Miğfer: kubbe, çember, burun siperi.
		_kure_ust(bas, 0.132, Vector3(0.0, 0.115, 0.0), zirh)
		_silindir(bas, 0.136, 0.136, 0.045, Vector3(0.0, 0.075, 0.0), zirh)
		_kutu(bas, Vector3(0.032, 0.115, 0.032),
			Vector3(0.0, 0.06, -0.125), zirh)
	else:
		# Saç: yarım küre. Kadında ve yaşlıda uzun saç.
		_kure_ust(bas, 0.122, Vector3(0.0, 0.115, 0.01), sac)
		if cinsiyet == 1 or yas == 2:
			_kapsul(bas, 0.085, 0.28, Vector3(0.0, 0.0, 0.075), sac,
				Vector3(1.0, 1.0, 0.7))
		if yas == 2 and cinsiyet == 0:
			# Yaşlı köylü: kısa sakal.
			_kure(bas, Vector3(0.07, 0.07, 0.05),
				Vector3(0.0, -0.005, -0.075), sac)

	# --- Kollar ---
	var sag := _kol(govde, omuz_x, OMUZ_Y, zirh if zirhli else kumas,
		zirh if zirhli else ten, ten, deri, zirhli)
	var sol := _kol(govde, -omuz_x, OMUZ_Y, zirh if zirhli else kumas,
		zirh if zirhli else ten, ten, deri, zirhli)

	# --- Bacaklar ---
	var bacak_sag := _bacak(govde, kalca_x, kumas, zirh, deri, zirhli)
	var bacak_sol := _bacak(govde, -kalca_x, kumas, zirh, deri, zirhli)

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
		"malzemeler": [kumas, zirh, ten, deri],
	}


# --- Tek kol: omuz, dirsek, el ---
static func _kol(govde: Node3D, x: float, y: float, ust_malzeme,
		alt_malzeme, ten, deri, zirhli: bool) -> Dictionary:
	var omuz := Node3D.new()
	omuz.name = "OmuzSag" if x > 0.0 else "OmuzSol"
	omuz.position = Vector3(x, y, 0.0)
	govde.add_child(omuz)
	# Omuz eklemi: yuvarlak.
	_kure(omuz, Vector3(0.072, 0.072, 0.072), Vector3.ZERO, ten)
	# Üst kol: kapsül.
	_kapsul(omuz, 0.055, UST_KOL, Vector3(0.0, -UST_KOL * 0.5, 0.0),
		ust_malzeme)
	# Dirsek.
	var dirsek := Node3D.new()
	dirsek.name = "DirsekSag" if x > 0.0 else "DirsekSol"
	dirsek.position = Vector3(0.0, -UST_KOL, 0.0)
	omuz.add_child(dirsek)
	_kure(dirsek, Vector3(0.06, 0.06, 0.06), Vector3.ZERO, alt_malzeme)
	_kapsul(dirsek, 0.05, ON_KOL, Vector3(0.0, -ON_KOL * 0.5, 0.0),
		alt_malzeme)
	if zirhli:
		# Bilek zırhı.
		_silindir(dirsek, 0.058, 0.05, 0.11,
			Vector3(0.0, -ON_KOL * 0.72, 0.0), alt_malzeme)
	# El.
	var el := Node3D.new()
	el.name = "ElSag" if x > 0.0 else "ElSol"
	el.position = Vector3(0.0, -ON_KOL, 0.0)
	dirsek.add_child(el)
	_kure(el, Vector3(0.05, 0.062, 0.04), Vector3(0.0, -0.045, -0.005), deri)
	return {"omuz": omuz, "dirsek": dirsek, "el": el}


# --- Tek bacak: kalça, diz, ayak ---
static func _bacak(govde: Node3D, x: float, kumas, zirh, deri,
		zirhli: bool) -> Dictionary:
	var kalca := Node3D.new()
	kalca.name = "KalcaSag" if x > 0.0 else "KalcaSol"
	kalca.position = Vector3(x, 0.0, 0.0)
	govde.add_child(kalca)
	_kure(kalca, Vector3(0.088, 0.08, 0.088), Vector3.ZERO, kumas)
	# Uyluk: kapsül.
	_kapsul(kalca, 0.085, UYLUK, Vector3(0.0, -UYLUK * 0.5, 0.0),
		zirh if zirhli else kumas)
	# Diz.
	var diz := Node3D.new()
	diz.name = "DizSag" if x > 0.0 else "DizSol"
	diz.position = Vector3(0.0, -UYLUK, 0.0)
	kalca.add_child(diz)
	_kure(diz, Vector3(0.072, 0.072, 0.072), Vector3.ZERO,
		zirh if zirhli else kumas)
	_kapsul(diz, 0.064, KAVAL, Vector3(0.0, -KAVAL * 0.5, 0.0),
		zirh if zirhli else deri)
	if zirhli:
		# Kaval zırhı ve dizlik.
		_silindir(diz, 0.07, 0.064, 0.20,
			Vector3(0.0, -KAVAL * 0.55, 0.0), zirh)
		_kure(diz, Vector3(0.058, 0.05, 0.035),
			Vector3(0.0, -0.02, -0.07), zirh)
	# Ayak: yuvarlak bot.
	_kure(diz, Vector3(0.075, 0.055, 0.145),
		Vector3(0.0, -KAVAL - 0.005, -0.045), deri)
	return {"kalca": kalca, "diz": diz}


# ============================================================
# KÜÇÜK PARÇA YARDIMCILARI
# ============================================================
static func _kopya(malzeme: Material) -> Material:
	# Her karakter kendi malzemesini kullanır; vuruşta tek karakter parlar.
	# FAZ E: malzeme artık ShaderMaterial olabilir.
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


static func _kapsul(ebeveyn: Node3D, yaricap: float, boy: float,
		konum: Vector3, malzeme: Material,
		olcek: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = yaricap
	mesh.height = maxf(boy, yaricap * 2.0 + 0.01)
	mesh.radial_segments = 12
	mesh.rings = 4
	var parca := _parca(ebeveyn, mesh, konum, malzeme)
	parca.scale = olcek
	return parca


static func _silindir(ebeveyn: Node3D, ust: float, alt: float, boy: float,
		konum: Vector3, malzeme: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = ust
	mesh.bottom_radius = alt
	mesh.height = boy
	mesh.radial_segments = 14
	return _parca(ebeveyn, mesh, konum, malzeme)


static func _kure(ebeveyn: Node3D, olcek: Vector3, konum: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	var parca := _parca(ebeveyn, mesh, konum, malzeme)
	parca.scale = olcek
	return parca


static func _kure_ust(ebeveyn: Node3D, yaricap: float, konum: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = yaricap
	mesh.height = yaricap * 2.0
	mesh.is_hemisphere = true
	mesh.radial_segments = 14
	mesh.rings = 5
	return _parca(ebeveyn, mesh, konum, malzeme)


static func _kutu(ebeveyn: Node3D, boyut: Vector3, konum: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = boyut
	return _parca(ebeveyn, mesh, konum, malzeme)
