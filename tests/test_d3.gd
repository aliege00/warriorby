extends SceneTree
# ============================================================
# TEST: FAZ D3 kelime vektörü (embedding) analizcisi.
# - Veri dosyaları yüklendi mi, tablo ve örnek sayısı yeterli mi?
# - Anlamlı cümle doğru kategoriye düşüyor mu?
# - Anlamsız cümle "anlaşılmadı" kalıyor mu?
# - Niyet motoru mod seçimini (otomatik / vektör / n-gram) uyguluyor mu?
# - Yedek: vektör dosyası yoksa n-gram devreye giriyor mu?
# ============================================================

const EMBEDDING := preload("res://scripts/niyet/embedding_analizci.gd")
const MOTOR := preload("res://scripts/niyet/niyet_motoru.gd")

var hata := 0
var kontrol := 0


func _initialize() -> void:
	call_deferred("_calistir")


func _calistir() -> void:
	_analiz_testi()
	await _motor_testi()
	if hata == 0:
		print("SONUC: OK — %d kontrol geçti" % kontrol)
		quit(0)
	else:
		print("SONUC: HATA — %d / %d kontrol başarısız" % [hata, kontrol])
		quit(1)


func _analiz_testi() -> void:
	var a = EMBEDDING.new()
	_bekle(a.hazir_mi(), "embedding analizcisi hazır (veri dosyaları okundu)")
	_bekle(a.kelime_sayisi() > 20000, "kelime tablosu yeterli (%d kelime)" % a.kelime_sayisi())
	_bekle(a.ornek_sayisi() > 400, "referans cümle sayısı yeterli (%d)" % a.ornek_sayisi())
	_bekle(a.sadelestir("İyi akşamlar!").contains("iyi aksamlar"), "ortak metin sadeleştirmesi çalışır")
	_bekle(a.esik() > 0.5 and a.esik() < 1.0, "benzerlik eşiği makul (%.2f)" % a.esik())

	var s1: Dictionary = a.analiz("çok güzelsin")
	_bekle(str(s1["kategori"]) == "iltifat", "iltifat anlaşıldı (%s, %.2f)" % [
		s1["kategori"], float(s1["benzerlik"])])
	_bekle(bool(s1["anlasildi"]), "iltifat cümlesi anlaşıldı olarak işaretlendi")
	_bekle(str(s1["kaynak"]) == "Embedding", "sonuç kaynağı Embedding")

	var s2: Dictionary = a.analiz("seni döverim")
	_bekle(str(s2["kategori"]) == "tehdit", "tehdit anlaşıldı (%s)" % s2["kategori"])

	var s3: Dictionary = a.analiz("qwerty zxcvb")
	_bekle(str(s3["kategori"]) == "anlasilmadi", "rastgele harfler anlaşılmadı")
	_bekle(float(s3["kapsama"]) < 0.4, "rastgele harflerin kapsaması düşük")

	var s4: Dictionary = a.analiz("masa sandalye")
	_bekle(str(s4["kategori"]) == "anlasilmadi", "anlamsız kelime dizisi anlaşılmadı (%s)" % s4["kategori"])

	# Olumsuz cümle: iltifat değil, kırıcı söz.
	var s5: Dictionary = a.analiz("güzel değilsin")
	_bekle(str(s5["kategori"]) == "hakaret", "olumsuz iltifat hakaret sayıldı (%s)" % s5["kategori"])
	_bekle(bool(s5["olumsuz"]), "olumsuzluk yakalandı")


func _motor_testi() -> void:
	var motor = MOTOR.new()
	root.add_child(motor)

	motor.kur(MOTOR.MOD_EMBEDDING)
	_bekle(motor.hazir_mi(), "motor vektör modunda hazır: %s" % motor.aktif_ad())
	_bekle(motor.embedding_var_mi(), "vektör arka ucu yüklü")

	motor.kur(MOTOR.MOD_NGRAM)
	_bekle(motor.hazir_mi(), "motor n-gram modunda hazır: %s" % motor.aktif_ad())
	_bekle(motor.aktif_ad().contains("n-gram"), "n-gram modu adı doğru")

	motor.kur(MOTOR.MOD_OTOMATIK)
	_bekle(motor.hazir_mi(), "motor otomatik modda hazır: %s" % motor.aktif_ad())
	_bekle(motor.embedding_var_mi() and motor.yedek_var_mi(), "otomatik modda iki arka uç da var")

	# Ayrı iplikte sonuç: otomatik mod anlamlı cümleyi yakalamalı.
	var koylu := Node.new()
	root.add_child(koylu)
	var gelen: Array = []
	motor.analiz_bitti.connect(func(_k, s): gelen.append(s))
	motor.analiz_et(koylu, "çok güzelsin")
	var bekle := 0
	while gelen.is_empty() and bekle < 300:
		await process_frame
		bekle += 1
	_bekle(not gelen.is_empty(), "otomatik modda iplikten sonuç geldi")
	if not gelen.is_empty():
		_bekle(str(gelen[0].get("kategori", "")) == "iltifat", "otomatik mod iltifatı buldu (%s)" % gelen[0].get("kategori"))

	motor.kapat()
	koylu.queue_free()
	motor.queue_free()


func _bekle(dogru: bool, mesaj: String) -> void:
	kontrol += 1
	if dogru:
		print("  OK  ", mesaj)
	else:
		hata += 1
		print("  HATA ", mesaj)
