extends "res://scripts/niyet/niyet_analizci.gd"
# ============================================================
# FAZ D3: KELİME VEKTÖRÜ (EMBEDDING) ANALİZCİ
#
# Model: atasoglu/1mb-turkish-embeddings (Model2Vec, MIT)
#   - 32.000 Türkçe parça, her biri 8 boyutlu vektör
#   - toplam ağırlık 1 MB; oyun açılırken model ÇALIŞMAZ
#   - veri önceden hazırlanır: tools/embedding_uret.py
#
# Çalışma:
#   1) Cümledeki her kelimenin vektörü data/kelime_vektorleri.bin
#      dosyasından okunur (int8, 400 KB).
#   2) Kelimeler IDF ağırlığıyla toplanır: "sen", "çok" gibi sık
#      kelimeler az, ayırt edici kelimeler çok ağırlık alır.
#   3) Cümle vektörü, referans cümlenin vektörlerine tek tek
#      benzetilir (1 en yakın komşu). En yakın örnek kazanır.
#   4) Benzerlik eşiğin altındaysa "anlaşılmadı" döner.
#
# Kelimelerin hiçbiri tabloda yoksa (örnek: "qwerty zxcvb")
# sonuç doğrudan "anlaşılmadı" olur.
# Dosya yoksa ya da bozuksa hazır_mi() false döner ve niyet
# motoru karakter n-gram analizcisine döner.
# ============================================================

const KELIME_DOSYASI := "res://data/kelime_vektorleri.bin"
const ORNEK_DOSYASI := "res://data/niyet_embedding.json"
const SIYIR := 127.0                  # int8 sınırı

var _kelimeler: Dictionary = {}       # kelime -> PackedFloat32Array
var _ornekler: Array = []             # [{"kategori": String, "vektor": PackedFloat32Array}]
var _idf: Dictionary = {}             # kelime -> ağırlık
var _varsayilan_agirlik := 3.0        # referansta olmayan kelimenin ağırlığı
var _esik := 0.86                     # bunun altı "anlaşılmadı"
var _boy := 8
var _olcek := 0.40
var _hazir := false


func _init() -> void:
	_yukle()


func ad() -> String:
	return "Kelime vektörü"


func hazir_mi() -> bool:
	return _hazir


func kelime_sayisi() -> int:
	return _kelimeler.size()


func ornek_sayisi() -> int:
	return _ornekler.size()


func esik() -> float:
	return _esik


# --- Veriyi yükle: önce JSON (boy, ölçek, eşik), sonra kelime tablosu ---
func _yukle() -> void:
	_kelimeler.clear()
	_ornekler.clear()
	_idf.clear()
	_hazir = false
	if not FileAccess.file_exists(ORNEK_DOSYASI) or not FileAccess.file_exists(KELIME_DOSYASI):
		push_warning("Embedding verisi yok (FAZ D3 kurulmamış)")
		return
	if not _ornek_json_oku():
		return
	if not _kelimeleri_oku():
		return
	_hazir = not _ornekler.is_empty()


func _ornek_json_oku() -> bool:
	var dosya := FileAccess.open(ORNEK_DOSYASI, FileAccess.READ)
	if dosya == null:
		return false
	var veri = JSON.parse_string(dosya.get_as_text())
	if typeof(veri) != TYPE_DICTIONARY:
		return false
	_boy = int(veri.get("boy", 8))
	_olcek = float(veri.get("olcek", 0.40))
	_esik = float(veri.get("esik", 0.86))
	_varsayilan_agirlik = float(veri.get("varsayilan_agirlik", 3.0))
	var agirliklar: Dictionary = veri.get("idf", {})
	for anahtar in agirliklar.keys():
		_idf[str(anahtar)] = float(agirliklar[anahtar])
	for satir in veri.get("ornekler", []):
		if (satir as Array).size() < 2:
			continue
		var v := PackedFloat32Array()
		var dizi: Array = satir[1]
		v.resize(_boy)
		for i in mini(dizi.size(), _boy):
			v[i] = float(dizi[i])
		_ornekler.append({"kategori": str(satir[0]), "vektor": v})
	return _boy > 0 and not _ornekler.is_empty()


