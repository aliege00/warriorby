extends Node3D
# ============================================================
# FAZ F: 3 KM DÜNYA, GÜN-GECE VE YAŞAYAN KÖY
#   - Dünya 200 m'den 3 x 3 km'ye (3000 m) büyüdü.
#   - Patika başlangıçtan köyün içinden kuleye uzanır (yaklaşık 800 m).
#   - Büyük kule köyden çok uzaktadır (z = -800).
#   - Oyun akşam başlar; prologda zaman hızlı akar.
#   - Bir oyun günü 5 dakikadır. Hava değişir (güneşli, bulutlu,
#     yağmurlu, sisli); yağmur ekranda çizgilerle görünür.
#   - Köyde 30 ev (parametreli üreteç) ve 56 köylü vardır.
#   - Köylüler günlük programa göre ev, iş ve meydan arasında yürür.
#   - Köy güvenli bölgedir; düşmanlar saldırmaz.
#   - Muhtar köyün girişinde oyuncuyu karşılar.
#   - Kılıç kınında başlar; KILIÇ ÇEK düğmesiyle çekilir.
#   - Dünya süsleri 100 m'lik parçalar hâlinde yüklenir (chunk).
# ============================================================
# FAZ C: BÜYÜK DÜNYA, KÖY VE TEK BÜYÜK KULE
#   - Zemin 120 m'den 200 m'ye büyüdü.
#   - Köy: 8 ev, bir han, taş meydan, kuyu, iki pazar
#     tezgâhı ve fenerler (scripts/dunya/koy.gd).
#   - Patika başlangıçtan köyün içinden büyük kuleye uzanır.
#   - Üç kule yerine tek, 42 m (yaklaşık 14 kat) yüksekliğinde
#     BÜYÜK KULE vardır.
#   - Kuleye dört tur atan 16 parçalı rampa ile yürüyerek çıkılır.
#   - Joystick, kamera, ayarlar ve kayıt düzeni DEĞİŞMEDİ.
# ============================================================
# FAZ 1-6: Birinci şahıs serbest kılıç, düşman yapay zekası,
# gerçek insansı karakterler, PBR dokular, grafik ayarları ve
# yeni ana menü.
# FAZ 6:
#   - Ayarlar paneli genişletildi: kılıç kontrolü, kılıç hareket
#     alanı, kılıç ağırlığı, arayüz saydamlığı, ekran sarsıntısı
#     ve AYARLARI SIFIRLA düğmesi.
#   - ÜÇ kılıç kontrolü:
#       0 = Joystick (eski serbest kılıç)
#       1 = Kaydırma (sağ yarıyı sürükle, kılıç parmağı izler)
#       2 = Düğme (KILIÇ savurur, SİPER blok yapar)
#   - Joystick ve kamera dosyaları DEĞİŞMEDİ.
# FAZ 8: KULELER VE DÜNYA
#   - Üç ayrı kule: KALE (9 m), BATI (6 m), DOĞU (12 m).
#   - Her kulenin dört rampası, sahanlıkları, tacı ve hedef alanı var.
#   - Zirveye varınca kule sayılır; üçü bitince "TÜM KULELER" yazısı çıkar.
#   - Zemin 60 m'den 120 m'ye büyüdü; kuleleri taş yollar bağlar.
#   - Yeni ağaçlar ve kayalar geniş dünyayı doldurur.
#   - Düşmanlar üç kuleye dağıtıldı.
#   - Kule ilerlemesi kayıt dosyasına "kule" anahtarıyla yazılır;
#     eski kayıtlarda bu anahtar yoksa 0 okunur (geriye uyumlu).
#   - Joystick ve kamera dosyaları DEĞİŞMEDİ.
# FAZ 7: EKSTRALAR
#   - Kule çevresinde dört meşale (titreyen ışık ve alev).
#   - Düşman ölünce altın ve bazen can iksiri düşürür.
#   - Altın sayacı, kombo sayacı ve parry'de kısa ağır çekim.
#   - Altın kayıt dosyasına eklenir; eski kayıtlar bozulmaz.
# FAZ 5:
#   - Ana menü baştan yazıldı: arkada canlı 3D kale (taş duvar,
#     kuleler, meşaleler, sis, çok yavaş dönen kamera).
#   - Cinzel yazı tipi, taş/ahşap düğmeler.
#   - HİKAYE ve SANDBOX için ÜÇER kayıt slotu. Her modun kaydı
#     ayrı dosyada tutulur: kayit_hikaye_1, kayit_sandbox_1 gibi.
#   - Sandbox'ta eğitim gösterilmez.
# FAZ 4:
#   - Compatibility renderer kalır.
#   - Düşük / Orta / Yüksek grafik ön ayarı.
#   - Gölge kalitesi, MSAA ve çözünürlük ölçeği ayrı ayrı.
#   - PS1 retro görünümü SEÇENEK; varsayılan kapalı.
#   - Rüzgarda sallanan çim ve ağaçlar.
# FAZ 1 (yeni):
#   - İki joystick: solda yürüme, sağda SERBEST KILIÇ.
#   - Kılıç joystick'i kılıcın ucunu kameranın önündeki düzlemde
#     gezdirir; yay-sönümleyici ağırlık hissi verir.
#   - Bakma: ekranın boş alanından kaydırarak (joystickler hariç).
#   - Koşma yalnızca KOŞ düğmesiyle.
# FAZ 2: düşman aynı kılıç kontrolcüsünü kullanır, blok/parry,
#   kılıç-kılıç çarpışması, dayanıklılık, kıvılcım, hit-stop.
# FAZ 3: kodla üretilen insansı düşmanlar (kapalı kask, zırh,
#   kalkan), ambientCG PBR dokular ve prosedürel animasyon.
#
#   - FAZ 3: insansı düşman modeli, prosedürel animasyon, durum makinesi
#     (farketme, kovalama, yana dolanma, hazırlık, vuruş, kombo, blok,
#     geri çekilme, sendeleme, ölme), aynı anda en fazla 2 saldıran,
#     6 düşman ve üç tip: asker, ağır zırhlı, mızrakçı.
#   - FAZ 2: bıçak boyunca tarama, kılıç-kılıç teması, parry/blok,
#     kıvılcım, hit-stop, kamera sarsıntısı, metal sesi, hasar bölgeleri.
#   - FAZ 1: kamera göz hizasında (ayakta 1.6 m, eğikken 0.9 m),
#     oyuncunun gövdesi görünmez, ekranda detaylı kılıç ve eller var.
#     KILIÇ düğmesi (hafif/ağır, kaydırmayla yön), SİPER düğmesi,
#     can ve dayanıklılık barları.
#   - Dünyanın kuzeyinde 9 m yüksek bir taş kule durur.
#   - Rampa kuleyi dıştan dolanır; yürüyerek zirveye çıkılır.
#   - Kulede bekleyen düşmanlar var (yaklaşınca saldırır, kenarda durur).
#   - En üstte altın taç ve hedef alanı vardır.
#   - Zirveye varınca ekranın ortasında "KULE" yazısı çıkar.
# Joystick ve kamera kodu bu adımda değişmedi.
# Önceki adımlar duruyor:
#   - Eğitim bölümü (5 görev, GEÇ düğmesi)
#   - Kayıt slotları, ana menü, ayarlar, duraklat düğmesi
#   - PS1 görünümü: 3B dünya küçük ekranda çizilir, CRT shader büyütür.
#   - Joystick, koşma, eğilme, kamera, kılıç, düşman, can barları.
# Bütün nesneler _ready() içinde kodla üretilir.
# Editörde elle bir şey kurmana gerek yok.
# ============================================================

# --- Kullanılan scriptler ---
const OYUNCU_SCRIPT := preload("res://scripts/player/oyuncu_hareket.gd")
const KILIC_SCRIPT := preload("res://scripts/player/kilic.gd")
const DUSMAN_SCRIPT := preload("res://scripts/enemy/dusman.gd")
const JOYSTICK_SCRIPT := preload("res://scripts/ui/sanal_joystick.gd")
const KAMERA_ALANI_SCRIPT := preload("res://scripts/ui/kamera_alani.gd")
const EGIL_DUGMESI_SCRIPT := preload("res://scripts/ui/egil_dugmesi.gd")
const SALDIRI_DUGMESI_SCRIPT := preload("res://scripts/ui/saldiri_dugmesi.gd")
const CAN_BARI_SCRIPT := preload("res://scripts/ui/can_bari.gd")
const CRT_SHADER := preload("res://shaders/crt.gdshader")
const ANA_MENU_SCRIPT := preload("res://scripts/ui/ana_menu.gd")
const DURAKLAT_DUGMESI_SCRIPT := preload("res://scripts/ui/duraklat_dugmesi.gd")
const EGITIM_SCRIPT := preload("res://scripts/ui/egitim.gd")
const BILGI_KUTUSU_SCRIPT := preload("res://scripts/ui/bilgi_kutusu.gd")
const SIPER_DUGMESI_SCRIPT := preload("res://scripts/ui/siper_dugmesi.gd")
const KOSMA_DUGMESI_SCRIPT := preload("res://scripts/ui/kosma_dugmesi.gd")
const EKRAN_FLASI_SCRIPT := preload("res://scripts/ui/ekran_flasi.gd")
const EFEKTLER_SCRIPT := preload("res://scripts/efekt/efektler.gd")
const KILIC_ALANI_SCRIPT := preload("res://scripts/ui/kilic_alani.gd")
const TOPLA_SCRIPT := preload("res://scripts/ekstra/topla.gd")
const MESALE_SCRIPT := preload("res://scripts/ekstra/mesale.gd")
const HARITA_SCRIPT := preload("res://scripts/ui/harita.gd")
const MINI_HARITA_SCRIPT := preload("res://scripts/ui/mini_harita.gd")
const KAPI_SCRIPT := preload("res://scripts/dunya/kapi.gd")
const KOYLU_SCRIPT := preload("res://scripts/karakter/koylu.gd")
const KOY_SCRIPT := preload("res://scripts/dunya/koy.gd")
const CIM_ALANI := preload("res://scripts/dunya/cim_alani.gd")
const DETAYLAR := preload("res://scripts/dunya/detaylar.gd")
const PS1_EKRAN_SHADER := preload("res://shaders/ps1_ekran.gdshader")
const KONUSMA_SCRIPT := preload("res://scripts/ui/konusma.gd")
# --- FAZ D2: niyet/duygu anlama ---
const NIYET_MOTORU_SCRIPT := preload("res://scripts/niyet/niyet_motoru.gd")
const ETKI_MOTORU_SCRIPT := preload("res://scripts/niyet/etki_motoru.gd")
const YANIT_SECICI_SCRIPT := preload("res://scripts/niyet/yanit_secici.gd")
const SOHBET_PANELI_SCRIPT := preload("res://scripts/ui/sohbet_paneli.gd")
const BAYRAK_SHADER := preload("res://shaders/bayrak.gdshader")
# --- FAZ F: 3 km dünya, gün-gece, parça yükleme, ev üreteci ---
const GUN_DONGUSU_SCRIPT := preload("res://scripts/dunya/gun_dongusu.gd")
const KOY_URETICI := preload("res://scripts/dunya/koy_uretici.gd")
const DUNYA_DILIMI := preload("res://scripts/dunya/dunya_dilimi.gd")
const TEPE_SCRIPT := preload("res://scripts/dunya/tepe.gd")
# --- FAZ H: para, işler ve dükkân ---
const EKONOMI_SCRIPT := preload("res://scripts/ekonomi/ekonomi.gd")
const IS_ISTASYONU_SCRIPT := preload("res://scripts/dunya/is_istasyonu.gd")
const AGAC_IS_SCRIPT := preload("res://scripts/dunya/agac_is.gd")
const CEVHER_SCRIPT := preload("res://scripts/dunya/cevher.gd")
const DUKKAN_PANELI_SCRIPT := preload("res://scripts/ui/dukkan_paneli.gd")
const ORS_OYUNU_SCRIPT := preload("res://scripts/ui/ors_oyunu.gd")
const YAGMUR_SHADER := preload("res://shaders/yagmur.gdshader")
const CIHAZ_BILGISI := preload("res://scripts/grafik/cihaz_bilgisi.gd")

# --- Dünya ayarları: bu sayıları istediğin zaman değiştirebilirsin ---
const DUNYA_BOYU := 3000.0      # FAZ F: 3 x 3 km dünya (metre)
const ZEMIN_BOYU := DUNYA_BOYU  # Zeminin bir kenarının uzunluğu (eski ad)
const OYUNCU_BOYU := 1.8        # Oyuncu kapsülünün toplam boyu (metre)
const OYUNCU_YARICAP := 0.4     # Oyuncu kapsülünün yarıçapı (metre)
const DUSMAN_KONUM := Vector3(3.0, 0.1, -3.0)   # Eğitim alanındaki düşmanın yeri

# --- FAZ C: TEK BÜYÜK KULE ---
# 14 x 14 m taban, 42 m yükseklik (yaklaşık 14 kat).
# Rampa kuleyi dört kez dolanır; yürüyerek zirveye çıkılır.
#   konum     = kulenin zemindeki merkezi (x, z)
#   yukseklik = kulenin yüksekliği (metre)
const KULELER := [
	{"ad": "BÜYÜK KULE", "konum": Vector2(0.0, -800.0), "yukseklik": 46.0},
]
const KULE_TABAN_BOY := 14.0                    # tabanın genişliği ve derinliği
const KULE_RAMPA_BOY := 2.4                     # rampanın genişliği (metre)
const KULE_HEDEF_YARICAP := 2.2
const KULE_CAN_BEKLEME := 4.0                   # haber kutusu kaç saniye kalsın
const KULE_RAMPA_ADIM := 16                     # rampa parçası (dört tur)
const KULE_RAMPA_YARIM := 10.5                  # rampanın merkezden uzaklığı

# --- FAZ D: köylülerle konuşma ve dostluk ---
const KONUSMA_MENZIL := 3.0        # bu kadar yakındaki köylüyle konuşulur (metre)
const DOSTLUK_KONUSMA := 6         # her konuşmada kazanılan dostluk puanı
const DOSTLUK_SEVIYELERI := ["Yabancı", "Tanıdık", "Dost", "Can dostu"]
const KONUSMA_BUTON_GENISLIK := 260.0
const KONUSMA_BUTON_YUKSEKLIK := 84.0
# FAZ D2: serbest sohbet
const SOHBET_MENZIL := 3.0          # konuşma menzili (metre)
const HAFIZA_SANSI := 0.35          # köylü eski bir şeyi hatırlayıp söylesin mi
const HATIRA_SAYISI := 6            # kaç eski eylem hatırlanır
const VARSAYILAN_GUVEN := 20.0
const VARSAYILAN_SEVGI := 10.0
const VARSAYILAN_MUTLULUK := 50.0
const VARSAYILAN_HOSLANMA := 10.0
const KOYLU_DURUMLARI := ["guven", "sevgi", "mutluluk", "ofke", "korku", "hoslanma", "yakinlik"]
# Köylü eski bir eylemi hatırlayınca söylediği cümle.
const HATIRA_CUMMLELERI := {
	"iltifat": "Geçen bana iltifat etmiştin, hâlâ gülümsüyorum.",
	"hediye_tesekkur": "Bana hediye vermiştin, unutmadım.",
	"saka": "Benimle şaka yapmıştın, hâlâ gülüyorum.",
	"yardim_teklifi": "Bana yardım teklif etmiştin, sağ ol.",
	"flort": "Bana güzel sözler söylemiştin, hatırlıyorum.",
	"ozur": "Özür dilemiştin, aramız düzelmişti.",
}

# FAZ F: başlangıçtan köyün içinden büyük kuleye uzanan yaklaşık
# 800 metre patika. Parçalar uç uca eklenir; kule çok uzaktadır.
const YOLLAR := [
	[Vector3(0.0, 0.0, 8.0), Vector3(0.0, 0.0, -30.0)],
	[Vector3(0.0, 0.0, -30.0), Vector3(4.0, 0.0, -70.0)],
	[Vector3(4.0, 0.0, -70.0), Vector3(-3.0, 0.0, -130.0)],
	[Vector3(-3.0, 0.0, -130.0), Vector3(5.0, 0.0, -200.0)],
	[Vector3(5.0, 0.0, -200.0), Vector3(-6.0, 0.0, -280.0)],
	[Vector3(-6.0, 0.0, -280.0), Vector3(6.0, 0.0, -360.0)],
	[Vector3(6.0, 0.0, -360.0), Vector3(-4.0, 0.0, -440.0)],
	[Vector3(-4.0, 0.0, -440.0), Vector3(3.0, 0.0, -520.0)],
	[Vector3(3.0, 0.0, -520.0), Vector3(-5.0, 0.0, -600.0)],
	[Vector3(-5.0, 0.0, -600.0), Vector3(2.0, 0.0, -680.0)],
	[Vector3(2.0, 0.0, -680.0), Vector3(-5.0, 0.0, -740.0)],
	[Vector3(-5.0, 0.0, -740.0), Vector3(-10.5, 0.0, -789.5)],
]

# --- FAZ F: köylüler ---
# 56 köylü artık kodla üretilir (scripts/dunya/koy_uretici.gd).
# İlk köylü MUHTAR'dır; köyün girişinde durur ve oyuncuyu karşılar.
# Hepsi yetişkindir; çocuk karakter yoktur.

# FAZ 8: dünyayı dolduran kayalar (x, z). Yolların dışında durur.
# --- FAZ D: köylülerin konuşmaları ---
# Her köylünün üç hikâye aşaması var:
#   0 = kuleye çıkılmadı, 1 = kule tamam, 2 = kule tamam + 50 altın.
const KOYLU_KONUSMALARI := [
	[
		["Kuleye tırmanan kimse geri dönmedi. Ama sen güçlü görünüyorsun.",
			"Basamaklar dört kez dolanır. Yorulursan köşede dur.",
			"Yanına iksir almayı unutma, gece çökmeden dön."],
		["Kuleye çıktın! Bunu bütün köy konuşuyor.",
			"Büyük kule artık bize korku vermiyor.",
			"Zirveden ne gördün? Bize anlat, dinlemeye doyamayız."],
		["Altınların da birikmiş. Bir gün bize bir han yaparsın.",
			"Seninle gurur duyuyoruz, şövalye.",
			"Kahramanımızın ismini çocuklara anlatıyoruz."],
	],
	[
		["Kulenin taşları eski bir büyü taşır derler.",
			"Dikkatli ol. Karanlık çökmeden dön.",
			"Kulenin etrafında garip sesler duyulurmuş."],
		["Zirvenin rüzgârı nasıldı? Bize anlat.",
			"Artık köyde herkes seni kahraman diye çağırıyor.",
			"Zirveden köyümüz nasıl görünüyor?"],
		["Altın kesen dolmuş. Cömert bir kahraman ol.",
			"Bir gün kulenin ardındaki diyarı da görürüz belki.",
			"Paylaşmayı bilen kahraman en büyük kahramandır."],
	],
	[
		["Ben çocukken bu kule yoktu... ya da vardı, hatırlamıyorum.",
			"Yaşlılar der ki zirvede bir bayrak dalgalanırmış.",
			"Eski hikâyelerde kule bir deniz feneriydi."],
		["Bu yaşımda bir kahraman gördüm. Sağ ol evlat.",
			"Kule artık sessiz. İyi ki çıktın.",
			"Senin cesaretin bize umut verdi."],
		["Altın iyidir ama dostluk daha iyidir. Bunu unutma.",
			"Köyün kapısı sana hep açık.",
			"Geldiğinde her zaman çayımız hazır."],
	],
	[
		["Hanın ateşi sıcak. Otur, bir çorba iç.",
			"Kuleye çıkacaksan yanına iksir al.",
			"Han sahibi seni ücretsiz ağırlar."],
		["Kuleye çıkan kahraman buraya otursun! Çorba benden.",
			"Köyün adını yükseklere taşıdın.",
			"Seni gördükçe yüzümüz gülüyor."],
		["Kesesinde altın, yüreğinde cesaret... Maşallah.",
			"Yeni bir yolculuk mu düşünüyorsun?",
			"Yolun açık olsun, her zaman bekleriz."],
	],
	[
		["Şu kuleye bak. Dört tur rampa! Merdiven yapmak zor olmuş.",
			"Ben olsam çıkmam. Ama sen çıkarsın.",
			"Merdivenler kaygan, adımını iyi at."],
		["Zirveden aşağı baktın mı? Ben hâlâ cesaret edemem.",
			"Kahraman sensin, ben sadece Ali.",
			"Yüksekte rüzgâr çok serttir, dikkat et."],
		["Altınla ne yapacaksın? Bana bir kılıç alır mısın?",
			"Şaka şaka... belki.",
			"Bir gün ben de senin gibi güçlü olacağım."],
	],
	[
		["Köyümüzün en cesur evladı sensin.",
			"Kuleye çıkmana hep dua ettik.",
			"Eve döndüğünde annem sana çorba pişirir."],
		["Kuleyi fethetmen köyümüze güç verdi.",
			"Artık çocuklarımız korkmadan uyuyor.",
			"Senin gibi bir kahraman her köyde olmalı."],
		["Altınlarınla köyümüze çeşme yaptır.",
			"Bir han, bir okul, bir çeşme... hayalimiz bu.",
			"Senin adını köy meydanına yazacağız."],
	],
	[
		["Kulede ne buldun? Hazine mi, canavar mı?",
			"Dönüşünde bize her şeyi anlat.",
			"Kuledeki sırrı çözmelisin."],
		["Kulenin içi nasıl? Karanlık mıydı?",
			"Işık tutan bir meşale götür.",
			"Zirvede bir bayrak gördün mü?"],
		["Kuledeki altınları köye getir, hepimiz paylaşalım.",
			"Bir kahraman paylaşmayı bilmelidir.",
			"Köyümüz seninle büyüyor."],
	],
	[
		["Eski bir şövalye misin? Zırhın nerede?",
			"Kılıcın keskin görünüyor.",
			"Bize kılıç kullanmayı öğret."],
		["Kuleye kılıçla çıktın, tebrikler.",
			"Şövalye unvanını hak ettin.",
			"Bir gün biz de senin gibi olacağız."],
		["Altınlarınla yeni bir kılıç al.",
			"Daha güçlü bir kılıç seni durdurulmaz yapar.",
			"Köyümüzün kahramanı, seni alkışlıyoruz."],
	],
]

const KAYA_KONUMLARI := [
	Vector2(24.0, 8.0), Vector2(-26.0, 4.0), Vector2(30.0, -18.0),
	Vector2(-30.0, -16.0), Vector2(22.0, -58.0), Vector2(-24.0, -60.0),
	Vector2(44.0, -70.0), Vector2(-46.0, -72.0), Vector2(54.0, -34.0),
	Vector2(-56.0, -36.0), Vector2(16.0, 22.0), Vector2(-18.0, 24.0),
	Vector2(0.0, 30.0), Vector2(62.0, -84.0), Vector2(-62.0, -86.0),
	Vector2(36.0, 32.0), Vector2(-38.0, 30.0),
]

# --- Kamera ayarları (birinci şahıs) ---
# Kamera tam göz hizasında durur; gövde görünmez.
const GOZ_YUKSEKLIGI := 1.6                    # ayakta göz hizası (metre)
const KAMERA_KONUM := Vector3.ZERO             # menteşeye göre: tam gözde
const KAMERA_FOV := 76.0                       # görüş açısı (derece)
const KAMERA_EGIM := -6.0                      # başlangıçta kaç derece aşağı
const KAMERA_MIN_ACI := -70.0                  # en fazla bu kadar aşağı bakabilir
const KAMERA_MAX_ACI := 35.0                   # en fazla bu kadar yukarı bakabilir
const KAMERA_HASSASIYET := 0.22                # parmak 1 piksel = kaç derece
# FAZ A: "Tek joystick" modunda joystick kamerayı bu hızda döndürür.
const TEK_JOYSTICK_HIZ := 150.0                # derece / saniye
const MINI_HARITA_BOYU := 200.0                # sağ üstteki mini haritanın boyu

# --- Arayüz ayarları ---
const JOYSTICK_BOYU := 220.0    # Sol (yürüme) joystick'inin kenarı
const KILIC_JOYSTICK_BOYU := 240.0  # Sağ (kılıç) joystick'inin kenarı
const EGIL_BUTON_BOYU := 110.0  # Eğil düğmesinin kenarı (piksel)
const SALDIRI_BUTON_BOYU := 150.0   # KILIÇ düğmesinin kenarı (piksel)
const SIPER_BUTON_BOYU := 122.0     # SİPER düğmesinin kenarı (piksel)
const KOSMA_BUTON_BOYU := 110.0     # KOŞ düğmesinin kenarı (piksel)
const SIPER_KUCUK_BOYU := 122.0     # FAZ 6: SİPER düğmesi (düğmeli kontrol)

# --- FAZ 7: ekstralar ---
# FAZ C: meşaleler büyük kulenin çevresine konur
# (kule merkezine göre kayma).
const MESALE_KONUMLARI := [
	Vector2(12.5, 0.0),
	Vector2(-12.5, 0.0),
	Vector2(0.0, 12.5),
	Vector2(0.0, -12.5),
]
# Başlangıç alanındaki iki meşale.
const MESALE_BASLANGIC := [
	Vector3(4.5, 0.0, 2.0),
	Vector3(-4.5, 0.0, 2.0),
]
# FAZ C: köy meydanını aydınlatan iki meşale.
const MESALE_KOY := [
	Vector3(-6.5, 0.0, -6.0),
	Vector3(6.5, 0.0, -6.0),
	Vector3(-6.5, 0.0, -16.0),
	Vector3(6.5, 0.0, -16.0),
	Vector3(-6.5, 0.0, -26.0),
	Vector3(6.5, 0.0, -26.0),
	Vector3(-6.5, 0.0, -36.0),
	Vector3(6.5, 0.0, -36.0),
	Vector3(-6.5, 0.0, -46.0),
	Vector3(6.5, 0.0, -46.0),
	Vector3(0.0, 0.0, -55.0),
]
const KOMBO_SURESI := 1.8          # bu kadar saniye vuruş gelmezse kombo biter
const IKSIR_SANSI := 0.35          # ölen düşmanın iksir düşürme şansı
const IKSIR_CANI := 25.0           # iksirin verdiği can
const DURAKLAT_BUTON_BOYU := 96.0   # Duraklat düğmesinin kenarı (piksel)
const EGITIM_GENISLIK := 600.0      # Eğitim kutusunun genişliği (piksel)
const EGITIM_YUKSEKLIK := 160.0     # Eğitim kutusunun yüksekliği (piksel)

