extends SceneTree
# ============================================================
# FAZ OPT TESTI: GOSTERGE VE ON AYAR SINIRLARI
#
# Gercek ekran yok; kanit sayisaldir. Bu test sunlari olcer:
#   1) Gelistirici gostergesi dort degeri her yenilemede canli
#      objelerden okur. Gun-gece ve hava degisince yazi degisir.
#   2) Her on ayarda tam bir gun boyunca gunes ve ortam isigi o
#      on ayarin tabanindan asagi inmez; sis yogunlugu on ayarin
#      ust sinirini asmaz.
#   3) Cim shader'ina giden oyuncu hizi yuruyunce artar, durunca
#      sifira iner. Dusey hiz (dusme) cime egilme vermez.
# ============================================================

const ADIM := 0.25            # saniye; 1200 x 0.25 = 300 s = tam gun
const KARE_SAYISI := 1200
const HAVA_LISTESI := ["güneşli", "bulutlu", "yağmurlu", "sisli"]
const TOLERANS := 0.001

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
	var sahne = load("res://scenes/main.tscn").instantiate()
	root.add_child(sahne)
	paused = false
	for i in 8:
		await process_frame

	var dongu = sahne.gun_dongusu
	var cim = CimAlani.malzeme()
	_kontrol("gun dongusu var", dongu != null)
	_kontrol("cim malzemesi var", cim is ShaderMaterial)
	if dongu == null or not (cim is ShaderMaterial):
		_bitir()
		return
	dongu.call("prolog_bitir")      # zaman normal hizda aksin

	# 1) Her on ayar icin tam bir gun. Her karede deger kaydedilir.
	for onayar in [0, 1, 2]:
		sahne.grafik_onayar = onayar
		sahne.call("_grafik_uygula")
		var taban: Dictionary = GrafikAyarlari.isik_tabani(onayar)
		# Gunes gunduz ve gece ayri taban kullanir; en kucugu sinirdir.
		var gunes_tabani := minf(float(taban["gunes"]),
			float(taban["gunes_gece"]))
		var ortam_tabani := float(taban["ortam"])
		var sis_ust := float(taban.get("sis_ust", 0.0))
		_kontrol("on ayar %d sis ust siniri tanimli" % onayar,
			taban.has("sis_ust"))

		var gunes_min := 999.0
		var gunes_maks := -1.0
		var ortam_min := 999.0
		var ortam_maks := -1.0
		var sis_min := 999.0
		var sis_maks := -1.0
		var ihlal := 0
		var gunes_degerler := {}
		var sis_degerler := {}
		dongu.call("saat_ayarla", 0.0)
		for kare in KARE_SAYISI:
			# Dort hava da sirayla denenir.
			if kare % 40 == 0:
				dongu.call("hava_degistir",
					HAVA_LISTESI[(kare / 40) % HAVA_LISTESI.size()])
			dongu.call("guncelle", ADIM)
			var gunes := float(sahne.gunes.light_energy)
			var ortam_isik := float(sahne.ortam.ambient_light_energy)
			var sis := float(sahne.ortam.fog_density)
			gunes_min = minf(gunes_min, gunes)
			gunes_maks = maxf(gunes_maks, gunes)
			ortam_min = minf(ortam_min, ortam_isik)
			ortam_maks = maxf(ortam_maks, ortam_isik)
			sis_min = minf(sis_min, sis)
			sis_maks = maxf(sis_maks, sis)
			gunes_degerler[snappedf(gunes, 0.01)] = true
			sis_degerler[snappedf(sis, 0.0001)] = true
			if gunes < gunes_tabani - TOLERANS \
					or ortam_isik < ortam_tabani - TOLERANS \
					or sis > sis_ust + 0.0001:
				ihlal += 1

		print("ON AYAR %d | gunes min %.3f maks %.3f | ortam min %.3f maks %.3f | sis min %.4f maks %.4f" % [
			onayar, gunes_min, gunes_maks, ortam_min, ortam_maks,
			sis_min, sis_maks])
		print("           taban gunes %.2f | ortam %.2f | sis ust %.4f | ihlal %d | farkli gunes %d sis %d" % [
			gunes_tabani, ortam_tabani, sis_ust, ihlal,
			gunes_degerler.size(), sis_degerler.size()])

		_kontrol("on ayar %d gunes tabani hic asilmaz" % onayar,
			gunes_min >= gunes_tabani - TOLERANS)
		_kontrol("on ayar %d ortam tabani hic asilmaz" % onayar,
			ortam_min >= ortam_tabani - TOLERANS)
		_kontrol("on ayar %d sis ust siniri asilmaz" % onayar,
			sis_maks <= sis_ust + 0.0001)
		_kontrol("on ayar %d gunes gune gore degisir" % onayar,
			gunes_degerler.size() >= 5)
		_kontrol("on ayar %d sis havaya gore degisir" % onayar,
			sis_degerler.size() >= 2)

	# 2) Gosterge her yenilemede canli deger okur.
	sahne.grafik_onayar = 0
	sahne.call("_grafik_uygula")
	sahne.fps_gosterge = true
	var metinler := {}
	var deger_hatasi := 0
	for saat in [6.0, 12.0, 18.0, 23.0]:
		for hava in ["güneşli", "yağmurlu"]:
			dongu.call("hava_degistir", hava)
			dongu.call("saat_ayarla", saat)
			sahne.call("_fps_guncelle", 1.0)
			var satirlar: PackedStringArray = str(sahne.fps_yazisi.text).split("\n")
			if satirlar.size() < 2:
				deger_hatasi += 1
				continue
			var satir := str(satirlar[1])
			metinler[satir] = true
			if not _metin_dogru_mu(sahne, satir):
				deger_hatasi += 1
	print("     farkli gosterge satiri: ", metinler.size())
	_kontrol("gosterge her degisimde yeni metin yazar", metinler.size() >= 4)
	_kontrol("gosterge degerleri canli kaynaktan gelir", deger_hatasi == 0)

	# 3) Cim shader'ina giden oyuncu hizi.
	var hizlar: Array = []
	for hiz_vektoru in [Vector3.ZERO, Vector3(1.5, 0.0, 0.0),
			Vector3(5.0, 0.0, -2.0), Vector3(0.0, -6.0, 0.0), Vector3.ZERO]:
		CimAlani.guncelle(sahne.oyuncu.global_position, hiz_vektoru)
		hizlar.append(float(cim.get_shader_parameter("oyuncu_hiz")))
	print("     cim hizi degerleri: ", hizlar)
	_kontrol("cim hizi durunca sifir", float(hizlar[0]) <= 0.001)
	_kontrol("cim hizi yuruyunce artar",
		float(hizlar[1]) > 1.0 and float(hizlar[2]) > float(hizlar[1]))
	_kontrol("cim hizi dususte sifir kalir", float(hizlar[3]) <= 0.001)
	_kontrol("cim hizi durunca tekrar sifir", float(hizlar[4]) <= 0.001)

	# 4) Gostergedeki cim hizi de canli.
	CimAlani.guncelle(sahne.oyuncu.global_position, Vector3(4.5, 0.0, 0.0))
	sahne.call("_fps_guncelle", 1.0)
	_kontrol("gostergede cim hizi canli",
		str(sahne.fps_yazisi.text).contains("Çim hızı 4.5"))

	_bitir()


# --- Gosterge satiri gercek degerlerle ayni mi? ---
func _metin_dogru_mu(sahne, satir: String) -> bool:
	var parcalar: PackedStringArray = satir.split(" | ")
	if parcalar.size() != 5:
		print("     beklenmeyen metin: ", satir)
		return false
	if not str(parcalar[0]).ends_with(str(sahne.grafik_onayar)):
		print("     on ayar yazisi yanlis: ", satir)
		return false
	var okunan := [
		snappedf(float(str(parcalar[1]).replace("Güneş ", "")), 0.01),
		snappedf(float(str(parcalar[2]).replace("Ortam ", "")), 0.01),
		snappedf(float(str(parcalar[3]).replace("Sis ", "")), 0.0001),
	]
	var beklenen := [
		snappedf(float(sahne.gunes.light_energy), 0.01),
		snappedf(float(sahne.ortam.ambient_light_energy), 0.01),
		snappedf(float(sahne.ortam.fog_density), 0.0001),
	]
	for i in 3:
		if not is_equal_approx(float(okunan[i]), float(beklenen[i])):
			print("     deger uyusmuyor: ", satir, " -> ", okunan, " != ",
				beklenen)
			return false
	return true


func _bitir() -> void:
	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
