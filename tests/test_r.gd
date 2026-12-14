extends SceneTree
# ============================================================
# FAZ M TESTI: MOBILE RENDERER GECISI
#
# Gercek telefon, Vulkan cizimi ve FPS burada yok (headless).
# Bu test kaynak ayarlari ve sayisal davranisi dogrular:
#   1) Android'de mobile, masaustunde gl_compatibility.
#   2) ETC2/ASTC doku sikistirma acik; 4.3'te opengl3 fallback
#      ayarinin olmadigi bilinir.
#   3) On ayar tablosu tutarli: MSAA, golge, cozunurluk, cim,
#      gorus ve FPS sirasiyla artar; dusuk on ayar 2-3 GB icin.
#   4) Mobile'da desteklenmeyen efektler kapali kalir.
#   5) Kamera near/far ve golge bias degerleri makul.
#   6) Cihaz bilgisi ve pil tasarrufu calisir.
#   7) FPS / cizim cagrisi gostergesi yazar.
# ============================================================

const CIHAZ_BILGISI := preload("res://scripts/grafik/cihaz_bilgisi.gd")

var hata := 0
var kontrol := 0


func _initialize() -> void:
	call_deferred("_calis")


func _kontrol(ad: String, kosul: bool) -> void:
	kontrol += 1
	if kosul:
		print("OK   ", ad)
	else:
		hata += 1
		print("HATA ", ad)


