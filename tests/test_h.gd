extends SceneTree
# ============================================================
# FAZ H TESTLERİ
# Para, dükkân, iş ücretleri, günlük sınır, beceri, kesilebilir
# ağaç, cevher damarı ve iş yerlerini başsız (headless) dener.
# Dokunma, görüntü ve telefon hızı burada test EDİLEMEZ.
# ============================================================

const EKONOMI := preload("res://scripts/ekonomi/ekonomi.gd")
const AGAC := preload("res://scripts/dunya/agac_is.gd")
const CEVHER := preload("res://scripts/dunya/cevher.gd")
const ISTASYON := preload("res://scripts/dunya/is_istasyonu.gd")
const TOPLA := preload("res://scripts/ekstra/topla.gd")
const DUKKAN := preload("res://scripts/ui/dukkan_paneli.gd")
const ORS := preload("res://scripts/ui/ors_oyunu.gd")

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


func _al_tur(dugum: Node, tur: String) -> int:
	var adet := 0
	for cocuk in dugum.get_children():
		if str(cocuk.get("tur")) == tur:
			adet += 1
	return adet


func _calis() -> void:
	await process_frame
	var kok := Node3D.new()
	root.add_child(kok)
	var e = EKONOMI.new()

	# 1) Başlangıç.
	_kontrol("para sıfırdan başlar", e.altin == 0 and e.gumus == 0)
	_kontrol("dört iş var", EKONOMI.ISLER.size() == 4)
	_kontrol("yedi eşya fiyatı var", EKONOMI.FIYATLAR.size() == 7)
	_kontrol("günlük sınır pozitif", EKONOMI.GUNLUK_SINIR > 0.0)

	# 2) Para: 100 gümüş = 1 altın.
	e.para_ekle(150)
	_kontrol("150 gümüş = 1 altın 50 gümüş", e.altin == 1 and e.gumus == 50)
	_kontrol("para harcanır", e.harca(60) and e.altin == 0 and e.gumus == 90)
	_kontrol("para yetmezse harcanmaz", not e.harca(1000) and e.gumus == 90)

	# 3) Dükkân alım / satım.
	e.envanter_ekle("odun", 3)
	_kontrol("envanter 3 odun", e.envanter_sayisi("odun") == 3)
	var kazanc := e.sat("odun")
	_kontrol("odun satışı 4 gümüş", kazanc == 4)
	_kontrol("satıştan sonra para 94", e.toplam_gumus() == 94)
	_kontrol("satacak eşya yoksa 0", e.sat("cevher") == 0)
	_kontrol("ekmek alınır", e.al("ekmek") and e.envanter_sayisi("ekmek") == 1)
	_kontrol("alış fiyatı satıştan yüksek",
		e.fiyat("ekmek") > e.fiyat("ekmek", true))

	# 4) Mesai saatleri.
	_kontrol("08:30 kapalı", not e.mesai_mi(8.5))
	_kontrol("09:00 açık", e.mesai_mi(9.0))
	_kontrol("16:59 açık", e.mesai_mi(16.99))
	_kontrol("17:00 kapalı", not e.mesai_mi(17.0))
	_kontrol("mesai dışı ücret yok", e.is_odulu("odun", 20.0) == 0)

	# 5) İş ücreti, beceri ve günlük sınır.
	e.gun_ayarla(1)
	var ilk := e.is_odulu("odun", 12.0)
	_kontrol("odun ücreti 6 gümüş", ilk == 6)
	_kontrol("günlük kazanç arttı", is_equal_approx(e.gunluk_kazanc, 6.0))
	_kontrol("beceri arttı", float(e.beceri["odun"]) > 1.0)
	e.gunluk_kazanc = EKONOMI.GUNLUK_SINIR - 3.0
	var son := e.is_odulu("odun", 12.0)
	_kontrol("günlük sınır aşılmaz", son == 3 and is_equal_approx(e.kalan_kazanc(), 0.0))
	_kontrol("sınır dolunca ücret 0", e.is_odulu("odun", 12.0) == 0)
	e.gun_ayarla(2)
	_kontrol("yeni gün sınırı sıfırlar", is_equal_approx(e.gunluk_kazanc, 0.0))

	# 6) Hata: beceri ve ücret düşer.
	e.beceri["maden"] = 2.0
	var onceki_beceri := float(e.beceri["maden"])
	e.hata_yap("maden")
	_kontrol("hata beceriyi düşürür", float(e.beceri["maden"]) < onceki_beceri)
	e.beceri["maden"] = 1.0
	e.hata_yap("maden")
	_kontrol("beceri 1'in altına inmez", float(e.beceri["maden"]) >= 1.0)

	# 7) Kesilebilir ağaç: can azalır, devrilir, kütük düşer.
	var agac := AGAC.new()
	kok.add_child(agac)
	await process_frame
	_kontrol("ağaç canı dolu", is_equal_approx(float(agac.can), AGAC.CAN))
	agac.call("hasar_al", 10.0)
	_kontrol("ağaç canı azaldı", float(agac.can) < AGAC.CAN)
	agac.call("hasar_al", 100.0)
	await process_frame
	_kontrol("ağaç devrildi", float(agac.can) <= 0.0)
	await process_frame
	_kontrol("kütükler düştü", _al_tur(kok, "odun") == AGAC.ODUN_ADET)

	# 8) Cevher damarı.
	var damar := CEVHER.new()
	kok.add_child(damar)
	await process_frame
	damar.call("hasar_al", 20.0)
	_kontrol("damar canı azaldı", float(damar.can) < CEVHER.CAN)
	damar.call("hasar_al", 100.0)
	await process_frame
	await process_frame
	_kontrol("cevher düştü", _al_tur(kok, "cevher") == 2)
	_kontrol("damar görünmez oldu", not bool(damar.get("_govde").visible))

	# 9) İş yerleri kurulur.
	for tur in ["odun", "maden", "dukkan", "demirci"]:
		var istasyon := ISTASYON.new()
		istasyon.set("tur", tur)
		istasyon.position = Vector3(0.0, 0.0, 0.0)
		kok.add_child(istasyon)
		await process_frame
		_kontrol("iş yeri kuruldu: " + tur, istasyon.get_child_count() >= 4)
		_kontrol("iş yeri adı var: " + tur, str(istasyon.isim) != "")
		_kontrol("iş yeri yakınlık: " + tur, istasyon.call("yakinda_mi", null) == false)

	# 10) Paneller.
	var panel = DUKKAN.new()
	kok.add_child(panel)
	var ors = ORS.new()
	kok.add_child(ors)
	await process_frame
	_kontrol("dükkân paneli kapalı başlar", not panel.visible)
	_kontrol("örs paneli kapalı başlar", not ors.visible)
	panel.call("ac", e, 12.0)
	_kontrol("dükkân paneli açılır", panel.visible)
	ors.call("ac", e, 12.0)
	_kontrol("örs oyunu açılır", ors.visible)
	_kontrol("örs mesai açıkken aktif", bool(ors.get("_aktif")))
	ors.call("kapat_basildi")
	_kontrol("örs kapanır", not ors.visible)
	panel.call("kapat")
	_kontrol("dükkân kapanır", not panel.visible)

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