# --- Eğitim görevleri (sırayla gösterilir) ---
const EGITIM_GOREVLERI := [
	"Sağdaki KILIÇ ÇEK düğmesine bas; kılıcı kınından çıkar.",
	"Sol alttaki joystick'e bas ve oyuncuyu yürüt.",
	"Ekranın boş alanını sürükleyerek kamerayı çevir.",
	"KOŞ düğmesine bas ve koş.",
	"EĞİL düğmesine bas ve çömel.",
	"Sağdaki kılıç kontrolüyle kılıcı hızla savur.",
	"KOŞ düğmesiyle koş; Stamina çubuğu azalsın.",
]
const CAN_BARI_GENISLIK := 260.0
const CAN_BARI_YUKSEKLIK := 44.0

# --- PS1 retro görünümü (varsayılan KAPALI) ---
# Retro açıkken 3B dünya 320 x 180 pikselde çizilir, CRT shader büyütür.
# Kapalıyken ekranın kendi çözünürlüğü (çözünürlük ölçeğiyle) kullanılır.
const PS1_GENISLIK := 320
const PS1_YUKSEKLIK := 180
# FAZ E: PS1 ekran efekti. Goruntu ekranin %75'inde cizilir,
# nearest filtre ile buyur; hafif dithering renkleri azaltir.
const PIKSEL_OLCEGI := 0.75
const PS1_RENK_SAYISI := 40.0
const CIM_MESAFESI := 45.0        # cim yalnizca bu mesafede cizilir
# FAZ OPT: gorunur mesafe. Bundan uzak agac, kaya ve cali yumusakca
# silinir. Sis bu sinirla birlikte calisir; kesik kenar gorunmez.
const GORUS_MESAFESI := 140.0

# --- FAZ F: gün-gece, güvenli bölge, muhtar, hava ---
const SAAT_BASLANGIC := 17.6          # oyun akşam başlar
const KOY_GUVENLI_YARICAP := 75.0     # köy çevresi güvenli bölge (metre)
const MUHTAR_MENZIL := 9.0            # muhtar bu mesafede karşılar
const SAAT_YENILEME := 0.25           # saat yazısı kaç saniyede yenilenir
const YAGMUR_YOGUNLUK := 0.55         # yağmur ekran kaplaması
const DUNYA_GORUS_MESAFESI := 700.0   # kamera bu kadar uzağı görür
# GORUS_MESAFESI: daglar ve gokyuzu icin kamera uzakligi degismez;
# agac, kaya ve cali GORUS_MESAFESI'nde yumusakca kaybolur.
const KOYLU_GORUNUR_SAYISI := 14       # aynı anda çizilen en fazla köylü
const KOYLU_GORUNUR_MESAFE := 58.0     # bundan uzak köylü çizilmez
const KOYLU_SEYRELTME := 0.4           # seyreltme kaç saniyede bir

# --- Ayar ve kayıt dosyaları ---
const AYAR_DOSYASI := "user://ayarlar.cfg"
const KAYIT_SLOT_SAYISI := 3                         # Her modda kaç kayıt slotu var
const KAYIT_YOLU := "user://kayit_%s_%d.cfg"        # %s = mod, %d = slot (1..3)
const MODLAR := ["hikaye", "sandbox"]               # FAZ 5: iki oyun modu

# --- Düğüm referansları ---
var oyuncu: CharacterBody3D
var carpisma: CollisionShape3D    # Oyuncunun fizik kapsülü (eğilince kısalır)
var govde_mesh: MeshInstance3D
var kilic: Node3D                 # Oyuncunun elindeki kılıç
var dusmanlar: Array = []          # Bütün mor düşmanlar (eğitim alanı + kule)
var kamera_mentesesi: Node3D      # Sağ-sol dönüş (yaw)
var kamera_egik: Node3D           # Yukarı-aşağı eğim (pitch)
var kamera: Camera3D
var joystick: Control
var egil_dugmesi: Control
var kilic_joystick: Control      # FAZ 1: sağdaki serbest kılıç joystick'i
var kilic_alani: Control          # FAZ 6: kaydırmalı kılıç alanı
var saldiri_dugmesi: Control      # FAZ 6: KILIÇ düğmesi
var siper_dugmesi: Control        # FAZ 6: SİPER düğmesi
var kosma_dugmesi: Control
var dayaniklilik_bari: Control
var ekran_flasi: Control          # kısa beyaz parlama (FAZ 2)
var efektler: Node3D              # kıvılcım, toz, ses, hit-stop (FAZ 2)
var duraklat_dugmesi: Control
var arayuz_katmani: CanvasLayer   # Menü açıkken arayüzü gizlemek için
var kamera_alani: Control
var can_bari: Control
var kamera_aci := KAMERA_EGIM     # Kameranın şu anki dikey açısı (derece)
var dunya: SubViewport            # 3B dünyanın çizildiği küçük ekran
var goruntu_kaplama: TextureRect  # O küçük ekranı büyüterek gösteren katman
var crt_malzeme: ShaderMaterial   # CRT shader'ın ayarları (gücü değişir)
var ana_menu: Control             # Açılıştaki menü
# --- FAZ 7: ekstralar ---
var altin := 0                     # toplanan altın
var toplamalar: Array = []          # yerdeki altın / iksir düğümleri
var _kombo := 0                    # arka arkaya vuruş sayısı
var _kombo_kalan := 0.0            # kombo bitiş sayacı
var _kombo_yazisi: Label
var _altin_yazisi: Label
var _son_can := 100.0
var ortam: Environment            # FAZ 4: gökyüzü, sis, tonemap
var gunes: DirectionalLight3D     # FAZ 4: gölge ve ışık ayarları

# --- Kullanıcının ayarları (menüden değişir, dosyaya yazılır) ---
var kamera_hassasiyeti := KAMERA_HASSASIYET   # boş alandan kaydırma hızı
var tarama_gucu := 0.22                       # CRT tarama çizgisi koyuluğu
var grafik_onayar := 2                        # 0 düşük, 1 orta, 2 yüksek (FAZ B varsayılanı)
var golge_kalitesi := 2                       # 0 kapalı, 1 düşük, 2 orta, 3 yüksek
var msaa := 1                                 # 0 kapalı, 1 = 2x, 2 = 4x
var cozunurluk_olcegi := 0.85                 # 0.4 - 1.0
var retro_acik := false                       # CRT tarama çizgileri
# --- FAZ E: PS1 görünümü ve performans ayarları ---
var ps1_acik := true                          # PS1 ekran efekti (varsayılan AÇIK)
var piksel_olcegi := PIKSEL_OLCEGI            # 0.4 - 1.0
var dither_gucu := 0.5                        # renk azaltma şiddeti
var kopse_titremesi := false                  # vertex snapping (varsayılan kapalı)
var afin_doku := false                        # afin doku (varsayılan kapalı)
var parlaklik := 1.0                          # 0.7 - 1.3
var cim_yogunlugu := 1.0                      # 0.0 - 1.5
var fps_siniri := 60                          # 30 / 60 / 90 / 120
var fps_gosterge := false                     # geliştirici göstergesi
# FAZ M: Mobile on ayarinin calisma anindaki degerleri.
var gorus_mesafesi := GORUS_MESAFESI           # agac/kaya gorunurlugu
var cim_mesafesi := CIM_MESAFESI               # cim cizim mesafesi
var pil_tasarrufu := false                     # en dusuk ayara in
var _pil_oncesi_onayar := 1                    # pil kapaninca geri donulecek on ayar
var cihaz_bilgi: Dictionary = {}               # GPU, RAM, onerilen on ayar
var cihaz_metni := "Cihaz bilgisi okunuyor..." # Ayarlar panelindeki satir
var fps_yazisi: Label
var _fps_sayac := 0.0
var _cim_kok: Node3D
# --- FAZ F: gün-gece, hava, kın ve güvenli bölge ---
var gun_dongusu: Node               # 5 dakikalık gün + hava
var saat_yazisi: Label              # üst ortadaki saat / hava yazısı
var yagmur_kaplama: ColorRect       # yağmur ekran kaplaması
var kilic_dugmesi: Button           # KILIÇ ÇEK / KINI düğmesi
var _saat_sayac := 0.0
var _koylu_sayac := 0.0
var _muhtar_geldi := false
var _guvenli_bolgede := false
# --- FAZ 6: kılıç kontrolü ve arayüz ayarları ---
var kilic_kontrol := 0                        # 0 joystick, 1 kaydırma, 2 düğme
var kilic_menzil := 1.0                       # kılıcın hareket alanı çarpanı
var kilic_agirlik := 0.0                      # ek ağırlık (0 hafif, 0.8 çok ağır)
var arayuz_saydamligi := 1.0                  # arayüz düğmelerinin saydamlığı
var sarsinti_gucu := 1.0                      # ekran sarsıntısı çarpanı
var oyun_basladi := false                      # Bir slottan oyun açıldı mı?
var oyun_modu := "hikaye"                       # FAZ 5: "hikaye" veya "sandbox"
var oyun_slot := 0                              # FAZ 5: açık kayıt slotu (0..2)

# --- Eğitim durumu ---
var egitim                         # Üst ortadaki eğitim kutusu
var egitim_aktif := false          # Eğitim şu an sürüyor mu?
var egitim_goruldu := false        # Eğitim bitti veya atlandı mı?
var egitim_adimi := 0              # Şu anki görev numarası (0'dan başlar)
var egitim_kapanma := 0.0          # Bitiş yazısının ekranda kalma süresi
var egitim_bekleme := 0.0          # Her görev en az bu kadar görünür
var egitim_baslangic_konum := Vector3.ZERO
var egitim_baslangic_yaw := 0.0
var egitim_baslangic_saldiri := 0
var egitim_baslangic_dayaniklilik := 100.0
var egitim_siper_sure := 0.0        # SİPER görevinde blok kaç saniye tutuldu
var saldiri_sayisi := 0            # Kaç kez vuruldu (eğitim için)

# --- FAZ 8: kule durumu ---
var kule_mesaji: Control           # Ekranın ortasındaki kısa haber kutusu
var kule_hedefleri: Array = []      # her kulenin zirvesindeki hedef alanı
var kule_tamam: Array = []          # her kule için "zirveye ulaşıldı" bayrağı
var kule_sayisi := 0                # tamamlanan kule sayısı
var kule_bitti := false             # üç kule de bitti mi?
var _sarsinti := 0.0               # kamera sarsıntısı gücü (FAZ 2)
# --- FAZ 10: harita ---
var harita_acik := false           # harita paneli açık mı?
var harita_dugmesi: Control       # HARİTA düğmesi
var harita_katmani: CanvasLayer   # harita katmanı
var harita: Control              # harita paneli
var mini_harita: Control         # FAZ A: sağ üstteki mini harita
var kapilar: Array = []          # FAZ A: animasyonlu kapılar
var koyluler: Array = []         # FAZ B: köylüler

# --- FAZ H: para, envanter, iş yerleri, dükkân ve örs ---
var ekonomi = null                  # EKONOMI_SCRIPT örneği
var is_istasyonlari: Array = []     # iş yerleri
var _yakindaki_istasyon = null      # menzildeki iş yeri
var is_dugmesi: Button              # ÇALIŞ / DÜKKÂN / ÖRS düğmesi
var alet_dugmesi: Button            # kılıç / balta / kazma / çekiç
var envanter_yazisi: Label
var dukkan_paneli: Control
var ors_oyunu: Control
var _gun_no := 0
var _son_saat := 0.0

# --- FAZ D: konuşma, dostluk ve hikâye ---
var sohbetler: Array = []         # her köylüyle kaç kez konuşuldu
var konusma: Control              # konuşma paneli
var konus_dugmesi: Button        # yakında köylü varsa görünen düğme
var _konusan_koylu = null         # şu an konuşulan köylü

# --- FAZ D2: niyet motoru ve serbest sohbet ---
var niyet_motoru                 # ayrı iplikte çalışan analiz motoru
# FAZ D3: 0 otomatik (vektör + yedek), 1 kelime vektörü, 2 karakter n-gram
var niyet_analizci := 0
var etki_motoru                   # kategori -> puan değişimi
var yanit_secici                  # şablon havuzundan cevap seçer
var sohbet_paneli: Control        # serbest yazı paneli
var sohbet_dugmesi: Button        # yakında köylü varsa görünen SOHBET düğmesi
var _sohbet_koylu = null          # sohbet edilen köylü
var _son_hediye := "çiçek"        # en son verilen hediye (yer tutucu)

# --- FAZ 9: görev ve kız karakter ---
var cinsiyet := 0                 # 0 erkek, 1 kız
var dusman_oldurulen := 0        # toplam öldürülen düşman
var gorev_indeks := 0           # şu anki görev (GOREVLER içinde)
var gorev_bitti := false        # tüm görevler bitti mi?
# FAZ C: tek büyük kuleye göre görevler. Liste yine altı görev;
# eski kayıtlardaki gorev_indeks değeri aralık dışına çıkmaz.
const GOREVLER := [
	{"ad": "3 düşmanı yen", "tip": "oldur", "hedef": 3},
	{"ad": "25 altın topla", "tip": "altin", "hedef": 25},
	{"ad": "10 düşmanı yen", "tip": "oldur", "hedef": 10},
	{"ad": "50 altın topla", "tip": "altin", "hedef": 50},
	{"ad": "15 düşmanı yen", "tip": "oldur", "hedef": 15},
	{"ad": "Büyük kulenin zirvesine tırman", "tip": "kule", "hedef": 1},
]
var _gorev_yazisi: Label

# --- FAZ 6: düğmeli kontrolün savurma animasyonu ---
var _vurus_asama := 0             # 0 yok, 1 savurma, 2 geri dönüş
var _vurus_zaman := 0.0
var _vurus_sure := 0.14
var _vurus_bas := Vector2.ZERO
var _vurus_son := Vector2.ZERO
var _siper_acik := false          # SİPER düğmesi basılı mı?


func _ready() -> void:
	# FAZ H: dünyadaki toplanabilir eşyalar bu düğüme bağlanır.
	add_to_group("oyun_kontrol")
	_cihaz_bilgisi_hazirla()      # FAZ M: GPU / RAM oku, ön ayar öner
	_ayarlari_yukle()             # Kayıtlı ayarları oku (menüden önce)
	Engine.physics_ticks_per_second = 45
	_ekonomi_kur()                # FAZ H: para ve beceri
	_ps1_gorunum_olustur()        # Küçük ekran + CRT katmanı (önce kurulmalı)
	_ortam_olustur()              # Gökyüzü + ortam ışığı
	_zemin_olustur()              # Yürünebilir zemin
	_isik_olustur()               # Güneş (yönlü ışık)
	_gun_dongusu_olustur()        # FAZ F: 5 dakikalık gün-gece ve hava
	_efektleri_olustur()          # FAZ 2: kıvılcım, toz, metal sesi, hit-stop
	oyuncu = _oyuncu_olustur()    # Kapsül oyuncu (hareket scripti takılı)
	_kamera_olustur(oyuncu)       # Oyuncuya bağlı kamera menteşeleri
	# FAZ 1: kılıç ve eller KAMERAYA bağlıdır (birinci şahıs görünüm).
	# Kılıç artık serbest: joystick ile hareket eder, yay ile ağırlık hissi.
	kilic = _kilic_olustur(kamera_egik)
	kilic.call("kilici_kinla")    # FAZ F: oyun kılıç kınında başlar
	_yollari_olustur()            # FAZ C: köyden büyük kuleye patika
	_koyu_olustur()               # FAZ C: evler, han, meydan, kuyu
	_kuleleri_olustur()           # FAZ C: tek büyük kule + rampalar + hedef
	_kapilari_olustur()           # FAZ A: animasyonlu, çarpışmalı kapılar
	_koyluleri_olustur()          # FAZ B: yumuşak modelli köylüler
	_is_yerlerini_olustur()       # FAZ H: odun, maden, dükkân, demirci
	_niyet_kur()                  # FAZ D2: niyet/duygu motoru
	_mesaleleri_olustur()         # FAZ 7/8: her kulenin çevresinde meşaleler
	# FAZ 4: rüzgarda sallanan çim ve ağaçlar.
	Bitkiler.olustur(dunya)       # FAZ E: ağaç istekleri
	_agaclari_yay()               # FAZ 8: geniş dünyaya ek ağaçlar
	Bitkiler.agaclari_olustur(dunya)   # FAZ E: iki MultiMesh
	_cimleri_olustur()            # FAZ E: chunk'lı MultiMesh çim
	_detaylari_olustur()          # FAZ E: varil, sandık, çalı, çit
	_kayalari_olustur()           # FAZ 8: dünyayı dolduran kayalar
	TEPE_SCRIPT.olustur(dunya)    # FAZ OPT: tepeler ve uzak dağlar
	_dunya_parcalari_olustur()    # FAZ F: 3 km dünyada parça yükleme
	_dusmanlari_olustur()         # Patika ve kuledeki düşmanlar
	_arayuz_olustur()             # Joystick + kamera alanı + düğmeler
	_panelleri_olustur()          # FAZ H: dükkân ve örs panelleri
	_fps_gostergesi_olustur()     # FAZ E: geliştirici FPS göstergesi
	_baglantilari_kur()           # Parçaları birbirine bağla
	# FAZ 4: grafik ayarlarını uygula (menüden önce).
	_grafik_uygula()
	get_viewport().size_changed.connect(_gorunum_guncelle)
	_menu_olustur()               # Ana menü (en üstte)
	get_tree().paused = true      # Oyun menü kapanana kadar durur
	_gorev_guncelle()
	print("FAZ H hazır: para, işler, dükkân ve demirci")


# ============================================================
# FAZ H: PARA VE İŞLER
# ============================================================
# --- Ekonomiyi kur: para, envanter ve beceri ---
func _ekonomi_kur() -> void:
	ekonomi = EKONOMI_SCRIPT.new()
	is_istasyonlari.clear()


# --- Çalışma yerleri: köyün çevresinde dört iş yeri ---
func _is_yerlerini_olustur() -> void:
	var yerler := [
		{"tur": "dukkan", "konum": Vector3(9.0, 0.0, -20.0)},
		{"tur": "demirci", "konum": Vector3(-13.0, 0.0, -25.0)},
		{"tur": "odun", "konum": Vector3(-22.0, 0.0, -44.0)},
		{"tur": "maden", "konum": Vector3(-40.0, 0.0, -46.0)},
	]
	for veri in yerler:
		var istasyon := IS_ISTASYONU_SCRIPT.new()
		istasyon.name = "IsYeri_" + str(veri["tur"])
		istasyon.set("tur", str(veri["tur"]))
		istasyon.position = veri["konum"]
		_dunyaya_ekle(istasyon)
		is_istasyonlari.append(istasyon)

	# Odun kırma alanının çevresinde kesilebilir ağaçlar.
	for konum in [Vector3(-25.0, 0.0, -47.0), Vector3(-19.0, 0.0, -48.5),
			Vector3(-24.0, 0.0, -51.0)]:
		var agac := AGAC_IS_SCRIPT.new()
		agac.position = konum
		_dunyaya_ekle(agac)
	# Maden girişinin çevresinde cevher damarları.
	for konum in [Vector3(-42.0, 0.0, -42.0), Vector3(-37.0, 0.0, -44.0),
			Vector3(-44.0, 0.0, -49.0)]:
		var damar := CEVHER_SCRIPT.new()
		damar.position = konum
		_dunyaya_ekle(damar)


# --- Dükkân ve örs panelleri (arayüz katmanında) ---
func _panelleri_olustur() -> void:
	if arayuz_katmani == null:
		return
	dukkan_paneli = DUKKAN_PANELI_SCRIPT.new()
	dukkan_paneli.name = "DukkanPaneli"
	dukkan_paneli.visible = false
	arayuz_katmani.add_child(dukkan_paneli)
	dukkan_paneli.connect("kapandi", Callable(self, "_ekonomi_paneli_kapandi"))
	ors_oyunu = ORS_OYUNU_SCRIPT.new()
	ors_oyunu.name = "OrsOyunu"
	ors_oyunu.visible = false
	arayuz_katmani.add_child(ors_oyunu)
	ors_oyunu.connect("kapandi", Callable(self, "_ekonomi_paneli_kapandi"))


# --- Panel kapandı: oyun devam eder ---
func _ekonomi_paneli_kapandi() -> void:
	if (ana_menu == null or not ana_menu.visible) and not harita_acik:
		get_tree().paused = false


# --- Günün saati (yoksa 12) ---
func _saat() -> float:
	if gun_dongusu != null and is_instance_valid(gun_dongusu):
		return float(gun_dongusu.call("saat"))
	return 12.0


# --- Her karede: yakındaki iş yeri ve gün sayacı ---
func _is_yerleri_guncelle() -> void:
	if ekonomi == null:
		return
	var saat := _saat()
	if saat < _son_saat:
		_gun_no += 1
	_gun_no = maxi(_gun_no, 0)
	_son_saat = saat
	_ekonomi_gun_ayarla()

	_yakindaki_istasyon = null
	var en_kisa := 999.0
	if oyuncu != null:
		for istasyon in is_istasyonlari:
			if istasyon == null or not is_instance_valid(istasyon):
				continue
			if not istasyon.call("yakinda_mi", oyuncu):
				continue
			var fark: Vector3 = istasyon.global_position - oyuncu.global_position
			fark.y = 0.0
			if fark.length() < en_kisa:
				en_kisa = fark.length()
				_yakindaki_istasyon = istasyon

	if is_dugmesi == null:
		return
	var gorunur: bool = _yakindaki_istasyon != null and oyun_basladi \
		and (dukkan_paneli == null or not dukkan_paneli.visible) \
		and (ors_oyunu == null or not ors_oyunu.visible)
	is_dugmesi.visible = gorunur
	if not gorunur:
		return
	var tur := str(_yakindaki_istasyon.get("tur"))
	match tur:
		"dukkan":
			is_dugmesi.text = "DÜKKÂN"
		"demirci":
			is_dugmesi.text = "ÖRS"
		"odun":
			is_dugmesi.text = "ODUN KIR"
		"maden":
			is_dugmesi.text = "MADEN KAZ"
		_:
			is_dugmesi.text = "ÇALIŞ"
	is_dugmesi.disabled = not ekonomi.mesai_mi(saat)


func _ekonomi_gun_ayarla() -> void:
	if ekonomi != null:
		ekonomi.gun_ayarla(_gun_no)


# --- İŞ düğmesi: dükkânı / örsü aç ya da aleti seç ---
func _is_basildi() -> void:
	if _yakindaki_istasyon == null:
		return
	if not ekonomi.mesai_mi(_saat()):
		if kule_mesaji != null:
			kule_mesaji.call("goster", "MESAİ DIŞI",
				"İşler 09:00 - 17:00 arasında yapılır.", 2.5)
		return
	var tur := str(_yakindaki_istasyon.get("tur"))
	match tur:
		"dukkan":
			if dukkan_paneli != null:
				dukkan_paneli.call("ac", ekonomi, _saat())
				get_tree().paused = true
		"demirci":
			if ors_oyunu != null:
				ors_oyunu.call("ac", ekonomi, _saat())
				get_tree().paused = true
		"odun":
			_alet_sec("balta")
			if kule_mesaji != null:
				kule_mesaji.call("goster", "ODUN KIRMA",
					"Balta elinde. Ağaca vur.", 2.0)
		"maden":
			_alet_sec("kazma")
			if kule_mesaji != null:
				kule_mesaji.call("goster", "MADENCİLİK",
					"Kazma elinde. Cevhere vur.", 2.0)


# --- Alet düğmesi: kılıç -> balta -> kazma -> çekiç ---
func _alet_degistir() -> void:
	if kilic == null:
		return
	var sira: Array = ["kilic", "balta", "kazma", "cekic"]
	var simdiki := str(kilic.call("alet_adi")) if kilic.has_method("alet_adi") else "kilic"
	var indeks := sira.find(simdiki)
	var yeni := str(sira[(indeks + 1) % sira.size()])
	_alet_sec(yeni)


# --- Aleti seç ve hasar çarpanını ayarla ---
func _alet_sec(ad: String) -> void:
	if kilic == null:
		return
	kilic.call("alet_degistir", ad)
	# Hasar çarpanı artık kilic.alet_degistir içinde ayarlanır.
	if alet_dugmesi != null:
		var adlar := {"kilic": "KILIÇ", "balta": "BALTA",
			"kazma": "KAZMA", "cekic": "ÇEKİÇ"}
		alet_dugmesi.text = "ALET: " + str(adlar.get(ad, ad)).to_upper()