# --- İkili kelime tablosu: "KVK1" + boy(u16) + adet(u32) + kayıtlar ---
func _kelimeleri_oku() -> bool:
	var dosya := FileAccess.open(KELIME_DOSYASI, FileAccess.READ)
	if dosya == null:
		return false
	var sihir := dosya.get_buffer(4).get_string_from_ascii()
	if sihir != "KVK1":
		push_warning("Kelime vektör dosyası tanınmadı")
		return false
	var boy := dosya.get_16()
	var adet := dosya.get_32()
	if boy != _boy:
		push_warning("Kelime vektör boyu uyuşmuyor: %d" % boy)
		return false
	_kelimeler.clear()
	for _i in adet:
		var uzunluk := dosya.get_16()
		var kelime := dosya.get_buffer(uzunluk).get_string_from_utf8()
		var v := PackedFloat32Array()
		v.resize(boy)
		for j in boy:
			var b := dosya.get_8()
			var isaretli := b - 256 if b > 127 else b
			v[j] = float(isaretli) / SIYIR * _olcek
		if kelime != "":
			_kelimeler[kelime] = v
	return _kelimeler.size() > 100


# --- Cümleyi ağırlıklı ortalama vektöre çevir ---
func _cumle_vektoru(kelimeler: Array) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(_boy)
	for kelime in kelimeler:
		var k := str(kelime)
		if not _kelimeler.has(k):
			continue
		var w := float(_idf.get(k, _varsayilan_agirlik))
		var kv: PackedFloat32Array = _kelimeler[k]
		for i in _boy:
			v[i] += kv[i] * w
	var kare := 0.0
	for i in _boy:
		kare += v[i] * v[i]
	if kare > 0.0:
		var uzun := sqrt(kare)
		for i in _boy:
			v[i] = v[i] / uzun
	return v


# --- Asıl analiz ---
func analiz(metin: String) -> Dictionary:
	var sonuc := {
		"kategori": "anlasilmadi",
		"benzerlik": 0.0,
		"ikinci_kategori": "anlasilmadi",
		"ikinci_benzerlik": 0.0,
		"anlasildi": false,
		"olumsuz": false,
		"kaynak": "Embedding",
		"kapsama": 0.0,
	}
	var s := metin.strip_edges()
	if s == "" or not _hazir:
		return sonuc

	var kelimeler: Array = sadelestir(s).split(" ", false)
	var taninan := 0
	var toplam := 0
	for kelime in kelimeler:
		if str(kelime).length() < 3:
			continue
		toplam += 1
		if _kelimeler.has(str(kelime)):
			taninan += 1
	var kapsama := 1.0 if toplam == 0 else float(taninan) / float(toplam)
	sonuc["kapsama"] = kapsama

	var v := _cumle_vektoru(kelimeler)
	var sifir := true
	for i in _boy:
		if absf(v[i]) > 0.000001:
			sifir = false
			break
	# Hiçbir kelime tabloda yok: cümle anlaşılmadı.
	if sifir:
		return sonuc

	# Kategori başına en iyi örnek.
	var kategori_skor := {}
	var en_iyi := "anlasilmadi"
	var en_iyi_skor := -1.0
	for ornek in _ornekler:
		var skor := _nokta(v, ornek["vektor"])
		var kat: String = ornek["kategori"]
		if skor > float(kategori_skor.get(kat, -1.0)):
			kategori_skor[kat] = skor
		if skor > en_iyi_skor:
			en_iyi = kat
			en_iyi_skor = skor
	var ikinci := "anlasilmadi"
	var ikinci_skor := -1.0
	for kat in kategori_skor.keys():
		if kat == en_iyi:
			continue
		if float(kategori_skor[kat]) > ikinci_skor:
			ikinci = str(kat)
			ikinci_skor = float(kategori_skor[kat])

	# Eşik ham benzerliğe bakır: olumsuzluk cezası cümleyi
	# "anlaşılmadı" yapmasın ("güzel değilsin" = hakaret).
	var anlasildi := en_iyi_skor >= _esik
	var olumsuz := olumsuz_mu(s)
	if olumsuz:
		en_iyi = _olumsuz_cevir(en_iyi, s)
		en_iyi_skor = en_iyi_skor * 0.85

	if not anlasildi:
		sonuc["benzerlik"] = maxf(en_iyi_skor, 0.0)
	else:
		sonuc["kategori"] = en_iyi
		sonuc["benzerlik"] = en_iyi_skor
		sonuc["anlasildi"] = true
	sonuc["ikinci_kategori"] = ikinci
	sonuc["ikinci_benzerlik"] = maxf(ikinci_skor, 0.0)
	sonuc["olumsuz"] = olumsuz
	return sonuc


# --- İki normalize vektörün nokta çarpımı = cosine benzerliği ---
func _nokta(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var toplam := 0.0
	for i in mini(a.size(), b.size()):
		toplam += a[i] * b[i]
	return toplam
