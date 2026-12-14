extends Control
# ============================================================
# FAZ 5: ANA MENÜ BAŞTAN YENİLENDİ.
#   - Arkada CANLI 3D kale sahnesi: taş duvar, kuleler, meşaleler,
#     sis ve çok yavaş dönen kamera (menu_sahnesi.gd).
#   - Cinzel yazı tipi (assets/fonts/Cinzel.ttf).
#   - Taş ve ahşap dokulu düğmeler.
#   - HİKAYE ve SANDBOX için ÜÇER kayıt slotu. Slota dokun:
#     boşsa yeni oyun başlar, doluysa kayıt yüklenir.
#   - Her slotun yanında KAYDET düğmesi var (oyun başladıktan sonra).
#   - AYARLAR paneli FAZ 4 ayarlarını korur.
#   - Duraklatınca DEVAM ET düğmesi görünür.
# Menü tamamen kodla kurulur.
# ============================================================

# Menü, ana sahneye bilgi yollar:
signal oyun_istendi(mod: String, slot: int)         # Slot düğmesi: oyunu başlat / yükle
signal kaydet_istendi(mod: String, slot: int)       # KAYDET düğmesi
signal devam_istendi                                 # Oyunu duraklatmadan geri dön
signal ayar_degisti(anahtar: String, deger: float)   # Bir ayar değişti
signal cikis_istendi                                 # OYUNDAN ÇIK

const SLOT_SAYISI := 3
const FONT := preload("res://assets/fonts/Cinzel.ttf")
const MENU_SAHNESI := preload("res://scripts/ui/menu_sahnesi.gd")

# --- Renkler ---
# FAZ E: tek palet (scripts/ui/palet.gd). Parlak renk yok.
const RENK_ALTIN := Color(0.67, 0.56, 0.32)
const RENK_YAZI := Color(0.86, 0.83, 0.75)
const RENK_SOLUK := Color(0.60, 0.59, 0.55)
const RENK_YAZI_DUGME := Color(0.86, 0.83, 0.75)
const RENK_CIZGI := Color(0.50, 0.43, 0.27)

# --- Ölçüler ---
const DUGME_GENISLIK := 660.0
const DUGME_YUKSEKLIK := 92.0
const SLOT_YUKSEKLIK := 104.0
const BASLIK_BOYUT := 104
const PANEL_BASLIK_BOYUT := 54
const YAZI_BOYUT := 26

const TAS_DOKU := "res://assets/dokular/tas_renk.jpg"
const AHSAP_DOKU := "res://assets/dokular/ahsap_renk.jpg"

# --- FAZ 4: grafik seçenekleri ---
const ON_AYAR_ADLARI := ["Düşük", "Orta", "Yüksek"]
# FAZ M: Mobile ön ayarları ile aynı (gölge, MSAA, çözünürlük).
const ON_AYAR_DEGERLERI := [[1, 0, 0.6], [2, 1, 0.8], [3, 2, 1.0]]
const GOLGE_ADLARI := ["Kapalı", "Düşük", "Orta", "Yüksek"]
const MSAA_ADLARI := ["Kapalı", "2×", "4×"]
const OLCEK_DEGERLERI := [0.5, 0.6, 0.75, 1.0]
const OLCEK_ADLARI := ["%50", "%60", "%75", "%100"]

# --- FAZ E: PS1 ve performans seçenekleri ---
const FPS_ADLARI := ["30", "60", "90", "120"]
const FPS_DEGERLERI := [30, 60, 90, 120]

# --- FAZ D3: niyet analizcisi seçimi ---
const NIYET_ADLARI := [
	"Otomatik (vektör + yedek)",
	"Kelime vektörü",
	"Karakter n-gram",
]
const NIYET_ACIKLAMA := [
	"Kelime vektörü dener; anlamazsa n-gram yedeği devreye girer.",
	"Küçük ve hızlı kelime vektörü modeli kullanılır.",
	"Model dosyası gerektirmez; her cihazda çalışır.",
]

# --- FAZ 6: kılıç kontrolü ve arayüz seçenekleri ---
const KILIC_KONTROL_ADLARI := [
	"Joystick",
	"Kaydırma",
	"Düğme",
	"Joystick + Düğme",
	"Tek joystick: bakma + kılıç",
]
const KILIC_KONTROL_ACIKLAMA := [
	"Sağ joystick kılıcı serbestçe gezdirir.",
	"Sağ yarıyı sürükle: kılıç parmağını izler.",
	"KILIÇ düğmesi savurur, SİPER düğmesi blok yapar.",
	"Sağ joystick kılıcı tutar; KILIÇ düğmesi savurur.",
	"Sağ joystick kafayı ve kılıcı çevirir. Boş ekranı kaydır: sadece bak.",
]

# --- Düğüm referansları ---
var _menu_gorunumu: SubViewport        # Arkadaki 3D kale sahnesi
var _paneller := {}                    # "ana", "hikaye", "sandbox", "ayarlar"
var _acik_panel := "ana"

var _devam_dugmesi: Button
var _baslik: Label
var _alt_baslik: Label

