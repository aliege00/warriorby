extends RefCounted
# ============================================================
# FAZ D2: NİYET ANALİZCİ (soyut taban sınıf)
# Bir metnin niyet kategorisini bulur.
# Bu sınıf doğrudan kullanılmaz; iki arka uç ondan türer:
#   1) KarakterNgramAnalizci — modelsiz, her zaman çalışır.
#   2) EmbeddingAnalizci — Faz D3 (isteğe bağlı).
# Her arka uç şu sözlüğü döndürür:
#   {
#     "kategori": String,          # en iyi kategori
#     "benzerlik": float,          # 0..1
#     "ikinci_kategori": String,   # ikinci en iyi
#     "ikinci_benzerlik": float,
#     "anlasildi": bool,
#     "olumsuz": bool,             # olumsuzluk yakalandı mı
#     "kaynak": String             # hangi arka uç
#   }
# ============================================================

# --- FAZ D3: ortak metin işlemleri ---
# İki analizci de aynı sadeleştirmeyi ve aynı olumsuzluk
# kurallarını kullanır. KarakterNgram kendi kopyalarını taşır;
# buradakiler yeni arka uçlar içindir.
const OLUMSUZ_KELIMELER := [
	"degil", "yok", "asla", "hayir", "etmem", "etmiyorum", "etmeyecegim",
	"istemiyorum", "sevmiyorum", "sevmeyecegim", "yapmam", "yapmayacagim",
	"olmayacak", "gelmem", "gelmeyecegim", "dusunmuyorum", "guvenmiyorum",
	"begenmiyorum", "hoslanmiyorum", "birakmam", "vermem",
	"soylemem", "konusmam", "olmaz", "yasak", "istemedim", "sevmedim",
]
const OLUMSUZ_EKLER := ["meyeceg", "mayacag", "miyorum", "muyorum", "mem", "mam"]
const OLUMLU_KATEGORILER := [
	"selamlasma", "iltifat", "flort", "hediye_tesekkur", "yardim_teklifi",
	"yardim_isteme", "soru_sorma", "ozur", "soz_verme", "saka",
]


# --- Metni sadeleştir: küçük harf, sade harf, tek boşluk ---
func sadelestir(metin: String) -> String:
	var s := metin.replace("İ", "i").replace("I", "ı")
	s = s.to_lower()
	var esle := {
		"ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u",
		"â": "a", "î": "i", "û": "u", "é": "e",
	}
	for harf in esle.keys():
		s = s.replace(harf, esle[harf])
	var temiz := ""
	for i in s.length():
		var c := s[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			temiz += c
		else:
			temiz += " "
	var kelimeler := temiz.split(" ", false)
	return " " + " ".join(kelimeler) + " "


# --- Olumsuzluk var mı? ---
func olumsuz_mu(metin: String) -> bool:
	var s := " " + sadelestir(metin) + " "
	for kelime in OLUMSUZ_KELIMELER:
		if s.contains(" " + kelime + " ") or s.contains(" " + kelime):
			return true
	for kelime in s.split(" ", false):
		for ek in OLUMSUZ_EKLER:
			if ek.length() >= 5:
				if kelime.contains(ek):
					return true
			elif kelime.ends_with(ek) and kelime.length() > ek.length() + 1:
				return true
	return false


# --- Olumsuz cümlede kategoriyi düzelt ---
func _olumsuz_cevir(kategori: String, metin: String) -> String:
	var s := " " + sadelestir(metin) + " "
	if (s.contains("degilsin") or s.contains("degilsiniz")) and (
			s.contains(" guzel ") or s.contains(" tatli ") or
			s.contains(" hos ") or s.contains(" zeki ")):
		return "hakaret"
	if kategori == "tehdit" and (s.contains("meyeceg") or s.contains("mayacag")
			or s.contains("miyorum") or s.contains("muyorum")):
		return "ilgisiz"
	if kategori == "iltifat" or kategori == "flort":
		return "hakaret"
	if kategori == "hakaret" or kategori == "tehdit" or kategori == "kufur_kaba_dil":
		return "ilgisiz"
	if OLUMLU_KATEGORILER.has(kategori):
		return "ilgisiz"
	return kategori


# Alt sınıflar bunu doldurur.
func analiz(_metin: String) -> Dictionary:
	return {
		"kategori": "ilgisiz",
		"benzerlik": 0.0,
		"ikinci_kategori": "ilgisiz",
		"ikinci_benzerlik": 0.0,
		"anlasildi": false,
		"olumsuz": false,
		"kaynak": "yok",
	}


# Arka uç kullanıma hazır mı? (model dosyası var mı, vektörler yüklendi mi?)
func hazir_mi() -> bool:
	return false


# Ayarlarda gösterilecek ad.
func ad() -> String:
	return "Yok"
