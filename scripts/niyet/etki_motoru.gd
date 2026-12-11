extends RefCounted
# ============================================================
# FAZ D2: İLİŞKİ ETKİ MOTORU
# Niyet kategorisini puan değişimine çevirir.
#
# Kurallar:
#  - Tek cümlede bir puan en fazla MAX_DEGISIM değişir.
#  - Benzerlik düşükse etki düşer.
#  - İki kategori birbirine yakınsa etki yarıya iner.
#  - Aynı kategori art arda yazılırsa etki azalır (spam).
#  - Kısa bekleme süresinde aynı kategori neredeyse etkisizdir.
#  - Kırılan güven yavaş toparlanır.
#  - Hakaret ve tehdit güveni sevgiden daha sert düşürür
#    (tablo değerleri bunu zaten yansıtır).
# Tablo: data/etki_tablosu.json
# ============================================================

const TABLO_DOSYASI := "res://data/etki_tablosu.json"
const MAX_DEGISIM := 3.0            # tek cümlede en fazla puan değişimi
const SPAM_PENCERE := 30.0          # aynı kategori bu süre içinde tekrar sayılır
const SPAM_CEZA := 0.7              # her tekrarda etkiyi bu kadar azalt
const BEKLEME_SURESI := 5.0         # aynı kategori için kısa bekleme
const BEKLEME_CARPANI := 0.25       # bekleme içinde etki çarpanı
const YAKINLIK_CARPANI := 0.5       # iki kategori yakınsa
const MIN_BENZERLIK := 0.18         # analizci ile aynı olmalı
const UST_BENZERLIK := 0.75         # bu benzerlikte etki tam
const EN_AZ_CARPAN := 0.35
const GUVEN_TOPARLANMA := 0.35      # kırık güvenin toparlanma hızı

const KISILIK_ADLARI := ["utangac", "sert", "neseli"]
const DURUMLAR := ["guven", "sevgi", "mutluluk", "ofke", "korku", "hoslanma", "yakinlik"]

var _tablo: Dictionary = {}


func _init() -> void:
	_yukle()


func _yukle() -> void:
	if not FileAccess.file_exists(TABLO_DOSYASI):
		push_warning("Etki tablosu yok: %s" % TABLO_DOSYASI)
		return
	var dosya := FileAccess.open(TABLO_DOSYASI, FileAccess.READ)
	if dosya == null:
		return
	var veri = JSON.parse_string(dosya.get_as_text())
	if typeof(veri) == TYPE_DICTIONARY:
		_tablo = veri.get("kategori", {})


func hazir_mi() -> bool:
	return _tablo.size() > 0


# --- İlişki seviyesi: güven ve sevginin ortalaması ---
func seviye(koylu) -> String:
	var ortalama := (float(koylu.get("guven")) + float(koylu.get("sevgi"))) * 0.5
	if ortalama < 30.0:
		return "dusuk"
	if ortalama < 65.0:
		return "orta"
	return "yuksek"


# --- Bir niyet için puan değişimlerini hesapla ---
# simdi: oyun içi saniye (koylu._zaman kullanılabilir)
func etki_hesapla(koylu, kategori: String, benzerlik: float,
		fark: float, simdi: float) -> Dictionary:
	var sonuc := {"gecerli": false, "kategori": kategori, "deltalar": {}, "carpan": 0.0}
	if kategori == "anlasilmadi" or kategori == "":
		return sonuc
	if not _tablo.has(kategori):
		return sonuc

	var kisi := clampi(int(koylu.get("kisi")), 0, KISILIK_ADLARI.size() - 1)
	var kat_tablo: Dictionary = _tablo[kategori]
	var kisi_tablo: Dictionary = kat_tablo[KISILIK_ADLARI[kisi]]
	var temel: Dictionary = kisi_tablo[seviye(koylu)]

	# 1) Benzerlik çarpanı: düşük benzerlik = düşük etki.
	var b := clampf((benzerlik - MIN_BENZERLIK) / (UST_BENZERLIK - MIN_BENZERLIK), 0.0, 1.0)
	var carpan := EN_AZ_CARPAN + (1.0 - EN_AZ_CARPAN) * b

	# 2) İki kategori yakınsa etki yarıya iner.
	if fark < 0.04:
		carpan *= YAKINLIK_CARPANI

	# 3) Spam ve bekleme süresi.
	var gecmis: Dictionary = koylu.get("etki_gecmisi")
	if gecmis == null:
		gecmis = {}
	var kayit: Dictionary = gecmis.get(kategori, {"zaman": -999.0, "sayac": 0})
	var gecen := simdi - float(kayit.get("zaman", -999.0))
	var sayac := 1
	if gecen <= SPAM_PENCERE:
		sayac = int(kayit.get("sayac", 1)) + 1
		carpan *= 1.0 / (1.0 + SPAM_CEZA * float(sayac - 1))
	if gecen <= BEKLEME_SURESI:
		carpan *= BEKLEME_CARPANI
	gecmis[kategori] = {"zaman": simdi, "sayac": sayac}
	koylu.set("etki_gecmisi", gecmis)

	# 4) Değerleri uygula.
	var deltalar := {}
	for durum in DURUMLAR:
		var d := float(temel.get(durum, 0.0)) * carpan
		# Kırılan güven yavaş toparlanır.
		if durum == "guven" and d > 0.0:
			var tavan := float(koylu.get("guven_tavan"))
			if float(koylu.get("guven")) < tavan - 1.0:
				d *= GUVEN_TOPARLANMA
		d = clampf(d, -MAX_DEGISIM, MAX_DEGISIM)
		deltalar[durum] = snappedf(d, 0.01)

	sonuc["gecerli"] = true
	sonuc["deltalar"] = deltalar
	sonuc["carpan"] = snappedf(carpan, 0.01)
	sonuc["tekrar"] = sayac > 1
	return sonuc


# --- Hesaplanan değişimi köylüye uygula ---
func uygula(koylu, deltalar: Dictionary) -> void:
	for durum in deltalar.keys():
		if not DURUMLAR.has(durum):
			continue
		var yeni := clampf(float(koylu.get(durum)) + float(deltalar[durum]), 0.0, 100.0)
		koylu.set(durum, yeni)
	# Güven tavanı: en yüksek güven seviyesi hatırlanır.
	var tavan := maxf(float(koylu.get("guven_tavan")), float(koylu.get("guven")))
	koylu.set("guven_tavan", tavan)
