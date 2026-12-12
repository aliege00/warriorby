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

# FAZ D3: ayarlardan seçilebilen analiz yolları.
const MOD_OTOMATIK := 0     # vektör; anlaşılmazsa n-gram yedeği
const MOD_EMBEDDING := 1    # yalnız kelime vektörü
const MOD_NGRAM := 2        # yalnız karakter n-gram
const MOD_ADLARI := [
	"Otomatik (vektör + yedek)",
	"Kelime vektörü",
	"Karakter n-gram",
]

var _analizci = null          # seçili modun ana arka ucu
var _embedding = null         # FAZ D3 arka ucu (varsa)
var _ngram = null             # FAZ D2 yedek arka ucu
var _mod := MOD_OTOMATIK
var _aktif_ad := "yok"
var _thread: Thread = null
var _mesgul := false
var _kuyruk: Array = []
var _nesil := 0
var _kapandi := false


# secim: 0 otomatik, 1 kelime vektörü, 2 karakter n-gram.
# İstenen arka uç hazır değilse sırayla yedeğe düşer.
func kur(secim: int = MOD_OTOMATIK) -> void:
	_mod = clampi(secim, 0, 2)
	_analizci = null
	_aktif_ad = "yok"
	_embedding = null
	_ngram = null

	# 1) FAZ D3 arka ucu: kelime vektörleri.
	if ResourceLoader.exists(EMBEDDING_YOLU):
		var betik = load(EMBEDDING_YOLU)
		if betik != null:
			var embedding = betik.new()
			if embedding != null and embedding.hazir_mi():
				_embedding = embedding

	# 2) FAZ D2 arka ucu: modelsiz n-gram (her zaman yedek).
	var ngram = NGRAM_SCRIPT.new()
	if ngram.hazir_mi():
		_ngram = ngram

	match _mod:
		MOD_EMBEDDING:
			_analizci = _embedding if _embedding != null else _ngram
		MOD_NGRAM:
			_analizci = _ngram if _ngram != null else _embedding
		_:
			# Otomatik: önce vektör, yoksa n-gram.
			_analizci = _embedding if _embedding != null else _ngram

	if _analizci == null:
		push_warning("Niyet motoru: hiçbir analizci hazır değil")
		return
	_aktif_ad = _secili_ad()
	print("Niyet motoru hazır: %s" % _aktif_ad)


func _secili_ad() -> String:
	var istenen: String = MOD_ADLARI[_mod]
	# Otomatik modda vektör yoksa yedek adı gösterilir.
	if _mod == MOD_OTOMATIK and _embedding == null and _ngram != null:
		return istenen + " — n-gram yedeği"
	return istenen


func mod() -> int:
	return _mod


func embedding_var_mi() -> bool:
	return _embedding != null


func yedek_var_mi() -> bool:
	return _ngram != null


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
		# Otomatik mod: vektör anlamadıysa n-gram yedeği dener.
		if _mod == MOD_OTOMATIK and _embedding != null and _ngram != null \
				and not bool(sonuc.get("anlasildi", false)):
			var yedek: Dictionary = _ngram.analiz(metin)
			if bool(yedek.get("anlasildi", false)):
				sonuc = yedek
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
