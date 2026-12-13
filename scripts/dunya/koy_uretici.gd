extends RefCounted
# ============================================================
# FAZ F: PARAMETRELİ EV ÜRETECİ VE KÖYLÜ LİSTESİ
#
#   - Evler artık elle tek tek yazılmaz. Burada tohum (seed)
#     ile üretilir: genişlik, derinlik, yükseklik, çatı ve
#     sokaktan biraz kayma her evde farklıdır.
#   - Köyde 25-35 bina, 30-40 köylü olur (aşağıdaki sabitler).
#   - Aynı tohum her zaman aynı köyü verir (kayıtlar bozulmaz).
#   - İlk köylü MUHTAR'dır; kapıda durur, oyuncuyu karşılar.
#
# Renkler tek doğal paletten seçilir. Neon/parlak renk yok.
# ============================================================

const TOHUM := 6021
const EV_SAYISI := 30                 # 25 - 35 arası
const KOYLU_SAYISI := 34              # 30 - 40 arası (mobil için azaltıldı)
const SOKAK_X := [11.0, -11.0, 24.0, -24.0, 37.0, -37.0]
const Z_BAS := -6.0
const Z_ADIM := 10.5
const SATIR_EV := 5                   # her sırada kaç ev

const ELBISE_RENKLERI := [
	Color(0.30, 0.38, 0.52), Color(0.44, 0.42, 0.26),
	Color(0.33, 0.27, 0.20), Color(0.46, 0.28, 0.26),
	Color(0.40, 0.34, 0.22), Color(0.29, 0.32, 0.38),
	Color(0.38, 0.33, 0.30), Color(0.34, 0.40, 0.30),
]
# FAZ G: saç renkleri. Yaşlıya kır saç verilir.
const SAC_RENKLERI := [
	Color(0.12, 0.09, 0.06), Color(0.20, 0.13, 0.08),
	Color(0.32, 0.21, 0.12), Color(0.45, 0.32, 0.18),
]
const KADIN_GIYIM := ["etek", "elbise", "tunik", "gomlek", "koy"]
const ERKEK_GIYIM := ["tunik", "gomlek", "onluk", "koy"]
const TEN_RENKLERI := [
	Color(0.62, 0.47, 0.35), Color(0.66, 0.52, 0.40),
	Color(0.55, 0.42, 0.32), Color(0.60, 0.45, 0.34),
	Color(0.58, 0.43, 0.31),
]
const ADLAR := [
	"Cem", "Elif", "Durmuş", "Hatice", "Ali", "Ayşe", "Mehmet",
	"Fatma", "Mustafa", "Zeynep", "Hüseyin", "Emine", "Hasan",
	"Meryem", "İbrahim", "Şerife", "Osman", "Sultan", "Yusuf",
	"Hanife", "Murat", "Rabia", "Ömer", "Nurten", "Kemal", "Gül",
	"Selim", "Sevgi", "Rıza", "Havva", "Cengiz", "Cemile", "Erdal",
	"Zehra", "Ferhat", "Aylin", "Bekir", "Dilek", "Tarık", "Esra",
	"Kadir", "Bahar", "Nihat", "Derya", "Cemal", "Pınar", "Fikret",
	"Serpil", "Halil", "Melike", "Sinan", "Gönül", "Recai", "Şule",
	"Adem", "Yasemin",
]

# FAZ G: iki köy nöbetçisi. Farklı renkte zırh giyerler, dolaşmazlar.
const NOBETCI_KONUMLARI := [Vector3(-3.2, 0.1, -8.0), Vector3(6.4, 0.1, -8.0)]
const NOBETCI_ZIRHI := Color(0.34, 0.42, 0.30)

# Muhtar köyün girişinde durur; dolaşmaz.
const MUHTAR_KONUM := Vector3(3.2, 0.1, -9.0)
const KOY_MEYDAN := Vector2(0.0, -26.0)


# --- Bütün evler (parametreli, her çağrıda aynı) ---
static func evler() -> Array:
	var liste: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = TOHUM
	for satir in SOKAK_X.size():
		var x: float = SOKAK_X[satir]
		# Kapı sokağa bakar: sağ sıradakiler -1, sol sıradakiler +1.
		var yon := -1.0 if x > 0.0 else 1.0
		for i in SATIR_EV:
			if liste.size() >= EV_SAYISI:
				break
			var z := Z_BAS - float(i) * Z_ADIM
			# Dış sıralar biraz daha dağınık dursun.
			if satir >= 2:
				z += r.randf_range(-1.6, 1.6)
			var g := r.randf_range(5.0, 6.6)
			var d := r.randf_range(4.8, 5.6)
			var h := r.randf_range(2.9, 3.6)
			if satir >= 2:
				h = r.randf_range(2.6, 3.2)
			liste.append({
				"konum": Vector2(x + r.randf_range(-0.6, 0.6), z),
				"yon": yon,
				"g": g,
				"d": d,
				"h": h,
				"cati": r.randi() % 3,
			})
	return liste


