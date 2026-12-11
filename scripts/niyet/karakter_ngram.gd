extends "res://scripts/niyet/niyet_analizci.gd"
# ============================================================
# FAZ D2: KARAKTER N-GRAM ANALİZCİ (modelsiz)
#
# Fikir: Türkçe ekli bir dildir. Kelime kökü değişmeden sonuna
# ek gelir. Bu yüzden 3-5 harflik parçalar (n-gram) ek farkından
# az etkilenir: "güzel", "güzelsin", "güzelliğin" aynı parçaları
# paylaşır.
#
# 1) Metin sadeleşir: küçük harf, Türkçe harfler sade harfe
#    (ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u), noktalama boşluk.
# 2) Her 3, 4 ve 5 harflik parça sabit boyutlu (1024) bir
#    vektöre hashlenir. Aynı parça aynı gözeye düşer.
# 3) Sayımlar 1 + log(sayım) ile yumuşatılır, vektör normalize
#    edilir. Benzerlik = iki vektörün nokta çarpımı (cosine).
#
# Referans vektörleri önceden hesaplanır ve
# data/niyet_vektorleri.json dosyasından yüklenir.
# Oyun açılışında yalnızca oyuncunun yeni cümlesi hesaplanır.
# ============================================================

const VEKTOR_BOYU := 2048                 # vektörün boyutu (sabit)
const NGRAM_MIN := 3                      # en kısa parça (harf)
const NGRAM_MAX := 5                      # en uzun parça (harf)
const MIN_BENZERLIK := 0.18               # bunun altı "anlaşılmadı"
const YAKINLIK_FARKI := 0.04              # iki kategori bu kadar yakınsa düşük etki
# Anlamsız cümle kapısı: cümlenin kelimeleri referans sözlükte
# yoksa ve benzerlik de düşükse "anlaşılmadı" sayılır.
# Böylece "qwerty zxcvb", "masa sandalye" gibi cümleler
# rastgele bir kategoriye düşmez.
const ANLAMSIZ_KAPSAMA := 0.40            # tanınan kelime oranı bunun altındaysa
const ANLAMSIZ_BENZERLIK := 0.30          # ve benzerlik bunun altındaysa anlaşılmadı
const VEKTOR_DOSYASI := "res://data/niyet_vektorleri.json"
const REFERANS_DOSYASI := "res://data/niyet_referans.json"

# Olumsuzluk belirten kelime ve ek parçaları.
const OLUMSUZ_KELIMELER := [
	"degil", "yok", "asla", "hayir", "etmem", "etmiyorum", "etmeyecegim",
	"istemiyorum", "sevmiyorum", "sevmeyecegim", "yapmam", "yapmayacagim",
	"olmayacak", "gelmem", "gelmeyecegim", "dusunmuyorum", "guvenmiyorum",
	"begenmiyorum", "hoslanmiyorum", "birakmam", "vermem",
	"soylemem", "konusmam", "olmaz", "yasak", "istemedim", "sevmedim",
]
const OLUMSUZ_EKLER := ["meyeceg", "mayacag", "miyorum", "muyorum", "mem", "mam"]

# Olumlu kategoriler: olumsuzluk gelirse anlam bozulur.
const OLUMLU_KATEGORILER := [
	"selamlasma", "iltifat", "flort", "hediye_tesekkur", "yardim_teklifi",
	"yardim_isteme", "soru_sorma", "ozur", "soz_verme", "saka",
]

var _vektorler: Dictionary = {}           # kategori -> PackedFloat32Array
var _kategoriler: Array = []
var _onekler: Dictionary = {}             # referans sözlükteki 4 harflik kelime başları
var _onekler_var := false                 # eski vektör dosyasında bu alan yoksa false
var _hazir := false


func _init() -> void:
	_yukle()


func ad() -> String:
	return "Karakter n-gram"


func hazir_mi() -> bool:
	return _hazir