# Her mod için 3 slot düğmesi ve 3 KAYDET düğmesi.
var _slot_dugmeleri := {"hikaye": [], "sandbox": []}
var _slot_kaydet_dugmeleri := {"hikaye": [], "sandbox": []}

var _ayar_kutusu: VBoxContainer
var _kamera_kaydirici: HSlider
var _crt_kaydirici: HSlider
var _onayar_secim: OptionButton
var _golge_secim: OptionButton
var _msaa_secim: OptionButton
var _olcek_secim: OptionButton
var _retro_dugmesi: CheckButton
var _kamera_deger: Label
var _crt_deger: Label
# FAZ 6: kılıç kontrolü ve arayüz ayarları
var _kilic_secim: OptionButton
var _kilic_aciklama: Label
var _cinsiyet_secim: OptionButton
var _niyet_secim: OptionButton
var _niyet_aciklama: Label
var _menzil_kaydirici: HSlider
var _agirlik_kaydirici: HSlider
var _saydamlik_kaydirici: HSlider
var _sarsinti_kaydirici: HSlider
var _menzil_deger: Label
var _agirlik_deger: Label
var _saydamlik_deger: Label
var _sarsinti_deger: Label
# FAZ E: PS1 ve performans
var _ps1_dugmesi: CheckButton
var _piksel_kaydirici: HSlider
var _piksel_deger: Label
var _dither_kaydirici: HSlider
var _dither_deger: Label
var _kopse_dugmesi: CheckButton
var _afin_dugmesi: CheckButton
var _parlaklik_kaydirici: HSlider
var _parlaklik_deger: Label
var _cim_kaydirici: HSlider
var _cim_deger: Label
var _fps_secim: OptionButton
var _fps_gosterge_dugmesi: CheckButton
# FAZ M: cihaz bilgisi ve pil tasarrufu
var _cihaz_deger: Label
var _pil_dugmesi: CheckButton
var _sessiz := false                   # true iken kaydırıcı sinyal yollamaz


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_arka_plan_olustur()

	# Ekranın ortasına yerleşen sütun.
	var orta := CenterContainer.new()
	add_child(orta)
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var sutun := VBoxContainer.new()
	sutun.alignment = BoxContainer.ALIGNMENT_CENTER
	sutun.add_theme_constant_override("separation", 14)
	orta.add_child(sutun)

	_ana_panel_olustur(sutun)
	_hikaye_panel_olustur(sutun)
	_sandbox_panel_olustur(sutun)
	_ayarlar_panel_olustur(sutun)

	_panel_goster("ana")
	_deger_yazilari()


# ============================================================
# ARKA PLAN: canlı 3D kale
# ============================================================
func _arka_plan_olustur() -> void:
	_menu_gorunumu = SubViewport.new()
	_menu_gorunumu.name = "MenuDunyasi"
	_menu_gorunumu.size = Vector2i(640, 360)                 # küçük tut: ucuz ve yeterli
	_menu_gorunumu.msaa_3d = Viewport.MSAA_2X
	_menu_gorunumu.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_menu_gorunumu.handle_input_locally = false
	add_child(_menu_gorunumu)

	var sahne := MENU_SAHNESI.new()
	sahne.name = "KaleSahnesi"
	_menu_gorunumu.add_child(sahne)

	# 3D görüntüyü ekrana kaplayan resim.
	var resim := TextureRect.new()
	resim.name = "KaleGoruntusu"
	resim.texture = _menu_gorunumu.get_texture()
	resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(resim)
	resim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Yazılar okunsun diye hafif karartma.
	var karartma := ColorRect.new()
	karartma.color = Color(0.02, 0.03, 0.05, 0.42)
	karartma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(karartma)
	karartma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# Menü kapanınca 3D sahneyi çizmeyi bırak (pil ve hız için).
func arka_plani_durdur() -> void:
	if _menu_gorunumu != null:
		_menu_gorunumu.render_target_update_mode = SubViewport.UPDATE_DISABLED


func arka_plani_baslat() -> void:
	if _menu_gorunumu != null:
		_menu_gorunumu.render_target_update_mode = SubViewport.UPDATE_ALWAYS


# ============================================================
# PANELLER
# ============================================================
func _yeni_panel(ebeveyn: VBoxContainer, ad: String) -> VBoxContainer:
	var kutu := VBoxContainer.new()
	kutu.name = ad
	kutu.add_theme_constant_override("separation", 12)
	ebeveyn.add_child(kutu)
	_paneller[ad] = kutu
	return kutu


