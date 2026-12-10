extends Control
# ============================================================
# 6. ADIM: Ana menü ve ayarlar.
# Oyun açılınca bu menü gelir. Oyun bu sırada durur.
#   - BAŞLA  : menüyü kapatır, oyun başlar (oyun başladıysa DEVAM)
#   - KAYITLAR: 3 kayıt slotu; KAYDET ve YÜKLE düğmeleri
#   - AYARLAR: ayar panelini açar
#   - GERİ   : açık paneli kapatır
# Ayarlar (FAZ 4):
#   - Grafik ön ayarı: Düşük / Orta / Yüksek
#   - Gölge kalitesi, MSAA, çözünürlük ölçeği (ayrı ayrı)
#   - PS1 retro görünümü (varsayılan kapalı)
#   - Kamera hassasiyeti, CRT gücü
# Menü tamamen kodla kurulur. Resim dosyası gerekmez.
# ============================================================

# Menü, ana sahneye iki bilgi yollar:
signal basla_basildi                                  # BAŞLA düğmesine basıldı
signal ayar_degisti(anahtar: String, deger: float)    # Bir ayar değişti
signal kaydet_istendi(slot: int)                      # KAYDET düğmesi (0,1,2)
signal yukle_istendi(slot: int)                       # YÜKLE düğmesi (0,1,2)

const SLOT_SAYISI := 3                                 # Kayıt slotu sayısı

# --- Renkler ---
const RENK_ALTIN := Color(0.95, 0.8, 0.35)      # başlık ve düğme yazısı
const RENK_YAZI := Color(0.88, 0.88, 0.92)      # normal yazı
const RENK_SOLUK := Color(0.6, 0.62, 0.68)      # soluk yazı
const RENK_ARKA := Color(0.05, 0.06, 0.09, 0.98)  # menü arka planı
const RENK_DUGME := Color(0.12, 0.14, 0.2, 1.0)   # düğme yüzeyi

# --- Ölçüler ---
const DUGME_BOYUT := Vector2(440.0, 92.0)
const BASLIK_BOYUT := 72
const YAZI_BOYUT := 26

# --- FAZ 4: grafik seçenekleri ---
# Ön ayar seçilince gölge, MSAA ve ölçek de bu değerlere çekilir.
const ON_AYAR_ADLARI := ["Düşük", "Orta", "Yüksek"]
# [gölge kalitesi, msaa, çözünürlük ölçeği]
const ON_AYAR_DEGERLERI := [[1, 0, 0.6], [2, 1, 0.8], [3, 2, 1.0]]
const GOLGE_ADLARI := ["Kapalı", "Düşük", "Orta", "Yüksek"]
const MSAA_ADLARI := ["Kapalı", "2×", "4×"]
const OLCEK_DEGERLERI := [0.5, 0.6, 0.75, 1.0]
const OLCEK_ADLARI := ["%50", "%60", "%75", "%100"]

# --- Düğüm referansları ---
var _ana_kutu: VBoxContainer     # BAŞLA / AYARLAR düğmeleri
var _ayar_kutusu: VBoxContainer  # ayar kaydırıcıları
var _kamera_kaydirici: HSlider
var _crt_kaydirici: HSlider
var _onayar_secim: OptionButton
var _golge_secim: OptionButton
var _msaa_secim: OptionButton
var _olcek_secim: OptionButton
var _retro_dugmesi: CheckButton
var _basla_dugmesi: Button
var _kayit_kutusu: VBoxContainer
var _slot_yazilari: Array[Label] = []              # Her slotun durum yazısı
var _slot_kaydet_dugmeleri: Array[Button] = []     # Her slotun KAYDET düğmesi
var _slot_yukle_dugmeleri: Array[Button] = []      # Her slotun YÜKLE düğmesi
var _kamera_deger: Label
var _crt_deger: Label
var _sessiz := false             # true iken kaydırıcı değişimi sinyal yollamaz


