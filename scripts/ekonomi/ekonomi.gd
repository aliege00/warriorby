extends RefCounted
class_name Ekonomi
# ============================================================
# FAZ H: PARA, ENVANTER, İŞLER VE BECERİ
#
# Para iki türlüdür: altın ve gümüş. 100 gümüş = 1 altın.
# Arayüzde iki para simgesi ve sayılar görünür.
#
# İşler: odun, maden, dükkân tezgâhı ve demirci.
#   - Her işin bir beceri seviyesi vardır (1.0'dan başlar).
#   - Günlük kazanç sınırı vardır; aynı gün sonsuz para
#     kazanılamaz (sömürü engeli).
#   - Hata yapılırsa ücret ve beceri düşer.
#   - İşler mesai saatlerinde yapılır (9:00 - 17:00).
#
# Satış fiyatı düşük, alış fiyatı yüksektir (dükkân kâr eder).
# ============================================================

const GUNLUK_SINIR := 120.0        # günde en fazla bu kadar gümüş kazanılır
const MESAI_BASLANGIC := 9.0
const MESAI_BITIS := 17.0
const GUMUS_PER_ALTIN := 100

# Eşya: satış (oyuncu satar) ve alış (oyuncu alır) fiyatı, gümüş.
const FIYATLAR := {
	"odun": {"satis": 4, "alim": 7},
	"cevher": {"satis": 9, "alim": 14},
	"demir": {"satis": 22, "alim": 32},
	"ekmek": {"satis": 2, "alim": 4},
	"iksir": {"satis": 8, "alim": 14},
	"balta": {"satis": 6, "alim": 30},
	"kazma": {"satis": 6, "alim": 30},
}
const ESYA_ADLARI := {
	"odun": "Odun", "cevher": "Cevher", "demir": "Demir",
	"ekmek": "Ekmek", "iksir": "İksir", "balta": "Balta",
	"kazma": "Kazma",
}
const ISLER := ["odun", "maden", "dukkan", "demirci"]
const IS_ADLARI := {
	"odun": "Odun kırma", "maden": "Madencilik",
	"dukkan": "Dükkân tezgâhı", "demirci": "Demircilik",
}
# Her işin tek başarılı eyleminin taban ücreti (gümüş).
const UCRETLER := {"odun": 6, "maden": 8, "dukkan": 10, "demirci": 12}

var altin := 0
var gumus := 0
var envanter: Dictionary = {}
var beceri: Dictionary = {}
var gun := -1
var gunluk_kazanc := 0.0


func _init() -> void:
	for esya in FIYATLAR.keys():
		envanter[esya] = 0
	for is_adi in ISLER:
		beceri[is_adi] = 1.0


# --- Toplam para (gümüş cinsinden) ---
func toplam_gumus() -> int:
	return altin * GUMUS_PER_ALTIN + gumus


# --- Para ekle; gümüş 100'ü geçince altına çevrilir ---
func para_ekle(miktar: int) -> void:
	if miktar <= 0:
		return
	gumus += miktar
	while gumus >= GUMUS_PER_ALTIN:
		gumus -= GUMUS_PER_ALTIN
		altin += 1


# --- Para harca. Yetmezse false döner ve para değişmez. ---
func harca(miktar: int) -> bool:
	if miktar <= 0:
		return true
	if toplam_gumus() < miktar:
		return false
	var kalan := toplam_gumus() - miktar
	altin = kalan / GUMUS_PER_ALTIN
	gumus = kalan % GUMUS_PER_ALTIN
	return true


# --- Bir eşyanın fiyatı. satis=true ise oyuncunun satış fiyatı. ---
func fiyat(esya: String, satis: bool = false) -> int:
	if not FIYATLAR.has(esya):
		return 0
	return int(FIYATLAR[esya]["satis" if satis else "alim"])


func envanter_ekle(esya: String, adet: int = 1) -> void:
	if not envanter.has(esya):
		envanter[esya] = 0
	envanter[esya] = int(envanter[esya]) + maxi(adet, 0)


func envanter_sayisi(esya: String) -> int:
	return int(envanter.get(esya, 0))


# --- Dükkândan alış. Para ve envanter yeterliyse true. ---
func al(esya: String, adet: int = 1) -> bool:
	var fiyat_toplam := fiyat(esya) * maxi(adet, 1)
	if not harca(fiyat_toplam):
		return false
	envanter_ekle(esya, adet)
	return true