# --- PS1 görünümü: küçük ekran + büyüten CRT katmanı ---
func _ps1_gorunum_olustur() -> void:
	# 1) Dünyanın çizileceği küçük ekran.
	#    Bütün 3B nesneler bu düğümün çocuğu olacak.
	dunya = SubViewport.new()
	dunya.name = "Dunya"
	# FAZ E: PS1 açıkken görüntü ekranın %75'inde çizilir.
	dunya.size = GrafikAyarlari.boyut_hesapla(
		get_viewport().get_visible_rect().size, ps1_acik, piksel_olcegi)
	dunya.render_target_update_mode = SubViewport.UPDATE_ALWAYS   # her kare yenile
	dunya.msaa_3d = GrafikAyarlari.msaa_modu(msaa)
	# FAZ M: 3B cozunurluk olcegi on ayardan gelir (mobil GPU icin).
	dunya.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	dunya.scaling_3d_scale = cozunurluk_olcegi
	dunya.handle_input_locally = false                              # dokunmayı kendine almasın
	dunya.use_occlusion_culling = true                              # occlusion culling
	add_child(dunya)

	# 2) Bu görüntüyü ekrana büyüten katman.
	#    layer = 0: arayüzün (layer 1) altında kalır.
	var katman := CanvasLayer.new()
	katman.name = "Goruntu"
	katman.layer = 0
	add_child(katman)

	# 3) Bütün ekranı kaplayan resim kutusu.
	goruntu_kaplama = TextureRect.new()
	goruntu_kaplama.name = "GoruntuKaplama"
	goruntu_kaplama.texture = dunya.get_texture()
	# PS1 açıkken pikseller net (nearest), kapalıyken yumuşak (linear).
	goruntu_kaplama.texture_filter = (CanvasItem.TEXTURE_FILTER_NEAREST
		if ps1_acik else CanvasItem.TEXTURE_FILTER_LINEAR)
	goruntu_kaplama.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	goruntu_kaplama.stretch_mode = TextureRect.STRETCH_SCALE            # ekranı tamamen kapla
	goruntu_kaplama.mouse_filter = Control.MOUSE_FILTER_IGNORE          # dokunmayı engelleme
	goruntu_kaplama.anchor_left = 0.0
	goruntu_kaplama.anchor_top = 0.0
	goruntu_kaplama.anchor_right = 1.0
	goruntu_kaplama.anchor_bottom = 1.0

	# 4) FAZ E: PS1 ekran malzemesi (dither + isteğe bağlı tarama).
	crt_malzeme = ShaderMaterial.new()
	crt_malzeme.shader = PS1_EKRAN_SHADER
	goruntu_kaplama.material = crt_malzeme
	_ekran_efekti_ayarla()

	katman.add_child(goruntu_kaplama)

	# 5) FAZ F: yağmur kaplaması. Hava yağmurlu iken görünür.
	yagmur_kaplama = ColorRect.new()
	yagmur_kaplama.name = "Yagmur"
	yagmur_kaplama.color = Color(1.0, 1.0, 1.0, 1.0)
	yagmur_kaplama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	yagmur_kaplama.anchor_left = 0.0
	yagmur_kaplama.anchor_top = 0.0
	yagmur_kaplama.anchor_right = 1.0
	yagmur_kaplama.anchor_bottom = 1.0
	var yagmur_malzeme := ShaderMaterial.new()
	yagmur_malzeme.shader = YAGMUR_SHADER
	yagmur_malzeme.set_shader_parameter("yogunluk", YAGMUR_YOGUNLUK)
	yagmur_kaplama.material = yagmur_malzeme
	yagmur_kaplama.visible = false
	katman.add_child(yagmur_kaplama)


# --- FAZ F: 34 köylüden yalnızca en yakınlarını çiz ---
# Böylece kalabalıkta çizim yükü artmaz. Yakın köylü hep görünür.
func _koyluleri_seyrelt(delta: float) -> void:
	if koyluler.is_empty() or oyuncu == null:
		return
	_koylu_sayac -= delta
	if _koylu_sayac > 0.0:
		return
	_koylu_sayac = KOYLU_SEYRELTME
	var mesafeler: Array = []
	for i in koyluler.size():
		var k = koyluler[i]
		if k == null or not is_instance_valid(k):
			continue
		var fark: Vector3 = k.global_position - oyuncu.global_position
		fark.y = 0.0
		mesafeler.append({"i": i, "d": fark.length(), "k": k})
	mesafeler.sort_custom(func(a, b): return float(a["d"]) < float(b["d"]))
	for sira in mesafeler.size():
		var oge: Dictionary = mesafeler[sira]
		var k = oge["k"]
		var gorunur: bool = sira < KOYLU_GORUNUR_SAYISI \
			and float(oge["d"]) <= KOYLU_GORUNUR_MESAFE
		k.visible = gorunur
		# FAZ OPT: gizli koylude fizik ve animasyon durur (kare suresi duser).
		k.call("uzak_ayarla", not gorunur)


# --- FAZ F: gün-gece döngüsünü kur ---
func _gun_dongusu_olustur() -> void:
	gun_dongusu = GUN_DONGUSU_SCRIPT.new()
	gun_dongusu.name = "GunDongusu"
	add_child(gun_dongusu)
	gun_dongusu.call("baslat", ortam, gunes, SAAT_BASLANGIC)


# --- Yardımcı: 3B dünyaya nesne ekler (küçük ekrana) ---
func _dunyaya_ekle(dugum: Node) -> void:
	dunya.add_child(dugum)


# --- FAZ 4: grafik ayarlarını sahneye uygula ---
func _grafik_uygula() -> void:
	if ortam != null:
		GrafikAyarlari.ortam_ayarla(ortam, grafik_onayar)
		GrafikAyarlari.parlaklik_uygula(ortam, parlaklik)
	if gunes != null:
		GrafikAyarlari.isik_ayarla(gunes, grafik_onayar, golge_kalitesi)
	if dunya != null:
		dunya.msaa_3d = GrafikAyarlari.msaa_modu(msaa)
		# FAZ M: Mobile cozunurluk olcegi.
		dunya.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		dunya.scaling_3d_scale = clampf(cozunurluk_olcegi, 0.4, 1.0)
	# FAZ M: Mobile golge haritasi ve yumusaklik.
	GrafikAyarlari.golge_atlasi_uygula(grafik_onayar)
	# FAZ OPT: gün-gece döngüsü ön ayarın ışık tabanını kullansın.
	# Yoksa döngü her karede ön ayarın ışığını eziyordu.
	if gun_dongusu != null and is_instance_valid(gun_dongusu):
		gun_dongusu.call("onayar_ayarla", grafik_onayar)
	# FAZ E: bütün dünya malzemelerinde köşe titremesi / afin doku.
	Dokular.ps1_ayarla(kopse_titremesi, afin_doku)
	CimAlani.mesafe_ayarla(cim_mesafesi)
	DUNYA_DILIMI.gorus_ayarla(gorus_mesafesi)
	Engine.max_fps = fps_siniri
	if fps_yazisi != null:
		fps_yazisi.visible = fps_gosterge
	_gorunum_guncelle()


# ============================================================
# FAZ M: CIHAZ, ON AYAR VE PIL TASARRUFU
# ============================================================
# --- Açılışta GPU, Vulkan ve RAM bilgisini oku ---
func _cihaz_bilgisi_hazirla() -> void:
	cihaz_bilgi = CIHAZ_BILGISI.bilgi()
	cihaz_metni = CIHAZ_BILGISI.metin(cihaz_bilgi)


# --- Kayıt yoksa veya cihaz önerisi yazılmadıysa öner ---
func _cihaz_onerisi_uygula() -> void:
	var onerilen := clampi(int(cihaz_bilgi.get("onerilen", 1)), 0, 2)
	grafik_onayar = onerilen
	var p := GrafikAyarlari.on_ayar(onerilen)
	golge_kalitesi = int(p["golge"])
	msaa = int(p["msaa"])
	cozunurluk_olcegi = float(p["cozunurluk"])
	cim_yogunlugu = float(p["cim"])
	cim_mesafesi = float(p["cim_mesafe"])
	gorus_mesafesi = float(p["gorus"])
	fps_siniri = int(p["fps"])


# --- Bir grafik ön ayarını bütün sayılarıyla uygula ---
# Menüden veya cihaz önerisinden çağrılır. Çim yeniden kurulur.
func _onayar_uygula(yeni_onayar: int) -> void:
	grafik_onayar = clampi(yeni_onayar, 0, 2)
	var p := GrafikAyarlari.on_ayar(grafik_onayar)
	golge_kalitesi = int(p["golge"])
	msaa = int(p["msaa"])
	cozunurluk_olcegi = float(p["cozunurluk"])
	cim_yogunlugu = float(p["cim"])
	cim_mesafesi = float(p["cim_mesafe"])
	gorus_mesafesi = float(p["gorus"])
	fps_siniri = int(p["fps"])
	if pil_tasarrufu:
		_pil_degerleri()
	_grafik_uygula()
	_cimleri_olustur()


# --- Pil tasarrufu: en düşük ön ayarın da altına in ---
func _pil_degerleri() -> void:
	cozunurluk_olcegi = minf(cozunurluk_olcegi, GrafikAyarlari.PIL_COZUNURLUK)
	cim_yogunlugu = minf(cim_yogunlugu, GrafikAyarlari.PIL_CIM)
	cim_mesafesi = minf(cim_mesafesi, GrafikAyarlari.PIL_CIM_MESAFE)
	gorus_mesafesi = minf(gorus_mesafesi, GrafikAyarlari.PIL_GORUS)
	fps_siniri = GrafikAyarlari.PIL_FPS
	msaa = 0
	golge_kalitesi = 1


# --- Pil tasarrufu aç/kapa ---
func _pil_tasarrufu_degisti(acik: bool) -> void:
	if acik == pil_tasarrufu:
		return
	if acik:
		_pil_oncesi_onayar = grafik_onayar
		pil_tasarrufu = true
		_onayar_uygula(0)
	else:
		pil_tasarrufu = false
		_onayar_uygula(_pil_oncesi_onayar)
	if ana_menu != null:
		ana_menu.call("pil_tasarrufu_ayarla", acik)


# --- FAZ 4: görüntü boyutu, filtre ve CRT ---
func _gorunum_guncelle() -> void:
	if dunya == null:
		return
	var ekran := get_viewport().get_visible_rect().size
	dunya.size = GrafikAyarlari.boyut_hesapla(ekran, ps1_acik, piksel_olcegi)
	if goruntu_kaplama != null:
		goruntu_kaplama.texture_filter = (CanvasItem.TEXTURE_FILTER_NEAREST
			if ps1_acik else CanvasItem.TEXTURE_FILTER_LINEAR)
		goruntu_kaplama.material = crt_malzeme
	_ekran_efekti_ayarla()


# --- FAZ E: PS1 ekran parametrelerini yaz ---
func _ekran_efekti_ayarla() -> void:
	if crt_malzeme == null:
		return
	crt_malzeme.set_shader_parameter("dither_gucu",
		dither_gucu if ps1_acik else 0.0)
	crt_malzeme.set_shader_parameter("renk_sayisi", PS1_RENK_SAYISI)
	crt_malzeme.set_shader_parameter("tarama_gucu",
		tarama_gucu if retro_acik else 0.0)
	crt_malzeme.set_shader_parameter("parlaklik", parlaklik)


# --- Yardımcı: tek renkli, basit bir malzeme üretir ---
func _renkli_malzeme(renk: Color) -> StandardMaterial3D:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	return malzeme


# --- Gökyüzü ve ortam ışığı (sahne siyah olmasın diye) ---
func _ortam_olustur() -> void:
	ortam = Environment.new()
	ortam.background_mode = Environment.BG_SKY          # Arka plan = gökyüzü
	var gokyuzu := Sky.new()
	gokyuzu.sky_material = ProceduralSkyMaterial.new()   # Hazır gökyüzü malzemesi
	ortam.sky = gokyuzu
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ortam.ambient_light_energy = 0.6                     # Gölgeler tamamen karanlık olmasın

	var ortam_dugumu := WorldEnvironment.new()
	ortam_dugumu.name = "Ortam"
	ortam_dugumu.environment = ortam
	_dunyaya_ekle(ortam_dugumu)


# --- Zemin: görünen kutu + fizik gövdesi ---
func _zemin_olustur() -> void:
	var zemin := StaticBody3D.new()    # Hareket etmeyen fizik gövdesi
	zemin.name = "Zemin"
	# FAZ 3: gerçek çim PBR dokusu (triplanar)
	var cim_malzeme := Dokular.cim()

	# Fizik şekli. Merkez y = -0.5 olduğu için üst yüzey tam y = 0 olur.
	var sekil := BoxShape3D.new()
	sekil.size = Vector3(ZEMIN_BOYU, 1.0, ZEMIN_BOYU)
	var carpisma_zemin := CollisionShape3D.new()
	carpisma_zemin.shape = sekil
	carpisma_zemin.position = Vector3(0.0, -0.5, 0.0)
	zemin.add_child(carpisma_zemin)

	# Görsel kutu (fizik şekliyle aynı boyutta)
	var kutu_mesh := BoxMesh.new()
	kutu_mesh.size = sekil.size
	var yuzey := MeshInstance3D.new()
	yuzey.mesh = kutu_mesh
	yuzey.position = Vector3(0.0, -0.5, 0.0)
	yuzey.material_override = cim_malzeme
	zemin.add_child(yuzey)

	_dunyaya_ekle(zemin)


# --- Güneş ışığı ---
func _isik_olustur() -> void:
	gunes = DirectionalLight3D.new()
	gunes.name = "Gunes"
	gunes.rotation_degrees = Vector3(-50.0, -35.0, 0.0)   # Eğik güneş açısı
	gunes.light_energy = 0.9                              # FAZ E: düşürüldü
	gunes.shadow_enabled = true                           # Gölgeler açık
	_dunyaya_ekle(gunes)


# --- FAZ 2: efekt düğümü (3B dünyanın içinde) ---
func _efektleri_olustur() -> void:
	efektler = EFEKTLER_SCRIPT.new()
	efektler.name = "Efektler"
	_dunyaya_ekle(efektler)


# --- Oyuncu: CharacterBody3D + kapsül çarpışma + kapsül görsel ---
func _oyuncu_olustur() -> CharacterBody3D:
	var govde := CharacterBody3D.new()
	govde.name = "Oyuncu"
	govde.set_script(OYUNCU_SCRIPT)   # Hareket scriptini bu düğüme tak
	# Orijin ayak hizasında. Ayaklar yerde olsun diye y = 0.1.
	govde.position = Vector3(0.0, 0.1, 0.0)

	# 1) Fizik şekli (kapsül). Merkezi yarım boy yukarıda.
	var sekil := CapsuleShape3D.new()
	sekil.radius = OYUNCU_YARICAP
	sekil.height = OYUNCU_BOYU
	carpisma = CollisionShape3D.new()
	carpisma.name = "Carpisma"
	carpisma.shape = sekil
	carpisma.position = Vector3(0.0, OYUNCU_BOYU * 0.5, 0.0)
	govde.add_child(carpisma)

	# 2) Görsel kapsül. Yürüyüş yönüne SADECE bu düğüm döner.
	var kapsul_mesh := CapsuleMesh.new()
	kapsul_mesh.radius = OYUNCU_YARICAP
	kapsul_mesh.height = OYUNCU_BOYU
	govde_mesh = MeshInstance3D.new()
	govde_mesh.name = "GovdeMesh"
	govde_mesh.mesh = kapsul_mesh
	govde_mesh.position = Vector3(0.0, OYUNCU_BOYU * 0.5, 0.0)
	govde_mesh.material_override = _renkli_malzeme(Color(0.75, 0.2, 0.2))   # kırmızı
	# FAZ 1: birinci şahıs. Kendi gövdemiz görünmez, kılıç ve eller görünür.
	govde_mesh.visible = false
	govde.add_child(govde_mesh)

	# 3) Sarı "burun": ön tarafı gösterir. GovdeMesh'in ÇOCUĞU.
	#    GovdeMesh dönünce burun da onunla döner.
	var burun_mesh := BoxMesh.new()
	burun_mesh.size = Vector3(0.15, 0.15, 0.35)
	var burun := MeshInstance3D.new()
	burun.name = "Burun"
	burun.mesh = burun_mesh
	burun.position = Vector3(0.0, 0.55, -0.42)     # -Z = ön
	burun.material_override = _renkli_malzeme(Color(1.0, 0.9, 0.2))         # sarı
	govde_mesh.add_child(burun)

	_dunyaya_ekle(govde)
	return govde


# --- Kılıç: kameranın çocuğu (birinci şahıs görünüm) ---
func _kilic_olustur(hedef: Node3D) -> Node3D:
	var yeni_kilic := KILIC_SCRIPT.new()
	yeni_kilic.name = "Kilic"
	# Ayarlar _ready'den önce yazılmalı (katman ve istisna buna göre).
	yeni_kilic.set("sahip", oyuncu)
	yeni_kilic.set("kamera", kamera_egik)
	yeni_kilic.set("kol_ik", true)      # oyuncunun kolları görünür
	yeni_kilic.set("cinsiyet", cinsiyet)   # FAZ 9: kız/erkek kol rengi
	hedef.add_child(yeni_kilic)
	return yeni_kilic


# --- Bir düşman: scripti tak, tipini seç, yerleştir ---
# tip: "asker", "agir" veya "mizrakci" (dusman.gd içinde ayarları var).
func _dusman_olustur(konum: Vector3, tip: String = "asker") -> CharacterBody3D:
	var yeni := CharacterBody3D.new()
	yeni.name = "Dusman_" + tip
	yeni.set_script(DUSMAN_SCRIPT)
	yeni.position = konum
	yeni.set("tip", tip)          # _ready() tipi okur
	_dunyaya_ekle(yeni)
	dusmanlar.append(yeni)
	return yeni


# --- Bütün düşmanları yerleştir ---
# FAZ C: düşmanlar köye, patikaya, kule rampasına ve zirveye dağıtıldı.
# Oyuncu yaklaşana kadar yerlerinde bekler.
func _dusmanlari_olustur() -> void:
	dusmanlar.clear()
	# FAZ F: köy güvenli bölgedir; düşmanlar köyün dışındaki
	# uzun patikaya ve kulenin zirvesine konur.
	_dusman_olustur(Vector3(2.0, 0.1, -120.0), "asker")
	_dusman_olustur(Vector3(-4.0, 0.1, -240.0), "mizrakci")
	_dusman_olustur(Vector3(2.0, 0.1, -360.0), "asker")
	_dusman_olustur(Vector3(0.0, 0.1, -480.0), "agir")
	_dusman_olustur(Vector3(-3.0, 0.1, -620.0), "asker")
	_dusman_olustur(Vector3(4.0, 0.1, -700.0), "mizrakci")
	# Rampanın güneybatı girişi.
	_dusman_olustur(Vector3(-10.5, 0.1, -785.0), "asker")
	# Zirve.
	_dusman_olustur(Vector3(0.0, 46.1, -800.0), "agir")


# --- Kamera: iki menteşe (sağ-sol + yukarı-aşağı) ---
func _kamera_olustur(hedef: Node3D) -> void:
	# 1) Yaw menteşesi: sağa-sola döner. Boş alandan kaydırma çevirir.
	kamera_mentesesi = Node3D.new()
	kamera_mentesesi.name = "KameraMentesesi"
	# Birinci şahıs: menteşe tam göz hizasında (ayakta 1.6 m).
	# Eğilince oyuncu scripti bu yüksekliği 0.9 m'ye indirir.
	kamera_mentesesi.position = Vector3(0.0, GOZ_YUKSEKLIGI, 0.0)
	hedef.add_child(kamera_mentesesi)

	# 2) Pitch menteşesi: yukarı-aşağı eğilir.
	kamera_egik = Node3D.new()
	kamera_egik.name = "KameraEgik"
	kamera_egik.rotation_degrees = Vector3(KAMERA_EGIM, 0.0, 0.0)
	kamera_mentesesi.add_child(kamera_egik)

	# Ayaklar: birinci şahısta görünür olsun.
	for i in 2:
		var ayak := MeshInstance3D.new()
		ayak.name = "Ayak_%d" % i
		var ayak_mesh := BoxMesh.new()
		ayak_mesh.size = Vector3(0.12, 0.08, 0.26)
		ayak.mesh = ayak_mesh
		var x := -0.14 if i == 0 else 0.14
		ayak.position = Vector3(x, -GOZ_YUKSEKLIGI + 0.06, 0.28)
		ayak.material_override = _renkli_malzeme(Color(0.18, 0.16, 0.14))
		kamera_mentesesi.add_child(ayak)

	# 3) Kamera: eğik menteşenin çocuğu. Böylece iki eksende de döner.
	kamera = Camera3D.new()
	kamera.name = "Kamera"
	kamera.position = KAMERA_KONUM                  # tam gözde (birinci şahıs)
	kamera.fov = KAMERA_FOV
	# FAZ M: Mobile ters derinlik (reverse-Z) kullanır. Küçük yakın
	# düzlem artık güvenli; uzak düzlem 700 m kalır ve z-fighting
	# azalır. (Telefonda ayrıca gözle kontrol edilmeli.)
	kamera.near = GrafikAyarlari.KAMERA_YAKIN
	kamera.far = DUNYA_GORUS_MESAFESI
	kamera.current = true                           # Etkin kamera bu
	kamera_egik.add_child(kamera)


# --- Yönü ve hareketi görebilmen için 3 renkli kutu ---
func _isaret_kutulari_olustur() -> void:
	_kutu_olustur(Vector3(4.0, 0.5, -6.0), Vector3(1.0, 1.0, 1.0), Color(0.3, 0.45, 0.9))    # küçük mavi
	_kutu_olustur(Vector3(-5.0, 1.0, -3.0), Vector3(2.0, 2.0, 2.0), Color(0.9, 0.6, 0.2))    # büyük turuncu
	_kutu_olustur(Vector3(-8.0, 1.5, -12.0), Vector3(1.0, 3.0, 1.0), Color(0.6, 0.3, 0.8))    # uzun mor (kule rampasını kapatmasın)


# --- Tek bir kutu: fizik + görsel ---
func _kutu_olustur(konum: Vector3, boyut: Vector3, renk: Color) -> void:
	var kutu := StaticBody3D.new()
	kutu.position = konum

	var sekil := BoxShape3D.new()
	sekil.size = boyut
	var carpisma_kutu := CollisionShape3D.new()
	carpisma_kutu.shape = sekil
	kutu.add_child(carpisma_kutu)

	var kutu_mesh := BoxMesh.new()
	kutu_mesh.size = boyut
	var yuzey := MeshInstance3D.new()
	yuzey.mesh = kutu_mesh
	# FAZ E: düz renk yok. Taş dokusu + hafif ton farkı.
	var malzeme: Material
	if renk.r > 0.95 and renk.g > 0.95 and renk.b > 0.95:
		malzeme = Dokular.tas(false)
	else:
		malzeme = Dokular.tas_renk(renk)
	yuzey.material_override = malzeme
	kutu.add_child(yuzey)

	_dunyaya_ekle(kutu)


# --- Fizikli kutu, hazır malzeme ile (FAZ B: taş sıraları, payanda) ---
func _kutu_olustur_malzeme(konum: Vector3, boyut: Vector3,
		malzeme: Material) -> void:
	var kutu := StaticBody3D.new()
	kutu.position = konum

	var sekil := BoxShape3D.new()
	sekil.size = boyut
	var carpisma_kutu := CollisionShape3D.new()
	carpisma_kutu.shape = sekil
	kutu.add_child(carpisma_kutu)

	var kutu_mesh := BoxMesh.new()
	kutu_mesh.size = boyut
	var yuzey := MeshInstance3D.new()
	yuzey.mesh = kutu_mesh
	yuzey.material_override = malzeme
	kutu.add_child(yuzey)

	_dunyaya_ekle(kutu)


# --- Sadece görünen kutu: çarpışması yok (süs) ---
func _sus_kutusu(konum: Vector3, boyut: Vector3, renk: Color) -> void:
	var kutu_mesh := BoxMesh.new()
	kutu_mesh.size = boyut
	var yuzey := MeshInstance3D.new()
	yuzey.mesh = kutu_mesh
	yuzey.position = konum
	yuzey.material_override = _renkli_malzeme(renk)
	_dunyaya_ekle(yuzey)


# --- FAZ C: başlangıçtan köyün içinden büyük kuleye patika ---
func _yollari_olustur() -> void:
	for i in YOLLAR.size():
		_yol_parcasi(YOLLAR[i][0], YOLLAR[i][1], i)


# --- FAZ C: köyü kur (evler, han, meydan, kuyu, stantlar) ---
func _koyu_olustur() -> void:
	KOY_SCRIPT.olustur(dunya)


# --- Bir yol parçası: zemine 5 cm yükseklikte ince taş plaka ---
func _yol_parcasi(baslangic: Vector3, bitis: Vector3, indeks: int = 0) -> void:
	var fark := bitis - baslangic
	var uzunluk := fark.length()
	if uzunluk < 0.1:
		return
	var yon := fark / uzunluk
	# Plaka +Z ekseninde uzar; yan ve yukarı eksenleri hesaplanır.
	var yan := Vector3.UP.cross(yon).normalized()

	# FAZ E: ince plaka zemine gömülmez; her parça çok az farklı
	# yükseklikte durur ki birleşme yerlerinde z-fighting olmasın.
	var kutu := BoxMesh.new()
	kutu.size = Vector3(4.0, 0.04, uzunluk)
	var plaka := MeshInstance3D.new()
	plaka.name = "Yol"
	plaka.add_to_group("yollar")
	plaka.mesh = kutu
	plaka.transform = Transform3D(Basis(yan, Vector3.UP, yon),
		(baslangic + bitis) * 0.5 + Vector3(0.0, 0.06, 0.0))
	plaka.material_override = Dokular.tas(true)
	_dunyaya_ekle(plaka)