func _ana_panel_olustur(ebeveyn: VBoxContainer) -> void:
	var kutu := _yeni_panel(ebeveyn, "ana")

	_baslik = _yazi("ŞÖVALYE", BASLIK_BOYUT, RENK_ALTIN)
	_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kutu.add_child(_baslik)

	_alt_baslik = _yazi("Kılıç ve kule macerası", YAZI_BOYUT, RENK_SOLUK)
	_alt_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kutu.add_child(_alt_baslik)

	kutu.add_child(_bosluk(18.0))

	# Duraklatınca en üstte "DEVAM ET" görünür.
	_devam_dugmesi = _dugme("DEVAM ET", false)
	_devam_dugmesi.pressed.connect(_devam_bas)
	_devam_dugmesi.visible = false
	kutu.add_child(_devam_dugmesi)

	var hikaye := _dugme("HİKAYE", true)
	hikaye.pressed.connect(_panel_goster.bind("hikaye"))
	kutu.add_child(hikaye)

	var sandbox := _dugme("SANDBOX", true)
	sandbox.pressed.connect(_panel_goster.bind("sandbox"))
	kutu.add_child(sandbox)

	var ayarlar := _dugme("AYARLAR", false)
	ayarlar.pressed.connect(_panel_goster.bind("ayarlar"))
	kutu.add_child(ayarlar)

	var cikis := _dugme("ÇIKIŞ", false)
	cikis.pressed.connect(_cikis_bas)
	kutu.add_child(cikis)


# --- Hikaye ve Sandbox panelleri aynı düzende üç slot gösterir ---
func _mod_panel_olustur(ebeveyn: VBoxContainer, mod: String, baslik: String,
		aciklama: String) -> void:
	var kutu := _yeni_panel(ebeveyn, mod)

	var ust := _yazi(baslik, PANEL_BASLIK_BOYUT, RENK_ALTIN)
	ust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kutu.add_child(ust)

	var alt := _yazi(aciklama, 22, RENK_SOLUK)
	alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kutu.add_child(alt)
	kutu.add_child(_bosluk(10.0))

	for i in SLOT_SAYISI:
		var satir := HBoxContainer.new()
		satir.add_theme_constant_override("separation", 10)
		kutu.add_child(satir)

		# Slot düğmesi: boşsa yeni oyun, doluysa yükle.
		var slot_dugme := _dugme("SLOT %d\nBoş — yeni oyun" % (i + 1), false)
		slot_dugme.custom_minimum_size = Vector2(DUGME_GENISLIK - 130.0, SLOT_YUKSEKLIK)
		slot_dugme.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_dugme.alignment = HORIZONTAL_ALIGNMENT_LEFT
		slot_dugme.add_theme_font_size_override("font_size", 24)
		slot_dugme.pressed.connect(_slot_bas.bind(mod, i))
		satir.add_child(slot_dugme)
		_slot_dugmeleri[mod].append(slot_dugme)

		# KAYDET: oyundaki yeri bu slota yazar.
		var kaydet := _dugme("KAYDET", true)
		kaydet.custom_minimum_size = Vector2(120.0, SLOT_YUKSEKLIK)
		kaydet.add_theme_font_size_override("font_size", 20)
		kaydet.pressed.connect(_kaydet_bas.bind(mod, i))
		kaydet.disabled = true
		satir.add_child(kaydet)
		_slot_kaydet_dugmeleri[mod].append(kaydet)

	kutu.add_child(_bosluk(6.0))

	var geri := _dugme("GERİ", false)
	geri.pressed.connect(_panel_goster.bind("ana"))
	kutu.add_child(geri)


func _hikaye_panel_olustur(ebeveyn: VBoxContainer) -> void:
	_mod_panel_olustur(ebeveyn, "hikaye", "HİKAYE",
		"Eğitimle başla, kuleyi fethet.")


func _sandbox_panel_olustur(ebeveyn: VBoxContainer) -> void:
	_mod_panel_olustur(ebeveyn, "sandbox", "SANDBOX",
		"Serbest oyna; eğitim yok.")


