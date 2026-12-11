extends RefCounted
# ============================================================
# FAZ D2: YANIT SEÇİCİ
# Metin üreten model yok. Yanıtlar data/yanit_havuzu.json
# dosyasından seçilir.
#
# Seçim sırası:
#   1) Kategori + ilişki seviyesi (düşük/orta/yüksek) havuzu.
#   2) Kişiliğe özel satırlar (varsa).
#   3) Ruh haline özel satırlar (varsa).
# Son verilen yanıtlar tekrar edilmez.
# {isim}, {saat_dilimi}, {son_hediye}, {hava}, {eylem} doldurulur.
# ============================================================

const HAVUZ_DOSYASI := "res://data/yanit_havuzu.json"
const SON_YANIT_SAYISI := 10        # bu kadar son yanıt tekrar etmesin

var _havuz: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 424242
	_yukle()


func _yukle() -> void:
	if not FileAccess.file_exists(HAVUZ_DOSYASI):
		push_warning("Yanıt havuzu yok: %s" % HAVUZ_DOSYASI)
		return
	var dosya := FileAccess.open(HAVUZ_DOSYASI, FileAccess.READ)
	if dosya == null:
		return
	var veri = JSON.parse_string(dosya.get_as_text())
	if typeof(veri) == TYPE_DICTIONARY:
		_havuz = veri


func hazir_mi() -> bool:
	return _havuz.size() > 0


# --- Güven ve sevgiye göre ilişki seviyesi ---
func seviye(koylu) -> String:
	var ortalama := (float(koylu.get("guven")) + float(koylu.get("sevgi"))) * 0.5
	if ortalama < 30.0:
		return "dusuk"
	if ortalama < 65.0:
		return "orta"
	return "yuksek"


func ruh_hali(koylu) -> String:
	if float(koylu.get("ofke")) >= 60.0:
		return "kirgin"
	if float(koylu.get("mutluluk")) >= 65.0:
		return "mutlu"
	return "notr"


func kisi_adi(koylu) -> String:
	var adlar := ["utangac", "sert", "neseli"]
	return adlar[clampi(int(koylu.get("kisi")), 0, adlar.size() - 1)]


# --- Kategori için uygun yanıtı seç ---
# baglam: {"saat_dilimi":..., "hava":..., "son_hediye":..., "eylem":...}
func sec(kategori: String, koylu, baglam: Dictionary) -> String:
	var kat_havuz: Dictionary = _havuz.get("kategori", {}).get(kategori, {})
	var adaylar: Array = []
	if kat_havuz.has(seviye(koylu)):
		adaylar = (kat_havuz[seviye(koylu)] as Array).duplicate()

	# Kişiliğe özel satırlar.
	var kisi_havuz: Dictionary = _havuz.get("kisilik", {}).get(kisi_adi(koylu), {})
	if kisi_havuz.has(kategori):
		adaylar.append_array(kisi_havuz[kategori])

	# Ruh haline özel satırlar.
	var ruh_havuz: Dictionary = _havuz.get("ruh", {}).get(ruh_hali(koylu), {})
	if ruh_havuz.has(kategori):
		adaylar.append_array(ruh_havuz[kategori])

	if adaylar.is_empty():
		return "..."

	# Son verilenleri tekrar etme.
	var son: Array = koylu.get("son_yanitlar")
	if son == null:
		son = []
	var taze: Array = []
	for satir in adaylar:
		if not son.has(satir):
			taze.append(satir)
	if taze.is_empty():
		taze = adaylar
		son.clear()

	var secilen := str(taze[_rng.randi() % taze.size()])
	son.append(secilen)
	while son.size() > SON_YANIT_SAYISI:
		son.pop_front()
	koylu.set("son_yanitlar", son)
	return _doldur(secilen, koylu, baglam)


# --- Yer tutucuları oyun durumuyla doldur ---
func _doldur(satir: String, koylu, baglam: Dictionary) -> String:
	var s := satir
	s = s.replace("{isim}", str(koylu.get("ad")))
	s = s.replace("{saat_dilimi}", str(baglam.get("saat_dilimi", "gün")))
	s = s.replace("{hava}", str(baglam.get("hava", "güzel")))
	s = s.replace("{son_hediye}", str(baglam.get("son_hediye", "çiçek")))
	s = s.replace("{eylem}", str(baglam.get("eylem", "kuleye çıkmak")))
	return s