# --- FAZ 8: geniş dünyaya ek ağaçlar ---
func _agaclari_yay() -> void:
	# FAZ C: dünyanın dört bir yanına ağaçlar. FAZ OPT: daha sık
	# ormanlar ve farklı kümeler eklendi. Köyün, patikanın ve
	# kulenin üstüne ağaç konmaz.
	var yerler := [
		Vector3(26.0, 0.0, 14.0), Vector3(-28.0, 0.0, 16.0),
		Vector3(40.0, 0.0, 2.0), Vector3(-42.0, 0.0, -2.0),
		Vector3(34.0, 0.0, -24.0), Vector3(-36.0, 0.0, -22.0),
		Vector3(26.0, 0.0, -48.0), Vector3(-28.0, 0.0, -50.0),
		Vector3(44.0, 0.0, -58.0), Vector3(-46.0, 0.0, -56.0),
		Vector3(24.0, 0.0, -72.0), Vector3(-26.0, 0.0, -74.0),
		Vector3(32.0, 0.0, -84.0), Vector3(-34.0, 0.0, -82.0),
		Vector3(48.0, 0.0, -34.0), Vector3(-50.0, 0.0, -38.0),
		Vector3(0.0, 0.0, 36.0), Vector3(12.0, 0.0, 30.0),
		Vector3(-14.0, 0.0, 28.0), Vector3(56.0, 0.0, -12.0),
		Vector3(-58.0, 0.0, -10.0), Vector3(64.0, 0.0, -72.0),
		Vector3(-66.0, 0.0, -74.0), 		Vector3(20.0, 0.0, 22.0),
		Vector3(-20.0, 0.0, 20.0),
		Vector3(14.0, 0.0, -6.0), Vector3(-14.0, 0.0, -10.0),
		Vector3(28.0, 0.0, -40.0), Vector3(-30.0, 0.0, -42.0),
		Vector3(46.0, 0.0, -20.0), Vector3(-48.0, 0.0, -24.0),
		Vector3(38.0, 0.0, -62.0), Vector3(-40.0, 0.0, -66.0),
		# Dış orman kuşağı.
		Vector3(72.0, 0.0, 18.0), Vector3(78.0, 0.0, -8.0),
		Vector3(70.0, 0.0, -40.0), Vector3(74.0, 0.0, -66.0),
		Vector3(58.0, 0.0, -90.0), Vector3(36.0, 0.0, -104.0),
		Vector3(8.0, 0.0, -108.0), Vector3(-10.0, 0.0, -106.0),
		Vector3(-38.0, 0.0, -102.0), Vector3(-60.0, 0.0, -90.0),
		Vector3(-76.0, 0.0, -62.0), Vector3(-80.0, 0.0, -30.0),
		Vector3(-78.0, 0.0, 4.0), Vector3(-68.0, 0.0, 26.0),
		Vector3(-52.0, 0.0, 38.0), Vector3(-34.0, 0.0, 44.0),
		Vector3(-4.0, 0.0, 48.0), Vector3(24.0, 0.0, 44.0),
		Vector3(48.0, 0.0, 34.0), Vector3(66.0, 0.0, 28.0),
		Vector3(92.0, 0.0, -20.0), Vector3(94.0, 0.0, -52.0),
		Vector3(-92.0, 0.0, -18.0), Vector3(-94.0, 0.0, -50.0),
		Vector3(88.0, 0.0, -92.0), Vector3(-90.0, 0.0, -94.0),
		Vector3(50.0, 0.0, -110.0), Vector3(-52.0, 0.0, -112.0),
		Vector3(84.0, 0.0, 52.0), Vector3(-86.0, 0.0, 50.0),
		Vector3(56.0, 0.0, 64.0), Vector3(-58.0, 0.0, 62.0),
		Vector3(104.0, 0.0, 28.0), Vector3(-106.0, 0.0, 24.0),
		Vector3(112.0, 0.0, -78.0), Vector3(-114.0, 0.0, -82.0),
	]
	for yer in yerler:
		Bitkiler.agac_ekle(dunya, yer)


# --- FAZ 8: dünyayı dolduran kayalar (fizikli) ---
func _kayalari_olustur() -> void:
	var rastgele := RandomNumberGenerator.new()
	rastgele.seed = 8128
	var tas_malzeme := Dokular.tas(true)
	# FAZ E: bütün kayalar tek MultiMesh içinde çizilir.
	var kaya_meshi := DETAYLAR.kaya_meshi()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = kaya_meshi
	mm.instance_count = KAYA_KONUMLARI.size()
	var sira := 0
	for yer in KAYA_KONUMLARI:
		var boy := Vector3(
			rastgele.randf_range(1.2, 2.6),
			rastgele.randf_range(0.8, 1.8),
			rastgele.randf_range(1.2, 2.6))

		var kaya := StaticBody3D.new()
		kaya.name = "Kaya"
		kaya.add_to_group("kayalar")
		kaya.position = Vector3(yer.x, boy.y * 0.5 - 0.15, yer.y)
		kaya.rotation_degrees = Vector3(0.0, rastgele.randf_range(0.0, 360.0), 0.0)

		# FAZ E: basit convex çarpışma (trimesh yok, ucuz).
		var sekil := ConvexPolygonShape3D.new()
		var noktalar := PackedVector3Array()
		var yari := boy * 0.5
		for nokta in [Vector3(0.0, 1.6, 0.0), Vector3(0.0, -1.0, 0.0),
				Vector3(1.4, 0.0, 0.2), Vector3(0.2, 0.1, 1.4),
				Vector3(-1.2, 0.0, 0.6), Vector3(-0.9, -0.1, -0.8),
				Vector3(0.4, 0.2, -1.3)]:
			noktalar.append(Vector3(
				nokta.x * yari.x, nokta.y * yari.y, nokta.z * yari.z))
		sekil.points = noktalar
		var carpisma_kaya := CollisionShape3D.new()
		carpisma_kaya.shape = sekil
		kaya.add_child(carpisma_kaya)

		# FAZ E: görsel kaya MultiMesh örneği olarak eklenir.
		var d := Transform3D(Basis(Vector3.UP,
			kaya.rotation.y).scaled(boy * 0.5), kaya.position)
		mm.set_instance_transform(sira, d)
		sira += 1
		_dunyaya_ekle(kaya)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Kayalar"
	mmi.multimesh = mm
	mmi.material_override = tas_malzeme
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mmi.visibility_range_end = 140.0
	_dunyaya_ekle(mmi)


# ============================================================
# FAZ E: CIM, DETAYLAR VE FPS GÖSTERGESİ
# ============================================================
# --- Chunk'lı çim: patika ve binalar hariç ---
func _cimleri_olustur() -> void:
	if _cim_kok != null and is_instance_valid(_cim_kok):
		_cim_kok.queue_free()
		_cim_kok = null
	var yollar: Array = []
	for yol in YOLLAR:
		var a: Vector3 = yol[0]
		# Yalnızca çim alanına yakın patika parçaları gerekir.
		if a.z < -130.0:
			continue
		var b: Vector3 = yol[1]
		yollar.append({"a": Vector2(a.x, a.z), "b": Vector2(b.x, b.z),
			"yari": 3.0})
	var binalar: Array = []
	for veri in _ev_listesi():
		var konum: Vector2 = veri["konum"]
		var yaricap := maxf(float(veri["g"]), float(veri["d"])) * 0.75 + 1.2
		binalar.append({"konum": konum, "yaricap": yaricap})
	binalar.append({"konum": KOY_SCRIPT.HAN["konum"], "yaricap": 6.5})
	# Kule çevresi ve köy meydanı boş kalsın.
	binalar.append({"konum": Vector2(0.0, -800.0), "yaricap": 18.0})
	binalar.append({"konum": KOY_SCRIPT.MEYDAN, "yaricap": 9.0})
	_cim_kok = CimAlani.olustur(dunya, yollar, binalar, cim_yogunlugu)


# --- FAZ E: küçük ortam detayları ---
func _detaylari_olustur() -> void:
	DETAYLAR.olustur(dunya)


# --- FAZ F: 3 km dünyada ağaç/kaya parçalarını yükle ---
func _dunya_parcalari_olustur() -> void:
	var yollar: Array = []
	for yol in YOLLAR:
		var a: Vector3 = yol[0]
		var b: Vector3 = yol[1]
		yollar.append({"a": Vector2(a.x, a.z), "b": Vector2(b.x, b.z),
			"yari": 3.0})
	var binalar: Array = []
	for veri in _ev_listesi():
		var konum: Vector2 = veri["konum"]
		var yaricap := maxf(float(veri["g"]), float(veri["d"])) * 0.75 + 1.2
		binalar.append({"konum": konum, "yaricap": yaricap})
	binalar.append({"konum": KOY_SCRIPT.HAN["konum"], "yaricap": 6.5})
	binalar.append({"konum": KOY_SCRIPT.MEYDAN, "yaricap": 60.0})
	# Başlangıç alanı da boş kalsın.
	binalar.append({"konum": Vector2.ZERO, "yaricap": 18.0})
	DUNYA_DILIMI.kur(dunya, yollar, binalar)


# --- FAZ F: parametreli ev listesi (kayıt ve çim için) ---
func _ev_listesi() -> Array:
	return KOY_URETICI.evler()


# --- FAZ E: geliştirici FPS / çizim çağrısı göstergesi ---
func _fps_gostergesi_olustur() -> void:
	fps_yazisi = Label.new()
	fps_yazisi.name = "FpsGostergesi"
	fps_yazisi.position = Vector2(16.0, 12.0)
	fps_yazisi.add_theme_font_size_override("font_size", 18)
	fps_yazisi.add_theme_color_override("font_color", Palet.renk("kirik_beyaz"))
	fps_yazisi.add_theme_color_override("font_shadow_color",
		Color(0.0, 0.0, 0.0, 0.85))
	fps_yazisi.add_theme_constant_override("shadow_offset_x", 1)
	fps_yazisi.add_theme_constant_override("shadow_offset_y", 1)
	fps_yazisi.visible = fps_gosterge
	if arayuz_katmani != null:
		arayuz_katmani.add_child(fps_yazisi)


# --- FAZ E: gösterge metnini yarım saniyede bir yenile ---
func _fps_guncelle(delta: float) -> void:
	if fps_yazisi == null or not fps_gosterge:
		return
	_fps_sayac += delta
	if _fps_sayac < 0.5:
		return
	_fps_sayac = 0.0
	var fps := int(Performance.get_monitor(Performance.TIME_FPS))
	var cizim := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var dugum := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	fps_yazisi.text = "FPS %d | Çizim %d | Düğüm %d\n%s" % [fps, cizim, dugum,
		_sahne_metni()]


# --- FAZ OPT: ışık, sis ve çim hızı ---
# Her yenilemede canlı objelerden okunur; ön ayar ışık tabanının
# telefonda gerçekten uygulandığını gösterir. Çim hızı, çim
# shader'ına giden değerin kendisidir.
# Gunes ve ortam _ready() icinde kurulur; bu yazi ilk kareden sonra
# yazilir. Bu yuzden koruma gerekmez.
func _sahne_metni() -> String:
	return "Ön ayar %d | Güneş %.2f | Ortam %.2f | Sis %.4f | Çim hızı %.1f" % [
		grafik_onayar, gunes.light_energy, ortam.ambient_light_energy,
		ortam.fog_density, _cim_hizi()]


# --- Çim shader'ına giden oyuncu hızı ---
func _cim_hizi() -> float:
	var malzeme := CimAlani.malzeme()
	if malzeme == null:
		return 0.0
	var deger = malzeme.get_shader_parameter("oyuncu_hiz")
	return 0.0 if deger == null else float(deger)


# ============================================================
# FAZ F: GÜN-GECE, HAVA, GÜVENLİ BÖLGE, KIN
# ============================================================
# --- Oyuncu köyün güvenli bölgesinde mi? ---
func _guvenli_bolge_mi(konum: Vector3) -> bool:
	var fark := Vector2(konum.x, konum.z) - KOY_SCRIPT.MEYDAN
	return fark.length() <= KOY_GUVENLI_YARICAP


# --- Saat ve hava yazısını yenile ---
func _saat_guncelle(delta: float) -> void:
	if saat_yazisi == null:
		return
	_saat_sayac -= delta
	if _saat_sayac > 0.0:
		return
	_saat_sayac = SAAT_YENILEME
	var metin := ""
	if gun_dongusu != null:
		metin = "%s · %s" % [str(gun_dongusu.call("saat_metni")),
			str(gun_dongusu.hava)]
	if _guvenli_bolgede:
		metin += " · GÜVENLİ BÖLGE"
	saat_yazisi.text = metin


# --- Yağmur kaplamasını hava durumuna göre aç / kapat ---
func _yagmur_guncelle() -> void:
	if yagmur_kaplama == null or gun_dongusu == null:
		return
	yagmur_kaplama.visible = str(gun_dongusu.hava) == "yağmurlu"


# --- Muhtar köyün girişinde oyuncuyu bir kez karşılar ---
func _muhtar_kontrol() -> void:
	if _muhtar_geldi or not oyun_basladi or oyuncu == null:
		return
	if koyluler.is_empty():
		return
	var muhtar = koyluler[0]
	if muhtar == null or not is_instance_valid(muhtar):
		return
	var fark: Vector3 = muhtar.global_position - oyuncu.global_position
	fark.y = 0.0
	if fark.length() > MUHTAR_MENZIL:
		return
	_muhtar_geldi = true
	if kule_mesaji != null:
		kule_mesaji.call("goster", "MUHTAR RECEP",
			"Hoş geldin şövalye. Köyümüz güvenli bölgedir; burada kimse sana saldırmaz. Büyük kule çok uzakta, patika sekiz yüz metre sürer. Kılıcını kınında taşı, hazır olunca çek.",
			7.0)


# --- FAZ F: kılıcı kınla ya da çek ---
func _kilic_kin_degistir() -> void:
	if kilic == null:
		return
	if bool(kilic.call("kinli_mi")):
		kilic.call("kilici_cek")
	else:
		kilic.call("kilici_kinla")
	_kilic_dugmesi_yenile()


# --- Kılıç düğmesinin yazısını duruma göre değiştir ---
func _kilic_dugmesi_yenile() -> void:
	if kilic_dugmesi == null or kilic == null:
		return
	kilic_dugmesi.text = "KINI" if bool(kilic.call("kinli_mi")) == false \
		else "KILIÇ ÇEK"


# --- FAZ 8: kayıttaki kule ilerlemesini geri yükle ---
func _kuleler_yukle(adet: int) -> void:
	kule_sayisi = clampi(adet, 0, KULELER.size())
	for i in kule_tamam.size():
		kule_tamam[i] = i < kule_sayisi
	kule_bitti = kule_sayisi >= KULELER.size()


# --- FAZ 8: bütün kuleleri kur ---
# Her kule için "tamamlandı" bayrağı ve hedef alanı hazırlanır.
func _kuleleri_olustur() -> void:
	kule_hedefleri.clear()
	kule_tamam.clear()
	kule_sayisi = 0
	kule_bitti = false
	for i in KULELER.size():
		kule_tamam.append(false)
		kule_hedefleri.append(null)
		var once := dunya.get_child_count()
		_kule_olustur(KULELER[i], i)
		# FAZ E: kulenin butun statik parcalarini tek kok altinda
		# topla ve gorselleri birlestir (carpisma yerinde kalir).
		var kok := Node3D.new()
		kok.name = "Kule%d" % (i + 1)
		_dunyaya_ekle(kok)
		var yeni: Array = []
		for j in range(once, dunya.get_child_count()):
			yeni.append(dunya.get_child(j))
		for cocuk in yeni:
			if cocuk == kok:
				continue
			dunya.remove_child(cocuk)
			kok.add_child(cocuk)
		MeshBirlestir.tumunu_birlestir(kok)


# --- Tek kule: gövde, dört rampa, sahanlıklar, taç ve hedef ---
# Kule 8 x 8 m tabanlı bir taş bloktur. Çatısı düzdür.
# Dört rampa kuleyi dıştan dolanır; her rampa yüksekliğin dörtte
# birini tırmanır. Yürüyerek çıkılır, atlamak gerekmez.
# Köşe sahanlıkları rampaları bağlar. Zirvede taç ve hedef durur.
func _kule_olustur(kule: Dictionary, indeks: int) -> void:
	var merkez: Vector2 = kule["konum"]
	var mx := merkez.x
	var mz := merkez.y
	var yukseklik: float = kule["yukseklik"]
	# FAZ 3: gerçek taş PBR dokusu
	var tas := Color(1, 1, 1)                  # doku kullanıldığı için beyaz
	var tas_koyu := Color(0.85, 0.85, 0.9)     # biraz koyu ton

	# 1) Kule gövdesi. Üst yüzü y = yukseklik; zirve burasıdır.
	_kutu_olustur(Vector3(mx, yukseklik * 0.5, mz),
		Vector3(KULE_TABAN_BOY, yukseklik, KULE_TABAN_BOY), tas)

	# 2) FAZ C: dört tur atan rampa. Her parça iki köşe arasında
	#    yükselir; köşedeki düz sahanlık geçişi kolaylaştırır.
	#    Yol sırası: güneybatı → güneydoğu → kuzeydoğu →
	#    kuzeybatı → güneybatı ... (saat yönünün tersi).
	var kose := [
		Vector2(-KULE_RAMPA_YARIM, KULE_RAMPA_YARIM),
		Vector2(KULE_RAMPA_YARIM, KULE_RAMPA_YARIM),
		Vector2(KULE_RAMPA_YARIM, -KULE_RAMPA_YARIM),
		Vector2(-KULE_RAMPA_YARIM, -KULE_RAMPA_YARIM),
	]
	var kat_yuksekligi := yukseklik / float(KULE_RAMPA_ADIM)
	for i in KULE_RAMPA_ADIM:
		var a: Vector2 = kose[i % 4]
		var b: Vector2 = kose[(i + 1) % 4]
		var y0 := float(i) * kat_yuksekligi
		var y1 := y0 + kat_yuksekligi
		_rampa_olustur(Vector3(mx + a.x, y0, mz + a.y),
			Vector3(mx + b.x, y1, mz + b.y), KULE_RAMPA_BOY)
		# Vardığımız köşeye düz sahanlık koy.
		_kutu_olustur(Vector3(mx + b.x, y1 - 0.15, mz + b.y),
			Vector3(2.8, 0.3, 2.8), tas_koyu)

	# 2b) Son sahanlıktan çatıya düz köprü.
	#     Üst yüz tam y = yukseklik; oyuncu çatıya yürür.
	#     Köprü çatının 0.6 m içine girer; böylece köşede
	#     köprünün iki yanında boşluk kalmaz.
	_rampa_olustur(Vector3(mx - KULE_RAMPA_YARIM, yukseklik,
		mz + KULE_RAMPA_YARIM),
		Vector3(mx - 6.4, yukseklik, mz + 6.4), KULE_RAMPA_BOY)

	# 5) FAZ B: kule yüzeyi (taş sıraları, payandalar, pencereler,
	#    mazgallar, sarmaşık, bayrak ve yuvarlak taç).
	_kule_susle(kule, indeks)

	# 6) Zirvedeki hedef alanı. Oyuncu içine girince kule sayılır.
	_kule_hedef_olustur(kule, indeks)


# ============================================================
# FAZ B: KULE SÜSLEME
# ============================================================
func _kule_susle(kule: Dictionary, indeks: int) -> void:
	var merkez: Vector2 = kule["konum"]
	var mx := merkez.x
	var mz := merkez.y
	var h: float = kule["yukseklik"]
	var kenar := KULE_TABAN_BOY * 0.5
	var tas := Dokular.tas(false)
	var tas_koyu := Dokular.tas(true)

	# 1) Yatay taş sıraları: gövde düz kutu gibi görünmesin.
	var y := 1.6
	while y < h - 0.6:
		_kutu_olustur_malzeme(Vector3(mx, y, mz),
			Vector3(KULE_TABAN_BOY + 0.14, 0.14, KULE_TABAN_BOY + 0.14),
			tas_koyu)
		y += 1.6

	# 2) Köşe payandaları: kalın taban, ince gövde.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var x: float = mx + sx * (kenar - 0.18)
			var z: float = mz + sz * (kenar - 0.18)
			_kutu_olustur_malzeme(Vector3(x, h * 0.5, z),
				Vector3(0.62, h, 0.62), tas)
			_kutu_olustur_malzeme(Vector3(x, 0.55, z),
				Vector3(0.9, 1.1, 0.9), tas_koyu)

	# 3) Kemerli pencereler (her yüzde, kat kat).
	var kat := 2.3
	while kat < h - 1.2:
		_pencere(Vector3(mx, kat, mz - kenar - 0.02), Vector3(0.0, 0.0, -1.0))
		_pencere(Vector3(mx, kat, mz + kenar + 0.02), Vector3(0.0, 0.0, 1.0))
		_pencere(Vector3(mx - kenar - 0.02, kat, mz), Vector3(-1.0, 0.0, 0.0))
		_pencere(Vector3(mx + kenar + 0.02, kat, mz), Vector3(1.0, 0.0, 0.0))
		kat += 3.5

	# 4) Siper duvarı. Güneybatı köşesi açık: rampa oradan gelir.
	var ph := 0.8
	var orta_y := h + ph * 0.5
	_kutu_olustur_malzeme(Vector3(mx, orta_y, mz - kenar + 0.16),
		Vector3(KULE_TABAN_BOY, ph, 0.32), tas)                 # kuzey
	_kutu_olustur_malzeme(Vector3(mx + 1.25, orta_y, mz + kenar - 0.16),
		Vector3(KULE_TABAN_BOY - 2.5, ph, 0.32), tas)            # güney
	_kutu_olustur_malzeme(Vector3(mx - kenar + 0.16, orta_y, mz - 1.25),
		Vector3(0.32, ph, KULE_TABAN_BOY - 2.5), tas)            # batı

	# 5) Mazgallar (süs, çarpışmasız).
	var mazgal_y := h + 1.2
	for i in 7:
		var kayma := -6.0 + float(i) * 2.0
		_mazgal(Vector3(mx + kayma, mazgal_y, mz - kenar + 0.08),
			Vector3(0.85, 0.62, 0.42), tas)
		_mazgal(Vector3(mx + kayma, mazgal_y, mz + kenar - 0.08),
			Vector3(0.85, 0.62, 0.42), tas)
		_mazgal(Vector3(mx - kenar + 0.08, mazgal_y, mz + kayma),
			Vector3(0.42, 0.62, 0.85), tas)
		_mazgal(Vector3(mx + kenar - 0.08, mazgal_y, mz + kayma),
			Vector3(0.42, 0.62, 0.85), tas)

	# 6) Sarmaşık: tabana yakın yeşil kümeler.
	var rastgele := RandomNumberGenerator.new()
	rastgele.seed = 9000 + indeks * 71
	var sarmasik := Dokular.kumas(Palet.renk("yosun_koyu"))
	for i in 7:
		var yuz := rastgele.randi() % 4
		var kayma := rastgele.randf_range(-5.0, 5.0)
		var sy := rastgele.randf_range(0.6, minf(3.2, h * 0.55))
		var konum := Vector3.ZERO
		match yuz:
			0: konum = Vector3(mx + kayma, sy, mz - kenar - 0.03)
			1: konum = Vector3(mx + kayma, sy, mz + kenar + 0.03)
			2: konum = Vector3(mx - kenar - 0.03, sy, mz + kayma)
			_: konum = Vector3(mx + kenar + 0.03, sy, mz + kayma)
		var yaprak := SphereMesh.new()
		yaprak.radius = rastgele.randf_range(0.22, 0.40)
		yaprak.height = yaprak.radius * 2.0
		yaprak.radial_segments = 12
		yaprak.rings = 6
		var parca := _sus_mesh(yaprak, konum, sarmasik)
		parca.scale = Vector3(1.0, 0.7, 0.45)

	# 7) Yuvarlak altın taç (eski kutu yerine).
	var tac_mesh := TorusMesh.new()
	tac_mesh.outer_radius = 0.62
	tac_mesh.inner_radius = 0.46
	tac_mesh.rings = 20
	tac_mesh.ring_segments = 8
	var altin := _renkli_malzeme(Palet.renk("altin").lightened(0.08))
	altin.metallic = 0.7
	altin.roughness = 0.35
	_sus_mesh(tac_mesh, Vector3(mx, h + 0.25, mz), altin)
	for i in 5:
		var aci := TAU * float(i) / 5.0
		var sivri := BoxMesh.new()
		sivri.size = Vector3(0.09, 0.30, 0.09)
		_sus_mesh(sivri, Vector3(mx + cos(aci) * 0.55, h + 0.45,
			mz + sin(aci) * 0.55), altin)

	# 8) Bayrak: direk + rüzgarda dalgalanan kumaş.
	var direk_mesh := CylinderMesh.new()
	direk_mesh.top_radius = 0.045
	direk_mesh.bottom_radius = 0.06
	direk_mesh.height = 2.6
	direk_mesh.radial_segments = 12
	var demir := _renkli_malzeme(Color(0.25, 0.25, 0.27))
	demir.metallic = 0.6
	demir.roughness = 0.5
	var direk_konum := Vector3(mx + kenar - 0.35, h + 0.9, mz - kenar + 0.35)
	_sus_mesh(direk_mesh, direk_konum, demir)

	var bayrak_mesh := PlaneMesh.new()
	bayrak_mesh.size = Vector2(1.7, 0.9)
	bayrak_mesh.subdivide_width = 12
	bayrak_mesh.subdivide_depth = 4
	var bayrak_malzeme := ShaderMaterial.new()
	bayrak_malzeme.shader = BAYRAK_SHADER
	var renkler := [Palet.renk("pas"), Palet.renk("koyu_mavi"),
		Palet.renk("altin").darkened(0.1)]
	bayrak_malzeme.set_shader_parameter("renk", renkler[indeks % 3])
	var bayrak := _sus_mesh(bayrak_mesh,
		Vector3(direk_konum.x + 0.85, direk_konum.y + 0.75, direk_konum.z),
		bayrak_malzeme)
	bayrak.name = "Bayrak"
	bayrak.add_to_group("bayraklar")


