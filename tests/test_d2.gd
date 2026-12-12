extends SceneTree
# ============================================================
# GEÇİCİ TEST: FAZ D2 niyet motoru.
# - Analizci hazır mı, normalizasyon doğru mu?
# - Ayrı iplik çalışıyor mu?
# - Etki kuralları (sınır, spam, bekleme, güven toparlanması,
#   kişilik farkı) tutuyor mu?
# - Yanıt havuzu yeterli mi, tekrar ediyor mu?
# - Sahne bağlantısı: panel açılıyor, puanlar değişiyor,
#   kayıt alanları yazılıyor mu?
# ============================================================

const ANALIZCI := preload("res://scripts/niyet/karakter_ngram.gd")
const MOTOR := preload("res://scripts/niyet/niyet_motoru.gd")
const ETKI := preload("res://scripts/niyet/etki_motoru.gd")
const SECICI := preload("res://scripts/niyet/yanit_secici.gd")
const KOYLU := preload("res://scripts/karakter/koylu.gd")

var ana
var hata := 0
var kontrol := 0


func _initialize() -> void:
	call_deferred("_calistir")


func _calistir() -> void:
	_analiz_testi()
	_etki_testi()
	_yanit_testi()
	await _sahne_testi()

	if hata == 0:
		print("SONUC: OK — %d kontrol geçti" % kontrol)
		quit(0)
	else:
		print("SONUC: HATA — %d / %d kontrol başarısız" % [hata, kontrol])
		quit(1)


# --- 1) Analizci ---
func _analiz_testi() -> void:
	var a = ANALIZCI.new()
	_bekle(a.hazir_mi(), "analizci hazır (vektör dosyası yüklendi)")
	_bekle(a.kategoriler().size() == 14, "14 kategori var")
	# Normalizasyon: büyük/küçük ve Türkçe harf farkı vektörü değiştirmesin.
	var v1: PackedFloat32Array = a.vektor_uret("GÜZEL")
	var v2: PackedFloat32Array = a.vektor_uret("guzel")
	var ayni := true
	for i in v1.size():
		if absf(v1[i] - v2[i]) > 0.000001:
			ayni = false
	_bekle(ayni, "İ/ı ve büyük harf normalizasyonu")
	_bekle(a.sadelestir("İyi akşamlar!").contains("iyi aksamlar"), "noktalama temizlenir")
	var s1: Dictionary = a.analiz("çok güzelsin")
	_bekle(str(s1["kategori"]) == "iltifat", "iltifat anlaşıldı (%s)" % s1["kategori"])
	var s2: Dictionary = a.analiz("seni döverim")
	_bekle(str(s2["kategori"]) == "tehdit", "tehdit anlaşıldı (%s)" % s2["kategori"])
	var s3: Dictionary = a.analiz("seni öldürmeyeceğim")
	_bekle(str(s3["kategori"]) == "ilgisiz", "olumsuz tehdit etkisiz (%s)" % s3["kategori"])
	var s4: Dictionary = a.analiz("güzel değilsin")
	_bekle(str(s4["kategori"]) == "hakaret", "olumsuz iltifat hakaret sayıldı (%s)" % s4["kategori"])
	var s5: Dictionary = a.analiz("qwerty zxcvb")
	_bekle(str(s5["kategori"]) == "anlasilmadi", "alakasız metin anlaşılmadı")
	var s6: Dictionary = a.analiz("masa sandalye")
	_bekle(str(s6["kategori"]) == "anlasilmadi", "anlamsız kelime dizisi anlaşılmadı (%s)" % s6["kategori"])
	var s7: Dictionary = a.analiz("asdf ghjkl")
	_bekle(str(s7["kategori"]) == "anlasilmadi", "rastgele harfler anlaşılmadı")
	_bekle(float(s5["kapsama"]) < a.ANLAMSIZ_KAPSAMA, "anlamsız metnin kelime kapsaması düşük")
	_bekle(float(a.analiz("çok güzelsin")["kapsama"]) >= a.ANLAMSIZ_KAPSAMA, "anlamlı cümlenin kelime kapsaması yüksek")

	# Yedek: eski vektör dosyası (kelime_onekleri alanı yok) gelirse
	# anlamsız cümle kapısı atlanmalı, her cümle "anlaşılmadı" olmamalı.
	var eski = ANALIZCI.new()
	eski.set("_onekler", {})
	eski.set("_onekler_var", false)
	var s8: Dictionary = eski.analiz("çok güzelsin")
	_bekle(str(s8["kategori"]) != "anlasilmadi", "önek listesi yokken kapı atlanır (%s)" % s8["kategori"])

	# Ayrı iplik: motor sonucu sinyalle vermeli.
	var motor = MOTOR.new()
	root.add_child(motor)
	motor.kur()
	_bekle(motor.hazir_mi(), "niyet motoru hazır: %s" % motor.aktif_ad())
	var koylu = KOYLU.new()
	koylu.set("ad", "Test")
	root.add_child(koylu)
	var gelen: Array = []
	motor.analiz_bitti.connect(func(_k, s): gelen.append(s))
	motor.analiz_et(koylu, "sana süt getirdim, teşekkür ederim")
	var bekle := 0
	while gelen.is_empty() and bekle < 300:
		await process_frame
		bekle += 1
	_bekle(not gelen.is_empty(), "ayrı iplikten sonuç geldi")
	if not gelen.is_empty():
		_bekle(bool(gelen[0].get("anlasildi", false)), "iplik sonucu geçerli")
	_bekle(str(gelen[0].get("kaynak", "")) != "", "sonuç arka uç adını taşır")
	motor.kapat()
	koylu.queue_free()
	motor.queue_free()