# ============================================================
# AYARLAR PANELİ (FAZ 4 ayarları korunur)
# ============================================================
func _ayarlar_panel_olustur(ebeveyn: VBoxContainer) -> void:
	var kaydir := ScrollContainer.new()
	kaydir.name = "AyarKaydirma"
	kaydir.custom_minimum_size = Vector2(DUGME_GENISLIK, 560.0)
	kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ebeveyn.add_child(kaydir)
	_paneller["ayarlar"] = kaydir

	_ayar_kutusu = VBoxContainer.new()
	_ayar_kutusu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ayar_kutusu.add_theme_constant_override("separation", 10)
	kaydir.add_child(_ayar_kutusu)

	var baslik := _yazi("AYARLAR", PANEL_BASLIK_BOYUT, RENK_ALTIN)
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayar_kutusu.add_child(baslik)

	# FAZ M: cihaz bilgisi (GPU, RAM, Vulkan).
	_ayar_kutusu.add_child(_yazi("Cihaz bilgisi", YAZI_BOYUT, RENK_YAZI))
	_cihaz_deger = _yazi("Cihaz bilgisi okunuyor...", 18, RENK_SOLUK)
	_cihaz_deger.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cihaz_deger.custom_minimum_size = Vector2(DUGME_GENISLIK, 0.0)
	_ayar_kutusu.add_child(_cihaz_deger)

	_ayar_kutusu.add_child(_yazi("Grafik ön ayarı", YAZI_BOYUT, RENK_YAZI))
	_onayar_secim = _secim(ON_AYAR_ADLARI, 1)
	_onayar_secim.item_selected.connect(_onayar_degisti)
	_ayar_kutusu.add_child(_onayar_secim)

	_ayar_kutusu.add_child(_yazi("Gölge kalitesi", YAZI_BOYUT, RENK_YAZI))
	_golge_secim = _secim(GOLGE_ADLARI, 2)
	_golge_secim.item_selected.connect(_golge_degisti)
	_ayar_kutusu.add_child(_golge_secim)

	_ayar_kutusu.add_child(_yazi("Kenar yumuşatma (MSAA)", YAZI_BOYUT, RENK_YAZI))
	_msaa_secim = _secim(MSAA_ADLARI, 1)
	_msaa_secim.item_selected.connect(_msaa_degisti)
	_ayar_kutusu.add_child(_msaa_secim)

	_retro_dugmesi = CheckButton.new()
	_retro_dugmesi.text = "CRT tarama çizgileri (isteğe bağlı)"
	_retro_dugmesi.add_theme_font_override("font", FONT)
	_retro_dugmesi.add_theme_font_size_override("font_size", YAZI_BOYUT)
	_retro_dugmesi.add_theme_color_override("font_color", RENK_YAZI)
	_retro_dugmesi.custom_minimum_size = Vector2(DUGME_GENISLIK, 56.0)
	_retro_dugmesi.button_pressed = false
	_retro_dugmesi.toggled.connect(_retro_degisti)
	_ayar_kutusu.add_child(_retro_dugmesi)

	# --- FAZ E: PS1 görünümü ---
	_ayar_kutusu.add_child(_cizgi())
	_ayar_kutusu.add_child(_yazi("PS1 görünümü", YAZI_BOYUT, RENK_YAZI))

	_ps1_dugmesi = _onay_kutusu("PS1 ekran efekti (varsayılan açık)", true)
	_ps1_dugmesi.toggled.connect(_ps1_degisti)
	_ayar_kutusu.add_child(_ps1_dugmesi)

	_piksel_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_piksel_deger)
	_piksel_kaydirici = _kaydirici(0.4, 1.0, 0.05, 0.75)
	_piksel_kaydirici.value_changed.connect(_piksel_degisti)
	_ayar_kutusu.add_child(_piksel_kaydirici)

	_dither_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_dither_deger)
	_dither_kaydirici = _kaydirici(0.0, 1.0, 0.05, 0.5)
	_dither_kaydirici.value_changed.connect(_dither_degisti)
	_ayar_kutusu.add_child(_dither_kaydirici)

	_kopse_dugmesi = _onay_kutusu("Köşe titremesi (vertex snapping)", false)
	_kopse_dugmesi.toggled.connect(_kopse_degisti)
	_ayar_kutusu.add_child(_kopse_dugmesi)

	_afin_dugmesi = _onay_kutusu("Afin doku", false)
	_afin_dugmesi.toggled.connect(_afin_degisti)
	_ayar_kutusu.add_child(_afin_dugmesi)

	# --- FAZ E: ışık ve performans ---
	_ayar_kutusu.add_child(_cizgi())
	_ayar_kutusu.add_child(_yazi("Işık ve performans", YAZI_BOYUT, RENK_YAZI))

	_parlaklik_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_parlaklik_deger)
	_parlaklik_kaydirici = _kaydirici(0.7, 1.3, 0.05, 1.0)
	_parlaklik_kaydirici.value_changed.connect(_parlaklik_degisti)
	_ayar_kutusu.add_child(_parlaklik_kaydirici)

	_cim_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_cim_deger)
	_cim_kaydirici = _kaydirici(0.0, 1.5, 0.1, 1.0)
	_cim_kaydirici.value_changed.connect(_cim_degisti)
	_ayar_kutusu.add_child(_cim_kaydirici)

	_ayar_kutusu.add_child(_yazi("FPS sınırı", YAZI_BOYUT, RENK_YAZI))
	_fps_secim = _secim(FPS_ADLARI, 1)
	_fps_secim.item_selected.connect(_fps_degisti)
	_ayar_kutusu.add_child(_fps_secim)

	_fps_gosterge_dugmesi = _onay_kutusu("FPS / çizim çağrısı göstergesi", false)
	_fps_gosterge_dugmesi.toggled.connect(_fps_gosterge_degisti)
	_ayar_kutusu.add_child(_fps_gosterge_dugmesi)

	# FAZ M: pil tasarrufu en düşük ön ayarın da altına iner.
	_pil_dugmesi = _onay_kutusu("Pil tasarrufu (otomatik düşük ayar)", false)
	_pil_dugmesi.toggled.connect(_pil_degisti)
	_ayar_kutusu.add_child(_pil_dugmesi)

	# --- FAZ 6: KILIÇ KONTROLÜ ---
	_ayar_kutusu.add_child(_cizgi())
	_ayar_kutusu.add_child(_yazi("Kılıç kontrolü", YAZI_BOYUT, RENK_YAZI))
	_kilic_secim = _secim(KILIC_KONTROL_ADLARI, 0)
	_kilic_secim.item_selected.connect(_kilic_kontrol_degisti)
	_ayar_kutusu.add_child(_kilic_secim)

	_kilic_aciklama = _yazi(str(KILIC_KONTROL_ACIKLAMA[0]), 18, RENK_SOLUK)
	_ayar_kutusu.add_child(_kilic_aciklama)

	_menzil_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_menzil_deger)
	_menzil_kaydirici = _kaydirici(0.6, 1.4, 0.05, 1.0)
	_menzil_kaydirici.value_changed.connect(_menzil_degisti)
	_ayar_kutusu.add_child(_menzil_kaydirici)

	_agirlik_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_agirlik_deger)
	_agirlik_kaydirici = _kaydirici(0.0, 0.8, 0.05, 0.0)
	_agirlik_kaydirici.value_changed.connect(_agirlik_degisti)
	_ayar_kutusu.add_child(_agirlik_kaydirici)

	# --- FAZ 9: KARAKTER (kız/erkek) ---
	_ayar_kutusu.add_child(_cizgi())
	_ayar_kutusu.add_child(_yazi("Karakter", YAZI_BOYUT, RENK_YAZI))
	_cinsiyet_secim = _secim(["Erkek", "Kız"], 0)
	_cinsiyet_secim.item_selected.connect(_cinsiyet_degisti)
	_ayar_kutusu.add_child(_cinsiyet_secim)

	# --- FAZ D3: NİYET ANALİZİ ---
	_ayar_kutusu.add_child(_cizgi())
	_ayar_kutusu.add_child(_yazi("Niyet analizi", YAZI_BOYUT, RENK_YAZI))
	_niyet_secim = _secim(NIYET_ADLARI, 0)
	_niyet_secim.item_selected.connect(_niyet_degisti)
	_ayar_kutusu.add_child(_niyet_secim)
	_niyet_aciklama = _yazi(str(NIYET_ACIKLAMA[0]), 18, RENK_SOLUK)
	_ayar_kutusu.add_child(_niyet_aciklama)

	# --- FAZ 6: ARAYÜZ ---
	_ayar_kutusu.add_child(_cizgi())
	_ayar_kutusu.add_child(_yazi("Arayüz", PANEL_BASLIK_BOYUT, RENK_ALTIN))

	_saydamlik_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_saydamlik_deger)
	_saydamlik_kaydirici = _kaydirici(0.35, 1.0, 0.05, 1.0)
	_saydamlik_kaydirici.value_changed.connect(_saydamlik_degisti)
	_ayar_kutusu.add_child(_saydamlik_kaydirici)

	_sarsinti_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_sarsinti_deger)
	_sarsinti_kaydirici = _kaydirici(0.0, 1.5, 0.1, 1.0)
	_sarsinti_kaydirici.value_changed.connect(_sarsinti_degisti)
	_ayar_kutusu.add_child(_sarsinti_kaydirici)

	_ayar_kutusu.add_child(_cizgi())
	_ayar_kutusu.add_child(_yazi("Kamera", PANEL_BASLIK_BOYUT, RENK_ALTIN))

	_kamera_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_kamera_deger)
	_kamera_kaydirici = HSlider.new()
	_kamera_kaydirici.min_value = 0.05
	_kamera_kaydirici.max_value = 0.60
	_kamera_kaydirici.step = 0.01
	_kamera_kaydirici.value = 0.22
	_kamera_kaydirici.custom_minimum_size = Vector2(DUGME_GENISLIK, 40.0)
	_kamera_kaydirici.value_changed.connect(_kamera_degisti)
	_ayar_kutusu.add_child(_kamera_kaydirici)

	_crt_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_crt_deger)
	_crt_kaydirici = HSlider.new()
	_crt_kaydirici.min_value = 0.0
	_crt_kaydirici.max_value = 0.8
	_crt_kaydirici.step = 0.02
	_crt_kaydirici.value = 0.22
	_crt_kaydirici.custom_minimum_size = Vector2(DUGME_GENISLIK, 40.0)
	_crt_kaydirici.value_changed.connect(_crt_degisti)
	_ayar_kutusu.add_child(_crt_kaydirici)

	_ayar_kutusu.add_child(_bosluk(10.0))

	# FAZ 6: bütün ayarları başlangıç değerine döndür.
	var sifirla := _dugme("AYARLARI SIFIRLA", false)
	sifirla.pressed.connect(_sifirla_bas)
	_ayar_kutusu.add_child(sifirla)

	var geri := _dugme("GERİ", false)
	geri.pressed.connect(_panel_goster.bind("ana"))
	_ayar_kutusu.add_child(geri)