func _ready() -> void:
	# Menü ekranın tamamını kaplar. Altındaki düğmelere dokunma geçmez.
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 1) Koyu arka plan
	var arka := ColorRect.new()
	arka.color = RENK_ARKA
	arka.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(arka)
	arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 2) Ekranın ortasına yerleşen kutu
	var orta := CenterContainer.new()
	add_child(orta)
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var sutun := VBoxContainer.new()
	sutun.alignment = BoxContainer.ALIGNMENT_CENTER
	sutun.add_theme_constant_override("separation", 16)
	orta.add_child(sutun)

	# 3) Ana kutu: başlık + düğmeler
	_ana_kutu = VBoxContainer.new()
	_ana_kutu.add_theme_constant_override("separation", 18)
	sutun.add_child(_ana_kutu)

	var baslik := _yazi("ŞÖVALYE", BASLIK_BOYUT, RENK_ALTIN)
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ana_kutu.add_child(baslik)

	var altyazi := _yazi("Kılıç ve kule macerası", YAZI_BOYUT, RENK_SOLUK)
	altyazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ana_kutu.add_child(altyazi)

	_ana_kutu.add_child(_bosluk(24.0))

	_basla_dugmesi = _dugme("BAŞLA")
	_basla_dugmesi.pressed.connect(_basla_bas)
	_ana_kutu.add_child(_basla_dugmesi)

	var kayit_dugmesi := _dugme("KAYITLAR")
	kayit_dugmesi.pressed.connect(_kayitlari_ac)
	_ana_kutu.add_child(kayit_dugmesi)

	var ayarlar_dugmesi := _dugme("AYARLAR")
	ayarlar_dugmesi.pressed.connect(_ayarlari_ac)
	_ana_kutu.add_child(ayarlar_dugmesi)

	# 4) Ayar kutusu: ilk açılışta gizli
	_ayar_kutusu = VBoxContainer.new()
	_ayar_kutusu.add_theme_constant_override("separation", 12)
	_ayar_kutusu.visible = false
	sutun.add_child(_ayar_kutusu)

	var ayar_baslik := _yazi("AYARLAR", 44, RENK_ALTIN)
	ayar_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayar_kutusu.add_child(ayar_baslik)

	# 4a) FAZ 4: grafik ön ayarı
	_ayar_kutusu.add_child(_yazi("Grafik ön ayarı", YAZI_BOYUT, RENK_YAZI))
	_onayar_secim = _secim(ON_AYAR_ADLARI, 1)
	_onayar_secim.item_selected.connect(_onayar_degisti)
	_ayar_kutusu.add_child(_onayar_secim)

	# 4b) Gölge kalitesi
	_ayar_kutusu.add_child(_yazi("Gölge kalitesi", YAZI_BOYUT, RENK_YAZI))
	_golge_secim = _secim(GOLGE_ADLARI, 2)
	_golge_secim.item_selected.connect(_golge_degisti)
	_ayar_kutusu.add_child(_golge_secim)

	# 4c) MSAA
	_ayar_kutusu.add_child(_yazi("Kenar yumuşatma (MSAA)", YAZI_BOYUT, RENK_YAZI))
	_msaa_secim = _secim(MSAA_ADLARI, 1)
	_msaa_secim.item_selected.connect(_msaa_degisti)
	_ayar_kutusu.add_child(_msaa_secim)

	# 4d) Çözünürlük ölçeği
	_ayar_kutusu.add_child(_yazi("Çözünürlük ölçeği", YAZI_BOYUT, RENK_YAZI))
	_olcek_secim = _secim(OLCEK_ADLARI, 2)
	_olcek_secim.item_selected.connect(_olcek_degisti)
	_ayar_kutusu.add_child(_olcek_secim)

	# 4e) PS1 retro görünümü (varsayılan kapalı)
	_retro_dugmesi = CheckButton.new()
	_retro_dugmesi.text = "PS1 retro görünümü"
	_retro_dugmesi.add_theme_font_size_override("font_size", YAZI_BOYUT)
	_retro_dugmesi.add_theme_color_override("font_color", RENK_YAZI)
	_retro_dugmesi.custom_minimum_size = Vector2(440.0, 56.0)
	_retro_dugmesi.button_pressed = false
	_retro_dugmesi.toggled.connect(_retro_degisti)
	_ayar_kutusu.add_child(_retro_dugmesi)

	# 4f) Kamera hassasiyeti
	_kamera_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_kamera_deger)
	_kamera_kaydirici = HSlider.new()
	_kamera_kaydirici.min_value = 0.05
	_kamera_kaydirici.max_value = 0.60
	_kamera_kaydirici.step = 0.01
	_kamera_kaydirici.value = 0.22
	_kamera_kaydirici.custom_minimum_size = Vector2(440.0, 40.0)
	_kamera_kaydirici.value_changed.connect(_kamera_degisti)
	_ayar_kutusu.add_child(_kamera_kaydirici)

	# 4g) CRT gücü (yalnızca retro açıkken görünür etkisi var)
	_crt_deger = _yazi("", YAZI_BOYUT, RENK_YAZI)
	_ayar_kutusu.add_child(_crt_deger)
	_crt_kaydirici = HSlider.new()
	_crt_kaydirici.min_value = 0.0
	_crt_kaydirici.max_value = 0.8
	_crt_kaydirici.step = 0.02
	_crt_kaydirici.value = 0.22
	_crt_kaydirici.custom_minimum_size = Vector2(440.0, 40.0)
	_crt_kaydirici.value_changed.connect(_crt_degisti)
	_ayar_kutusu.add_child(_crt_kaydirici)

	_ayar_kutusu.add_child(_bosluk(12.0))

	var geri_dugmesi := _dugme("GERİ")
	geri_dugmesi.pressed.connect(_ayarlari_kapat)
	_ayar_kutusu.add_child(geri_dugmesi)

	# 5) Kayıt kutusu: 3 slot. Her slotta bir durum yazısı ve iki düğme.
	_kayit_kutusu = VBoxContainer.new()
	_kayit_kutusu.add_theme_constant_override("separation", 8)
	_kayit_kutusu.visible = false
	sutun.add_child(_kayit_kutusu)

	var kayit_baslik := _yazi("KAYITLAR", 44, RENK_ALTIN)
	kayit_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kayit_kutusu.add_child(kayit_baslik)

	for i in SLOT_SAYISI:
		var etiket := _yazi("Slot %d: boş" % (i + 1), YAZI_BOYUT, RENK_YAZI)
		_kayit_kutusu.add_child(etiket)
		_slot_yazilari.append(etiket)

		var dugme_satiri := HBoxContainer.new()
		dugme_satiri.add_theme_constant_override("separation", 12)
		_kayit_kutusu.add_child(dugme_satiri)

		var kaydet_dugmesi := _kucuk_dugme("KAYDET")
		kaydet_dugmesi.pressed.connect(_kaydet_bas.bind(i))
		dugme_satiri.add_child(kaydet_dugmesi)
		_slot_kaydet_dugmeleri.append(kaydet_dugmesi)

		var yukle_dugmesi := _kucuk_dugme("YÜKLE")
		yukle_dugmesi.pressed.connect(_yukle_bas.bind(i))
		dugme_satiri.add_child(yukle_dugmesi)
		_slot_yukle_dugmeleri.append(yukle_dugmesi)

	_kayit_kutusu.add_child(_bosluk(10.0))

	var kayit_geri := _dugme("GERİ")
	kayit_geri.pressed.connect(_kayitlari_kapat)
	_kayit_kutusu.add_child(kayit_geri)

	_deger_yazilari()