func _calis() -> void:
	await process_frame

	# 1) Proje ayarlari.
	_kontrol("Android/mobile renderer = mobile",
		str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile",
			"")) == "mobile")
	_kontrol("masaustu/editor = gl_compatibility",
		str(ProjectSettings.get_setting("rendering/renderer/rendering_method",
			"")) == "gl_compatibility")
	_kontrol("ETC2/ASTC doku sikistirma acik",
		bool(ProjectSettings.get_setting(
			"rendering/textures/vram_compression/import_etc2_astc", false)))
	var fallback_var := ProjectSettings.has_setting(
		"rendering/rendering_device/fallback_to_opengl3")
	print("     opengl3 fallback ayari 4.3'te var mi: ", fallback_var)
	_kontrol("opengl3 fallback ayari bu surumde yok (bilgi)",
		not fallback_var)

	# 2) On ayar tablosu.
	var p0 := GrafikAyarlari.on_ayar(0)
	var p1 := GrafikAyarlari.on_ayar(1)
	var p2 := GrafikAyarlari.on_ayar(2)
	print("     on ayar 0: ", p0)
	print("     on ayar 1: ", p1)
	print("     on ayar 2: ", p2)
	_kontrol("dusuk on ayar MSAA kapali", int(p0["msaa"]) == 0)
	_kontrol("dusuk on ayar cozunurluk <= 0.60",
		float(p0["cozunurluk"]) <= 0.601)
	_kontrol("dusuk on ayar golge mesafesi <= 35 m",
		float(p0["golge_mesafe"]) <= 35.0)
	_kontrol("dusuk on ayar cim mesafesi <= 25 m",
		float(p0["cim_mesafe"]) <= 25.0)
	_kontrol("dusuk on ayar gorus mesafesi <= 90 m",
		float(p0["gorus"]) <= 90.0)
	_kontrol("dusuk on ayar FPS <= 45", int(p0["fps"]) <= 45)
	_kontrol("MSAA on ayarla artar",
		int(p0["msaa"]) < int(p1["msaa"]) and int(p1["msaa"]) < int(p2["msaa"]))
	_kontrol("golge mesafesi on ayarla artar",
		float(p0["golge_mesafe"]) < float(p1["golge_mesafe"])
		and float(p1["golge_mesafe"]) < float(p2["golge_mesafe"]))
	_kontrol("cozunurluk on ayarla artar",
		float(p0["cozunurluk"]) < float(p1["cozunurluk"])
		and float(p1["cozunurluk"]) <= float(p2["cozunurluk"]))
	_kontrol("cim yogunlugu on ayarla artar",
		float(p0["cim"]) < float(p1["cim"])
		and float(p1["cim"]) <= float(p2["cim"]))
	_kontrol("cim mesafesi on ayarla artar",
		float(p0["cim_mesafe"]) < float(p1["cim_mesafe"])
		and float(p1["cim_mesafe"]) < float(p2["cim_mesafe"]))
	_kontrol("gorus mesafesi on ayarla artar",
		float(p0["gorus"]) < float(p1["gorus"])
		and float(p1["gorus"]) < float(p2["gorus"]))
	_kontrol("FPS siniri on ayarla artar",
		int(p0["fps"]) < int(p1["fps"]) and int(p1["fps"]) < int(p2["fps"]))

	# 3) Cihaz onerisi: 2-3 GB dusuk, 4 GB orta, 8 GB yuksek.
	_kontrol("2 GB RAM dusuk onerir", CIHAZ_BILGISI.onerilen_onayar(2048) == 0)
	_kontrol("3 GB RAM dusuk onerir", CIHAZ_BILGISI.onerilen_onayar(3072) == 0)
	_kontrol("4 GB RAM orta onerir", CIHAZ_BILGISI.onerilen_onayar(4096) == 1)
	_kontrol("8 GB RAM yuksek onerir", CIHAZ_BILGISI.onerilen_onayar(8192) == 2)
	var bilgi: Dictionary = CIHAZ_BILGISI.bilgi()
	print("     cihaz: ", CIHAZ_BILGISI.metin(bilgi))
	_kontrol("cihaz bilgisinde RAM var", bilgi.has("ram_mb"))
	_kontrol("cihaz bilgisinde GPU var", bilgi.has("gpu"))
	_kontrol("cihaz onerisi 0..2 arasi",
		int(bilgi.get("onerilen", -1)) >= 0 and int(bilgi.get("onerilen", -1)) <= 2)
	_kontrol("cihaz metni RAM yazar",
		CIHAZ_BILGISI.metin(bilgi).contains("RAM:"))

	# 4) Butun shader dosyalari yuklenir (Mobile ile ayni dil).
	var shaderler := [
		"res://shaders/ps1_dunya.gdshader",
		"res://shaders/cim.gdshader",
		"res://shaders/yagmur.gdshader",
		"res://shaders/ruzgar.gdshader",
		"res://shaders/ps1_ekran.gdshader",
		"res://shaders/bayrak.gdshader",
		"res://shaders/crt.gdshader",
	]
	var yuklenen := 0
	for yol in shaderler:
		var shader := load(str(yol)) as Shader
		if shader != null and shader.code.length() > 50:
			yuklenen += 1
		else:
			print("     yuklenemeyen shader: ", yol)
	_kontrol("butun shader dosyalari yuklenir", yuklenen == shaderler.size())
	var dunya_shader := load("res://shaders/ps1_dunya.gdshader") as Shader
	_kontrol("dunya shader mobile uyumlu mod kullanir (lambert, mat)",
		dunya_shader.code.contains("diffuse_lambert")
		and dunya_shader.code.contains("specular_disabled"))
	_kontrol("dunya shader kose titremesini POSITION ile yapar",
		dunya_shader.code.contains("POSITION"))

	# 5) Sahne: efektler kapali, on ayar sahneye ulasir.
	var sahne = load("res://scenes/main.tscn").instantiate()
	root.add_child(sahne)
	paused = false
	for i in 8:
		await process_frame

	_kontrol("cihaz bilgisi sahnede dolu",
		str(sahne.cihaz_metni).contains("GPU:"))
	sahne.pil_tasarrufu = false
	sahne.call("_onayar_uygula", 0)
	_kontrol("glow kapali", not bool(sahne.ortam.glow_enabled))
	_kontrol("SSAO kapali", not bool(sahne.ortam.ssao_enabled))
	_kontrol("SSIL kapali", not bool(sahne.ortam.ssil_enabled))
	_kontrol("SSR kapali", not bool(sahne.ortam.ssr_enabled))
	_kontrol("SDFGI kapali", not bool(sahne.ortam.sdfgi_enabled))
	_kontrol("hacimsel sis kapali", not bool(sahne.ortam.volumetric_fog_enabled))
	_kontrol("normal sis acik", bool(sahne.ortam.fog_enabled))
	_kontrol("golge acik", bool(sahne.gunes.shadow_enabled))
	_kontrol("golge mesafesi on ayardan gelir",
		float(sahne.gunes.directional_shadow_max_distance)
		<= float(p0["golge_mesafe"]) + 0.01)
	_kontrol("golge bias mobile icin kucuk",
		float(sahne.gunes.shadow_bias) <= 0.05
		and float(sahne.gunes.shadow_normal_bias) <= 1.5)
	_kontrol("kamera yakin duzlem makul",
		float(sahne.kamera.near) >= 0.05 and float(sahne.kamera.near) <= 0.2)
	_kontrol("kamera uzak duzlem 700 m",
		is_equal_approx(float(sahne.kamera.far), 700.0))
	_kontrol("kamera derinlik orani z-fighting icin makul",
		float(sahne.kamera.far) / maxf(float(sahne.kamera.near), 0.001) <= 20000.0)
	_kontrol("3B cozunurluk olcegi on ayardan gelir",
		is_equal_approx(float(sahne.dunya.scaling_3d_scale),
			float(p0["cozunurluk"])))
	_kontrol("MSAA on ayardan gelir",
		sahne.dunya.msaa_3d == GrafikAyarlari.msaa_modu(int(p0["msaa"])))
	_kontrol("cim mesafesi on ayardan gelir",
		is_equal_approx(float(sahne.cim_mesafesi), float(p0["cim_mesafe"])))
	_kontrol("gorus mesafesi on ayardan gelir",
		is_equal_approx(float(sahne.gorus_mesafesi), float(p0["gorus"])))
	_kontrol("FPS siniri on ayardan gelir", Engine.max_fps == int(p0["fps"]))

	# 6) Yuksek on ayar da hatasiz uygulanir.
	sahne.call("_onayar_uygula", 2)
	_kontrol("yuksek on ayar MSAA 4x",
		sahne.dunya.msaa_3d == Viewport.MSAA_4X)
	_kontrol("yuksek on ayar golge mesafesi 55 m",
		is_equal_approx(float(sahne.gunes.directional_shadow_max_distance), 55.0))

	# 7) Pil tasarrufu: en dusuk ayarin da altina iner, kapaninca doner.
	var onceki := int(sahne.grafik_onayar)
	sahne.call("_ayar_degisti", "pil_tasarrufu", 1.0)
	_kontrol("pil tasarrufu dusuk on ayar secer", int(sahne.grafik_onayar) == 0)
	_kontrol("pil tasarrufu FPS 30", Engine.max_fps <= 30)
	_kontrol("pil tasarrufu MSAA kapali", int(sahne.msaa) == 0)
	_kontrol("pil tasarrufu gorus mesafesini dusurur",
		float(sahne.gorus_mesafesi) <= GrafikAyarlari.PIL_GORUS + 0.01)
	_kontrol("pil tasarrufu cim yogunlugunu dusurur",
		float(sahne.cim_yogunlugu) <= GrafikAyarlari.PIL_CIM + 0.01)
	sahne.call("_ayar_degisti", "pil_tasarrufu", 0.0)
	_kontrol("pil tasarrufu kapaninca onceki on ayar doner",
		int(sahne.grafik_onayar) == onceki)
	_kontrol("pil tasarrufu kapali", not bool(sahne.pil_tasarrufu))

	# 8) FPS / cizim cagrisi gostergesi.
	sahne.fps_gosterge = true
	sahne.call("_fps_guncelle", 1.0)
	var metin := str(sahne.fps_yazisi.text)
	var satirlar: PackedStringArray = metin.split("\n")
	print("     gosterge: ", metin.replace("\n", " / "))
	_kontrol("gosterge FPS yazar", metin.contains("FPS"))
	_kontrol("gosterge cizim cagrisi yazar", metin.contains("Çizim"))
	_kontrol("gosterge dugum sayisi yazar", metin.contains("Düğüm"))
	_kontrol("on ayar satiri 5 parcali", satirlar.size() >= 2
		and str(satirlar[1]).split(" | ").size() == 5)

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