# --- Referans vektörlerini dosyadan yükle ---
func _yukle() -> void:
	_vektorler.clear()
	_kategoriler.clear()
	if not FileAccess.file_exists(VEKTOR_DOSYASI):
		push_warning("Niyet vektör dosyası yok: %s" % VEKTOR_DOSYASI)
		return
	var dosya := FileAccess.open(VEKTOR_DOSYASI, FileAccess.READ)
	if dosya == null:
		return
	var veri = JSON.parse_string(dosya.get_as_text())
	if typeof(veri) != TYPE_DICTIONARY:
		return
	var boy := int(veri.get("vektor_boyu", 0))
	if boy != VEKTOR_BOYU:
		push_warning("Niyet vektör boyu uyuşmuyor: %d" % boy)
		return
	_onekler.clear()
	_onekler_var = false
	for onek in veri.get("kelime_onekleri", []):
		_onekler[str(onek)] = true
	# Yedek: eski vektör dosyasında "kelime_onekleri" yoksa kelime
	# tanıma yapılamaz. Bu durumda anlamsız cümle kapısı atlanır,
	# yoksa her cümle "anlaşılmadı" sayılırdı.
	_onekler_var = _onekler.size() > 0
	var kat: Dictionary = veri.get("kategoriler", {})
	for adi in kat.keys():
		var dizi: Array = kat[adi]
		var v := PackedFloat32Array()
		v.resize(VEKTOR_BOYU)
		for i in mini(dizi.size(), VEKTOR_BOYU):
			v[i] = float(dizi[i])
		_vektorler[str(adi)] = v
		_kategoriler.append(str(adi))
	_hazir = _vektorler.size() > 0


func kategoriler() -> Array:
	return _kategoriler.duplicate()


