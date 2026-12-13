extends SceneTree
# ============================================================
# FAZ OPT TESTI: ON AYAR ISIGI GECE VE HAVADA KORUNUR
#
# Gercek goruntu ve telefon burada yok (headless). Bu test
# kaynak hatayi veriyle yakalar:
#   - Gun-gece dongusu eskiden her karede ortam isigini, gunes
#     enerjisini ve gokyuzunu eziyordu. Bu yuzden "dusuk" on
#     ayar isigi hic uygulanmiyordu.
#   - Artik gece ve kotu havada bile on ayarin taban degeri
#     korunur ve on ayarlar birbirinden ayrilir.
# ============================================================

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

	var sahne = load("res://scenes/main.tscn").instantiate()
	root.add_child(sahne)
	paused = false
	for i in 8:
		await process_frame

	var dongu = sahne.gun_dongusu
	_kontrol("gun dongusu var", dongu != null)
	if dongu == null:
		_bitir()
		return
	_kontrol("grafik ayarlari yuklendi", GrafikAyarlari != null)

	# 1) Gece, en kotu hava: her on ayarda taban isik korunur.
	for onayar in [0, 1, 2]:
		sahne.grafik_onayar = onayar
		sahne.golge_kalitesi = 1
		sahne.call("_grafik_uygula")
		dongu.call("hava_degistir", "yağmurlu")
		dongu.call("saat_ayarla", 1.0)          # gece yarısı
		var taban: Dictionary = GrafikAyarlari.isik_tabani(onayar)
		var ortam_isik: float = float(sahne.ortam.ambient_light_energy)
		var gunes_isik: float = float(sahne.gunes.light_energy)
		var gok: float = float((sahne.ortam.sky.sky_material
			as ProceduralSkyMaterial).sky_energy_multiplier)
		var sis_isik: float = float(sahne.ortam.fog_light_energy)
		print("     on ayar ", onayar, " gece: ortam ", ortam_isik,
			" gunes ", gunes_isik, " gok ", gok, " sis ", sis_isik)
		_kontrol("on ayar %d gece ortam tabani korunur" % onayar,
			ortam_isik >= float(taban["ortam"]) - 0.001)
		_kontrol("on ayar %d gece gunes tabani korunur" % onayar,
			gunes_isik >= float(taban["gunes_gece"]) - 0.001)
		_kontrol("on ayar %d gokyuzu tabani korunur" % onayar,
			gok >= float(taban["gok"]) - 0.001)
		_kontrol("on ayar %d sis isigi tabani korunur" % onayar,
			sis_isik >= float(taban["sis_isik"]) - 0.001)
		_kontrol("on ayar %d gece karakter kararmaz" % onayar,
			ortam_isik >= 0.30)

	# 2) On ayar gercekten isiga ulasir: dusuk ile yuksek farkli olur.
	sahne.grafik_onayar = 0
	sahne.call("_grafik_uygula")
	dongu.call("hava_degistir", "yağmurlu")
	dongu.call("saat_ayarla", 1.0)
	var dusuk_ortam: float = float(sahne.ortam.ambient_light_energy)
	var dusuk_gunes: float = float(sahne.gunes.light_energy)
	sahne.grafik_onayar = 2
	sahne.call("_grafik_uygula")
	dongu.call("hava_degistir", "yağmurlu")
	dongu.call("saat_ayarla", 1.0)
	var yuksek_ortam: float = float(sahne.ortam.ambient_light_energy)
	var yuksek_gunes: float = float(sahne.gunes.light_energy)
	print("     gece dusuk: ", dusuk_ortam, " / yuksek: ", yuksek_ortam)
	_kontrol("on ayar gece ortam isigini degistirir",
		not is_equal_approx(dusuk_ortam, yuksek_ortam))
	_kontrol("on ayar gece gunes isigini degistirir",
		not is_equal_approx(dusuk_gunes, yuksek_gunes))
	_kontrol("dusuk on ayar gecede daha aydinlik",
		dusuk_ortam > yuksek_ortam)

	# 3) Gunduz de on ayar korunur.
	sahne.grafik_onayar = 0
	sahne.call("_grafik_uygula")
	dongu.call("hava_degistir", "yağmurlu")
	dongu.call("saat_ayarla", 12.0)
	var taban0: Dictionary = GrafikAyarlari.isik_tabani(0)
	_kontrol("gunduz gunes tabani korunur",
		float(sahne.gunes.light_energy) >= float(taban0["gunes"]) - 0.001)
	_kontrol("gunduz ortam tabani korunur",
		float(sahne.ortam.ambient_light_energy) >= float(taban0["ortam"]) - 0.001)

	# 4) Sise ragmen karakter silueti koyu kalmaz.
	var sis_renk: Color = sahne.ortam.fog_light_color
	_kontrol("gece sisi acik tonda kalir",
		sis_renk.r + sis_renk.g + sis_renk.b >= 0.55)

	_bitir()


func _bitir() -> void:
	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