# --- 2) Etki motoru ---
func _etki_testi() -> void:
	var e = ETKI.new()
	_bekle(e.hazir_mi(), "etki tablosu yüklendi")
	var k = KOYLU.new()
	k.set("kisi", 2)
	k.set("guven", 50.0)
	k.set("sevgi", 50.0)
	k.set("guven_tavan", 50.0)
	k.set("etki_gecmisi", {})
	root.add_child(k)

	var ilk: Dictionary = e.etki_hesapla(k, "hakaret", 0.8, 0.5, 0.0)
	var d1: Dictionary = ilk["deltalar"]
	_bekle(absf(float(d1.get("guven", 0.0))) <= e.MAX_DEGISIM, "tek cümlede değişim sınırlı")
	_bekle(float(d1.get("guven", 0.0)) < float(d1.get("sevgi", 0.0)), "hakaret güveni daha sert düşürür")

	# Spam: aynı kategori arka arkaya zayıflar.
	var ikinci: Dictionary = e.etki_hesapla(k, "hakaret", 0.8, 0.5, 2.0)
	_bekle(absf(float(ikinci["deltalar"].get("guven", 0.0))) < absf(float(d1.get("guven", 0.0))),
		"spam etkiyi azaltır")
	# Bekleme sonrası etki geri gelir.
	var sonra: Dictionary = e.etki_hesapla(k, "hakaret", 0.8, 0.5, 120.0)
	_bekle(absf(float(sonra["deltalar"].get("guven", 0.0))) > absf(float(ikinci["deltalar"].get("guven", 0.0))),
		"beklemeden sonra etki geri gelir")

	# Kişilik farkı: utangaç daha çok etkilenir.
	var utangac = KOYLU.new()
	utangac.set("kisi", 0)
	utangac.set("guven", 50.0)
	utangac.set("sevgi", 50.0)
	utangac.set("guven_tavan", 50.0)
	utangac.set("etki_gecmisi", {})
	var neseli = KOYLU.new()
	neseli.set("kisi", 2)
	neseli.set("guven", 50.0)
	neseli.set("sevgi", 50.0)
	neseli.set("guven_tavan", 50.0)
	neseli.set("etki_gecmisi", {})
	var eu: Dictionary = e.etki_hesapla(utangac, "hakaret", 0.8, 0.5, 0.0)
	var en: Dictionary = e.etki_hesapla(neseli, "hakaret", 0.8, 0.5, 0.0)
	_bekle(float(eu["deltalar"].get("korku", 0.0)) > float(en["deltalar"].get("korku", 0.0)),
		"utangaç köylü daha çok korkar")

	# Kırılan güven yavaş toparlanır.
	var yarali = KOYLU.new()
	yarali.set("kisi", 2)
	yarali.set("guven", 10.0)
	yarali.set("sevgi", 50.0)
	yarali.set("guven_tavan", 40.0)
	yarali.set("etki_gecmisi", {})
	var tam = KOYLU.new()
	tam.set("kisi", 2)
	tam.set("guven", 50.0)
	tam.set("sevgi", 50.0)
	tam.set("guven_tavan", 50.0)
	tam.set("etki_gecmisi", {})
	var ey: Dictionary = e.etki_hesapla(yarali, "iltifat", 0.8, 0.5, 0.0)
	var et: Dictionary = e.etki_hesapla(tam, "iltifat", 0.8, 0.5, 0.0)
	_bekle(float(ey["deltalar"].get("guven", 0.0)) < float(et["deltalar"].get("guven", 0.0)),
		"kırık güven yavaş toparlanır")

	# Düşük benzerlik düşük etki.
	var dusuk: Dictionary = e.etki_hesapla(k, "iltifat", 0.25, 0.5, 300.0)
	var yuksek: Dictionary = e.etki_hesapla(k, "iltifat", 0.9, 0.5, 600.0)
	_bekle(float(dusuk["deltalar"].get("sevgi", 0.0)) < float(yuksek["deltalar"].get("sevgi", 0.0)),
		"benzerlik düşükse etki düşer")

	for d in [k, utangac, neseli, yarali, tam]:
		d.queue_free()


