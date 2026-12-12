extends RefCounted
class_name Palet
# ============================================================
# ORTAK RENK PALETI
#
# Tek renk paleti: ortaçağ doğal tonları. Her yerde bu renkler
# kullanılır. Neon, parlak doygun renk, gradyan yok.
# Renkler kasıtlı olarak soluk ve mattır.
# ============================================================

const PALET := {
	"toprak": Color(0.36, 0.27, 0.19),        # toprak kahvesi
	"toprak_acik": Color(0.48, 0.38, 0.27),   # tozlu yol
	"yosun": Color(0.27, 0.34, 0.18),         # yosun yeşili
	"yosun_koyu": Color(0.18, 0.24, 0.13),    # koyu yosun
	"tas": Color(0.50, 0.49, 0.46),           # taş grisi
	"tas_koyu": Color(0.33, 0.33, 0.32),      # koyu taş
	"kirik_beyaz": Color(0.82, 0.79, 0.70),   # kirik beyaz
	"pas": Color(0.45, 0.31, 0.26),           # pas kırmızısı
	"kiremit": Color(0.46, 0.28, 0.22),       # kiremit kırmızısı
	"kerpic": Color(0.52, 0.40, 0.28),        # kerpiç beji
	"cobble": Color(0.42, 0.40, 0.37),         # parke taşı grisi
	"plaster": Color(0.72, 0.68, 0.58),       # sıva beji
	"kabuk": Color(0.26, 0.18, 0.12),         # ağaç kabuğu
	"tas_acik": Color(0.62, 0.60, 0.56),      # açık taş
	"koyu_mavi": Color(0.22, 0.26, 0.31),     # koyu mavi-gri
	"ahsap": Color(0.38, 0.28, 0.18),         # ahşap
	"ahsap_koyu": Color(0.24, 0.17, 0.11),    # koyu ahşap
	"altin": Color(0.67, 0.56, 0.32),         # soluk altın
	"deri": Color(0.42, 0.31, 0.22),          # deri
	"gece": Color(0.10, 0.12, 0.15),          # gece göğü
	"yazi": Color(0.86, 0.83, 0.75),          # arayüz yazısı
	"yazi_soluk": Color(0.60, 0.59, 0.55),    # soluk yazı
	"kan": Color(0.42, 0.25, 0.22),           # kuru kan
	"su": Color(0.24, 0.32, 0.34),            # durgun su
}


# --- Ada göre renk (yoksa kirik beyaz) ---
static func renk(ad: String) -> Color:
	return PALET.get(ad, PALET["kirik_beyaz"]) as Color


# --- Aynı rengin hafif farklı tonu (çeşitlilik için) ---
# tohum aynıysa hep aynı sonucu verir; her nesne biraz farklı olur.
static func ton(ad: String, tohum: int, miktar: float = 0.06) -> Color:
	var temel: Color = renk(ad)
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var f := r.randf_range(-miktar, miktar)
	var sonuc := temel.lightened(f) if f > 0.0 else temel.darkened(-f)
	# Doygunluğu düşük tut: parlak renk oluşmasın.
	sonuc.s = minf(sonuc.s, 0.42)
	return sonuc


# --- Testler için: palet doygunluğu düşük mü? ---
static func en_yuksek_doygunluk() -> float:
	var en := 0.0
	for anahtar in PALET:
		en = maxf(en, (PALET[anahtar] as Color).s)
	return en