# --- Bir kemerli pencere: karanlık oyuk, kemer, denizlik ---
func _pencere(konum: Vector3, dis: Vector3) -> void:
	var koyu := _renkli_malzeme(Color(0.045, 0.05, 0.055))
	var tas := Dokular.tas(true)

	var oyuk := BoxMesh.new()
	oyuk.size = Vector3(0.72, 1.25, 0.10)
	_sus_mesh(oyuk, konum, koyu)

	# Kemer: yarım silindir. Ekseni dışarı bakar.
	var kemer := CylinderMesh.new()
	kemer.top_radius = 0.36
	kemer.bottom_radius = 0.36
	kemer.height = 0.12
	kemer.radial_segments = 16
	var kemer_parca := MeshInstance3D.new()
	kemer_parca.mesh = kemer
	kemer_parca.material_override = tas
	_dunyaya_ekle(kemer_parca)
	var y := dis.normalized()
	var ref := Vector3.UP if absf(y.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	kemer_parca.global_transform = Transform3D(Basis(x, y, z),
		konum + Vector3(0.0, 0.62, 0.0))

	# Denizlik.
	var denizlik := BoxMesh.new()
	denizlik.size = Vector3(1.05, 0.12, 0.24)
	_sus_mesh(denizlik, konum - Vector3(0.0, 0.70, 0.0) + dis * 0.04, tas)


# --- Mazgal (süs) ---
func _mazgal(konum: Vector3, boyut: Vector3, malzeme: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = boyut
	_sus_mesh(mesh, konum, malzeme)


# --- Sadece görünen parça (çarpışmasız), malzemeli ---
func _sus_mesh(mesh: Mesh, konum: Vector3, malzeme: Material) -> MeshInstance3D:
	var parca := MeshInstance3D.new()
	parca.mesh = mesh
	parca.position = konum
	parca.material_override = malzeme
	_dunyaya_ekle(parca)
	return parca


# --- Bir rampa: başlangıçtan bitişe eğik taş kutu ---
# Rampanın üst yüzeyi tam başlangıç ve bitiş yüksekliğinden geçer.
func _rampa_olustur(baslangic: Vector3, bitis: Vector3, genislik: float) -> void:
	var fark := bitis - baslangic
	var uzunluk := fark.length()
	if uzunluk < 0.01:
		return

	# Rampanın yönü: +Z ekseni yukarıya bakar.
	var ileri := fark / uzunluk
	var yan := Vector3.UP.cross(ileri).normalized()      # sağ yön
	var yukari := ileri.cross(yan)                       # üst yön
	var kalinlik := 0.3
	# Kutu, çizginin yarım kalınlık kadar altında durur.
	var merkez := (baslangic + bitis) * 0.5 - yukari * (kalinlik * 0.5)

	var rampa := StaticBody3D.new()
	rampa.name = "Rampa"
	rampa.add_to_group("rampalar")     # testte saymak için
	rampa.transform = Transform3D(Basis(yan, yukari, ileri), merkez)

	# Fizik kutusu
	var sekil := BoxShape3D.new()
	sekil.size = Vector3(genislik, kalinlik, uzunluk)
	var carpisma_rampa := CollisionShape3D.new()
	carpisma_rampa.shape = sekil
	rampa.add_child(carpisma_rampa)

	# Görsel kutu
	var rampa_mesh := BoxMesh.new()
	rampa_mesh.size = sekil.size
	var yuzey := MeshInstance3D.new()
	yuzey.mesh = rampa_mesh
	yuzey.material_override = Dokular.ahsap()   # FAZ 3: ahşap PBR doku
	rampa.add_child(yuzey)

	# FAZ C: iki yanda alçak ahşap korkuluk. Uzun rampadan
	# düşmeyi zorlaştırır; giriş ve çıkış uçları açıktır.
	var korkuluk_mesh := BoxMesh.new()
	korkuluk_mesh.size = Vector3(0.12, 0.5, uzunluk)
	var korkuluk_malzeme := Dokular.ahsap()
	for taraf in [-1.0, 1.0]:
		var korkuluk := MeshInstance3D.new()
		korkuluk.name = "Korkuluk"
		korkuluk.mesh = korkuluk_mesh
		korkuluk.position = Vector3(taraf * genislik * 0.5, 0.40, 0.0)
		korkuluk.material_override = korkuluk_malzeme
		rampa.add_child(korkuluk)

	_dunyaya_ekle(rampa)


# --- Zirvedeki hedef alanı (görünmez küre) ---
# indeks: bu alanın hangi kuleye ait olduğu.
func _kule_hedef_olustur(kule: Dictionary, indeks: int) -> void:
	var merkez: Vector2 = kule["konum"]
	var yukseklik: float = kule["yukseklik"]

	var alan := Area3D.new()
	alan.name = "KuleHedef%d" % (indeks + 1)
	alan.position = Vector3(merkez.x, yukseklik + 0.9, merkez.y)
	alan.add_to_group("kule_hedefleri")

	var sekil := SphereShape3D.new()
	sekil.radius = KULE_HEDEF_YARICAP
	var carpisma_hedef := CollisionShape3D.new()
	carpisma_hedef.shape = sekil
	alan.add_child(carpisma_hedef)

	# bind: sinyal geldiğinde indeks de fonksiyona geçer.
	alan.body_entered.connect(_kule_zirve.bind(indeks))
	_dunyaya_ekle(alan)
	kule_hedefleri[indeks] = alan


# --- Oyuncu bir kulenin zirvesine vardı ---
func _kule_zirve(govde: Node3D, indeks: int) -> void:
	if govde != oyuncu:
		return
	if indeks < 0 or indeks >= kule_tamam.size():
		return
	if bool(kule_tamam[indeks]):
		return
	kule_tamam[indeks] = true
	kule_sayisi += 1
	_gorev_guncelle()
	if kule_mesaji == null:
		return
	if kule_sayisi >= KULELER.size():
		kule_bitti = true
		kule_mesaji.call("goster", "BÜYÜK KULE",
			"Zirveye ulaştın. Köydekilere anlat!", KULE_CAN_BEKLEME)
	else:
		var kule: Dictionary = KULELER[indeks]
		kule_mesaji.call("goster", str(kule["ad"]),
			"Zirveye ulaştın. %d / %d kule tamam." % [kule_sayisi, KULELER.size()],
			KULE_CAN_BEKLEME)


# --- Dokunmatik arayüz: joystick, kamera alanı, düğmeler, can barı ---
func _arayuz_olustur() -> void:
	var katman := CanvasLayer.new()
	katman.name = "Arayuz"
	arayuz_katmani = katman
	add_child(katman)

	# 1) FAZ 1: BAKMA ALANI. Butun ekrani kaplar ve EN ALTTA durur.
	#    Joystick'ler ve düğmeler üstte olduğu için onların
	#    dokunuşlarını almaz; yalnızca boş alanı sürükleyince çalışır.
	kamera_alani = KAMERA_ALANI_SCRIPT.new()
	kamera_alani.name = "KameraAlani"
	kamera_alani.anchor_left = 0.0
	kamera_alani.anchor_right = 1.0
	kamera_alani.anchor_top = 0.0
	kamera_alani.anchor_bottom = 1.0
	katman.add_child(kamera_alani)

	# 2) Sol alt: YÜRÜME joystick'i.
	joystick = JOYSTICK_SCRIPT.new()
	joystick.name = "SanalJoystick"
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 20.0
	joystick.offset_top = -(JOYSTICK_BOYU + 20.0)
	joystick.offset_right = 20.0 + JOYSTICK_BOYU
	joystick.offset_bottom = -20.0
	katman.add_child(joystick)
	_etiket_ekle(katman, "YÜRÜ", 0.0, 1.0, 20.0,
		-(JOYSTICK_BOYU + 42.0), JOYSTICK_BOYU)

	# 3) Sol joystick'in ÜSTÜ: EĞİL ve KOŞ düğmeleri.
	egil_dugmesi = EGIL_DUGMESI_SCRIPT.new()
	egil_dugmesi.name = "EgilDugmesi"
	egil_dugmesi.anchor_left = 0.0
	egil_dugmesi.anchor_top = 1.0
	egil_dugmesi.anchor_right = 0.0
	egil_dugmesi.anchor_bottom = 1.0
	egil_dugmesi.offset_left = 20.0
	egil_dugmesi.offset_top = -(JOYSTICK_BOYU + 20.0 + 8.0 + EGIL_BUTON_BOYU)
	egil_dugmesi.offset_right = 20.0 + EGIL_BUTON_BOYU
	egil_dugmesi.offset_bottom = -(JOYSTICK_BOYU + 28.0)
	katman.add_child(egil_dugmesi)

	kosma_dugmesi = KOSMA_DUGMESI_SCRIPT.new()
	kosma_dugmesi.name = "KosmaDugmesi"
	kosma_dugmesi.anchor_left = 0.0
	kosma_dugmesi.anchor_top = 1.0
	kosma_dugmesi.anchor_right = 0.0
	kosma_dugmesi.anchor_bottom = 1.0
	kosma_dugmesi.offset_left = 20.0 + EGIL_BUTON_BOYU + 12.0
	kosma_dugmesi.offset_top = -(JOYSTICK_BOYU + 20.0 + 8.0 + KOSMA_BUTON_BOYU)
	kosma_dugmesi.offset_right = kosma_dugmesi.offset_left + KOSMA_BUTON_BOYU
	kosma_dugmesi.offset_bottom = -(JOYSTICK_BOYU + 28.0)
	katman.add_child(kosma_dugmesi)

	# 4) Sağ alt: KILIÇ joystick'i (ikinci, serbest kılıç).
	#    Kılıç düğmesi ve savurma kaydırması KALDIRILDI.
	kilic_joystick = JOYSTICK_SCRIPT.new()
	kilic_joystick.name = "KilicJoystick"
	kilic_joystick.anchor_left = 1.0
	kilic_joystick.anchor_top = 1.0
	kilic_joystick.anchor_right = 1.0
	kilic_joystick.anchor_bottom = 1.0
	kilic_joystick.offset_left = -(KILIC_JOYSTICK_BOYU + 20.0)
	kilic_joystick.offset_top = -(KILIC_JOYSTICK_BOYU + 20.0)
	kilic_joystick.offset_right = -20.0
	kilic_joystick.offset_bottom = -20.0
	katman.add_child(kilic_joystick)
	_etiket_ekle(katman, "KILIÇ", 1.0, 1.0,
		-(KILIC_JOYSTICK_BOYU + 20.0), -(KILIC_JOYSTICK_BOYU + 44.0),
		KILIC_JOYSTICK_BOYU)

	# 4b) FAZ 6: KAYDIRMALI kılıç alanı. Ekranın sağ yarısı.
	#     Yalnızca "Kaydırma" kontrolü seçilince görünür.
	kilic_alani = KILIC_ALANI_SCRIPT.new()
	kilic_alani.name = "KilicAlani"
	kilic_alani.anchor_left = 0.45
	kilic_alani.anchor_top = 0.0
	kilic_alani.anchor_right = 1.0
	kilic_alani.anchor_bottom = 1.0
	kilic_alani.visible = false
	katman.add_child(kilic_alani)

	# 4c) FAZ 6: DÜĞMELİ kontrol. Kılıç joystick'inin yerinde
	#     büyük KILIÇ düğmesi, sol üstünde SİPER düğmesi.
	saldiri_dugmesi = SALDIRI_DUGMESI_SCRIPT.new()
	saldiri_dugmesi.name = "SaldiriDugmesi"
	saldiri_dugmesi.anchor_left = 1.0
	saldiri_dugmesi.anchor_top = 1.0
	saldiri_dugmesi.anchor_right = 1.0
	saldiri_dugmesi.anchor_bottom = 1.0
	saldiri_dugmesi.offset_left = -(SALDIRI_BUTON_BOYU + 20.0)
	saldiri_dugmesi.offset_top = -(SALDIRI_BUTON_BOYU + 20.0)
	saldiri_dugmesi.offset_right = -20.0
	saldiri_dugmesi.offset_bottom = -20.0
	saldiri_dugmesi.visible = false
	katman.add_child(saldiri_dugmesi)

	siper_dugmesi = SIPER_DUGMESI_SCRIPT.new()
	siper_dugmesi.name = "SiperDugmesi"
	siper_dugmesi.anchor_left = 1.0
	siper_dugmesi.anchor_top = 1.0
	siper_dugmesi.anchor_right = 1.0
	siper_dugmesi.anchor_bottom = 1.0
	siper_dugmesi.offset_left = -(SALDIRI_BUTON_BOYU + SIPER_KUCUK_BOYU + 34.0)
	siper_dugmesi.offset_top = -(SIPER_KUCUK_BOYU + 20.0)
	siper_dugmesi.offset_right = -(SALDIRI_BUTON_BOYU + 34.0)
	siper_dugmesi.offset_bottom = -20.0
	siper_dugmesi.visible = false
	katman.add_child(siper_dugmesi)

	# 5) Sol üst: oyuncunun can barı.
	can_bari = CAN_BARI_SCRIPT.new()
	can_bari.name = "CanBari"
	can_bari.anchor_left = 0.0
	can_bari.anchor_top = 0.0
	can_bari.anchor_right = 0.0
	can_bari.anchor_bottom = 0.0
	can_bari.offset_left = 20.0
	can_bari.offset_top = 20.0
	can_bari.offset_right = 20.0 + CAN_BARI_GENISLIK
	can_bari.offset_bottom = 20.0 + CAN_BARI_YUKSEKLIK
	katman.add_child(can_bari)

	# 5b) Can barının hemen altı: dayanıklılık (stamina) barı.
	dayaniklilik_bari = CAN_BARI_SCRIPT.new()
	dayaniklilik_bari.name = "DayaniklilikBari"
	# FAZ A: adı "STAMINA". Sadece koşmayı etkiler.
	dayaniklilik_bari.set("baslik", "STAMINA")
	dayaniklilik_bari.set("renk", Palet.renk("yosun"))
	dayaniklilik_bari.anchor_left = 0.0
	dayaniklilik_bari.anchor_top = 0.0
	dayaniklilik_bari.anchor_right = 0.0
	dayaniklilik_bari.anchor_bottom = 0.0
	dayaniklilik_bari.offset_left = 20.0
	dayaniklilik_bari.offset_top = 20.0 + CAN_BARI_YUKSEKLIK + 8.0
	dayaniklilik_bari.offset_right = 20.0 + CAN_BARI_GENISLIK
	dayaniklilik_bari.offset_bottom = 20.0 + CAN_BARI_YUKSEKLIK * 2.0 + 8.0
	katman.add_child(dayaniklilik_bari)

	# 5c) FAZ 7/H: altın ve gümüş göstergesi (barların altında).
	_altin_yazisi = Label.new()
	_altin_yazisi.name = "AltinYazisi"
	_altin_yazisi.text = "ALTIN 0   GÜMÜŞ 0"
	_altin_yazisi.add_theme_font_size_override("font_size", 24)
	_altin_yazisi.add_theme_color_override("font_color",
		Palet.renk("altin").lightened(0.12))
	_altin_yazisi.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_altin_yazisi.add_theme_constant_override("shadow_offset_x", 2)
	_altin_yazisi.add_theme_constant_override("shadow_offset_y", 2)
	_altin_yazisi.anchor_left = 0.0
	_altin_yazisi.anchor_top = 0.0
	_altin_yazisi.offset_left = 20.0
	_altin_yazisi.offset_top = 20.0 + CAN_BARI_YUKSEKLIK * 2.0 + 18.0
	_altin_yazisi.offset_right = 20.0 + CAN_BARI_GENISLIK
	_altin_yazisi.offset_bottom = _altin_yazisi.offset_top + 34.0
	_altin_yazisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	katman.add_child(_altin_yazisi)

	# 5c2) FAZ H: envanter yazısı (odun, cevher, demir, ekmek).
	envanter_yazisi = Label.new()
	envanter_yazisi.name = "EnvanterYazisi"
	envanter_yazisi.text = ""
	envanter_yazisi.add_theme_font_size_override("font_size", 16)
	envanter_yazisi.add_theme_color_override("font_color",
		Palet.renk("kirik_beyaz"))
	envanter_yazisi.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	envanter_yazisi.add_theme_constant_override("shadow_offset_x", 2)
	envanter_yazisi.add_theme_constant_override("shadow_offset_y", 2)
	envanter_yazisi.anchor_left = 0.0
	envanter_yazisi.anchor_top = 0.0
	envanter_yazisi.offset_left = 20.0
	envanter_yazisi.offset_top = _altin_yazisi.offset_top + 32.0
	envanter_yazisi.offset_right = 20.0 + CAN_BARI_GENISLIK + 120.0
	envanter_yazisi.offset_bottom = envanter_yazisi.offset_top + 26.0
	envanter_yazisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	katman.add_child(envanter_yazisi)

	# 5c3) FAZ H: ALET düğmesi (sağ kenar, mini haritanın altı).
	alet_dugmesi = Button.new()
	alet_dugmesi.name = "AletDugmesi"
	alet_dugmesi.text = "ALET: KILIÇ"
	alet_dugmesi.add_theme_font_size_override("font_size", 18)
	alet_dugmesi.anchor_left = 1.0
	alet_dugmesi.anchor_top = 0.0
	alet_dugmesi.anchor_right = 1.0
	alet_dugmesi.anchor_bottom = 0.0
	alet_dugmesi.offset_left = -170.0
	alet_dugmesi.offset_top = 340.0
	alet_dugmesi.offset_right = -20.0
	alet_dugmesi.offset_bottom = 394.0
	alet_dugmesi.pressed.connect(_alet_degistir)
	katman.add_child(alet_dugmesi)

	# 5c4) FAZ H: İŞ düğmesi (sağ orta). Yakında iş yeri varsa görünür.
	is_dugmesi = Button.new()
	is_dugmesi.name = "IsDugmesi"
	is_dugmesi.text = "ÇALIŞ"
	is_dugmesi.add_theme_font_size_override("font_size", 20)
	is_dugmesi.anchor_left = 1.0
	is_dugmesi.anchor_top = 0.5
	is_dugmesi.anchor_right = 1.0
	is_dugmesi.anchor_bottom = 0.5
	is_dugmesi.offset_left = -180.0
	is_dugmesi.offset_top = -32.0
	is_dugmesi.offset_right = -20.0
	is_dugmesi.offset_bottom = 32.0
	is_dugmesi.visible = false
	is_dugmesi.pressed.connect(_is_basildi)
	katman.add_child(is_dugmesi)

	# 5d) FAZ 7: kombo yazısı (üst orta).
	_kombo_yazisi = Label.new()
	_kombo_yazisi.name = "KomboYazisi"
	_kombo_yazisi.text = ""
	_kombo_yazisi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kombo_yazisi.add_theme_font_size_override("font_size", 46)
	_kombo_yazisi.add_theme_color_override("font_color",
		Palet.renk("altin").lightened(0.12))
	_kombo_yazisi.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_kombo_yazisi.add_theme_constant_override("shadow_offset_x", 3)
	_kombo_yazisi.add_theme_constant_override("shadow_offset_y", 3)
	_kombo_yazisi.anchor_left = 0.5
	_kombo_yazisi.anchor_right = 0.5
	_kombo_yazisi.offset_left = -260.0
	_kombo_yazisi.offset_right = 260.0
	_kombo_yazisi.offset_top = 30.0
	_kombo_yazisi.offset_bottom = 90.0
	_kombo_yazisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kombo_yazisi.visible = false
	katman.add_child(_kombo_yazisi)

	# 5e) FAZ 9: görev yazısı (üst orta, kombo yazısının altında).
	_gorev_yazisi = Label.new()
	_gorev_yazisi.name = "GorevYazisi"
	_gorev_yazisi.text = ""
	_gorev_yazisi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gorev_yazisi.add_theme_font_size_override("font_size", 22)
	_gorev_yazisi.add_theme_color_override("font_color",
		Palet.renk("kirik_beyaz"))
	_gorev_yazisi.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_gorev_yazisi.add_theme_constant_override("shadow_offset_x", 2)
	_gorev_yazisi.add_theme_constant_override("shadow_offset_y", 2)
	_gorev_yazisi.anchor_left = 0.5
	_gorev_yazisi.anchor_right = 0.5
	_gorev_yazisi.offset_left = -320.0
	_gorev_yazisi.offset_right = 320.0
	_gorev_yazisi.offset_top = 92.0
	_gorev_yazisi.offset_bottom = 124.0
	_gorev_yazisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	katman.add_child(_gorev_yazisi)

	# 6) Sağ üst köşe: duraklat düğmesi.
	#    Kamera alanından sonra eklendiği için dokunmayı bu alır.
	duraklat_dugmesi = DURAKLAT_DUGMESI_SCRIPT.new()
	duraklat_dugmesi.name = "DuraklatDugmesi"
	duraklat_dugmesi.anchor_left = 1.0
	duraklat_dugmesi.anchor_top = 0.0
	duraklat_dugmesi.anchor_right = 1.0
	duraklat_dugmesi.anchor_bottom = 0.0
	duraklat_dugmesi.offset_left = -(DURAKLAT_BUTON_BOYU + 20.0)
	duraklat_dugmesi.offset_top = 20.0
	duraklat_dugmesi.offset_right = -20.0
	duraklat_dugmesi.offset_bottom = 20.0 + DURAKLAT_BUTON_BOYU
	katman.add_child(duraklat_dugmesi)

	# 7) Üst orta: eğitim kutusu. Sağ alttaki düğmeleri kapatmaz.
	egitim = EGITIM_SCRIPT.new()
	egitim.name = "Egitim"
	egitim.anchor_left = 0.5
	egitim.anchor_top = 0.0
	egitim.anchor_right = 0.5
	egitim.anchor_bottom = 0.0
	egitim.offset_left = -EGITIM_GENISLIK * 0.5
	egitim.offset_top = 88.0                                # can barının altı
	egitim.offset_right = EGITIM_GENISLIK * 0.5
	egitim.offset_bottom = 88.0 + EGITIM_YUKSEKLIK
	egitim.visible = false
	katman.add_child(egitim)

	# 7b) FAZ 2: kısa beyaz ekran parlaması. Düğmelerin altında kalır.
	ekran_flasi = EKRAN_FLASI_SCRIPT.new()
	ekran_flasi.name = "EkranFlasi"
	ekran_flasi.anchor_left = 0.0
	ekran_flasi.anchor_top = 0.0
	ekran_flasi.anchor_right = 1.0
	ekran_flasi.anchor_bottom = 1.0
	katman.add_child(ekran_flasi)
	# Düğmelerin üstüne çıkmasın: en alta taşı.
	katman.move_child(ekran_flasi, 0)

	# 8) Ekranın ortası: kule haberi (9. adım).
	kule_mesaji = BILGI_KUTUSU_SCRIPT.new()
	kule_mesaji.name = "KuleMesaji"
	kule_mesaji.anchor_left = 0.5
	kule_mesaji.anchor_top = 0.5
	kule_mesaji.anchor_right = 0.5
	kule_mesaji.anchor_bottom = 0.5
	kule_mesaji.offset_left = -340.0
	kule_mesaji.offset_top = -80.0
	kule_mesaji.offset_right = 340.0
	kule_mesaji.offset_bottom = 80.0
	katman.add_child(kule_mesaji)

	# 9) FAZ 10: HARİTA düğmesi (duraklat düğmesinin solunda).
	harita_dugmesi = Button.new()
	harita_dugmesi.name = "HaritaDugmesi"
	harita_dugmesi.text = "HARİTA"
	harita_dugmesi.anchor_left = 1.0
	harita_dugmesi.anchor_top = 0.0
	harita_dugmesi.anchor_right = 1.0
	harita_dugmesi.anchor_bottom = 0.0
	harita_dugmesi.offset_left = -(DURAKLAT_BUTON_BOYU * 2.0 + 34.0)
	harita_dugmesi.offset_top = 20.0
	harita_dugmesi.offset_right = -(DURAKLAT_BUTON_BOYU + 34.0)
	harita_dugmesi.offset_bottom = 20.0 + DURAKLAT_BUTON_BOYU
	harita_dugmesi.pressed.connect(_haritayi_ac_kapat)
	katman.add_child(harita_dugmesi)

	# 9b) FAZ A: sağ üstte mini harita (duraklat/harita düğmelerinin altında).
	mini_harita = MINI_HARITA_SCRIPT.new()
	mini_harita.name = "MiniHarita"
	mini_harita.set("ana", self)
	mini_harita.anchor_left = 1.0
	mini_harita.anchor_top = 0.0
	mini_harita.anchor_right = 1.0
	mini_harita.anchor_bottom = 0.0
	mini_harita.offset_left = -(MINI_HARITA_BOYU + 20.0)
	mini_harita.offset_top = 20.0 + DURAKLAT_BUTON_BOYU + 14.0
	mini_harita.offset_right = -20.0
	mini_harita.offset_bottom = 20.0 + DURAKLAT_BUTON_BOYU + 14.0 + MINI_HARITA_BOYU
	katman.add_child(mini_harita)
	mini_harita.call("kur", dunya)

	# 10) FAZ 10: harita katmanı ve paneli (menünün altında kalır).
	harita_katmani = CanvasLayer.new()
	harita_katmani.name = "HaritaKatmani"
	harita_katmani.layer = 2
	harita_katmani.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(harita_katmani)

	harita = HARITA_SCRIPT.new()
	harita.name = "Harita"
	harita.set("ana", self)
	harita.set("dunya_boyu", ZEMIN_BOYU)
	harita_katmani.add_child(harita)

	# 11) FAZ D: KONUŞ düğmesi (alt orta). Yakında köylü varsa görünür.
	konus_dugmesi = Button.new()
	konus_dugmesi.name = "KonusDugmesi"
	konus_dugmesi.text = "KONUŞ"
	konus_dugmesi.focus_mode = Control.FOCUS_NONE
	konus_dugmesi.add_theme_font_size_override("font_size", 24)
	var konus_stil := StyleBoxFlat.new()
	konus_stil.bg_color = Color(0.09, 0.08, 0.06, 0.92)
	konus_stil.border_color = Palet.renk("altin")
	konus_stil.set_border_width_all(2)
	konus_stil.set_corner_radius_all(10)
	konus_dugmesi.add_theme_stylebox_override("normal", konus_stil)
	konus_dugmesi.anchor_left = 0.5
	konus_dugmesi.anchor_right = 0.5
	konus_dugmesi.anchor_top = 1.0
	konus_dugmesi.anchor_bottom = 1.0
	konus_dugmesi.offset_left = -KONUSMA_BUTON_GENISLIK * 0.5
	konus_dugmesi.offset_right = KONUSMA_BUTON_GENISLIK * 0.5
	konus_dugmesi.offset_top = -(KONUSMA_BUTON_YUKSEKLIK + 26.0)
	konus_dugmesi.offset_bottom = -26.0
	konus_dugmesi.visible = false
	konus_dugmesi.pressed.connect(_konusmayi_baslat)
	katman.add_child(konus_dugmesi)

	# 12) FAZ D: konuşma paneli. En üstte durur, dokunmayı alır.
	konusma = KONUSMA_SCRIPT.new()
	konusma.name = "Konusma"
	konusma.anchor_left = 0.0
	konusma.anchor_top = 0.0
	konusma.anchor_right = 1.0
	konusma.anchor_bottom = 1.0
	konusma.process_mode = Node.PROCESS_MODE_ALWAYS
	katman.add_child(konusma)

	# 13) FAZ D2: SOHBET düğmesi (KONUŞ düğmesinin üstünde).
	#     Serbest yazı ve hazır cümlelerle sohbet açar.
	sohbet_dugmesi = Button.new()
	sohbet_dugmesi.name = "SohbetDugmesi"
	sohbet_dugmesi.text = "SOHBET"
	sohbet_dugmesi.focus_mode = Control.FOCUS_NONE
	sohbet_dugmesi.add_theme_font_size_override("font_size", 24)
	var sohbet_stil := konus_stil.duplicate()
	sohbet_stil.border_color = Palet.renk("kirik_beyaz").darkened(0.15)
	sohbet_dugmesi.add_theme_stylebox_override("normal", sohbet_stil)
	sohbet_dugmesi.anchor_left = 0.5
	sohbet_dugmesi.anchor_right = 0.5
	sohbet_dugmesi.anchor_top = 1.0
	sohbet_dugmesi.anchor_bottom = 1.0
	sohbet_dugmesi.offset_left = -KONUSMA_BUTON_GENISLIK * 0.5
	sohbet_dugmesi.offset_right = KONUSMA_BUTON_GENISLIK * 0.5
	sohbet_dugmesi.offset_top = -(KONUSMA_BUTON_YUKSEKLIK * 2.0 + 36.0)
	sohbet_dugmesi.offset_bottom = -(KONUSMA_BUTON_YUKSEKLIK + 36.0)
	sohbet_dugmesi.visible = false
	sohbet_dugmesi.pressed.connect(_sohbet_ac)
	katman.add_child(sohbet_dugmesi)

	# 14) FAZ D2: serbest sohbet paneli. En üstte durur.
	sohbet_paneli = SOHBET_PANELI_SCRIPT.new()
	sohbet_paneli.name = "SohbetPaneli"
	sohbet_paneli.anchor_left = 0.0
	sohbet_paneli.anchor_top = 0.0
	sohbet_paneli.anchor_right = 1.0
	sohbet_paneli.anchor_bottom = 1.0
	sohbet_paneli.process_mode = Node.PROCESS_MODE_ALWAYS
	katman.add_child(sohbet_paneli)

	# 15) FAZ F: üst ortada saat ve hava yazısı.
	saat_yazisi = Label.new()
	saat_yazisi.name = "SaatYazisi"
	saat_yazisi.text = ""
	saat_yazisi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	saat_yazisi.add_theme_font_size_override("font_size", 20)
	saat_yazisi.add_theme_color_override("font_color",
		Palet.renk("kirik_beyaz"))
	saat_yazisi.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	saat_yazisi.add_theme_constant_override("shadow_offset_x", 2)
	saat_yazisi.add_theme_constant_override("shadow_offset_y", 2)
	saat_yazisi.anchor_left = 0.5
	saat_yazisi.anchor_right = 0.5
	saat_yazisi.offset_left = -300.0
	saat_yazisi.offset_right = 300.0
	saat_yazisi.offset_top = 4.0
	saat_yazisi.offset_bottom = 30.0
	saat_yazisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	katman.add_child(saat_yazisi)

	# 16) FAZ F: KILIÇ ÇEK / KINI düğmesi (sağ kenar, orta).
	kilic_dugmesi = Button.new()
	kilic_dugmesi.name = "KilicDugmesi"
	kilic_dugmesi.focus_mode = Control.FOCUS_NONE
	kilic_dugmesi.add_theme_font_size_override("font_size", 20)
	kilic_dugmesi.anchor_left = 1.0
	kilic_dugmesi.anchor_right = 1.0
	kilic_dugmesi.anchor_top = 0.5
	kilic_dugmesi.anchor_bottom = 0.5
	kilic_dugmesi.offset_left = -150.0
	kilic_dugmesi.offset_right = -20.0
	kilic_dugmesi.offset_top = -30.0
	kilic_dugmesi.offset_bottom = 30.0
	kilic_dugmesi.pressed.connect(_kilic_kin_degistir)
	katman.add_child(kilic_dugmesi)
	_kilic_dugmesi_yenile()


# --- Ana menü: en üst katman. Oyun durmuşken de çalışır. ---
func _menu_olustur() -> void:
	var katman := CanvasLayer.new()
	katman.name = "MenuKatmani"
	katman.layer = 2                                     # arayüzün üstünde
	katman.process_mode = Node.PROCESS_MODE_ALWAYS       # oyun dursa da çalışsın
	add_child(katman)

	ana_menu = ANA_MENU_SCRIPT.new()
	ana_menu.name = "AnaMenu"
	katman.add_child(ana_menu)

	# Menüdeki düğmeler ve ayarlar ana sahneye bağlanır.
	ana_menu.oyun_istendi.connect(_oyun_istendi)
	ana_menu.kaydet_istendi.connect(_oyunu_kaydet)
	ana_menu.devam_istendi.connect(_oyunu_baslat)
	ana_menu.cikis_istendi.connect(_oyundan_cik)
	ana_menu.ayar_degisti.connect(_ayar_degisti)

	# Kayıtlı ayarları menüye de yansıt.
	ana_menu.ayarlari_yukle({
		"kamera_hassasiyeti": kamera_hassasiyeti,
		"tarama_gucu": tarama_gucu,
		"grafik_onayar": grafik_onayar,
		"golge_kalitesi": golge_kalitesi,
		"msaa": msaa,
		"cozunurluk_olcegi": cozunurluk_olcegi,
		"retro": retro_acik,
		"ps1_acik": ps1_acik,
		"piksel_olcegi": piksel_olcegi,
		"dither": dither_gucu,
		"kopse": kopse_titremesi,
		"afin": afin_doku,
		"parlaklik": parlaklik,
		"cim_yogunlugu": cim_yogunlugu,
		"fps_siniri": fps_siniri,
		"fps_gosterge": fps_gosterge,
		"pil_tasarrufu": pil_tasarrufu,
		"cihaz_metni": cihaz_metni,
		"kilic_kontrol": kilic_kontrol,
		"kilic_menzil": kilic_menzil,
		"kilic_agirlik": kilic_agirlik,
		"arayuz_saydamligi": arayuz_saydamligi,
		"sarsinti": sarsinti_gucu,
		"cinsiyet": cinsiyet,
		"niyet_analizci": niyet_analizci,
	})

	# Slot yazılarını oku.
	_kayitlari_yenile()


# --- FAZ 5: Menüden bir slot seçildi ---
# Slot boşsa yeni oyun başlar; doluysa kayıt yüklenir.
func _oyun_istendi(mod: String, slot: int) -> void:
	oyun_modu = mod
	oyun_slot = slot
	harita_acik = false
	if harita != null:
		harita.visible = false
	var veri := _slot_oku(mod, slot)
	_hikaye_yeni_oyun = (mod == "hikaye" and not bool(veri["dolu"]))
	if oyuncu == null:
		return
	if bool(veri["dolu"]):
		oyuncu.call("durumu_yukle", veri["konum"], float(veri["can"]))
		altin = int(veri.get("altin", 0))
		# FAZ H: para, envanter ve beceri kayda girer.
		if ekonomi != null:
			ekonomi.kayittan_yukle(str(veri.get("ekonomi", "")))
			ekonomi.altin = altin
		_kuleler_yukle(int(veri.get("kule", 0)))
		# FAZ D: dostluk ilerlemesini geri yükle.
		var sohbet_listesi: Array = veri.get("sohbet", [])
		sohbetler = sohbet_listesi.duplicate()
		_sohbetleri_uygula()
		_durumlari_uygula(veri.get("durumlar", {}))
		# FAZ 9: görev ve kız karakter ilerlemesini yükle.
		cinsiyet = int(veri.get("cinsiyet", cinsiyet))
		gorev_indeks = int(veri.get("gorev_indeks", 0))
		dusman_oldurulen = int(veri.get("dusman_oldurulen", 0))
		gorev_bitti = gorev_indeks >= GOREVLER.size()
	else:
		# Yeni oyun: eğitim alanının başlangıcı, can dolu.
		oyuncu.call("durumu_yukle", Vector3(0.0, 0.1, 0.0), 100.0)
		altin = 0
		if ekonomi != null:
			ekonomi = EKONOMI_SCRIPT.new()
		_kuleler_yukle(0)
		# FAZ D: yeni oyunda dostluk sıfırdan başlar.
		sohbetler.clear()
		for i in koyluler.size():
			sohbetler.append(0)
		_sohbetleri_uygula()
		_durumlari_sifirla()
		gorev_indeks = 0
		dusman_oldurulen = 0
		gorev_bitti = false
	# FAZ F: günün saatini yükle; yeni oyun akşam başlar.
	if gun_dongusu != null:
		if bool(veri["dolu"]):
			var kayitli_zaman := float(veri.get("zaman", -1.0))
			if kayitli_zaman >= 0.0:
				gun_dongusu.call("saat_ayarla", kayitli_zaman * 24.0)
			gun_dongusu.call("prolog_bitir")
		else:
			gun_dongusu.call("saat_ayarla", SAAT_BASLANGIC)
			gun_dongusu.prolog = true
	_muhtar_geldi = bool(veri.get("muhtar", false)) if bool(veri["dolu"]) else false
	_altin_guncelle()
	_kombo_sifirla()
	_son_can = 100.0
	# FAZ 9: kılıç kol rengini uygula.
	if kilic != null:
		kilic.call("karakter_ayarla", cinsiyet)
		# FAZ F: yeni oyunda kınlı, yüklenen oyunda çekili.
		if bool(veri["dolu"]):
			kilic.call("kilici_cek")
		else:
			kilic.call("kilici_kinla")
		_kilic_dugmesi_yenile()
	_gorev_guncelle()
	# Sandbox'ta eğitim gösterilmez.
	if mod == "sandbox":
		egitim_goruldu = true
	if joystick != null:
		joystick._sifirla()
	if kilic_joystick != null:
		kilic_joystick._sifirla()
	if kilic_alani != null:
		kilic_alani.call("_sifirla")
	_menuyu_kapat()
	_yukleme_baslat()


# --- Menüyü kapat ve arka plandaki 3D sahneyi durdur ---
var _yukleme_katmani: CanvasLayer = null
var _yukleme_etiketi: Label = null
var _yukleme_zaman := 0.0
var _yukleme_acik := false

# Hikaye giriş durumu.
var _hikaye_yeni_oyun := false
var _hikaye_intro_aktif := false
var _hikaye_intro_durum := 0
var _hikaye_intro_zaman := 0.0
var _hikaye_takipciler: Array = []
var _hikaye_dovusenler: Array = []

func _menuyu_kapat() -> void:
	if ana_menu == null:
		return
	ana_menu.visible = false
	ana_menu.call("arka_plani_durdur")


func _yukleme_baslat() -> void:
	if _yukleme_katmani == null:
		_yukleme_katmani = CanvasLayer.new()
		_yukleme_katmani.layer = 10
		add_child(_yukleme_katmani)
		var arka := ColorRect.new()
		arka.color = Color(0.05, 0.04, 0.03, 1.0)
		arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_yukleme_katmani.add_child(arka)
		_yukleme_etiketi = Label.new()
		_yukleme_etiketi.text = "YÜKLENİYOR..."
		_yukleme_etiketi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_yukleme_etiketi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_yukleme_etiketi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_yukleme_etiketi.add_theme_font_size_override("font_size", 34)
		_yukleme_etiketi.add_theme_color_override("font_color", Color(0.86, 0.83, 0.75))
		_yukleme_katmani.add_child(_yukleme_etiketi)
	_yukleme_katmani.visible = true
	_yukleme_acik = true
	_yukleme_zaman = 0.0


func _yukleme_guncelle(delta: float) -> void:
	if not _yukleme_acik:
		return
	_yukleme_zaman += delta
	if _yukleme_etiketi != null:
		var nokta := int(_yukleme_zaman * 2.0) % 4
		_yukleme_etiketi.text = "YÜKLENİYOR" + ".".repeat(nokta)
	if _yukleme_zaman >= 1.5:
		_yukleme_acik = false
		if _yukleme_katmani != null:
			_yukleme_katmani.visible = false
		_oyunu_baslat()


func _hikaye_intro_guncelle(delta: float) -> void:
	if not _hikaye_intro_aktif:
		return
	_hikaye_intro_zaman += delta
	if _hikaye_intro_durum == 0:
		# 6 saniye kovalama, sonra gizlenme.
		if _hikaye_intro_zaman >= 6.0:
			for d in _hikaye_takipciler:
				if is_instance_valid(d):
					d.queue_free()
			_hikaye_takipciler.clear()
			_hikaye_intro_durum = 1
			_hikaye_intro_zaman = 0.0
			if kule_mesaji != null:
				kule_mesaji.call("goster", "HİKAYE",
					"Gizlendin. Patikadan geç.", 3.0)
	elif _hikaye_intro_durum == 1:
		# Oyuncu patikadan yeterince uzaklaşınca 2 düşmanla savaş.
		if oyuncu != null and oyuncu.global_position.z < -20.0:
			_hikaye_intro_durum = 2
			_hikaye_intro_zaman = 0.0
			_hikaye_dovusenler.clear()
			var d1 := _dusman_olustur(Vector3(2.0, 0.1, -25.0), "asker")
			var d2 := _dusman_olustur(Vector3(-2.0, 0.1, -25.0), "mizrakci")
			_hikaye_dusman_bagla(d1)
			_hikaye_dusman_bagla(d2)
			_hikaye_dovusenler.append(d1)
			_hikaye_dovusenler.append(d2)
			if kule_mesaji != null:
				kule_mesaji.call("goster", "HİKAYE",
					"2 şövalyeyle savaş!", 3.0)
	elif _hikaye_intro_durum == 2:
		# Her iki düşman da ölünce intro biter.
		var hepsi_oldu := true
		for d in _hikaye_dovusenler:
			if is_instance_valid(d):
				hepsi_oldu = false
		if hepsi_oldu:
			_hikaye_intro_aktif = false
			_hikaye_intro_durum = 3
			if kule_mesaji != null:
				kule_mesaji.call("goster", "HİKAYE",
					"Kazandın. Yoluna devam et.", 3.0)


func _hikaye_giris_baslat() -> void:
	_hikaye_intro_aktif = true
	_hikaye_intro_durum = 0
	_hikaye_intro_zaman = 0.0
	_hikaye_takipciler.clear()
	_hikaye_dovusenler.clear()
	# 3 takipçi şövalye oyuncunun arkasında doğar.
	for i in 3:
		var d := _dusman_olustur(Vector3(float(i - 1) * 2.0, 0.1, 8.0), "asker")
		_hikaye_dusman_bagla(d)
		_hikaye_takipciler.append(d)
	if kule_mesaji != null:
		kule_mesaji.call("goster", "HİKAYE",
			"Şövalyeler seni kovalıyor. Gizlen!", 4.0)


func _hikaye_dusman_bagla(d: Node) -> void:
	if d == null or not is_instance_valid(d):
		return
	d.set("hedef", oyuncu)
	d.set("kamera", kamera)
	d.set("efektler", efektler)
	d.set("guvenli_merkez", Vector3(0.0, 0.0, 0.0))
	d.set("guvenli_yaricap", 0.0)
	var s = d.get("_silahl")
	if s != null:
		s.set("rakip", oyuncu)


# --- BAŞLA / DEVAM: menüyü kapat, oyunu çalıştır ---
func _oyunu_baslat() -> void:
	oyun_basladi = true
	_menuyu_kapat()
	if arayuz_katmani != null:
		arayuz_katmani.visible = true     # joystick ve düğmeler geri gelsin
	get_tree().paused = false
	# Hikaye modunda kısa giriş senaryosu.
	if _hikaye_yeni_oyun:
		_hikaye_giris_baslat()
	elif oyun_modu == "hikaye" and kule_mesaji != null:
		kule_mesaji.call("goster", "HİKAYE",
			"Şövalyeler seni kovalıyor. Patikadan geç ve 2 şövalyeyle savaş.", 3.0)
	# Eğitim yalnızca hikaye modunda ve ilk başta başlar.
	if oyun_modu == "hikaye" and not egitim_goruldu and not egitim_aktif:
		_egitim_baslat()


# --- ÇIKIŞ: oyunu kapat ---
func _oyundan_cik() -> void:
	get_tree().quit()


# --- Eğitim: ilk görevi başlat ---
func _egitim_baslat() -> void:
	if egitim == null:
		return
	egitim_aktif = true
	egitim_adimi = 0
	egitim_kapanma = 0.0
	_egitim_adimini_goster()


# --- Şu anki görevi yaz, ölçüleri kaydet ---
func _egitim_adimini_goster() -> void:
	egitim.call("metin_ayarla",
		"EĞİTİM %d / %d" % [egitim_adimi + 1, EGITIM_GOREVLERI.size()],
		str(EGITIM_GOREVLERI[egitim_adimi]))
	egitim_baslangic_konum = oyuncu.global_position
	egitim_baslangic_yaw = kamera_mentesesi.rotation.y
	egitim_baslangic_saldiri = saldiri_sayisi
	egitim_baslangic_dayaniklilik = float(oyuncu.get("dayaniklilik"))
	egitim_siper_sure = 0.0
	egitim_bekleme = 1.0          # yazı en az 1 saniye kalsın
	egitim.visible = true


# --- Eğitim bitti veya atlandı ---
func _egitim_bitir() -> void:
	if not egitim_aktif:
		return
	egitim_aktif = false
	egitim_goruldu = true
	egitim_kapanma = 2.5          # bitiş yazısı 2.5 saniye görünsün
	egitim.call("metin_ayarla", "EĞİTİM", "Eğitim bitti. İyi oyunlar!")
	# FAZ F: prolog bitti; zaman normal hızda akar.
	if gun_dongusu != null:
		gun_dongusu.call("prolog_bitir")


# --- Arayüz yazısı ekle (joystick adları) ---
func _etiket_ekle(katman: CanvasLayer, metin: String, ax: float, ay: float,
		sol: float, ust: float, genislik: float) -> void:
	var etiket := Label.new()
	etiket.text = metin
	etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiket.add_theme_font_size_override("font_size", 20)
	etiket.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.7))
	etiket.anchor_left = ax
	etiket.anchor_right = ax
	etiket.anchor_top = ay
	etiket.anchor_bottom = ay
	etiket.offset_left = sol
	etiket.offset_top = ust
	etiket.offset_right = sol + genislik
	etiket.offset_bottom = ust + 24.0
	etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE   # dokunmayı engelleme
	katman.add_child(etiket)