# ============================================================
# YARDIMCI ÇİZİM
# ============================================================
func _yazi(metin: String, boyut: int, renk: Color) -> Label:
	var etiket := Label.new()
	etiket.text = metin
	etiket.add_theme_font_override("font", FONT)
	etiket.add_theme_font_size_override("font_size", boyut)
	etiket.add_theme_color_override("font_color", renk)
	etiket.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	etiket.add_theme_constant_override("shadow_offset_x", 2)
	etiket.add_theme_constant_override("shadow_offset_y", 2)
	return etiket


func _doku_stil(doku_yolu: String, ton: Color, _kenar: Color) -> StyleBoxTexture:
	var stil := StyleBoxTexture.new()
	stil.texture = load(doku_yolu)
	stil.modulate_color = ton
	# Yazı kenardan boşluk alır.
	stil.content_margin_left = 22.0
	stil.content_margin_right = 22.0
	stil.content_margin_top = 12.0
	stil.content_margin_bottom = 12.0
	return stil


func _dugme(metin: String, ahsap: bool) -> Button:
	var dugme := Button.new()
	dugme.text = metin
	dugme.custom_minimum_size = Vector2(DUGME_GENISLIK, DUGME_YUKSEKLIK)
	dugme.add_theme_font_override("font", FONT)
	dugme.add_theme_font_size_override("font_size", 30)
	dugme.add_theme_color_override("font_color", RENK_YAZI_DUGME)
	dugme.add_theme_color_override("font_hover_color", Color.WHITE)
	dugme.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.7))
	dugme.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.58))
	dugme.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	dugme.add_theme_constant_override("shadow_offset_x", 2)
	dugme.add_theme_constant_override("shadow_offset_y", 2)

	# Taş ya da ahşap doku; ton koyu, yazı okunur.
	var doku := AHSAP_DOKU if ahsap else TAS_DOKU
	var normal_ton := Color(0.55, 0.45, 0.34) if ahsap else Color(0.5, 0.52, 0.58)
	var kenar := Color(0.75, 0.62, 0.32) if ahsap else RENK_CIZGI
	dugme.add_theme_stylebox_override("normal", _doku_stil(doku, normal_ton, kenar))
	dugme.add_theme_stylebox_override("hover",
		_doku_stil(doku, normal_ton.lightened(0.18), RENK_ALTIN))
	dugme.add_theme_stylebox_override("pressed",
		_doku_stil(doku, normal_ton.darkened(0.2), RENK_ALTIN))
	dugme.add_theme_stylebox_override("disabled",
		_doku_stil(doku, Color(0.25, 0.25, 0.27), Color(0.35, 0.35, 0.4)))
	dugme.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return dugme