# --- 3) Yanıt seçici ---
func _yanit_testi() -> void:
	var s = SECICI.new()
	_bekle(s.hazir_mi(), "yanıt havuzu yüklendi")
	# Havuz bütünlüğü: her kategori × seviye, her kişilik × kategori ve
	# her ruh hali × kategori en az 6 satır taşımalı.
	var havuz: Dictionary = s._havuz
	var kategoriler: Array = (havuz.get("kategori", {}) as Dictionary).keys()
	_bekle(kategoriler.size() == 14, "havuzda 14 kategori var")
	var eksik := 0
	for kat in kategoriler:
		var seviyeler: Dictionary = havuz["kategori"][kat]
		for sev in ["dusuk", "orta", "yuksek"]:
			if (seviyeler.get(sev, []) as Array).size() < 6:
				eksik += 1
		for kisi in (havuz.get("kisilik", {}) as Dictionary).keys():
			if ((havuz["kisilik"][kisi] as Dictionary).get(kat, []) as Array).size() < 6:
				eksik += 1
		for ruh in (havuz.get("ruh", {}) as Dictionary).keys():
			if ((havuz["ruh"][ruh] as Dictionary).get(kat, []) as Array).size() < 6:
				eksik += 1
	_bekle(eksik == 0, "kişilik ve ruh havuzları her kategoride en az 6 satır (%d eksik)" % eksik)
	# 4'lü kombinasyon: seviye + kişilik + ruh birlikte en az 6 aday.
	var az := 0
	for kat in kategoriler:
		for kisi in (havuz.get("kisilik", {}) as Dictionary).keys():
			for ruh in (havuz.get("ruh", {}) as Dictionary).keys():
				for sev in ["dusuk", "orta", "yuksek"]:
					var adet: int = (havuz["kategori"][kat][sev] as Array).size() \
						+ (havuz["kisilik"][kisi][kat] as Array).size() \
						+ (havuz["ruh"][ruh][kat] as Array).size()
					if adet < 6:
						az += 1
	_bekle(az == 0, "her kategori × seviye × kişilik × ruh halinde en az 6 aday (%d eksik)" % az)
	var k = KOYLU.new()
	k.set("ad", "Cem")
	k.set("kisi", 1)
	k.set("guven", 20.0)
	k.set("sevgi", 10.0)
	k.set("mutluluk", 50.0)
	k.set("ofke", 0.0)
	k.set("son_yanitlar", [])
	root.add_child(k)
	var gorulen := {}
	for i in 12:
		var y: String = s.sec("iltifat", k, {"saat_dilimi": "aksam",
			"hava": "gunesli", "son_hediye": "cicek", "eylem": "iltifat etmek"})
		gorulen[y] = true
		_bekle(not y.contains("{"), "yer tutucular dolduruldu")
	_bekle(gorulen.size() >= 6, "en az 6 farklı yanıt (%d)" % gorulen.size())
	var ilk: String = s.sec("saka", k, {})
	var ikinci: String = s.sec("saka", k, {})
	_bekle(ilk != ikinci, "art arda aynı yanıt gelmez")
	k.queue_free()