# --- Her karede: görev tamamlandı mı? ---
func _process(delta: float) -> void:
	_yukleme_guncelle(delta)
	if _yukleme_acik:
		return
	_hikaye_intro_guncelle(delta)
	# FAZ F: gün-gece, hava, saat ve güvenli bölge.
	if gun_dongusu != null:
		gun_dongusu.call("guncelle", delta)
		_yagmur_guncelle()
	if oyuncu != null:
		_guvenli_bolgede = _guvenli_bolge_mi(oyuncu.global_position)
		_muhtar_kontrol()
		DUNYA_DILIMI.guncelle(oyuncu.global_position)
		_koyluleri_seyrelt(delta)
	_saat_guncelle(delta)

	# FAZ D: yakında köylü varsa KONUŞ düğmesini göster.
	_konus_dugmesi_guncelle()
	# FAZ H: yakındaki iş yeri, gün sayacı ve İŞ düğmesi.
	_is_yerleri_guncelle()

	# FAZ E: yalnızca yakın çim chunk'ları görünür kalsın.
	# Çim, oyuncunun hızına ve yönüne göre yatar.
	if oyuncu != null:
		CimAlani.guncelle(oyuncu.global_position, oyuncu.velocity)
	_fps_guncelle(delta)

	# FAZ 7: kombo süresi dolunca sayacı sıfırla.
	if _kombo > 0:
		_kombo_kalan -= delta
		if _kombo_kalan <= 0.0:
			_kombo_sifirla()
	# FAZ 7: can düşünce kombo bozulur.
	if oyuncu != null:
		var simdiki_can := float(oyuncu.get("can"))
		if simdiki_can < _son_can - 0.01:
			_kombo_sifirla()
		_son_can = simdiki_can

	# FAZ 6: seçili kılıç kontrolüne göre kilici sür.
	if kilic != null:
		match kilic_kontrol:
			1:  # Kaydırma: sağ yarıyı sürükle
				if kilic_alani != null:
					kilic.set("yon", kilic_alani.yon)
			2:  # Düğme: KILIÇ ve SİPER düğmeleri
				kilic.set("yon", _dugme_yonu(delta))
			3:  # Joystick + düğme
				if kilic_joystick != null:
					kilic.set("yon", kilic_joystick.yon)
			4:  # FAZ A: tek joystick hem kafayı hem kılıcı çevirir
				_tek_joystick_guncelle(delta)
			_:  # Joystick (varsayılan)
				if kilic_joystick != null:
					kilic.set("yon", kilic_joystick.yon)

	# FAZ 2: kamera sarsıntısı. Kamera pozisyonu değişmez, sadece
	# görüntü hafifçe kayar (h_offset / v_offset).
	if _sarsinti > 0.0:
		_sarsinti = maxf(_sarsinti - delta * 3.0, 0.0)
		var guc := _sarsinti * 0.08
		kamera.h_offset = randf_range(-guc, guc)
		kamera.v_offset = randf_range(-guc, guc)
		if _sarsinti <= 0.0:
			kamera.h_offset = 0.0
			kamera.v_offset = 0.0

	if egitim == null:
		return

	# Bitiş yazısını kısa süre göster, sonra kapat.
	if egitim_kapanma > 0.0:
		egitim_kapanma -= delta
		if egitim_kapanma <= 0.0:
			egitim.visible = false
		return

	if not egitim_aktif:
		return

	# Her görev en az 1 saniye görünsün (yazı okunabilsin).
	if egitim_bekleme > 0.0:
		egitim_bekleme -= delta
		return

	# Görev tamamlandıysa bir sonrakine geç.
	if _egitim_gorevi_tamam():
		egitim_adimi += 1
		if egitim_adimi >= EGITIM_GOREVLERI.size():
			_egitim_bitir()
		else:
			_egitim_adimini_goster()


# --- Şu anki görev tamamlandı mı? ---
func _egitim_gorevi_tamam() -> bool:
	match egitim_adimi:
		0:  # FAZ F: kılıcı kınından çıkar
			return kilic != null and not bool(kilic.call("kinli_mi"))
		1:  # Yürü: 1.5 metre yer değiştir
			var fark := oyuncu.global_position - egitim_baslangic_konum
			fark.y = 0.0
			return fark.length() >= 1.5
		2:  # Kamera: 20 derece çevir
			var degisim := angle_difference(egitim_baslangic_yaw, kamera_mentesesi.rotation.y)
			return absf(degisim) >= deg_to_rad(20.0)
		3:  # Koş: hız 4.5 m/s üstü
			return oyuncu.velocity.length() >= 4.5
		4:  # Eğil
			return egil_dugmesi.egik
		5:  # Kılıcı savur: bıçak hızı eşiği geçsin
			return kilic != null and float(kilic.call("savurma_hizi")) >= 3.0
		6:  # Dayanıklılık: bar en az 15 puan azalsın
			return float(oyuncu.get("dayaniklilik")) <= egitim_baslangic_dayaniklilik - 15.0
	return true


# --- Duraklat düğmesi: oyunu durdur, menüyü aç ---
func _oyunu_duraklat() -> void:
	if harita_acik:
		_haritayi_kapat()
	if ana_menu == null:
		return
	if arayuz_katmani != null:
		arayuz_katmani.visible = false    # menünün altında arayüz kalmasın
	# Parmak joystick'te kalmış olabilir; sıfırla ki devam edince yürümesin.
	if joystick != null:
		joystick._sifirla()
	if kilic_joystick != null:
		kilic_joystick._sifirla()
	if kilic_alani != null:
		kilic_alani.call("_sifirla")
	if kamera_alani != null:
		kamera_alani.call("sifirla")
	# Duraklatınca kayıt slotlarının son hâlini göster.
	_kayitlari_yenile()
	ana_menu.menuyu_ac(true)              # duraklatıldı: "DEVAM ET" görünür
	get_tree().paused = true


# --- Menüden bir ayar değişti ---
func _ayar_degisti(anahtar: String, deger: float) -> void:
	match anahtar:
		"kamera_hassasiyeti":
			kamera_hassasiyeti = deger
		"tarama_gucu":
			tarama_gucu = deger
		"grafik_onayar":
			# FAZ M: ön ayar bütün sayıları birlikte uygula.
			if pil_tasarrufu:
				pil_tasarrufu = false
				if ana_menu != null:
					ana_menu.call("pil_tasarrufu_ayarla", false)
			_onayar_uygula(int(deger))
		"pil_tasarrufu":
			_pil_tasarrufu_degisti(deger > 0.5)
		"golge_kalitesi":
			golge_kalitesi = clampi(int(deger), 0, 3)
		"msaa":
			msaa = clampi(int(deger), 0, 2)
		"cozunurluk_olcegi":
			cozunurluk_olcegi = clampf(deger, 0.4, 1.0)
			if dunya != null:
				dunya.scaling_3d_scale = cozunurluk_olcegi
		"retro":
			retro_acik = deger > 0.5
		# FAZ E: PS1 görünümü ve performans
		"ps1_acik":
			ps1_acik = deger > 0.5
		"piksel_olcegi":
			piksel_olcegi = clampf(deger, 0.4, 1.0)
		"dither":
			dither_gucu = clampf(deger, 0.0, 1.0)
		"kopse":
			kopse_titremesi = deger > 0.5
		"afin":
			afin_doku = deger > 0.5
		"parlaklik":
			parlaklik = clampf(deger, 0.7, 1.3)
		"cim_yogunlugu":
			cim_yogunlugu = clampf(deger, 0.0, 1.5)
			_cimleri_olustur()
		"fps_siniri":
			fps_siniri = maxi(int(deger), 0)
			Engine.max_fps = fps_siniri
		"fps_gosterge":
			fps_gosterge = deger > 0.5
			if fps_yazisi != null:
				fps_yazisi.visible = fps_gosterge
				_fps_sayac = 0.0
		# FAZ 6: kılıç ve arayüz ayarları
		"kilic_kontrol":
			kilic_kontrol = clampi(int(deger), 0, 4)
			_kilic_kontrol_uygula()
		"kilic_menzil":
			kilic_menzil = clampf(deger, 0.6, 1.4)
		"kilic_agirlik":
			kilic_agirlik = clampf(deger, 0.0, 0.8)
		"arayuz_saydamligi":
			arayuz_saydamligi = clampf(deger, 0.35, 1.0)
			_arayuz_saydamligi_uygula()
		"sarsinti":
			sarsinti_gucu = clampf(deger, 0.0, 1.5)
		"cinsiyet":
			cinsiyet = clampi(int(deger), 0, 1)
			if kilic != null:
				kilic.call("karakter_ayarla", cinsiyet)
		# FAZ D3: niyet analizcisini hemen değiştir.
		"niyet_analizci":
			niyet_analizci = clampi(int(deger), 0, 2)
			if niyet_motoru != null:
				niyet_motoru.kur(niyet_analizci)
	# FAZ 4: değişikliği hemen uygula.
	_grafik_uygula()
	_kilic_ayarlari_uygula()
	# Değişikliği hemen dosyaya yaz.
	_ayarlari_kaydet()