# --- Metni sadeleştir: küçük harf, sade harf, tek boşluk ---
func sadelestir(metin: String) -> String:
	# Türkçe büyük harfler: İ -> i, I -> ı önce yapılmalı.
	var s := metin.replace("İ", "i").replace("I", "ı")
	s = s.to_lower()
	var esle := {
		"ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u",
		"â": "a", "î": "i", "û": "u", "é": "e",
	}
	for harf in esle.keys():
		s = s.replace(harf, esle[harf])
	# Harf ve rakam dışındaki her şey boşluk olsun.
	var temiz := ""
	for i in s.length():
		var c := s[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			temiz += c
		else:
			temiz += " "
	# Fazla boşlukları tek boşluğa indir.
	var kelimeler := temiz.split(" ", false)
	return " " + " ".join(kelimeler) + " "


# --- Kelime tanıma oranı: cümledeki kelimeler referans sözlükte var mı? ---
# Türkçe ekli dil olduğu için kelimenin tamamı değil ilk 4 harfi
# karşılaştırılır: "güzelsin" ile "güzel" eşleşir.
# Kısa kelimeler ("ne", "mi") oranı şişirmesin diye sayılmaz.
func kapsama(metin: String) -> float:
	var kelimeler: Array = sadelestir(metin).split(" ", false)
	var toplam := 0
	var taninan := 0
	for kelime in kelimeler:
		var k := str(kelime)
		if k.length() < 3:
			continue
		toplam += 1
		var onek := k.substr(0, mini(4, k.length()))
		if _onekler.has(onek):
			taninan += 1
	if toplam == 0:
		return 1.0
	return float(taninan) / float(toplam)


# --- Bir metnin normalize edilmiş 1024 boyutlu vektörü ---
func vektor_uret(metin: String) -> PackedFloat32Array:
	var s := sadelestir(metin)
	var sayim := PackedInt32Array()
	sayim.resize(VEKTOR_BOYU)
	var n := s.length()
	for uzunluk in range(NGRAM_MIN, NGRAM_MAX + 1):
		if n < uzunluk:
			continue
		for i in n - uzunluk + 1:
			var parca := s.substr(i, uzunluk)
			if parca.strip_edges() == "":
				continue
			sayim[_hash(parca)] += 1

	var v := PackedFloat32Array()
	v.resize(VEKTOR_BOYU)
	var kare := 0.0
	for i in VEKTOR_BOYU:
		if sayim[i] > 0:
			# Alt doğrusal ağırlık: çok tekrar eden parça baskın olmasın.
			var w := 1.0 + log(float(sayim[i]))
			v[i] = w
			kare += w * w
	if kare > 0.0:
		var norm := sqrt(kare)
		for i in VEKTOR_BOYU:
			v[i] = v[i] / norm
	return v


# --- FNV-1a hash: aynı parça her zaman aynı gözeye düşer ---
func _hash(parca: String) -> int:
	var h := 2166136261
	for i in parca.length():
		h = h ^ parca.unicode_at(i)
		h = (h * 16777619) & 0xFFFFFFFF
	return h % VEKTOR_BOYU


# --- Olumsuzluk var mı? ---
func olumsuz_mu(metin: String) -> bool:
	var s := " " + sadelestir(metin) + " "
	for kelime in OLUMSUZ_KELIMELER:
		if s.contains(" " + kelime + " ") or s.contains(" " + kelime):
			return true
	for kelime in s.split(" ", false):
		for ek in OLUMSUZ_EKLER:
			# Kısa ekler kelimenin SONUNDA olmalı. Uzun ekler
			# kelimenin içinde de olabilir: "oldurmeyecegim".
			if ek.length() >= 5:
				if kelime.contains(ek):
					return true
			elif kelime.ends_with(ek) and kelime.length() > ek.length() + 1:
				return true
	return false


# --- Asıl analiz ---
func analiz(metin: String) -> Dictionary:
	var sonuc := {
		"kategori": "anlasilmadi",
		"benzerlik": 0.0,
		"ikinci_kategori": "anlasilmadi",
		"ikinci_benzerlik": 0.0,
		"anlasildi": false,
		"olumsuz": false,
		"kaynak": "KarakterNgram",
	}
	var s := metin.strip_edges()
	if s == "" or not _hazir:
		return sonuc

	var v := vektor_uret(s)
	var tanima := kapsama(s)
	var en_iyi := "anlasilmadi"
	var en_iyi_skor := -1.0
	var ikinci := "anlasilmadi"
	var ikinci_skor := -1.0
	for kat in _vektorler.keys():
		var skor := _nokta(v, _vektorler[kat])
		if skor > en_iyi_skor:
			ikinci = en_iyi
			ikinci_skor = en_iyi_skor
			en_iyi = kat
			en_iyi_skor = skor
		elif skor > ikinci_skor:
			ikinci = kat
			ikinci_skor = skor

	var olumsuz := olumsuz_mu(s)
	if olumsuz:
		en_iyi = _olumsuz_cevir(en_iyi, s)
		ikinci = "ilgisiz" if ikinci != en_iyi else ikinci
		en_iyi_skor = en_iyi_skor * 0.85

	# Anlamsız cümle: kelimeler tanınmıyorsa ve benzerlik de zayıfsa.
	# Önek listesi yoksa (eski vektör dosyası) kapı atlanır.
	var anlamsiz := _onekler_var and tanima < ANLAMSIZ_KAPSAMA and en_iyi_skor < ANLAMSIZ_BENZERLIK
	if en_iyi_skor < MIN_BENZERLIK or anlamsiz:
		sonuc["kategori"] = "anlasilmadi"
		sonuc["benzerlik"] = maxf(en_iyi_skor, 0.0)
		sonuc["anlasildi"] = false
	else:
		sonuc["kategori"] = en_iyi
		sonuc["benzerlik"] = en_iyi_skor
		sonuc["anlasildi"] = true
	sonuc["ikinci_kategori"] = ikinci
	sonuc["ikinci_benzerlik"] = maxf(ikinci_skor, 0.0)
	sonuc["olumsuz"] = olumsuz
	sonuc["kapsama"] = tanima
	return sonuc


# --- Olumsuz cümlede kategoriyi düzelt ---
func _olumsuz_cevir(kategori: String, metin: String) -> String:
	var s := " " + sadelestir(metin) + " "
	# "güzel değilsin" iltifat değil, kırıcı bir sözdür.
	if (s.contains("degilsin") or s.contains("degilsiniz")) and (
			s.contains(" guzel ") or s.contains(" tatli ") or
			s.contains(" hos ") or s.contains(" zeki ")):
		return "hakaret"
	# "seni öldürmeyeceğim" tehdit değildir (fiil olumsuzu).
	if kategori == "tehdit" and (s.contains("meyeceg") or s.contains("mayacag")
			or s.contains("miyorum") or s.contains("muyorum")):
		return "ilgisiz"
	# "seni sevmiyorum" bir iltifat değil, kırıcı bir sözdür.
	if kategori == "iltifat" or kategori == "flort":
		return "hakaret"
	# Olumsuzlanmış ağır söz de etkisini yitirir.
	if kategori == "hakaret" or kategori == "tehdit" or kategori == "kufur_kaba_dil":
		return "ilgisiz"
	# "yardım etmeyeceğim" yardım teklifi sayılmaz.
	if OLUMLU_KATEGORILER.has(kategori):
		return "ilgisiz"
	return kategori


# --- İki normalize vektörün nokta çarpımı = cosine benzerliği ---
func _nokta(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var toplam := 0.0
	for i in a.size():
		toplam += a[i] * b[i]
	return toplam