func _secim(adlar: Array, secili: int) -> OptionButton:
	var secim := OptionButton.new()
	secim.custom_minimum_size = Vector2(DUGME_GENISLIK, 58.0)
	secim.add_theme_font_override("font", FONT)
	secim.add_theme_font_size_override("font_size", 24)
	for ad in adlar:
		secim.add_item(str(ad))
	secim.selected = clampi(secili, 0, adlar.size() - 1)
	return secim


func _bosluk(yukseklik: float) -> Control:
	var bos := Control.new()
	bos.custom_minimum_size = Vector2(0.0, yukseklik)
	return bos


# --- FAZ 6: ince ayırıcı çizgi ---
func _cizgi() -> Control:
	var cizgi := ColorRect.new()
	cizgi.color = Color(0.62, 0.5, 0.25, 0.45)
	cizgi.custom_minimum_size = Vector2(DUGME_GENISLIK, 2.0)
	cizgi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cizgi


# --- FAZ E: hazır onay kutusu ---
func _onay_kutusu(metin: String, acik: bool) -> CheckButton:
	var dugme := CheckButton.new()
	dugme.text = metin
	dugme.add_theme_font_override("font", FONT)
	dugme.add_theme_font_size_override("font_size", YAZI_BOYUT)
	dugme.add_theme_color_override("font_color", RENK_YAZI)
	dugme.custom_minimum_size = Vector2(DUGME_GENISLIK, 56.0)
	dugme.button_pressed = acik
	return dugme


# --- FAZ 6: hazır ayarlı kaydırıcı (slider) ---
func _kaydirici(en_az: float, en_cok: float, adim: float, deger: float) -> HSlider:
	var kaydirici := HSlider.new()
	kaydirici.min_value = en_az
	kaydirici.max_value = en_cok
	kaydirici.step = adim
	kaydirici.value = deger
	kaydirici.custom_minimum_size = Vector2(DUGME_GENISLIK, 40.0)
	return kaydirici


# ============================================================
# PANEL / DURUM
# ============================================================
func _panel_goster(ad: String) -> void:
	_acik_panel = ad
	for anahtar in _paneller:
		var dugum: Control = _paneller[anahtar]
		dugum.visible = (anahtar == ad)


# Menüyü aç. devam = true ise "DEVAM ET" düğmesi görünür.
func menuyu_ac(devam: bool) -> void:
	visible = true
	arka_plani_baslat()
	_devam_dugmesi.visible = devam
	_alt_baslik.text = "Duraklatıldı" if devam else "Kılıç ve kule macerası"
	_panel_goster("ana")


