extends SceneTree
# ============================================================
# FAZ OPT OLCUM: KARE SURESI NEREYE GIDIYOR?
#
# Bu makinede ekran ve GPU yok; basksiz (headless) Godot
# "dummy" renderer kullanir. Bu yuzden cizim suresi olculemez.
# Olculen sey scripts (GDScript) maliyetidir: her karede calisan
# fonksiyonlar tek tek zamanlanir.
#
# Yontem: sahneyi kur, isinma turu yap, her fonksiyonu 300 kez
# cagir ve Time.get_ticks_usec ile gecen sureyi topla.
# ============================================================

const TUR := 300
const KARE := 1.0 / 60.0
const DUNYA_DILIMI := preload("res://scripts/dunya/dunya_dilimi.gd")

var olcumler := {}         # ad -> [toplam_usec, cagri_sayisi]
var sahne = null


func _initialize() -> void:
	call_deferred("_calis")


# Her olcum 3 kez yapilir; gurultuyu atip en iyi (en hizli) turu aliriz.
const TEKRAR := 3


func _olc(ad: String, cagri: Callable) -> void:
	var en_iyi := -1
	for tekrar in TEKRAR:
		for i in 5:
			cagri.call()
		var bas := Time.get_ticks_usec()
		for i in TUR:
			cagri.call()
		var sure := Time.get_ticks_usec() - bas
		if en_iyi < 0 or sure < en_iyi:
			en_iyi = sure
	var kayit = olcumler.get(ad, [0, 0])
	kayit[0] += en_iyi
	kayit[1] += TUR
	olcumler[ad] = kayit


var koylu_calisan := 0
var koylu_tam := 0          # bu karede tam calisan koylu sayisi
var koylu_mesafeler: Array = []   # fizik calisan koylu uzakliklari
var koylu_merkez := Vector3.ZERO  # koylu olcumunun sabit merkezi
var ornek_koylu = null
var ornek_dusman = null


func _koylu_physics() -> void:
	koylu_calisan = 0
	koylu_tam = 0
	koylu_mesafeler.clear()
	for k in sahne.koyluler:
		if k != null and is_instance_valid(k) and k.is_physics_processing():
			var d: Vector3 = k.global_position - koylu_merkez
			d.y = 0.0
			koylu_mesafeler.append(d.length())
			# Eski surumde _seyrek_calisma yok; 0 sayilir.
			var once = k.get("_seyrek_calisma")
			k._physics_process(KARE)
			var simdi = k.get("_seyrek_calisma")
			if once == null:
				once = 0
			if simdi == null:
				simdi = 0
			koylu_tam += int(simdi) - int(once)
			koylu_calisan += 1


func _dusman_physics() -> void:
	for d in sahne.dusmanlar:
		if d != null and is_instance_valid(d):
			d.call("_physics_process", KARE)


func _oyuncu_physics() -> void:
	sahne.oyuncu.call("_physics_process", KARE)


