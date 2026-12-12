extends SceneTree
# ============================================================
# FAZ F TESTLERİ
# 3 km dünya, 800 m patika, ev/köylü üreteci, gün-gece,
# hava, parça yükleme ve kılıç kını başsız (headless) denenir.
# Görüntü, dokunma, gece karanlığı ve telefon hızı burada
# test EDİLEMEZ.
# ============================================================

const GUN_DONGUSU := preload("res://scripts/dunya/gun_dongusu.gd")
const KOY_URETICI := preload("res://scripts/dunya/koy_uretici.gd")
const DUNYA_DILIMI := preload("res://scripts/dunya/dunya_dilimi.gd")
const KILIC := preload("res://scripts/player/kilic.gd")

var hata := 0
var kontrol := 0


func _initialize() -> void:
	call_deferred("_calis")


func _kontrol(ad: String, kosul: bool) -> void:
	kontrol += 1
	if kosul:
		print("OK   ", ad)
	else:
		hata += 1
		print("HATA ", ad)


func _calis() -> void:
	await process_frame

	# 1) Dünya ve patika.
	var ana_betik := load("res://scripts/main.gd")
	var sabitler: Dictionary = ana_betik.get_script_constant_map()
	_kontrol("dünya 3 x 3 km", is_equal_approx(
		float(sabitler["DUNYA_BOYU"]), 3000.0))
	var kuleler: Array = sabitler["KULELER"]
	_kontrol("dünyada tek kule", kuleler.size() == 1)
	var kule: Dictionary = kuleler[0]
	_kontrol("kule köyden çok uzak", absf(float(kule["konum"].y)) >= 600.0)
	var yollar: Array = sabitler["YOLLAR"]
	var toplam := 0.0
	for yol in yollar:
		var a: Vector3 = yol[0]
		var b: Vector3 = yol[1]
		toplam += a.distance_to(b)
	print("     patika uzunluğu: ", snappedf(toplam, 0.1), " m")
	_kontrol("patika yaklaşık 800 m", toplam >= 750.0 and toplam <= 900.0)

	# 2) Parametreli ev üreteci: 25-35 bina.
	var evler: Array = KOY_URETICI.evler()
	_kontrol("ev sayısı 25-35", evler.size() >= 25 and evler.size() <= 35)
	_kontrol("ev üreteci aynı tohumla aynı", str(evler[3]) == str(KOY_URETICI.evler()[3]))
	var boyut_farkli := false
	for i in range(1, evler.size()):
		if not is_equal_approx(float(evler[i]["g"]), float(evler[0]["g"])):
			boyut_farkli = true
			break
	_kontrol("ev boyutları değişir", boyut_farkli)

	# 3) Köylüler: 50-60, ilk köylü muhtar.
	var koyler: Array = KOY_URETICI.koyluler()
	_kontrol("köylü sayısı 50-60", koyler.size() >= 50 and koyler.size() <= 60)
	_kontrol("ilk köylü muhtar", str(koyler[0]["ad"]).begins_with("Muhtar"))
	_kontrol("muhtar programlı değil", bool(koyler[0]["program"]) == false)
	_kontrol("köylü program noktaları var", koyler[1].has("ev")
		and koyler[1].has("is") and koyler[1].has("toplanma"))

	# 4) Gün-gece: akşam başlar, prolog hızlı, normal oyun 5 dakika.
	var ortam := Environment.new()
	var gokyuzu := Sky.new()
	gokyuzu.sky_material = ProceduralSkyMaterial.new()
	ortam.sky = gokyuzu
	var gunes := DirectionalLight3D.new()
	root.add_child(gunes)
	var gun := GUN_DONGUSU.new()
	root.add_child(gun)
	gun.call("baslat", ortam, gunes, 17.6)
	_kontrol("oyun akşam başlar", absf(float(gun.call("saat")) - 17.6) < 0.05)
	_kontrol("prolog zaman çarpanı açık", bool(gun.prolog))
	gun.call("guncelle", 30.0)
	var prolog_saat := float(gun.call("saat"))
	_kontrol("prolog zamanı hızlandırır", absf(prolog_saat - 17.6) > 1.5)
	gun.call("prolog_bitir")
	var once := float(gun.zaman)
	gun.call("guncelle", 30.0)
	var gecen := fposmod(float(gun.zaman) - once, 1.0)
	print("     30 saniyede gün oranı: ", snappedf(gecen, 0.0001))
	_kontrol("normal gün 5 dakika", absf(gecen - 0.1) < 0.005)
	gun.call("hava_degistir", "yağmurlu")
	_kontrol("hava değişir", str(gun.hava) == "yağmurlu")
	_kontrol("gece/gündüz ışığı hesaplanır", gunes.light_energy >= 0.0)
	gun.queue_free()
	gunes.free()
	ortam = null

	# 5) Parça (chunk) yükleme: yakın parçalar yüklenir, uzak silinir.
	var kok := Node3D.new()
	root.add_child(kok)
	DUNYA_DILIMI.kur(kok, [], [])
	DUNYA_DILIMI.guncelle(Vector3.ZERO)
	var yuklu := DUNYA_DILIMI.parca_sayisi()
	_kontrol("yakın parçalar yüklendi", yuklu > 0)
	# FAZ G: parça ağaçlarında çarpışma var mı?
	var agac_carpisma := DUNYA_DILIMI.agac_carpisma_sayisi()
	print("     ağaç çarpışması: ", agac_carpisma)
	_kontrol("parça ağaçlarında çarpışma var", agac_carpisma > 0)
	DUNYA_DILIMI.guncelle(Vector3(1.0, 0.0, 0.0))
	_kontrol("aynı yerde parça sayısı sabit", DUNYA_DILIMI.parca_sayisi() == yuklu)
	DUNYA_DILIMI.guncelle(Vector3(4000.0, 0.0, 4000.0))
	_kontrol("uzak parçalar boşaltıldı", DUNYA_DILIMI.parca_sayisi() == 0)
	DUNYA_DILIMI.temizle()
	kok.queue_free()

	# 6) Kılıç kını: kınla / çek ve kınlıyken hasar yok.
	var sahip := CharacterBody3D.new()
	root.add_child(sahip)
	var kilic = KILIC.new()
	kilic.set("sahip", sahip)
	kilic.set("kol_ik", false)
	root.add_child(kilic)
	await process_frame
	_kontrol("kılıç önce çekili", not bool(kilic.call("kinli_mi")))
	kilic.call("kilici_kinla")
	_kontrol("kılıç kınına girer", bool(kilic.call("kinli_mi")))
	kilic.call("kilici_cek")
	_kontrol("kılıç kınından çıkar", not bool(kilic.call("kinli_mi")))
	kilic.queue_free()
	sahip.queue_free()

	# 6b) FAZ G: dünya dokuları gerçekten yükleniyor (gri yedek değil).
	for ad in ["tas", "ahsap", "cim"]:
		var yol := str(Dokular.doku_yolu(ad))
		_kontrol("%s dokusu bulundu" % ad, yol.begins_with("res://assets/dokular/")
			and yol.ends_with("_renk.jpg"))
	_kontrol("doku yedeği değil gerçek dosya",
		ResourceLoader.exists(str(Dokular.doku_yolu("ahsap"))))

	# 7) Yağmur shader yüklenir.
	_kontrol("yağmur shader yüklenir",
		load("res://shaders/yagmur.gdshader") != null)

	# 8) Güvenli bölge ayarı ve kule yeri.
	_kontrol("köy güvenli bölge yarıçapı var",
		float(sabitler["KOY_GUVENLI_YARICAP"]) > 0.0)
	_kontrol("kamera 800 m kuleyi görecek kadar uzak",
		float(sabitler["DUNYA_GORUS_MESAFESI"]) >= 700.0)

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