# --- Kayıt slotlarını güncelle ---
# mod: "hikaye" veya "sandbox"
# metinler: üç slotun yazısı, dolu: üç slot dolu mu, kaydedilebilir: oyun başladı mı?
func kayitlari_goster(mod: String, metinler: Array, dolu: Array,
		kaydedilebilir: bool) -> void:
	if not _slot_dugmeleri.has(mod):
		return
	for i in SLOT_SAYISI:
		if i < metinler.size():
			_slot_dugmeleri[mod][i].text = str(metinler[i])
		_slot_kaydet_dugmeleri[mod][i].disabled = not kaydedilebilir


# --- Kenardaki değer yazılarını güncelle ---
func _deger_yazilari() -> void:
	_kamera_deger.text = "Kamera hassasiyeti: %.2f" % _kamera_kaydirici.value
	_crt_deger.text = "CRT gücü: %.2f" % _crt_kaydirici.value
	_menzil_deger.text = "Kılıç hareket alanı: %.2f" % _menzil_kaydirici.value
	_agirlik_deger.text = "Kılıç ağırlığı: %.2f" % _agirlik_kaydirici.value
	_saydamlik_deger.text = "Arayüz saydamlığı: %.2f" % _saydamlik_kaydirici.value
	_sarsinti_deger.text = "Ekran sarsıntısı: %.2f" % _sarsinti_kaydirici.value
	_piksel_deger.text = "Görüntü ölçeği: %%%.0f" % (_piksel_kaydirici.value * 100.0)
	_dither_deger.text = "Dithering: %.2f" % _dither_kaydirici.value
	_parlaklik_deger.text = "Parlaklık: %.2f" % _parlaklik_kaydirici.value
	_cim_deger.text = "Çim yoğunluğu: %.2f" % _cim_kaydirici.value


# --- Dışarıdan ayar yükleme (kayıtlı değerler) ---
# FAZ 6: tek bir sözlük ile yüklenir; yeni ayar eklemek kolay.
func ayarlari_yukle(ayarlar: Dictionary) -> void:
	_sessiz = true
	_kamera_kaydirici.value = float(ayarlar.get("kamera_hassasiyeti", 0.22))
	_crt_kaydirici.value = float(ayarlar.get("tarama_gucu", 0.22))
	_onayar_secim.selected = clampi(int(ayarlar.get("grafik_onayar", 1)), 0, 2)
	_golge_secim.selected = clampi(int(ayarlar.get("golge_kalitesi", 2)), 0, 3)
	_msaa_secim.selected = clampi(int(ayarlar.get("msaa", 1)), 0, 2)
	_retro_dugmesi.button_pressed = bool(ayarlar.get("retro", false))
	# FAZ E
	_ps1_dugmesi.button_pressed = bool(ayarlar.get("ps1_acik", true))
	_piksel_kaydirici.value = float(ayarlar.get("piksel_olcegi", 0.75))
	_dither_kaydirici.value = float(ayarlar.get("dither", 0.5))
	_kopse_dugmesi.button_pressed = bool(ayarlar.get("kopse", false))
	_afin_dugmesi.button_pressed = bool(ayarlar.get("afin", false))
	_parlaklik_kaydirici.value = float(ayarlar.get("parlaklik", 1.0))
	_cim_kaydirici.value = float(ayarlar.get("cim_yogunlugu", 1.0))
	var fps_sira := FPS_DEGERLERI.find(int(ayarlar.get("fps_siniri", 60)))
	_fps_secim.selected = fps_sira if fps_sira >= 0 else 1
	_fps_gosterge_dugmesi.button_pressed = bool(ayarlar.get("fps_gosterge", false))
	_pil_dugmesi.button_pressed = bool(ayarlar.get("pil_tasarrufu", false))
	_cihaz_deger.text = str(ayarlar.get("cihaz_metni", "Cihaz bilgisi okunuyor..."))
	_kilic_secim.selected = clampi(int(ayarlar.get("kilic_kontrol", 0)), 0, 4)
	_kilic_aciklama.text = str(KILIC_KONTROL_ACIKLAMA[_kilic_secim.selected])
	_menzil_kaydirici.value = float(ayarlar.get("kilic_menzil", 1.0))
	_agirlik_kaydirici.value = float(ayarlar.get("kilic_agirlik", 0.0))
	_saydamlik_kaydirici.value = float(ayarlar.get("arayuz_saydamligi", 1.0))
	_sarsinti_kaydirici.value = float(ayarlar.get("sarsinti", 1.0))
	_cinsiyet_secim.selected = clampi(int(ayarlar.get("cinsiyet", 0)), 0, 1)
	_niyet_secim.selected = clampi(int(ayarlar.get("niyet_analizci", 0)), 0, 2)
	_niyet_aciklama.text = str(NIYET_ACIKLAMA[_niyet_secim.selected])
	_sessiz = false
	_deger_yazilari()


# ============================================================
# OLAYLAR
# ============================================================
func _kamera_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("kamera_hassasiyeti", yeni_deger)


func _crt_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("tarama_gucu", yeni_deger)


