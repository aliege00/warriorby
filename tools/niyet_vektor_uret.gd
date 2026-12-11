extends SceneTree
# ============================================================
# ARAÇ: referans cümlelerden niyet vektörlerini üretir.
# Oyun açılışında hesaplama olmasın diye bu dosya bir kez çalışır.
# Kullanım:
#   godot --headless --path . --script res://tools/niyet_vektor_uret.gd
# Çıktı: data/niyet_vektorleri.json
# ============================================================

const ANALIZCI := preload("res://scripts/niyet/karakter_ngram.gd")
const CIKTI := "res://data/niyet_vektorleri.json"


func _initialize() -> void:
	var dosya := FileAccess.open("res://data/niyet_referans.json", FileAccess.READ)
	if dosya == null:
		print("HATA: referans dosyası açılmadı")
		quit(1)
		return
	var veri = JSON.parse_string(dosya.get_as_text())
	if typeof(veri) != TYPE_DICTIONARY:
		print("HATA: referans JSON bozuk")
		quit(1)
		return

	var analizci = ANALIZCI.new()
	var kategoriler: Dictionary = veri.get("kategoriler", {})
	var cikti := {
		"surum": 1,
		"vektor_boyu": analizci.VEKTOR_BOYU,
		"ngram": [analizci.NGRAM_MIN, analizci.NGRAM_MAX],
		"kategoriler": {},
	}
	# Anlamsız cümle kapısı için referans sözlükteki kelime başları.
	var onekler: Dictionary = {}
	for kat in kategoriler.keys():
		for cumle in kategoriler[kat]:
			for kelime in analizci.sadelestir(str(cumle)).split(" ", false):
				var k := str(kelime)
				if k.length() >= 3:
					onekler[k.substr(0, mini(4, k.length()))] = true
	var onek_listesi: Array = onekler.keys()
	onek_listesi.sort()
	cikti["kelime_onekleri"] = onek_listesi
	print("Kelime önekleri: %d" % onek_listesi.size())
	for kat in kategoriler.keys():
		var cumleler: Array = kategoriler[kat]
		var toplam := PackedFloat32Array()
		toplam.resize(analizci.VEKTOR_BOYU)
		var adet := 0
		for cumle in cumleler:
			var v: PackedFloat32Array = analizci.vektor_uret(str(cumle))
			for i in v.size():
				toplam[i] += v[i]
			adet += 1
		# Kategori merkez vektörü: tüm örneklerin toplamı.
		var kare := 0.0
		for i in toplam.size():
			kare += toplam[i] * toplam[i]
		var norm := sqrt(kare)
		var yuvarlak: Array = []
		for i in toplam.size():
			var d := toplam[i] / norm if norm > 0.0 else 0.0
			yuvarlak.append(snappedf(d, 0.000001))
		cikti["kategoriler"][kat] = yuvarlak
		print("%s: %d cümle" % [kat, adet])

	var yaz := FileAccess.open(CIKTI, FileAccess.WRITE)
	if yaz == null:
		print("HATA: çıktı yazılamadı")
		quit(1)
		return
	yaz.store_string(JSON.stringify(cikti))
	yaz.close()
	print("YAZILDI: %s (%d kategori)" % [CIKTI, cikti["kategoriler"].size()])
	quit(0)