# --- Kısa yardımcılar: yazı, düğme, boşluk ---
func _yazi(metin: String, boyut: int, renk: Color) -> Label:
	var etiket := Label.new()
	etiket.text = metin
	etiket.add_theme_font_size_override("font_size", boyut)
	etiket.add_theme_color_override("font_color", renk)
	return etiket


func _dugme(metin: String) -> Button:
	var dugme := Button.new()
	dugme.text = metin
	dugme.custom_minimum_size = DUGME_BOYUT
	dugme.add_theme_font_size_override("font_size", 34)
	dugme.add_theme_color_override("font_color", RENK_ALTIN)
	dugme.add_theme_color_override("font_hover_color", Color.WHITE)
	dugme.add_theme_color_override("font_pressed_color", Color.WHITE)

	# Düğmeye koyu, sade bir yüzey ver.
	var stil := StyleBoxFlat.new()
	stil.bg_color = RENK_DUGME
	stil.border_color = RENK_ALTIN
	stil.set_border_width_all(2)
	stil.set_corner_radius_all(10)
	dugme.add_theme_stylebox_override("normal", stil)
	dugme.add_theme_stylebox_override("hover", stil)
	dugme.add_theme_stylebox_override("pressed", stil)
	dugme.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return dugme


# --- FAZ 4: seçenek listesi (OptionButton) ---
func _secim(adlar: Array, secili: int) -> OptionButton:
	var secim := OptionButton.new()
	secim.custom_minimum_size = Vector2(440.0, 58.0)
	secim.add_theme_font_size_override("font_size", 24)
	for ad in adlar:
		secim.add_item(str(ad))
	secim.selected = clampi(secili, 0, adlar.size() - 1)
	return secim


func _kucuk_dugme(metin: String) -> Button:
	var dugme := _dugme(metin)
	dugme.custom_minimum_size = Vector2(210.0, 66.0)
	dugme.add_theme_font_size_override("font_size", 26)
	return dugme