# --- Dosya yolu: mod + slot (örnek: kayit_hikaye_2.cfg) ---
func _kayit_yolu(mod: String, slot: int) -> String:
	return KAYIT_YOLU % [mod, slot + 1]


# --- Bir slotu dosyadan oku. Boşsa dolu = false döner. ---
func _slot_oku(mod: String, slot: int) -> Dictionary:
	var dosya := ConfigFile.new()
	if dosya.load(_kayit_yolu(mod, slot)) != OK:
		return {"dolu": false}
	# FAZ D2: ilişki puanlarını oku. Eksik alan -1 olur, uygulanmaz.
	var durum: Dictionary = {}
	for anahtar in KOYLU_DURUMLARI:
		durum[anahtar] = _sayi_listesi(str(dosya.get_value("oyun", anahtar, "")), koyluler.size())
	return {
		"dolu": true,
		"konum": Vector3(
			float(dosya.get_value("oyun", "x", 0.0)),
			float(dosya.get_value("oyun", "y", 0.1)),
			float(dosya.get_value("oyun", "z", 0.0))
		),
		"can": float(dosya.get_value("oyun", "can", 100.0)),
		"altin": int(dosya.get_value("oyun", "altin", 0)),
		"ekonomi": str(dosya.get_value("oyun", "ekonomi", "")),
		# FAZ 8: eski kayıtta "kule" yoksa 0 okunur.
		"kule": int(dosya.get_value("oyun", "kule", 0)),
		# FAZ D: köylülerle konuşma sayıları. Eski kayıtta yoksa hepsi 0.
		"sohbet": _sohbet_coz(str(dosya.get_value("oyun", "sohbet", "")), koyluler.size()),
		"durumlar": durum,
		# FAZ F: günün saati ve muhtar karşılaması. Eski kayıtta yoksa -1.
		"zaman": float(dosya.get_value("oyun", "zaman", -1.0)),
		"muhtar": bool(dosya.get_value("oyun", "muhtar", false)),
		# FAZ 9: görev ve kız karakter. Eski kayıtlarda yoksa varsayılan.
		"cinsiyet": int(dosya.get_value("oyun", "cinsiyet", 0)),
		"gorev_indeks": int(dosya.get_value("oyun", "gorev_indeks", 0)),
		"dusman_oldurulen": int(dosya.get_value("oyun", "dusman_oldurulen", 0)),
	}


# --- Menüdeki slot yazılarını ve düğmelerini güncelle ---
# FAZ 5: HİKAYE ve SANDBOX için ayrı ayrı üç slot.
func _kayitlari_yenile() -> void:
	if ana_menu == null:
		return
	for mod in MODLAR:
		var metinler: Array = []
		var dolu_listesi: Array = []
		for slot in KAYIT_SLOT_SAYISI:
			var veri := _slot_oku(mod, slot)
			if bool(veri["dolu"]):
				metinler.append("SLOT %d\nCan %d — Altın %d" % [
					slot + 1, int(round(float(veri["can"]))),
					int(veri.get("altin", 0))
				])
				dolu_listesi.append(true)
			else:
				metinler.append("SLOT %d\nBoş — yeni oyun" % (slot + 1))
				dolu_listesi.append(false)
		# Yalnızca açık oyunun moduna kaydedilebilir.
		var kaydedilebilir: bool = oyun_basladi and str(mod) == oyun_modu
		ana_menu.kayitlari_goster(mod, metinler, dolu_listesi, kaydedilebilir)


# --- KAYDET: oyuncunun yeri ve canı seçilen modun slotuna yazılır ---
func _oyunu_kaydet(mod: String, slot: int) -> void:
	if oyuncu == null:
		return
	# Açık oyunun modu ile kaydedilen slot aynı olmalı.
	if mod != oyun_modu:
		return
	var konum := oyuncu.global_position
	var dosya := ConfigFile.new()
	dosya.set_value("oyun", "x", konum.x)
	dosya.set_value("oyun", "y", konum.y)
	dosya.set_value("oyun", "z", konum.z)
	dosya.set_value("oyun", "can", float(oyuncu.get("can")))
	# FAZ 7: altın da kayda girer. Eski kayıtlarda bu değer yoksa 0 okunur.
	dosya.set_value("oyun", "altin", altin)
	# FAZ H: gümüş, envanter ve iş becerileri de kayda girer.
	if ekonomi != null:
		dosya.set_value("oyun", "ekonomi", ekonomi.kayit_metni())
	# FAZ 8: tamamlanan kule sayısı da kayda girer.
	dosya.set_value("oyun", "kule", kule_sayisi)
	# FAZ 9: görev ve kız karakter ilerlemesi.
	dosya.set_value("oyun", "cinsiyet", cinsiyet)
	dosya.set_value("oyun", "gorev_indeks", gorev_indeks)
	dosya.set_value("oyun", "dusman_oldurulen", dusman_oldurulen)
	# FAZ D: köylülerle konuşma sayıları.
	dosya.set_value("oyun", "sohbet", _sohbet_metni())
	# FAZ D2: güven, sevgi ve duygu puanları.
	for anahtar in KOYLU_DURUMLARI:
		dosya.set_value("oyun", anahtar, _durum_metni(anahtar))
	# FAZ F: günün saati ve muhtar karşılaması kayda girer.
	if gun_dongusu != null:
		dosya.set_value("oyun", "zaman", float(gun_dongusu.zaman))
	dosya.set_value("oyun", "muhtar", _muhtar_geldi)
	dosya.save(_kayit_yolu(mod, slot))
	oyun_slot = slot
	_kayitlari_yenile()


# --- Ayarları dosyaya yaz (user://ayarlar.cfg) ---
func _ayarlari_kaydet() -> void:
	var dosya := ConfigFile.new()
	dosya.set_value("oyun", "kamera_hassasiyeti", kamera_hassasiyeti)
	dosya.set_value("oyun", "tarama_gucu", tarama_gucu)
	dosya.set_value("oyun", "grafik_onayar", grafik_onayar)
	dosya.set_value("oyun", "golge_kalitesi", golge_kalitesi)
	dosya.set_value("oyun", "msaa", msaa)
	dosya.set_value("oyun", "cozunurluk_olcegi", cozunurluk_olcegi)
	dosya.set_value("oyun", "retro", retro_acik)
	# FAZ E
	dosya.set_value("oyun", "ps1_acik", ps1_acik)
	dosya.set_value("oyun", "piksel_olcegi", piksel_olcegi)
	dosya.set_value("oyun", "dither", dither_gucu)
	dosya.set_value("oyun", "kopse", kopse_titremesi)
	dosya.set_value("oyun", "afin", afin_doku)
	dosya.set_value("oyun", "parlaklik", parlaklik)
	dosya.set_value("oyun", "cim_yogunlugu", cim_yogunlugu)
	dosya.set_value("oyun", "fps_siniri", fps_siniri)
	dosya.set_value("oyun", "fps_gosterge", fps_gosterge)
	# FAZ M: pil tasarrufu ve cihaz onerisi bir kez uygulanir.
	dosya.set_value("oyun", "pil_tasarrufu", pil_tasarrufu)
	dosya.set_value("oyun", "pil_oncesi_onayar", _pil_oncesi_onayar)
	dosya.set_value("oyun", "cihaz_onerisi", true)
	# FAZ 6
	dosya.set_value("oyun", "kilic_kontrol", kilic_kontrol)
	dosya.set_value("oyun", "kilic_menzil", kilic_menzil)
	dosya.set_value("oyun", "kilic_agirlik", kilic_agirlik)
	dosya.set_value("oyun", "arayuz_saydamligi", arayuz_saydamligi)
	dosya.set_value("oyun", "sarsinti", sarsinti_gucu)
	dosya.set_value("oyun", "cinsiyet", cinsiyet)
	# FAZ D3
	dosya.set_value("oyun", "niyet_analizci", niyet_analizci)
	dosya.save(AYAR_DOSYASI)


# --- Ayarları dosyadan oku. Dosya yoksa başlangıç değerleri kalır. ---
func _ayarlari_yukle() -> void:
	var dosya := ConfigFile.new()
	if dosya.load(AYAR_DOSYASI) != OK:
		# FAZ M: ilk açılışta cihazın RAM'ine göre ön ayar seç.
		_cihaz_onerisi_uygula()
		return
	kamera_hassasiyeti = float(dosya.get_value("oyun", "kamera_hassasiyeti", KAMERA_HASSASIYET))
	tarama_gucu = float(dosya.get_value("oyun", "tarama_gucu", 0.22))
	grafik_onayar = clampi(int(dosya.get_value("oyun", "grafik_onayar", 1)), 0, 2)
	golge_kalitesi = clampi(int(dosya.get_value("oyun", "golge_kalitesi", 2)), 0, 3)
	msaa = clampi(int(dosya.get_value("oyun", "msaa", 1)), 0, 2)
	cozunurluk_olcegi = clampf(float(dosya.get_value("oyun", "cozunurluk_olcegi", 0.85)), 0.4, 1.0)
	retro_acik = bool(dosya.get_value("oyun", "retro", false))
	# FAZ E
	ps1_acik = bool(dosya.get_value("oyun", "ps1_acik", true))
	piksel_olcegi = clampf(float(dosya.get_value("oyun", "piksel_olcegi", PIKSEL_OLCEGI)), 0.4, 1.0)
	dither_gucu = clampf(float(dosya.get_value("oyun", "dither", 0.5)), 0.0, 1.0)
	kopse_titremesi = bool(dosya.get_value("oyun", "kopse", false))
	afin_doku = bool(dosya.get_value("oyun", "afin", false))
	parlaklik = clampf(float(dosya.get_value("oyun", "parlaklik", 1.0)), 0.7, 1.3)
	cim_yogunlugu = clampf(float(dosya.get_value("oyun", "cim_yogunlugu", 1.0)), 0.0, 1.5)
	fps_siniri = maxi(int(dosya.get_value("oyun", "fps_siniri", 60)), 0)
	fps_gosterge = bool(dosya.get_value("oyun", "fps_gosterge", false))
	# FAZ M: pil tasarrufu ve cihaz önerisi.
	pil_tasarrufu = bool(dosya.get_value("oyun", "pil_tasarrufu", false))
	_pil_oncesi_onayar = clampi(int(dosya.get_value("oyun", "pil_oncesi_onayar", 1)), 0, 2)
	if not dosya.has_section_key("oyun", "cihaz_onerisi"):
		_cihaz_onerisi_uygula()
	var onayar_p := GrafikAyarlari.on_ayar(grafik_onayar)
	cim_mesafesi = float(onayar_p["cim_mesafe"])
	gorus_mesafesi = float(onayar_p["gorus"])
	if pil_tasarrufu:
		_pil_degerleri()
	# FAZ 6
	kilic_kontrol = clampi(int(dosya.get_value("oyun", "kilic_kontrol", 0)), 0, 4)
	kilic_menzil = clampf(float(dosya.get_value("oyun", "kilic_menzil", 1.0)), 0.6, 1.4)
	kilic_agirlik = clampf(float(dosya.get_value("oyun", "kilic_agirlik", 0.0)), 0.0, 0.8)
	arayuz_saydamligi = clampf(float(dosya.get_value("oyun", "arayuz_saydamligi", 1.0)), 0.35, 1.0)
	sarsinti_gucu = clampf(float(dosya.get_value("oyun", "sarsinti", 1.0)), 0.0, 1.5)
	cinsiyet = clampi(int(dosya.get_value("oyun", "cinsiyet", 0)), 0, 1)
	# FAZ D3: eksikse otomatik mod (0) kullanılır.
	niyet_analizci = clampi(int(dosya.get_value("oyun", "niyet_analizci", 0)), 0, 2)


# --- Parçaları birbirine bağla ---
func _baglantilari_kur() -> void:
	# Oyuncu scripti bu referansları okur.
	oyuncu.set("joystick", joystick)
	oyuncu.set("egil_dugmesi", egil_dugmesi)
	oyuncu.set("kosma_dugmesi", kosma_dugmesi)
	oyuncu.set("kilic", kilic)
	oyuncu.set("kamera_mentesesi", kamera_mentesesi)
	oyuncu.set("govde_mesh", govde_mesh)
	oyuncu.set("carpisma", carpisma)

	# Düşmanlar oyuncuyu hedef alır, can barı için kamerayı
	# ve blok kıvılcımı için efekt düğümünü bilir.
	for d in dusmanlar:
		if d == null:
			continue
		d.set("hedef", oyuncu)
		d.set("kamera", kamera)
		d.set("efektler", efektler)
		# FAZ F: köy güvenli bölge.
		d.set("guvenli_merkez",
			Vector3(KOY_SCRIPT.MEYDAN.x, 0.0, KOY_SCRIPT.MEYDAN.y))
		d.set("guvenli_yaricap", KOY_GUVENLI_YARICAP)
		# Dusman kilici da oyuncuyu hedef alir (hasar buradan gecer).
		var s = d.get("_silahl")
		if s != null:
			s.set("rakip", oyuncu)

	# FAZ A: kapılar oyuncuyu tanır (yaklaşınca açılır).
	for kapi in kapilar:
		if kapi != null and is_instance_valid(kapi):
			kapi.set("hedef", oyuncu)
	# FAZ B: köylüler oyuncuya döner.
	for koylu in koyluler:
		if koylu != null and is_instance_valid(koylu):
			koylu.set("hedef", oyuncu)

	# FAZ D: konuşma paneli kapanınca oyun devam eder.
	if konusma != null:
		konusma.kapandi.connect(_konusma_bitti)

	# FAZ D2: niyet motoru ve serbest sohbet bağlantıları.
	if niyet_motoru != null:
		niyet_motoru.analiz_basladi.connect(_niyet_basladi)
		niyet_motoru.analiz_bitti.connect(_niyet_bitti)
		niyet_motoru.analiz_hatasi.connect(_niyet_hatasi)
	if sohbet_paneli != null:
		sohbet_paneli.metin_gonderildi.connect(_sohbet_metni_gonder)
		sohbet_paneli.hazir_secildi.connect(_sohbet_hazir_sec)
		sohbet_paneli.kapandi.connect(_sohbet_kapandi)

	# FAZ 1: kılıç joystick'i ana döngüde kilice aktarılır.
	# FAZ 2: kılıç teması, gövde vuruşu ve savunma efektleri.
	kilic.temas.connect(_kilic_temasi)
	kilic.isabet.connect(_govde_isabet)
	oyuncu.savunma.connect(_savunma_efekti)

	# Duraklat düğmesi oyunu durdurup menüyü açar.
	duraklat_dugmesi.duraklatildi.connect(_oyunu_duraklat)

	# FAZ 6: düğmeli kılıç kontrolünün sinyalleri.
	saldiri_dugmesi.vurus.connect(_vurus_istendi)
	saldiri_dugmesi.saldirildi.connect(_saldiri_say)
	siper_dugmesi.degisti.connect(_siper_degisti)

	# FAZ 6: seçili kontrolü ve kılıç ayarlarını uygula.
	_kilic_kontrol_uygula()
	_kilic_ayarlari_uygula()
	_arayuz_saydamligi_uygula()

	# Eğitimde "GEÇ" düğmesi eğitimi bitirir.
	egitim.gecildi.connect(_egitim_bitir)

	# Can değişince can barını güncelle.
	oyuncu.can_degisti.connect(_can_guncelle)

	# FAZ 7: düşman ölünce altın / iksir düşür.
	for d in dusmanlar:
		if d != null and d.has_signal("olduruldu"):
			d.olduruldu.connect(_dusman_oldu)
	# Dayanıklılık değişince alt barı güncelle.
	oyuncu.dayaniklilik_degisti.connect(_dayaniklilik_guncelle)

	# Boş alandan kaydırma sinyalini kamera döndürme fonksiyonuna bağla.
	kamera_alani.kaydirildi.connect(_kamera_kaydir)


# ============================================================
# FAZ 2: efektler
# ============================================================
# --- İki kılıç temas etti: kıvılcım, ses, hit-stop, sarsıntı ---
func _kilic_temasi(konum: Vector3, tur: String) -> void:
	if efektler == null:
		return
	var nokta := konum
	if nokta == Vector3.ZERO and kilic != null:
		nokta = kilic.call("uc_konumu")
	efektler.call("kivilcim", nokta)
	efektler.call("cinlama")
	efektler.call("hitstop", 0.06)
	_kamera_sarsintisi(0.8 if tur == "carpisma" else 0.45)
	if ekran_flasi != null:
		ekran_flasi.call("parla", 0.45)


# --- Kılıç bir gövdeye vurdu: toz (kan yok) ---
func _govde_isabet(konum: Vector3, agir: bool) -> void:
	# FAZ 7: arka arkaya vuruşları say.
	_kombo += 1
	_kombo_kalan = KOMBO_SURESI
	_kombo_goster()
	if efektler == null:
		return
	efektler.call("toz", konum)
	if agir:
		efektler.call("hitstop", 0.04)
		_kamera_sarsintisi(0.35)


# --- Oyuncu blok yaptı veya parry yaptı ---
func _savunma_efekti(tur: String, konum: Vector3) -> void:
	if efektler == null:
		return
	var nokta := konum
	if kilic != null:
		nokta = kilic.call("uc_konumu")
	match tur:
		"parry":
			efektler.call("kivilcim", nokta)
			efektler.call("cinlama")
			# FAZ 7: parry'de kısa ağır çekim.
			efektler.call("yavaslat", 0.25, 0.3)
			_kamera_sarsintisi(0.9)
			if ekran_flasi != null:
				ekran_flasi.call("parla", 0.7)
		"blok":
			efektler.call("kivilcim", nokta)
			efektler.call("cinlama")
			_kamera_sarsintisi(0.35)
		"kirildi":
			efektler.call("toz", nokta)
			_kamera_sarsintisi(0.6)


# ============================================================
# FAZ 6: ALTERNATİF KILIÇ KONTROLLERİ
# ============================================================
# --- Seçili kontrolü göster / gizle ---
func _kilic_kontrol_uygula() -> void:
	# 0 joystick, 1 kaydırma, 2 düğme, 3 joystick+düğme, 4 tek joystick
	var joystick_acik: bool = kilic_kontrol == 0 or kilic_kontrol == 3 or kilic_kontrol == 4
	if kilic_joystick != null:
		kilic_joystick.visible = joystick_acik
		if not joystick_acik:
			kilic_joystick._sifirla()
	if kilic_alani != null:
		kilic_alani.visible = (kilic_kontrol == 1)
		if kilic_kontrol != 1:
			kilic_alani.call("_sifirla")
	var dugme_acik: bool = kilic_kontrol == 2 or kilic_kontrol == 3
	if saldiri_dugmesi != null:
		saldiri_dugmesi.visible = dugme_acik
	if siper_dugmesi != null:
		siper_dugmesi.visible = dugme_acik
	_vurus_asama = 0
	_siper_acik = false


# --- FAZ A: "Tek joystick: bakma + kılıç" ---
# Sağ joystick kamayı döndürür, kılıç da aynı yöne gider.
# Boş ekranı kaydırmak yine sadece bakmak için çalışır.
func _tek_joystick_guncelle(delta: float) -> void:
	if kilic_joystick == null or kilic == null:
		return
	var giris: Vector2 = kilic_joystick.yon
	kilic.set("yon", giris)
	if giris.length() < 0.12:
		return
	# Yatay: kamera sağa/sola döner.
	kamera_mentesesi.rotation.y -= giris.x * deg_to_rad(TEK_JOYSTICK_HIZ * delta)
	# Dikey: kamera yukarı/aşağı bakar.
	kamera_aci -= giris.y * TEK_JOYSTICK_HIZ * delta
	kamera_aci = clampf(kamera_aci, KAMERA_MIN_ACI, KAMERA_MAX_ACI)
	kamera_egik.rotation.x = deg_to_rad(kamera_aci)


# --- Kılıç hareket alanı ve ağırlığını uygula ---
func _kilic_ayarlari_uygula() -> void:
	if kilic == null:
		return
	kilic.set("yatay", 0.62 * kilic_menzil)
	kilic.set("dusey", 0.50 * kilic_menzil)
	kilic.set("ek_agirlik", kilic_agirlik)


# --- Arayüz düğmelerinin saydamlığı ---
func _arayuz_saydamligi_uygula() -> void:
	if arayuz_katmani == null:
		return
	for cocuk in arayuz_katmani.get_children():
		var oge := cocuk as CanvasItem
		if oge != null:
			oge.modulate.a = arayuz_saydamligi


# --- KILIÇ düğmesi: savurma yönünü başlat ---
func _vurus_istendi(yon_adi: String, agir: bool) -> void:
	if kilic_kontrol != 2:
		return
	# FAZ 6: geniş yay. Kılıç gövdenin bir yanından diğerine geçer;
	# yoksa yay çok kısa kalır ve kılıç düşmana ulaşmaz.
	var bas := Vector2(-1.35, 0.35)
	var son := Vector2(1.35, -0.30)
	match yon_adi:
		"sol":
			bas = Vector2(1.35, 0.35)
			son = Vector2(-1.35, -0.30)
		"asagi":
			bas = Vector2(1.0, 1.0)
			son = Vector2(-0.9, -0.9)
		"saplama":   # yukarı kaydırma: yukarıdan aşağı kesik
			bas = Vector2(0.0, 1.35)
			son = Vector2(0.0, -1.0)
	# Ağır vuruş: uzun, çapraz, yukarıdan aşağı savurma.
	if agir:
		bas = Vector2(1.2, 1.3)
		son = Vector2(-1.2, -0.9)
	_vurus_bas = bas
	_vurus_son = son
	_vurus_sure = 0.3 if agir else 0.16
	_vurus_zaman = 0.0
	_vurus_asama = 1


# --- Her karede düğmeli kontrolün kılıç yönü ---
func _dugme_yonu(delta: float) -> Vector2:
	# SİPER basılıysa kılıç göğsün önünde durur (blok).
	if _siper_acik:
		_vurus_asama = 0
		return Vector2(-0.85, 0.95).limit_length(1.0)
	if _vurus_asama == 0:
		return Vector2.ZERO

	_vurus_zaman += delta
	if _vurus_asama == 1:
		var oran := clampf(_vurus_zaman / _vurus_sure, 0.0, 1.0)
		if oran >= 1.0:
			_vurus_asama = 2
			_vurus_zaman = 0.0
			return _vurus_son
		return _vurus_bas.lerp(_vurus_son, oran)

	# 2: kılıç yavaşça hazır duruşa döner (hasar vermez).
	var geri := clampf(_vurus_zaman / 0.24, 0.0, 1.0)
	if geri >= 1.0:
		_vurus_asama = 0
		return Vector2.ZERO
	return _vurus_son.lerp(Vector2.ZERO, geri)


# --- SİPER düğmesi ---
func _siper_degisti(aktif: bool) -> void:
	_siper_acik = aktif


# --- Eğitim sayacı: kaç kez vuruldu ---
func _saldiri_say() -> void:
	saldiri_sayisi += 1


# ============================================================
# FAZ 7: EKSTRALAR (meşale, altın, iksir, kombo)
# ============================================================
# --- FAZ 8: her kulenin çevresinde meşaleler ---
func _mesaleleri_olustur() -> void:
	for kule in KULELER:
		var merkez: Vector2 = kule["konum"]
		for kayma in MESALE_KONUMLARI:
			_mesale_ekle(Vector3(merkez.x + kayma.x, 0.0, merkez.y + kayma.y))
	# Başlangıç alanında iki meşale.
	for konum in MESALE_BASLANGIC:
		_mesale_ekle(konum)
	# FAZ C: köy meydanındaki iki meşale.
	for konum in MESALE_KOY:
		_mesale_ekle(konum)


func _mesale_ekle(konum: Vector3) -> void:
	var mesale := MESALE_SCRIPT.new()
	mesale.name = "Mesale"
	mesale.position = konum
	mesale.add_to_group("mesaleler")
	_dunyaya_ekle(mesale)


# --- Düşman öldü: altın ve belki iksir düşür ---
func _dusman_oldu(konum: Vector3, _tip: String) -> void:
	dusman_oldurulen += 1
	_gorev_guncelle()
	var adet := randi_range(1, 3)
	for i in adet:
		var kayma := Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
		_topla_olustur(konum + kayma, "altin", 1.0)
	if randf() < IKSIR_SANSI:
		_topla_olustur(konum + Vector3(0.35, 0.0, 0.35), "iksir", IKSIR_CANI)


# --- Tek bir toplanabilir eşya üret ---
func _topla_olustur(konum: Vector3, tur: String, deger: float) -> void:
	var esya := TOPLA_SCRIPT.new()
	esya.name = "Topla_" + tur
	esya.set("tur", tur)
	esya.set("deger", deger)
	esya.position = Vector3(konum.x, maxf(konum.y, 0.0), konum.z)
	esya.toplandi.connect(_toplandi)
	_dunyaya_ekle(esya)
	toplamalar.append(esya)