# --- Bütün köylüler (ad, görünüm, ev, iş ve toplanma noktası) ---
static func koyluler() -> Array:
	var liste: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = TOHUM + 17
	for i in KOYLU_SAYISI:
		if i == 0:
			# Muhtar: köy girişinde sabit durur, dolaşmaz.
			liste.append({
				"ad": "Muhtar Recep",
				"konum": MUHTAR_KONUM,
				"cinsiyet": 0,
				"yas": 2,
				"kisi": 1,
				"elbise": Color(0.30, 0.26, 0.20),
				"ten": TEN_RENKLERI[2],
				"sac": Color(0.62, 0.60, 0.56),
				"giyim": "koy",
				"ev": KOY_MEYDAN + Vector2(-9.0, -8.0),
				"is": MUHTAR_KONUM,
				"toplanma": MUHTAR_KONUM,
				"program": false,
			})
			continue

		var ad := str(ADLAR[i % ADLAR.size()])
		# Köylüler sokağa ızgara gibi yayılır; sonra kendi programlarında yürür.
		var x := -7.2 + float(i % 8) * 2.05
		var z := -4.0 - float(int(i / 8)) * 7.5
		# Küçük kayma: hepsi aynı hizada durmasın.
		x += r.randf_range(-0.5, 0.5)
		z += r.randf_range(-0.9, 0.9)
		var ev := Vector2(x, z)
		var is_yeri := ev + Vector2(r.randf_range(-2.5, 2.5), r.randf_range(-3.0, -1.0))
		var toplanma := KOY_MEYDAN + Vector2(r.randf_range(-6.0, 6.0), r.randf_range(-6.0, 6.0))
		var cinsiyet := r.randi() % 2
		var yas := r.randi() % 3
		# FAZ G: kıyafet katmanı cinsiyete ve yaşa göre seçilir.
		var giyim_listesi: Array = KADIN_GIYIM if cinsiyet == 1 else ERKEK_GIYIM
		var giyim := str(giyim_listesi[r.randi() % giyim_listesi.size()])
		if yas == 2:
			giyim = "koy"
		var sac_rengi: Color = SAC_RENKLERI[r.randi() % SAC_RENKLERI.size()]
		if yas == 2:
			sac_rengi = Color(0.62, 0.60, 0.56)
		liste.append({
			"ad": ad,
			"konum": Vector3(x, 0.1, z),
			"cinsiyet": cinsiyet,
			"yas": yas,
			"kisi": r.randi() % 3,
			"elbise": ELBISE_RENKLERI[r.randi() % ELBISE_RENKLERI.size()],
			"ten": TEN_RENKLERI[r.randi() % TEN_RENKLERI.size()],
			"sac": sac_rengi,
			"giyim": giyim,
			"ev": ev,
			"is": is_yeri,
			"toplanma": toplanma,
			"program": true,
		})
	# FAZ G: iki nöbetçi.
	for i in NOBETCI_KONUMLARI.size():
		liste.append({
			"ad": "Nöbetçi " + ("Ali" if i == 0 else "Murat"),
			"konum": NOBETCI_KONUMLARI[i],
			"cinsiyet": 0,
			"yas": 1,
			"kisi": 1,
			"elbise": NOBETCI_ZIRHI,
			"ten": TEN_RENKLERI[0],
			"sac": SAC_RENKLERI[0],
			"giyim": "zirh",
			"zirh": NOBETCI_ZIRHI,
			"ev": Vector2(NOBETCI_KONUMLARI[i].x, NOBETCI_KONUMLARI[i].z),
			"is": Vector2(NOBETCI_KONUMLARI[i].x, NOBETCI_KONUMLARI[i].z),
			"toplanma": Vector2(NOBETCI_KONUMLARI[i].x, NOBETCI_KONUMLARI[i].z),
			"program": false,
		})
	return liste


# --- Köylü sayısı (kayıt okuma için) ---
static func koylu_sayisi() -> int:
	return KOYLU_SAYISI


# --- Ev sayısı (çim dışlama için) ---
static func ev_sayisi() -> int:
	return EV_SAYISI
