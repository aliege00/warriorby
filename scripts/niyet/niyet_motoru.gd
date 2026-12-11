extends Node
# ============================================================
# FAZ D2: NİYET MOTORU
# Oyunun niyet analizine açılan tek kapısı.
#
# - Aktif arka ucu seçer: EmbeddingAnalizci varsa o, yoksa
#   KarakterNgramAnalizci. Hiçbiri yoksa çökmez, "anlaşılmadı"
#   döndürür.
# - Analizi AYRI İPLİKTE yapar. Ana döngü (_process) beklemez.
# - Aynı anda tek analiz çalışır; gelen istekler sıraya girer.
# - Sonucu call_deferred ile ana ipliğe verir ve sinyal yayar.
# - Oyun kapanırken ipliği bekleyip kapatır.
# ============================================================

signal analiz_basladi(koylu)
signal analiz_bitti(koylu, sonuc)
signal analiz_hatasi(mesaj)

const NGRAM_SCRIPT := preload("res://scripts/niyet/karakter_ngram.gd")
const EMBEDDING_YOLU := "res://scripts/niyet/embedding_analizci.gd"
const AZAMI_KUYRUK := 8

var _analizci = null
var _aktif_ad := "yok"
var _thread: Thread = null
var _mesgul := false
var _kuyruk: Array = []
var _nesil := 0
var _kapandi := false


func kur() -> void:
	_analizci = null
	_aktif_ad = "yok"

	# 1) Faz D3 kurulduysa ve hazırsa onu kullan.
	if ResourceLoader.exists(EMBEDDING_YOLU):
		var betik = load(EMBEDDING_YOLU)
		if betik != null:
			var embedding = betik.new()
			if embedding != null and embedding.hazir_mi():
				_analizci = embedding

	# 2) Yoksa ya da hata verdiyse modelsiz analizciye dön.
	if _analizci == null:
		var ngram = NGRAM_SCRIPT.new()
		if ngram.hazir_mi():
			_analizci = ngram

	if _analizci == null:
		push_warning("Niyet motoru: hiçbir analizci hazır değil")
		return
	_aktif_ad = _analizci.ad()
	print("Niyet motoru hazır: %s" % _aktif_ad)


func hazir_mi() -> bool:
	return _analizci != null


func aktif_ad() -> String:
	return _aktif_ad


func analizci():
	return _analizci


# --- Yeni cümleyi sıraya al ---
func analiz_et(koylu, metin: String) -> void:
	if _kapandi:
		return
	if _analizci == null:
		analiz_bitti.emit(koylu, _bos_sonuc())
		return
	if _mesgul:
		if _kuyruk.size() >= AZAMI_KUYRUK:
			_kuyruk.pop_front()
		_kuyruk.append({"koylu": koylu, "metin": metin})
		return
	_basla(koylu, metin)


func _basla(koylu, metin: String) -> void:
	_mesgul = true
	_nesil += 1
	analiz_basladi.emit(koylu)
	_thread = Thread.new()
	var hata := _thread.start(_isci.bind(koylu, metin, _nesil))
	if hata != OK:
		_mesgul = false
		_thread = null
		analiz_hatasi.emit("Analiz ipliği başlatılamadı")
		analiz_bitti.emit(koylu, _bos_sonuc())


# --- Ayrı iplikte çalışan kısım: sadece analiz, sahne erişimi yok ---
func _isci(koylu, metin: String, nesil: int) -> void:
	var sonuc := _bos_sonuc()
	if _analizci != null:
		sonuc = _analizci.analiz(metin)
	call_deferred("_sonuc_geldi", koylu, sonuc, nesil)


# --- Ana iplikte: sonucu yay, sıradakini başlat ---
func _sonuc_geldi(koylu, sonuc: Dictionary, _nesil_no: int) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	_mesgul = false
	if _kapandi:
		return
	if koylu != null and is_instance_valid(koylu):
		analiz_bitti.emit(koylu, sonuc)
	if not _kuyruk.is_empty():
		var siradaki: Dictionary = _kuyruk.pop_front()
		var k = siradaki.get("koylu")
		if k != null and is_instance_valid(k):
			_basla(k, str(siradaki.get("metin", "")))


func _bos_sonuc() -> Dictionary:
	return {
		"kategori": "anlasilmadi",
		"benzerlik": 0.0,
		"ikinci_kategori": "anlasilmadi",
		"ikinci_benzerlik": 0.0,
		"anlasildi": false,
		"olumsuz": false,
		"kaynak": _aktif_ad,
	}


# --- Oyun kapanırken ipliği düzgün bitir ---
func kapat() -> void:
	_kapandi = true
	_kuyruk.clear()
	if _thread != null:
		if _thread.is_started():
			_thread.wait_to_finish()
		_thread = null
	_mesgul = false


func _exit_tree() -> void:
	kapat()