# --- Oyuncu bir eşya topladı ---
func _toplandi(tur: String, deger: float) -> void:
	if tur == "altin":
		# FAZ H: altın parayı ekonomiye ekle.
		if ekonomi != null:
			ekonomi.altin += int(deger)
			altin = ekonomi.altin
		else:
			altin += int(deger)
		_altin_guncelle()
		_gorev_guncelle()
	elif tur == "iksir" and oyuncu != null:
		oyuncu.call("can_artir", deger)
	elif ekonomi != null:
		# FAZ H: odun, cevher gibi iş ürünleri envantere girer.
		ekonomi.envanter_ekle(tur, maxi(1, int(deger)))
		_envanter_guncelle()


# --- Altın ve gümüş yazısını yenile ---
func _altin_guncelle() -> void:
	if _altin_yazisi != null:
		if ekonomi != null:
			# FAZ H: para ekonomiden gelir (altın + gümüş).
			altin = ekonomi.altin
			_altin_yazisi.text = ekonomi.para_metni()
		else:
			_altin_yazisi.text = "ALTIN %d   GÜMÜŞ 0" % altin
	_envanter_guncelle()


# --- FAZ H: envanter yazısını yenile ---
func _envanter_guncelle() -> void:
	if envanter_yazisi != null and ekonomi != null:
		envanter_yazisi.text = ekonomi.envanter_metni()


# --- FAZ 9: görev ilerlemesini hesapla ve arayüzü yenile ---
func _gorev_guncelle() -> void:
	if _gorev_yazisi == null:
		return
	if gorev_bitti or gorev_indeks >= GOREVLER.size():
		gorev_bitti = true
		_gorev_yazisi.text = "TÜM GÖREVLER TAMAM"
		return
	var g: Dictionary = GOREVLER[gorev_indeks]
	var tip := str(g["tip"])
	var hedef := int(g["hedef"])
	var ilerleme := 0
	match tip:
		"kule":
			ilerleme = kule_sayisi
		"oldur":
			ilerleme = dusman_oldurulen
		"altin":
			ilerleme = altin
	_gorev_yazisi.text = "GÖREV: %s  (%d/%d)" % [str(g["ad"]), min(ilerleme, hedef), hedef]
	if ilerleme >= hedef:
		# Görev tamamlandı: bildir ve bir sonrakine geç.
		if kule_mesaji != null:
			kule_mesaji.call("goster", "GÖREV TAMAM", str(g["ad"]), KULE_CAN_BEKLEME)
		gorev_indeks += 1
		if gorev_indeks >= GOREVLER.size():
			gorev_bitti = true
		_gorev_guncelle()


# --- Kombo yazısını büyüterek göster ---
func _kombo_goster() -> void:
	if _kombo_yazisi == null:
		return
	if _kombo < 2:
		_kombo_yazisi.visible = false
		return
	_kombo_yazisi.text = "x%d KOMBO" % _kombo
	_kombo_yazisi.visible = true
	_kombo_yazisi.pivot_offset = _kombo_yazisi.size * 0.5
	_kombo_yazisi.scale = Vector2(1.25, 1.25)
	var hareket := create_tween()
	hareket.tween_property(_kombo_yazisi, "scale", Vector2.ONE, 0.15)


# --- Kombo sıfırla ---
func _kombo_sifirla() -> void:
	_kombo = 0
	_kombo_kalan = 0.0
	if _kombo_yazisi != null:
		_kombo_yazisi.visible = false


# --- Kamera sarsıntısını başlat ---
func _kamera_sarsintisi(guc: float) -> void:
	_sarsinti = maxf(_sarsinti, guc * sarsinti_gucu)


# --- Dayanıklılık barını güncelle ---
func _dayaniklilik_guncelle(mevcut: float, maksimum: float) -> void:
	if dayaniklilik_bari == null or maksimum <= 0.0:
		return
	dayaniklilik_bari.oran_ayarla(mevcut / maksimum)


# --- Can barını güncelle ---
func _can_guncelle(mevcut: float, maksimum: float) -> void:
	if can_bari == null or maksimum <= 0.0:
		return
	can_bari.oran_ayarla(mevcut / maksimum)


# --- Boş alandan kaydırma: kamerayı döndür ---
func _kamera_kaydir(fark: Vector2) -> void:
	# Yatay kaydırma: yaw. Sağa kaydırınca kamera sağa bakar.
	kamera_mentesesi.rotation.y -= deg_to_rad(fark.x * kamera_hassasiyeti)

	# Dikey kaydırma: pitch. Yukarı kaydırınca kamera yukarı bakar.
	kamera_aci -= fark.y * kamera_hassasiyeti
	kamera_aci = clampf(kamera_aci, KAMERA_MIN_ACI, KAMERA_MAX_ACI)
	kamera_egik.rotation.x = deg_to_rad(kamera_aci)


# ============================================================
# FAZ A: KAPILAR VE HARİTA VERİSİ
# ============================================================
# --- Her kulenin önüne animasyonlu, çarpışmalı bir kapı ---
func _kapilari_olustur() -> void:
	kapilar.clear()
	for kule in KULELER:
		var merkez: Vector2 = kule["konum"]
		var kapi := KAPI_SCRIPT.new()
		kapi.name = "Kapi"
		kapi.position = Vector3(merkez.x, 0.0,
			merkez.y + KULE_TABAN_BOY * 0.5 + 0.6)
		kapi.add_to_group("kapilar")
		_dunyaya_ekle(kapi)
		kapilar.append(kapi)


# ============================================================
# FAZ D2: NİYET MOTORU, İLİŞKİ PUANLARI, SERBEST SOHBET
# ============================================================
# --- Motoru kur: aktif arka uç, etki tablosu, yanıt havuzu ---
func _niyet_kur() -> void:
	niyet_motoru = NIYET_MOTORU_SCRIPT.new()
	niyet_motoru.name = "NiyetMotoru"
	add_child(niyet_motoru)
	niyet_motoru.kur(niyet_analizci)
	etki_motoru = ETKI_MOTORU_SCRIPT.new()
	yanit_secici = YANIT_SECICI_SCRIPT.new()
	if not etki_motoru.hazir_mi():
		push_warning("Etki tablosu okunamadı")
	if not yanit_secici.hazir_mi():
		push_warning("Yanıt havuzu okunamadı")


# --- Joystick ve kamera parmaklarını bırak ---
func _joystickleri_sifirla() -> void:
	if joystick != null:
		joystick._sifirla()
	if kilic_joystick != null:
		kilic_joystick._sifirla()
	if kilic_alani != null:
		kilic_alani.call("_sifirla")
	if kamera_alani != null:
		kamera_alani.call("sifirla")


# --- SOHBET düğmesi: serbest sohbet panelini aç ---
func _sohbet_ac() -> void:
	if sohbet_paneli == null or oyuncu == null:
		return
	if niyet_motoru == null or not niyet_motoru.hazir_mi():
		if kule_mesaji != null:
			kule_mesaji.call("goster", "SOHBET",
				"Niyet motoru hazır değil.", KULE_CAN_BEKLEME)
		return
	var koylu = _en_yakin_koylu()
	if koylu == null:
		return
	_sohbet_koylu = koylu
	koylu.set("konusuyor", true)
	koylu.set("dusunuyor", false)
	sohbet_paneli.call("ac", str(koylu.get("ad")), float(koylu.get("guven")),
		float(koylu.get("sevgi")), str(niyet_motoru.aktif_ad()))
	konus_dugmesi.visible = false
	sohbet_dugmesi.visible = false
	_joystickleri_sifirla()
	get_tree().paused = true


# --- Oyuncu serbest yazı gönderdi ---
func _sohbet_metni_gonder(metin: String) -> void:
	if _sohbet_koylu == null or not is_instance_valid(_sohbet_koylu):
		return
	sohbet_paneli.call("oyuncu_satiri", metin)
	sohbet_paneli.call("dusunuyor")
	_sohbet_koylu.set("dusunuyor", true)
	niyet_motoru.analiz_et(_sohbet_koylu, metin)


# --- Analiz başladı (ayrı iplik) ---
func _niyet_basladi(_koylu) -> void:
	if sohbet_paneli != null and sohbet_paneli.visible:
		sohbet_paneli.call("dusunuyor")


# --- Analiz hatası ---
func _niyet_hatasi(mesaj: String) -> void:
	if sohbet_paneli != null and sohbet_paneli.visible:
		sohbet_paneli.call("hata_yaz", mesaj)
	if _sohbet_koylu != null and is_instance_valid(_sohbet_koylu):
		_sohbet_koylu.set("dusunuyor", false)


# --- Analiz bitti: puanları güncelle ve cevap seç ---
func _niyet_bitti(koylu, sonuc: Dictionary) -> void:
	if koylu == null or not is_instance_valid(koylu):
		return
	koylu.set("dusunuyor", false)
	if sohbet_paneli == null or not sohbet_paneli.visible:
		return
	if _sohbet_koylu != koylu:
		return
	var kategori := str(sonuc.get("kategori", "anlasilmadi"))
	if kategori == "anlasilmadi" or not bool(sonuc.get("anlasildi", false)):
		sohbet_paneli.call("cevap", "Ne demek istedin? Seni tam anlayamadım.")
		return
	var benzerlik := float(sonuc.get("benzerlik", 0.0))
	var fark := benzerlik - float(sonuc.get("ikinci_benzerlik", 0.0))
	_sohbet_uygula(koylu, kategori, benzerlik, fark)


# --- Hazır cümle seçildi: analizciyi atla, kategoriyi doğrudan uygula ---
func _sohbet_hazir_sec(kategori: String) -> void:
	if _sohbet_koylu == null or not is_instance_valid(_sohbet_koylu):
		return
	sohbet_paneli.call("oyuncu_satiri", _hazir_cumle_metni(kategori))
	_sohbet_uygula(_sohbet_koylu, kategori, 1.0, 1.0)


func _hazir_cumle_metni(kategori: String) -> String:
	match kategori:
		"selamlasma": return "Merhaba!"
		"iltifat": return "Çok güzelsin."
		"yardim_teklifi": return "Sana yardım edebilirim."
		"saka": return "Şaka yapıyorum."
		"ozur": return "Özür dilerim."
		"flort": return "Seninle olmak istiyorum."
	return "..."


# --- Kategoriyi puanlara çevir, cevabı seç ve panele yaz ---
func _sohbet_uygula(koylu, kategori: String, benzerlik: float, fark: float) -> void:
	var simdi := float(Time.get_ticks_msec()) / 1000.0
	var etki: Dictionary = etki_motoru.etki_hesapla(
		koylu, kategori, benzerlik, fark, simdi)
	if bool(etki.get("gecerli", false)):
		etki_motoru.uygula(koylu, etki.get("deltalar", {}))
	# Eski gösterim alanı: güven ve sevginin ortalaması.
	koylu.set("dostluk", int(round((float(koylu.get("guven"))
		+ float(koylu.get("sevgi"))) * 0.5)))

	# Hafıza: oyuncunun son eylemi.
	var hatiralar: Array = koylu.get("hatiralar")
	if hatiralar == null:
		hatiralar = []
	if kategori == "hediye_tesekkur":
		_son_hediye = "çiçek"
	var cevap := ""
	if yanit_secici != null and yanit_secici.hazir_mi():
		cevap = yanit_secici.sec(kategori, koylu,
			_sohbet_baglami(kategori))
	var hafiza := _hafiza_cumlesi(hatiralar)
	if hafiza != "":
		cevap = hafiza + " " + cevap
	hatiralar.append(kategori)
	while hatiralar.size() > HATIRA_SAYISI:
		hatiralar.pop_front()
	koylu.set("hatiralar", hatiralar)

	sohbet_paneli.call("cevap", cevap)
	sohbet_paneli.call("bilgi_guncelle", float(koylu.get("guven")),
		float(koylu.get("sevgi")))


# --- Yanıt yer tutucuları için oyun durumu ---
func _sohbet_baglami(kategori: String) -> Dictionary:
	# FAZ F: sohbet artık oyunun kendi saati ve havasını bilir.
	var saat := "gündüz"
	var saat_sayi := 12
	var hava := "güneşli"
	if gun_dongusu != null:
		saat_sayi = int(float(gun_dongusu.call("saat")))
		hava = str(gun_dongusu.hava)
	if saat_sayi < 11:
		saat = "sabah"
	elif saat_sayi >= 18:
		saat = "akşam"
	if saat_sayi < 6 or saat_sayi >= 21:
		saat = "gece"
	return {
		"saat_dilimi": saat,
		"hava": hava,
		"son_hediye": _son_hediye,
		"eylem": _eylem_metni(kategori),
	}


func _eylem_metni(kategori: String) -> String:
	match kategori:
		"selamlasma": return "selam vermek"
		"iltifat": return "iltifat etmek"
		"flort": return "gönlünü çelmek"
		"hediye_tesekkur": return "hediye vermek"
		"yardim_teklifi": return "yardım teklif etmek"
		"yardim_isteme": return "yardım istemek"
		"soru_sorma": return "soru sormak"
		"ozur": return "özür dilemek"
		"soz_verme": return "söz vermek"
		"saka": return "şaka yapmak"
		"hakaret": return "hakaret etmek"
		"tehdit": return "tehdit etmek"
		"kufur_kaba_dil": return "kaba konuşmak"
	return "konuşmak"


# --- Köylü eski bir eylemi hatırlatsın mı? ---
func _hafiza_cumlesi(hatiralar: Array) -> String:
	if hatiralar.size() < 2:
		return ""
	if randf() > HAFIZA_SANSI:
		return ""
	var eski := str(hatiralar[hatiralar.size() - 2])
	return str(HATIRA_CUMMLELERI.get(eski, ""))


# --- Sohbet paneli kapandı ---
func _sohbet_kapandi() -> void:
	if _sohbet_koylu != null and is_instance_valid(_sohbet_koylu):
		_sohbet_koylu.set("konusuyor", false)
		_sohbet_koylu.set("dusunuyor", false)
	_sohbet_koylu = null
	if (ana_menu == null or not ana_menu.visible) and not harita_acik:
		get_tree().paused = false
	_konus_dugmesi_guncelle()


# --- Duygu puanlarını kayıt için metne çevir ---
func _durum_metni(anahtar: String) -> String:
	var parcalar: Array = []
	for k in koyluler:
		if k == null or not is_instance_valid(k):
			parcalar.append("0")
		else:
			parcalar.append(str(snappedf(float(k.get(anahtar)), 0.01)))
	return ",".join(parcalar)


# --- Kayıttaki sayı listesini oku. Eksik değer -1 olur. ---
func _sayi_listesi(metin: String, adet: int) -> Array:
	var liste: Array = []
	var parcalar := metin.split(",", false)
	for i in adet:
		liste.append(float(parcalar[i]) if i < parcalar.size() else -1.0)
	return liste


# --- Kayıttaki puanları köylülere uygula ---
func _durumlari_uygula(veri: Dictionary) -> void:
	for i in koyluler.size():
		if koyluler[i] == null or not is_instance_valid(koyluler[i]):
			continue
		for anahtar in KOYLU_DURUMLARI:
			var liste: Array = veri.get(anahtar, [])
			if i < liste.size() and float(liste[i]) >= 0.0:
				koyluler[i].set(anahtar, float(liste[i]))
	for k in koyluler:
		if k == null or not is_instance_valid(k):
			continue
		k.set("guven_tavan", maxf(float(k.get("guven_tavan")), float(k.get("guven"))))
		k.set("dostluk", int(round((float(k.get("guven")) + float(k.get("sevgi"))) * 0.5)))


# --- Yeni oyun: duygu puanlarını başa al ---
func _durumlari_sifirla() -> void:
	for k in koyluler:
		if k == null or not is_instance_valid(k):
			continue
		k.set("guven", VARSAYILAN_GUVEN)
		k.set("sevgi", VARSAYILAN_SEVGI)
		k.set("mutluluk", VARSAYILAN_MUTLULUK)
		k.set("ofke", 0.0)
		k.set("korku", 0.0)
		k.set("hoslanma", VARSAYILAN_HOSLANMA)
		k.set("yakinlik", 0.0)
		k.set("guven_tavan", VARSAYILAN_GUVEN)
		k.set("etki_gecmisi", {})
		k.set("son_yanitlar", [])
		k.set("hatiralar", [])
		k.set("dostluk", int(round((VARSAYILAN_GUVEN + VARSAYILAN_SEVGI) * 0.5)))


# ============================================================
# FAZ D: KÖYLÜLERLE KONUŞMA, DOSTLUK VE HİKÂYE
# ============================================================
# --- Yakında köylü varsa KONUŞ düğmesini göster ---
func _konus_dugmesi_guncelle() -> void:
	if konus_dugmesi == null:
		return
	if not oyun_basladi or oyuncu == null or harita_acik:
		konus_dugmesi.visible = false
		return
	if konusma != null and konusma.visible:
		konus_dugmesi.visible = false
		if sohbet_dugmesi != null:
			sohbet_dugmesi.visible = false
		return
	if sohbet_paneli != null and sohbet_paneli.visible:
		konus_dugmesi.visible = false
		if sohbet_dugmesi != null:
			sohbet_dugmesi.visible = false
		return
	var koylu = _en_yakin_koylu()
	if koylu == null:
		konus_dugmesi.visible = false
		if sohbet_dugmesi != null:
			sohbet_dugmesi.visible = false
		return
	konus_dugmesi.text = "KONUŞ: %s" % str(koylu.get("ad"))
	konus_dugmesi.visible = true
	if sohbet_dugmesi != null:
		sohbet_dugmesi.text = "SOHBET: %s" % str(koylu.get("ad"))
		sohbet_dugmesi.visible = true


# --- En yakın köylü (menzil içinde). Yoksa null. ---
func _en_yakin_koylu():
	var en_iyi = null
	var en_kisa := KONUSMA_MENZIL
	for koylu in koyluler:
		if koylu == null or not is_instance_valid(koylu):
			continue
		var fark: Vector3 = koylu.global_position - oyuncu.global_position
		fark.y = 0.0
		var mesafe := fark.length()
		if mesafe <= en_kisa:
			en_kisa = mesafe
			en_iyi = koylu
	return en_iyi


# --- Hikâye aşaması: 0 kule yok, 1 kule bitti, 2 kule + 50 altın ---
func _hikaye_asamasi() -> int:
	if kule_sayisi <= 0:
		return 0
	if altin >= 50:
		return 2
	return 1


# --- Köylünün hikâye aşamasına uygun satırları ---
func _konusma_satirlari(no: int) -> Array:
	if KOYLU_KONUSMALARI.is_empty():
		return ["..."]
	var kisi: Array = KOYLU_KONUSMALARI[no % KOYLU_KONUSMALARI.size()]
	var asama := clampi(_hikaye_asamasi(), 0, kisi.size() - 1)
	return kisi[asama]


# --- "Dostluk: Tanıdık (12/100)" yazısı ---
func _dostluk_metni(puan: int) -> String:
	var seviye := clampi(int(puan / 25.0), 0, DOSTLUK_SEVIYELERI.size() - 1)
	return "Dostluk: %s (%d/100)" % [DOSTLUK_SEVIYELERI[seviye], puan]


# --- KONUŞ düğmesi: paneli aç, oyunu durdur ---
func _konusmayi_baslat() -> void:
	if konusma == null or oyuncu == null:
		return
	if konusma.visible:
		return
	var koylu = _en_yakin_koylu()
	if koylu == null:
		return
	var no := int(koylu.get("no"))
	while sohbetler.size() <= no:
		sohbetler.append(0)
	sohbetler[no] = int(sohbetler[no]) + 1
	koylu.call("dostluk_ekle", DOSTLUK_KONUSMA)
	koylu.set("konusuyor", true)
	_konusan_koylu = koylu

	konusma.call("goster", str(koylu.get("ad")), _konusma_satirlari(no),
		_dostluk_metni(int(koylu.get("dostluk"))))
	konus_dugmesi.visible = false
	# Parmak joystick'te kalmış olabilir; sıfırla.
	if joystick != null:
		joystick._sifirla()
	if kilic_joystick != null:
		kilic_joystick._sifirla()
	if kilic_alani != null:
		kilic_alani.call("_sifirla")
	if kamera_alani != null:
		kamera_alani.call("sifirla")
	get_tree().paused = true


# --- Konuşma paneli kapandı: oyunu devam ettir ---
func _konusma_bitti() -> void:
	if _konusan_koylu != null and is_instance_valid(_konusan_koylu):
		_konusan_koylu.set("konusuyor", false)
	_konusan_koylu = null
	if (ana_menu == null or not ana_menu.visible) and not harita_acik:
		get_tree().paused = false
	_konus_dugmesi_guncelle()


# --- Kayıt için konuşma sayılarını tek metne çevir: "2,1,0,0,0" ---
func _sohbet_metni() -> String:
	var parcalar: Array = []
	for i in koyluler.size():
		parcalar.append(str(int(sohbetler[i]) if i < sohbetler.size() else 0))
	return ",".join(parcalar)


# --- Kayıttaki metni sayı listesine çevir. Eksik değer 0 olur. ---
func _sohbet_coz(metin: String, adet: int) -> Array:
	var liste: Array = []
	var parcalar := metin.split(",", false)
	for i in adet:
		liste.append(int(parcalar[i]) if i < parcalar.size() else 0)
	return liste


# --- Konuşma sayılarından dostluk puanlarını geri yükle ---
func _sohbetleri_uygula() -> void:
	for i in koyluler.size():
		var adet := int(sohbetler[i]) if i < sohbetler.size() else 0
		if koyluler[i] != null and is_instance_valid(koyluler[i]):
			koyluler[i].set("dostluk", clampi(adet * DOSTLUK_KONUSMA, 0, 100))


# --- FAZ F: 34 köylüyü yerleştir ---
# İlk köylü muhtardır. Her köylü evine, işine ve toplanma
# noktasına sahiptir; günün saatine göre program uygular.
# Hepsi yetişkin. Erkek, kadın, genç ve yaşlı çeşitleri var.
func _koyluleri_olustur() -> void:
	koyluler.clear()
	sohbetler.clear()
	var no := 0
	for veri in KOY_URETICI.koyluler():
		var koylu := KOYLU_SCRIPT.new()
		koylu.name = "Koylu_%d" % no
		koylu.set("cinsiyet", int(veri.get("cinsiyet", 0)))
		koylu.set("yas", int(veri.get("yas", 1)))
		koylu.set("elbise", veri.get("elbise", Color(0.32, 0.27, 0.48)))
		koylu.set("ten", veri.get("ten", Color(0.58, 0.43, 0.32)))
		koylu.set("sac", veri.get("sac", Color(0.14, 0.10, 0.07)))
		# FAZ G: kıyafet katmanı. Boy 0 ise üreteç seçer (kadın 0.93).
		koylu.set("giyim", str(veri.get("giyim", "tunik")))
		koylu.set("zirh_rengi", veri.get("zirh", Color(0.56, 0.58, 0.64)))
		koylu.set("boy", 0.0)
		# FAZ D: ad, sıra numarası ve dostluk.
		koylu.set("ad", str(veri.get("ad", "Köylü")))
		koylu.set("no", no)
		koylu.set("kisi", clampi(int(veri.get("kisi", 2)), 0, 2))
		# FAZ F: günlük program noktaları ve saat kaynağı.
		koylu.set("saat_kaynagi", gun_dongusu)
		koylu.set("programli", bool(veri.get("program", true)))
		koylu.set("ev_noktasi", _xz(veri.get("ev", Vector2.ZERO)))
		koylu.set("is_noktasi", _xz(veri.get("is", Vector2.ZERO)))
		koylu.set("toplanma_noktasi", _xz(veri.get("toplanma", Vector2.ZERO)))
		# FAZ D2: ilişki puanları sıfırdan başlar.
		koylu.set("guven", VARSAYILAN_GUVEN)
		koylu.set("sevgi", VARSAYILAN_SEVGI)
		koylu.set("mutluluk", VARSAYILAN_MUTLULUK)
		koylu.set("ofke", 0.0)
		koylu.set("korku", 0.0)
		koylu.set("hoslanma", VARSAYILAN_HOSLANMA)
		koylu.set("yakinlik", 0.0)
		koylu.set("guven_tavan", VARSAYILAN_GUVEN)
		koylu.set("etki_gecmisi", {})
		koylu.set("son_yanitlar", [])
		koylu.set("hatiralar", [])
		koylu.set("dostluk", 0)
		sohbetler.append(0)
		no += 1
		var konum: Vector3 = veri.get("konum", Vector3.ZERO)
		koylu.position = konum
		_dunyaya_ekle(koylu)
		koyluler.append(koylu)


# --- FAZ F: 2B noktayı zemindeki 3B noktaya çevir ---
func _xz(nokta) -> Vector3:
	if nokta is Vector2:
		return Vector3(nokta.x, 0.1, nokta.y)
	return Vector3.ZERO


# --- Harita bu fonksiyonlardan veri okur (sabitler get() ile okunamaz) ---
func harita_kuleler() -> Array:
	return KULELER


# --- FAZ F: haritada köy ve evler ---
func harita_koy() -> Vector2:
	return KOY_SCRIPT.MEYDAN


func harita_evler() -> Array:
	return KOY_URETICI.evler()


func harita_yollar() -> Array:
	return YOLLAR


func harita_dunya_boyu() -> float:
	return ZEMIN_BOYU


# ============================================================
# FAZ 10: HARİTA
# ============================================================
# --- HARİTA düğmesi: aç / kapat ---
func _haritayi_ac_kapat() -> void:
	if harita_acik:
		_haritayi_kapat()
	else:
		_haritayi_ac()


# --- Haritayı aç: arayüzü gizle, oyunu durdur ---
func _haritayi_ac() -> void:
	harita_acik = true
	if arayuz_katmani != null:
		arayuz_katmani.visible = false
	if harita != null:
		harita.visible = true
		harita.call("ac")
	get_tree().paused = true


# --- Haritayı kapat: arayüzü göster, oyunu devam ettir ---
func _haritayi_kapat() -> void:
	harita_acik = false
	if harita != null:
		harita.visible = false
		harita.call("kapat")
	if arayuz_katmani != null:
		arayuz_katmani.visible = true
	if ana_menu == null or not ana_menu.visible:
		get_tree().paused = false