func _onayar_degisti(sira: int) -> void:
	if _sessiz:
		return
	ayar_degisti.emit("grafik_onayar", float(sira))
	var degerler: Array = ON_AYAR_DEGERLERI[sira]
	_golge_secim.selected = int(degerler[0])
	_msaa_secim.selected = int(degerler[1])
	ayar_degisti.emit("golge_kalitesi", float(degerler[0]))
	ayar_degisti.emit("msaa", float(degerler[1]))


func _golge_degisti(sira: int) -> void:
	if not _sessiz:
		ayar_degisti.emit("golge_kalitesi", float(sira))


func _msaa_degisti(sira: int) -> void:
	if not _sessiz:
		ayar_degisti.emit("msaa", float(sira))


func _olcek_degisti(sira: int) -> void:
	if not _sessiz:
		ayar_degisti.emit("cozunurluk_olcegi", float(OLCEK_DEGERLERI[sira]))


func _retro_degisti(acik: bool) -> void:
	if not _sessiz:
		ayar_degisti.emit("retro", 1.0 if acik else 0.0)


# --- FAZ E: PS1 ve performans olayları ---
func _ps1_degisti(acik: bool) -> void:
	if not _sessiz:
		ayar_degisti.emit("ps1_acik", 1.0 if acik else 0.0)


func _piksel_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("piksel_olcegi", yeni_deger)


func _dither_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("dither", yeni_deger)


func _kopse_degisti(acik: bool) -> void:
	if not _sessiz:
		ayar_degisti.emit("kopse", 1.0 if acik else 0.0)


func _afin_degisti(acik: bool) -> void:
	if not _sessiz:
		ayar_degisti.emit("afin", 1.0 if acik else 0.0)


func _parlaklik_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("parlaklik", yeni_deger)


func _cim_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("cim_yogunlugu", yeni_deger)


func _fps_degisti(sira: int) -> void:
	if not _sessiz:
		ayar_degisti.emit("fps_siniri", float(FPS_DEGERLERI[clampi(sira, 0, 3)]))


func _fps_gosterge_degisti(acik: bool) -> void:
	if not _sessiz:
		ayar_degisti.emit("fps_gosterge", 1.0 if acik else 0.0)


# --- FAZ M: pil tasarrufu ---
func _pil_degisti(acik: bool) -> void:
	if not _sessiz:
		ayar_degisti.emit("pil_tasarrufu", 1.0 if acik else 0.0)


# --- Dışarıdan (oyun kodundan) pil tasarrufu kutusunu güncelle ---
func pil_tasarrufu_ayarla(acik: bool) -> void:
	_sessiz = true
	_pil_dugmesi.button_pressed = acik
	_sessiz = false


# --- FAZ 6: kılıç kontrolü ---
func _kilic_kontrol_degisti(sira: int) -> void:
	_kilic_aciklama.text = str(KILIC_KONTROL_ACIKLAMA[sira])
	if not _sessiz:
		ayar_degisti.emit("kilic_kontrol", float(sira))


func _menzil_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("kilic_menzil", yeni_deger)


func _agirlik_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("kilic_agirlik", yeni_deger)


func _saydamlik_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("arayuz_saydamligi", yeni_deger)


func _sarsinti_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("sarsinti", yeni_deger)


func _cinsiyet_degisti(sira: int) -> void:
	if not _sessiz:
		ayar_degisti.emit("cinsiyet", float(sira))


# --- FAZ D3: niyet analizcisi ---
func _niyet_degisti(sira: int) -> void:
	_niyet_aciklama.text = str(NIYET_ACIKLAMA[clampi(sira, 0, 2)])
	if not _sessiz:
		ayar_degisti.emit("niyet_analizci", float(sira))


# --- FAZ 6: bütün ayarları varsayılana döndür ---
func _sifirla_bas() -> void:
	var varsayilan := {
		"kamera_hassasiyeti": 0.22, "tarama_gucu": 0.22,
		"grafik_onayar": 1.0, "golge_kalitesi": 2.0, "msaa": 1.0,
		"cozunurluk_olcegi": 0.8, "retro": 0.0, "kilic_kontrol": 0.0,
		"kilic_menzil": 1.0, "kilic_agirlik": 0.0,
		"arayuz_saydamligi": 1.0, "sarsinti": 1.0, "cinsiyet": 0.0,
		"niyet_analizci": 0.0,
		"ps1_acik": 1.0, "piksel_olcegi": 0.75, "dither": 0.5,
		"kopse": 0.0, "afin": 0.0, "parlaklik": 1.0,
		"cim_yogunlugu": 1.0, "fps_siniri": 60.0, "fps_gosterge": 0.0,
		"pil_tasarrufu": 0.0,
	}
	ayarlari_yukle(varsayilan)
	_sessiz = true
	for anahtar in varsayilan:
		ayar_degisti.emit(str(anahtar), float(varsayilan[anahtar]))
	_sessiz = false


func _slot_bas(mod: String, slot: int) -> void:
	oyun_istendi.emit(mod, slot)


func _kaydet_bas(mod: String, slot: int) -> void:
	kaydet_istendi.emit(mod, slot)


func _devam_bas() -> void:
	devam_istendi.emit()


func _cikis_bas() -> void:
	cikis_istendi.emit()