# --- Dükkâna satış. Kazanılan gümüşü döndürür (0 = satılamadı). ---
func sat(esya: String, adet: int = 1) -> int:
	if envanter_sayisi(esya) < adet or adet <= 0:
		return 0
	envanter[esya] = envanter_sayisi(esya) - adet
	var kazanc := fiyat(esya, true) * adet
	para_ekle(kazanc)
	return kazanc


# --- Günlük kazanç sınırı ve mesai ---
func mesai_mi(saat: float) -> bool:
	return saat >= MESAI_BASLANGIC and saat < MESAI_BITIS


func gun_ayarla(yeni_gun: int) -> void:
	if yeni_gun != gun:
		gun = yeni_gun
		gunluk_kazanc = 0.0


func kalan_kazanc() -> float:
	return maxf(GUNLUK_SINIR - gunluk_kazanc, 0.0)


# --- Bir işin beceri çarpanı: 1.0 -> 1.5 (5. seviyede) ---
func beceri_carpani(is_adi: String) -> float:
	var seviye := float(beceri.get(is_adi, 1.0))
	return 1.0 + (seviye - 1.0) * 0.10


func beceri_artir(is_adi: String, puan: float) -> void:
	if not beceri.has(is_adi):
		beceri[is_adi] = 1.0
	beceri[is_adi] = minf(float(beceri[is_adi]) + puan, 5.0)


func beceri_seviyesi(is_adi: String) -> int:
	return int(floor(float(beceri.get(is_adi, 1.0))))


# --- Başarılı bir iş eyleminin ücreti. Mesai ve sınır uygulanır. ---
func is_odulu(is_adi: String, saat: float, oran: float = 1.0) -> int:
	if not mesai_mi(saat):
		return 0
	var taban := int(UCRETLER.get(is_adi, 0))
	var miktar := int(round(float(taban) * beceri_carpani(is_adi)
		* clampf(oran, 0.0, 1.0)))
	miktar = mini(miktar, int(floor(kalan_kazanc())))
	if miktar <= 0:
		return 0
	gunluk_kazanc += float(miktar)
	para_ekle(miktar)
	beceri_artir(is_adi, 0.08)
	return miktar


# --- Hata: o işin ücreti düşer, beceri biraz geriler. ---
func hata_yap(is_adi: String) -> void:
	beceri_artir(is_adi, -0.10)
	if beceri.has(is_adi):
		beceri[is_adi] = maxf(float(beceri[is_adi]), 1.0)
	gunluk_kazanc = maxf(gunluk_kazanc - 3.0, 0.0)


# --- Kayıt için tek metin ---
func kayit_metni() -> String:
	var esyalar: Array = []
	for esya in envanter.keys():
		esyalar.append("%s:%d" % [str(esya), envanter_sayisi(str(esya))])
	var beceriler: Array = []
	for is_adi in beceri.keys():
		beceriler.append("%s:%.2f" % [str(is_adi), float(beceri[is_adi])])
	return "%d,%d|%s|%s" % [altin, gumus, ";".join(esyalar),
		";".join(beceriler)]


# --- Kayıt metnini geri yükle ---
func kayittan_yukle(metin: String) -> void:
	if metin.is_empty():
		return
	var parcalar := metin.split("|", false)
	if parcalar.size() >= 1:
		var para := str(parcalar[0]).split(",", false)
		if para.size() >= 2:
			altin = int(para[0])
			gumus = int(para[1])
	if parcalar.size() >= 2:
		for oge in str(parcalar[1]).split(";", false):
			var ikili := str(oge).split(":", false)
			if ikili.size() == 2:
				envanter[str(ikili[0])] = int(ikili[1])
	if parcalar.size() >= 3:
		for oge in str(parcalar[2]).split(";", false):
			var ikili := str(oge).split(":", false)
			if ikili.size() == 2:
				beceri[str(ikili[0])] = float(ikili[1])


# --- Arayüzde görünen para metni ---
func para_metni() -> String:
	return "ALTIN %d   GÜMÜŞ %d" % [altin, gumus]


# --- Kısa envanter metni ---
func envanter_metni() -> String:
	var parcalar: Array = []
	for esya in ["odun", "cevher", "demir", "ekmek"]:
		parcalar.append("%s %d" % [str(ESYA_ADLARI.get(esya, esya)).to_upper(),
			envanter_sayisi(esya)])
	return "  ".join(parcalar)