func _bosluk(yukseklik: float) -> Control:
	var bos := Control.new()
	bos.custom_minimum_size = Vector2(0.0, yukseklik)
	return bos


# --- Kenardaki değer yazılarını güncelle ---
func _deger_yazilari() -> void:
	_kamera_deger.text = "Kamera hassasiyeti: %.2f" % _kamera_kaydirici.value
	_crt_deger.text = "CRT gücü: %.2f" % _crt_kaydirici.value


# --- Dışarıdan ayar yükleme (kayıtlı değerler) ---
func ayarlari_yukle(kamera: float, crt: float, onayar: int, golge: int,
		msaa: int, olcek: float, retro: bool) -> void:
	_sessiz = true   # yükleme sırasında sinyal yollama
	_kamera_kaydirici.value = kamera
	_crt_kaydirici.value = crt
	_onayar_secim.selected = clampi(onayar, 0, 2)
	_golge_secim.selected = clampi(golge, 0, 3)
	_msaa_secim.selected = clampi(msaa, 0, 2)
	var sira := 0
	for i in OLCEK_DEGERLERI.size():
		if is_equal_approx(OLCEK_DEGERLERI[i], olcek):
			sira = i
	_olcek_secim.selected = sira
	_retro_dugmesi.button_pressed = retro
	_sessiz = false
	_deger_yazilari()


# --- Kaydırıcı / seçim olayları ---
func _kamera_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("kamera_hassasiyeti", yeni_deger)


func _crt_degisti(yeni_deger: float) -> void:
	_deger_yazilari()
	if not _sessiz:
		ayar_degisti.emit("tarama_gucu", yeni_deger)


# --- FAZ 4: ön ayar değişti. Gölge, MSAA ve ölçeği de ayarla. ---
func _onayar_degisti(sira: int) -> void:
	if _sessiz:
		return
	ayar_degisti.emit("grafik_onayar", float(sira))
	var degerler: Array = ON_AYAR_DEGERLERI[sira]
	# Menüdeki diğer seçimleri de güncelle.
	_golge_secim.selected = int(degerler[0])
	_msaa_secim.selected = int(degerler[1])
	var sira_olcek := OLCEK_DEGERLERI.find(degerler[2])
	_olcek_secim.selected = sira_olcek if sira_olcek >= 0 else 0
	ayar_degisti.emit("golge_kalitesi", float(degerler[0]))
	ayar_degisti.emit("msaa", float(degerler[1]))
	ayar_degisti.emit("cozunurluk_olcegi", float(degerler[2]))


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


# --- Menüyü tekrar aç (duraklat düğmesinden) ---
# devam = true ise oyun zaten başlamıştır, düğme "DEVAM" yazar.
func menuyu_ac(devam: bool) -> void:
	visible = true
	_ayar_kutusu.visible = false
	_kayit_kutusu.visible = false
	_ana_kutu.visible = true
	_basla_dugmesi.text = "DEVAM" if devam else "BAŞLA"


# --- Kayıt slotlarını güncelle ---
# metinler: her slot için gösterilecek yazı (3 tane)
# dolu    : her slotta kayıt var mı (3 tane)
# kaydedilebilir: oyun başladı mı? Başlamadıysa KAYDET kapalı.
func kayitlari_goster(metinler: Array, dolu: Array, kaydedilebilir: bool) -> void:
	for i in _slot_yazilari.size():
		if i < metinler.size():
			_slot_yazilari[i].text = str(metinler[i])
		if i < dolu.size():
			_slot_yukle_dugmeleri[i].disabled = not bool(dolu[i])
		_slot_kaydet_dugmeleri[i].disabled = not kaydedilebilir


# --- Düğme olayları ---
func _basla_bas() -> void:
	visible = false
	basla_basildi.emit()


func _ayarlari_ac() -> void:
	_ana_kutu.visible = false
	_ayar_kutusu.visible = true


func _ayarlari_kapat() -> void:
	_ayar_kutusu.visible = false
	_ana_kutu.visible = true


func _kayitlari_ac() -> void:
	_ana_kutu.visible = false
	_kayit_kutusu.visible = true


func _kayitlari_kapat() -> void:
	_kayit_kutusu.visible = false
	_ana_kutu.visible = true


func _kaydet_bas(slot: int) -> void:
	kaydet_istendi.emit(slot)


func _yukle_bas(slot: int) -> void:
	yukle_istendi.emit(slot)