# --- 4) Sahne bağlantısı ---
func _sahne_testi() -> void:
	var sahne: PackedScene = load("res://scenes/main.tscn")
	ana = sahne.instantiate()
	root.add_child(ana)
	paused = false
	for i in 8:
		await physics_frame

	_bekle(ana.niyet_motoru != null and ana.niyet_motoru.hazir_mi(), "sahnede niyet motoru hazır")
	_bekle(ana.sohbet_paneli != null, "sahbette sohbet paneli var")
	_bekle(ana.sohbet_dugmesi != null, "sahbette SOHBET düğmesi var")
	var cem = ana.koyluler[0]
	_bekle(float(cem.get("guven")) == ana.VARSAYILAN_GUVEN, "köylü güven puanı ile başlar")
	_bekle(int(cem.get("kisi")) == 1, "Cem sert kişilikli")

	# Paneli aç.
	ana.oyun_basladi = true
	ana._menuyu_kapat()
	ana.oyuncu.global_position = cem.global_position + Vector3(1.0, 0.1, 0.0)
	await physics_frame
	ana._sohbet_ac()
	_bekle(bool(ana.sohbet_paneli.visible), "sohbet paneli açıldı")
	_bekle(paused, "sohbet açılınca oyun durdu")
	var once_guven := float(cem.get("guven"))
	var once_sevgi := float(cem.get("sevgi"))
	ana._sohbet_hazir_sec("iltifat")
	_bekle(float(cem.get("guven")) > once_guven, "iltifat güveni artırdı")
	_bekle(float(cem.get("sevgi")) > once_sevgi, "iltifat sevgiyi artırdı")
	_bekle(str(cem.get("son_yanitlar")).length() > 2, "yanıt hafızaya yazıldı")

	# Hakaret güveni düşürsün.
	var g2 := float(cem.get("guven"))
	ana.sohbet_paneli.call("_gonder_yazilan", "")  # boş gönderim yok sayılır
	ana._sohbet_uygula(cem, "hakaret", 0.8, 0.5)
	_bekle(float(cem.get("guven")) < g2, "hakaret güveni düşürdü")

	# Kayıt alanları.
	ana.oyun_modu = "hikaye"
	ana.oyun_slot = 0
	ana._oyunu_kaydet("hikaye", 0)
	var dosya := ConfigFile.new()
	var yol: String = ana._kayit_yolu("hikaye", 0)
	_bekle(dosya.load(yol) == OK, "kayıt dosyası yazıldı")
	if dosya.load(yol) == OK:
		_bekle(dosya.has_section_key("oyun", "guven"), "kayıtta guven alanı var")
		_bekle(dosya.has_section_key("oyun", "sevgi"), "kayıtta sevgi alanı var")
		_bekle(dosya.has_section_key("oyun", "sohbet"), "eski sohbet alanı korunuyor")
		_bekle(dosya.has_section_key("oyun", "gorev_indeks"), "eski görev alanı korunuyor")

	ana._sohbet_kapandi()
	_bekle(not paused, "sohbet kapanınca oyun devam etti")

	# Test kaydını sil.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(yol))

	# Eski kayıt (FAZ D2 alanları yok) yine okunabilmeli.
	var eski := ConfigFile.new()
	eski.set_value("oyun", "x", 1.0)
	eski.set_value("oyun", "y", 0.1)
	eski.set_value("oyun", "z", 2.0)
	eski.set_value("oyun", "can", 80.0)
	eski.set_value("oyun", "altin", 7)
	eski.set_value("oyun", "kule", 0)
	eski.set_value("oyun", "gorev_indeks", 1)
	var yol2: String = ana._kayit_yolu("sandbox", 1)
	eski.save(yol2)
	var okunan: Dictionary = ana._slot_oku("sandbox", 1)
	_bekle(bool(okunan.get("dolu", false)), "eski kayıt açıldı")
	# FAZ F: köylü sayısı 56'ya çıktı; eski kayıttaki boş sohbet
	# listesi yeni köylü sayısına 0 ile tamamlanır.
	var eski_sohbet: Array = okunan.get("sohbet", [])
	_bekle(eski_sohbet.size() == ana.koyluler.size(),
		"eski kayıtta sohbet 0 ile tamamlandı")
	_bekle(eski_sohbet.size() > 0 and int(eski_sohbet[0]) == 0,
		"eski kayıtta sohbet sayıları 0")
	var eski_durum: Dictionary = okunan.get("durumlar", {})
	_bekle(float((eski_durum.get("guven", [-1.0]) as Array)[0]) < 0.0, "eski kayıtta puanlar -1 (uygulanmaz)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(yol2))


func _bekle(dogru: bool, mesaj: String) -> void:
	kontrol += 1
	if dogru:
		print("  OK  ", mesaj)
	else:
		hata += 1
		print("  HATA ", mesaj)
