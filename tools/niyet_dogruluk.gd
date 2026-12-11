extends SceneTree
# ============================================================
# ARAÇ: niyet analizcisini etiketli cümlelerle ölçer.
# Doğruluk yüzdesini, karışan kategorileri ve her kategori
# için doğruluğu yazdırır.
# Kullanım:
#   godot --headless --path . --script res://tools/niyet_dogruluk.gd
# ============================================================

const ANALIZCI := preload("res://scripts/niyet/karakter_ngram.gd")


func _initialize() -> void:
	var dosya := FileAccess.open("res://data/test_cumleleri.json", FileAccess.READ)
	var veri = JSON.parse_string(dosya.get_as_text())
	var cumleler: Array = veri.get("cumleler", [])
	var analizci = ANALIZCI.new()
	if not analizci.hazir_mi():
		print("HATA: analizci hazır değil (vektör dosyası yok)")
		quit(1)
		return

	var dogru := 0
	var dusuk_kapsama: Array = []
	var karisiklik := {}      # "dogru > bulunan" -> sayı
	var kategori_toplam := {}
	var kategori_dogru := {}
	var yanlislar: Array = []

	for kayit in cumleler:
		var metin := str(kayit["metin"])
		var beklenen := str(kayit["kategori"])
		var sonuc: Dictionary = analizci.analiz(metin)
		var bulunan := str(sonuc["kategori"])
		kategori_toplam[beklenen] = int(kategori_toplam.get(beklenen, 0)) + 1
		var kapsama := float(sonuc.get("kapsama", 1.0))
		if kapsama < 0.5:
			dusuk_kapsama.append("%s  [%s -> %s, kapsama %.2f, benzerlik %.2f]" % [
				metin, beklenen, bulunan, kapsama, float(sonuc["benzerlik"])])
		if bulunan == beklenen:
			dogru += 1
			kategori_dogru[beklenen] = int(kategori_dogru.get(beklenen, 0)) + 1
		else:
			var anahtar := "%s > %s" % [beklenen, bulunan]
			karisiklik[anahtar] = int(karisiklik.get(anahtar, 0)) + 1
			if yanlislar.size() < 40:
				yanlislar.append("%s  [%s -> %s, %.2f]" % [metin, beklenen, bulunan, float(sonuc["benzerlik"])])

	var toplam := cumleler.size()
	print("=== NİYET DOĞRULUĞU ===")
	print("Toplam: %d cümle" % toplam)
	print("Doğru: %d (%.1f%%)" % [dogru, 100.0 * float(dogru) / float(maxi(toplam, 1))])
	print("--- Kategori doğruluğu ---")
	var anahtarlar: Array = kategori_toplam.keys()
	anahtarlar.sort()
	for k in anahtarlar:
		var d := int(kategori_dogru.get(k, 0))
		var t := int(kategori_toplam[k])
		print("  %-16s %2d/%2d  %%%.0f" % [k, d, t, 100.0 * float(d) / float(t)])
	print("--- En çok karışanlar ---")
	var kar: Array = karisiklik.keys()
	kar.sort_custom(func(a, b): return int(karisiklik[a]) > int(karisiklik[b]))
	for i in mini(15, kar.size()):
		print("  %-40s %d" % [kar[i], int(karisiklik[kar[i]])])
	print("--- Düşük kapsama (ilk 40) ---")
	for d in dusuk_kapsama.slice(0, 40):
		print("  " + str(d))
	print("--- Yanlışlar (ilk 40) ---")
	for y in yanlislar:
		print("  " + str(y))
	quit(0)