func _calis() -> void:
	await process_frame
	sahne = load("res://scenes/main.tscn").instantiate()
	root.add_child(sahne)
	paused = false
	for i in 10:
		await process_frame
	sahne.gun_dongusu.call("prolog_bitir")

	print("ORNEK: koylu ", sahne.koyluler.size(), " | dusman ",
		sahne.dusmanlar.size(), " | cim chunk ", CimAlani.chunk_sayisi())

	# 1) Butun kare scripti (main._process).
	_olc("main._process (tum kare)", func(): sahne.call("_process", KARE))
	# 2) Parcalar.
	_olc("gun_dongusu.guncelle", func(): sahne.gun_dongusu.call("guncelle", KARE))
	_olc("_yagmur_guncelle", func(): sahne.call("_yagmur_guncelle"))
	_olc("_muhtar_kontrol", func(): sahne.call("_muhtar_kontrol"))
	_olc("DUNYA_DILIMI.guncelle",
		func(): DUNYA_DILIMI.guncelle(sahne.oyuncu.global_position))
	_olc("_koyluleri_seyrelt", func(): sahne.call("_koyluleri_seyrelt", KARE))
	_olc("_saat_guncelle", func(): sahne.call("_saat_guncelle", KARE))
	_olc("_konus_dugmesi_guncelle", func(): sahne.call("_konus_dugmesi_guncelle"))
	_olc("_is_yerleri_guncelle", func(): sahne.call("_is_yerleri_guncelle"))
	_olc("CimAlani.guncelle", func(): CimAlani.guncelle(
		sahne.oyuncu.global_position, sahne.oyuncu.velocity))
	_olc("_fps_guncelle", func(): sahne.call("_fps_guncelle", KARE))
	# 3) Bir koylunun ic dagilimi.
	ornek_koylu = null
	for k in sahne.koyluler:
		if k != null and is_instance_valid(k) and k.is_physics_processing():
			ornek_koylu = k
			break
	if ornek_koylu != null:
		# Ornek koyluyu sabit yakin noktaya koy: olcum tekrarlanabilir olsun.
		ornek_koylu.global_position = sahne.oyuncu.global_position \
			+ Vector3(0.0, 0.0, 4.0)
		_olc("koylu 1: tam _physics_process",
			func(): ornek_koylu.call("_physics_process", KARE))
		_olc("koylu 1: _animasyon",
			func(): ornek_koylu.call("_animasyon", KARE))
		_olc("koylu 1: _bas_takip",
			func(): ornek_koylu.call("_bas_takip", KARE, 0.1))
		_olc("koylu 1: _program_guncelle",
			func(): ornek_koylu.call("_program_guncelle"))
		_olc("koylu 1: move_and_slide",
			func(): ornek_koylu.call("move_and_slide"))
		# Ayni koylu uzakta: 3 karede 1 tam calisir. Cagri basina ortalama.
		ornek_koylu.global_position = sahne.oyuncu.global_position \
			+ Vector3(0.0, 0.0, 40.0)
		if "_seyrek" in ornek_koylu:
			ornek_koylu.set("_seyrek", 0)
		_olc("koylu 1: uzak _physics_process (ort.)",
			func(): ornek_koylu.call("_physics_process", KARE))
	# 3b) Bir dusmanin ic dagilimi.
	ornek_dusman = null
	for d in sahne.dusmanlar:
		if d != null and is_instance_valid(d):
			ornek_dusman = d
			break
	if ornek_dusman != null:
		_olc("dusman 1: tam _physics_process",
			func(): ornek_dusman.call("_physics_process", KARE))
		_olc("dusman 1: _durum_guncelle",
			func(): ornek_dusman.call("_durum_guncelle", KARE))
		_olc("dusman 1: _animasyon_guncelle",
			func(): ornek_dusman.call("_animasyon_guncelle", KARE))
		_olc("dusman 1: _silah_guncelle",
			func(): ornek_dusman.call("_silah_guncelle", KARE))
		_olc("dusman 1: _sag_kol_ik",
			func(): ornek_dusman.call("_sag_kol_ik"))
		_olc("dusman 1: _bar_yonlendir",
			func(): ornek_dusman.call("_bar_yonlendir"))
		_olc("dusman 1: move_and_slide",
			func(): ornek_dusman.call("move_and_slide"))
		_olc("dusman 1: _guvenli_bolgede",
			func(): ornek_dusman.call("_guvenli_bolgede"))
		_olc("dusman 1: _saldiri_izni",
			func(): ornek_dusman.call("_saldiri_izni"))

	# 4) Fizik taraflari.
	# Koylu olcumunu tekrarlanabilir yap: fizigi calisan koyluleri
	# merkezden 5, 8.5, 12 ... 50 m uzakliga koy ve yerlerinde dondur.
	# Boylece once ve sonra ayni dagilim olculur.
	var sira := 0
	koylu_merkez = sahne.oyuncu.global_position
	for k in sahne.koyluler:
		if k != null and is_instance_valid(k) and k.is_physics_processing():
			var f: Vector3 = k.global_position - koylu_merkez
			f.y = 0.0
			if f.length() < 0.1:
				f = Vector3(0.0, 0.0, 1.0)
			k.global_position = koylu_merkez \
				+ f.normalized() * (5.0 + 3.5 * sira)
			k.set("programli", false)
			k.set("_hedef_konum", k.global_position)
			k.set("_bekleme", 9999.0)
			sira += 1
	_olc("koylu._physics_process (hepsi)", _koylu_physics)
	_olc("dusman._physics_process (hepsi)", _dusman_physics)
	_olc("oyuncu._physics_process", _oyuncu_physics)

	var satirlar: Array = []
	for ad in olcumler:
		var kayit: Array = olcumler[ad]
		var us := float(kayit[0]) / float(kayit[1])
		satirlar.append({"ad": ad, "us": us})
	satirlar.sort_custom(func(a, b): return float(a["us"]) > float(b["us"]))
	print("%-34s %10s %8s" % ["OLCUM", "us/kare", "% 60 FPS"])
	for s in satirlar:
		print("%-34s %10.2f %7.1f%%" % [str(s["ad"]), float(s["us"]),
			float(s["us"]) / 16666.0 * 100.0])
	# Seyrek calisma orani: 60 karede kac koylu gercekten calisiyor?
	var tam_toplam := 0
	for i in 60:
		_koylu_physics()
		tam_toplam += koylu_tam
	print("Fizigi calisan koylu: ", koylu_calisan, " / ", sahne.koyluler.size())
	print("Tam calisan koylu / kare (ort.): %.2f" % (float(tam_toplam) / 60.0))
	if not koylu_mesafeler.is_empty():
		koylu_mesafeler.sort()
		print("Koylu uzakligi (m): en yakin %.1f | ortanca %.1f | en uzak %.1f" % [
			float(koylu_mesafeler[0]),
			float(koylu_mesafeler[koylu_mesafeler.size() / 2]),
			float(koylu_mesafeler[koylu_mesafeler.size() - 1])])
	print("NOT: cizim (GPU) olculemez; bu makinede renderer yok.")
	quit(0)
