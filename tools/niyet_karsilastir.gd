extends SceneTree
# ============================================================
# ARAÇ: İKİ NİYET ANALİZCİSİNİ AYNI TEST SETİNDE KARŞILAŞTIR
#
#   Karakter n-gram   (FAZ D2, modelsiz)
#   Kelime vektörü    (FAZ D3, küçük embedding tablosu)
#   Otomatik          (vektör; anlamazsa n-gram yedeği)
#
# Kullanım:
#   godot --headless --path . --script res://tools/niyet_karsilastir.gd
# ============================================================

const NGRAM := preload("res://scripts/niyet/karakter_ngram.gd")
const EMBEDDING := preload("res://scripts/niyet/embedding_analizci.gd")


func _initialize() -> void:
	var dosya := FileAccess.open("res://data/test_cumleleri.json", FileAccess.READ)
	if dosya == null:
		print("HATA: test_cumleleri.json yok")
		quit(1)
		return
	var veri = JSON.parse_string(dosya.get_as_text())
	var cumleler: Array = veri.get("cumleler", [])

	var ngram = NGRAM.new()
	var emb = EMBEDDING.new()
	if not ngram.hazir_mi() and not emb.hazir_mi():
		print("HATA: iki analizci de hazır değil")
		quit(1)
		return
	print("=== NİYET ANALİZCİ KARŞILAŞTIRMASI ===")
	print("n-gram hazır: %s | embedding hazır: %s (%d kelime)" % [
		str(ngram.hazir_mi()), str(emb.hazir_mi()),
		0 if not emb.hazir_mi() else emb.kelime_sayisi()])
	print("Test cümlesi: %d" % cumleler.size())

	var dogru := {"ngram": 0, "embedding": 0, "otomatik": 0}
	var toplam_kat := {}
	var dogru_kat := {"ngram": {}, "embedding": {}, "otomatik": {}}
	var ayni := 0
	var farkli: Array = []
	var anlasilmayan := {"ngram": 0, "embedding": 0, "otomatik": 0}

	for kayit in cumleler:
		var metin := str(kayit["metin"])
		var beklenen := str(kayit["kategori"])
		toplam_kat[beklenen] = int(toplam_kat.get(beklenen, 0)) + 1

		var sn: Dictionary = ngram.analiz(metin)
		var se: Dictionary = emb.analiz(metin)
		var kat_n := str(sn["kategori"])
		var kat_e := str(se["kategori"])
		# Otomatik: vektör anlamadıysa n-gram.
		var kat_o := kat_e
		if not bool(se["anlasildi"]) and bool(sn["anlasildi"]):
			kat_o = kat_n
		var bulunan := {"ngram": kat_n, "embedding": kat_e, "otomatik": kat_o}

		if kat_n == kat_e:
			ayni += 1
		else:
			farkli.append("%s  [%s: %s | %s: %s]" % [metin, beklenen, kat_n, "embedding", kat_e])

		for tur in dogru.keys():
			var k: String = str(bulunan[tur])
			if k == "anlasilmadi":
				anlasilmayan[tur] = int(anlasilmayan[tur]) + 1
			if k == beklenen:
				dogru[tur] = int(dogru[tur]) + 1
				dogru_kat[tur][beklenen] = int(dogru_kat[tur].get(beklenen, 0)) + 1

	var toplam := maxi(cumleler.size(), 1)
	print("--- Doğruluk ---")
	for tur in dogru.keys():
		print("  %-10s %3d/%3d  %%%.1f  (anlaşılmadı: %d)" % [
			str(tur), int(dogru[tur]), cumleler.size(),
			100.0 * float(dogru[tur]) / float(toplam), int(anlasilmayan[tur])])

	print("--- Kategori bazında (n-gram | embedding | otomatik) ---")
	var adlar: Array = toplam_kat.keys()
	adlar.sort()
	for ad in adlar:
		var t := int(toplam_kat[ad])
		print("  %-16s %2d/%2d | %2d/%2d | %2d/%2d" % [
			str(ad),
			int(dogru_kat["ngram"].get(ad, 0)), t,
			int(dogru_kat["embedding"].get(ad, 0)), t,
			int(dogru_kat["otomatik"].get(ad, 0)), t])

	print("--- İki analizci aynı sonucu verdi: %d / %d ---" % [ayni, cumleler.size()])
	print("--- Farklı sonuçlar (ilk 20) ---")
	for i in mini(20, farkli.size()):
		print("  " + str(farkli[i]))
	quit(0)
