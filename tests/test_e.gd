extends SceneTree
# ============================================================
# FAZ E TESTLERI
# Grafik, kamera ve performans parçalarını başsız (headless) dener.
# Görüntü, dokunma ve telefon hızı burada test EDİLEMEZ.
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

	# 1) Palet: doygun renk yok.
	_kontrol("palet dolu", Palet.PALET.size() >= 10)
	_kontrol("palet doygunluğu düşük", Palet.en_yuksek_doygunluk() <= 0.55)

	# 2) PS1 shader dosyaları yüklenir.
	_kontrol("dünya shader yüklenir",
		load("res://shaders/ps1_dunya.gdshader") != null)
	_kontrol("ekran shader yüklenir",
		load("res://shaders/ps1_ekran.gdshader") != null)
	_kontrol("çim shader yüklenir", load("res://shaders/cim.gdshader") != null)

	# 3) Dokular: ShaderMaterial + 128 px doku.
	var tas := Dokular.tas()
	_kontrol("taş malzeme ShaderMaterial", tas is ShaderMaterial)
	var doku = tas.get_shader_parameter("doku") if tas is ShaderMaterial else null
	_kontrol("taş dokusu var", doku is Texture2D)
	print("     doku türü: ", doku, " boyut: ",
		(doku as Texture2D).get_width() if doku is Texture2D else -1)
	_kontrol("doku 128 px", doku is Texture2D and (doku as Texture2D).get_width() == 128)
	_kontrol("doku ölçeği pozitif",
		float(tas.get_shader_parameter("doku_olcek")) > 0.0)

	# 4) Köşe titremesi / afin doku anahtarı bütün malzemelere geçer.
	Dokular.ps1_ayarla(true, true)
	_kontrol("snap açık", is_equal_approx(
		float(tas.get_shader_parameter("snap")), 1.0))
	_kontrol("afin açık", is_equal_approx(
		float(tas.get_shader_parameter("afin")), 1.0))
	Dokular.ps1_ayarla(false, false)
	_kontrol("snap kapalı", is_equal_approx(
		float(tas.get_shader_parameter("snap")), 0.0))

	# 5) Ortam: düşük ışık, glow kapalı.
	var ortam := Environment.new()
	var gokyuzu := Sky.new()
	gokyuzu.sky_material = ProceduralSkyMaterial.new()
	ortam.sky = gokyuzu
	GrafikAyarlari.ortam_ayarla(ortam, 2)
	_kontrol("ortam ışığı düşük", ortam.ambient_light_energy <= 0.35)
	_kontrol("glow kapalı", not ortam.glow_enabled)
	_kontrol("doygunluk düşük", ortam.adjustment_saturation <= 1.0)
	ortam = null

	# 6) Güneş: enerji ve gölge mesafesi sınırlı.
	var gunes := DirectionalLight3D.new()
	GrafikAyarlari.isik_ayarla(gunes, 2, 3)
	_kontrol("güneş enerjisi düşük", gunes.light_energy <= 1.0)
	_kontrol("gölge mesafesi 60 m altı",
		gunes.directional_shadow_max_distance <= 60.0)
	gunes.free()

	# 7) Statik parça birleştirme.
	var kok := Node3D.new()
	root.add_child(kok)
	var mat := Dokular.ahsap()
	for i in 2:
		var mi := MeshInstance3D.new()
		var kutu := BoxMesh.new()
		kutu.size = Vector3.ONE
		mi.mesh = kutu
		mi.position.x = float(i)
		mi.material_override = mat
		kok.add_child(mi)
	var birlesik := MeshBirlestir.birlestir(kok)
	_kontrol("birleşik mesh oluştu", birlesik != null)
	_kontrol("tek yüzey", birlesik != null and birlesik.mesh.get_surface_count() == 1)
	var mesh_sayisi := 0
	for c in kok.get_children():
		if c is MeshInstance3D:
			mesh_sayisi += 1
	_kontrol("eski parçalar kaldırıldı", mesh_sayisi == 1)
	kok.queue_free()

	# 8) Çim alanı: chunk'lar oluşur, uzak chunk gizlenir.
	var cim_kok := Node3D.new()
	root.add_child(cim_kok)
	var cim = CimAlani.olustur(cim_kok, [], [], 1.0)
	_kontrol("çim kökü oluştu", cim != null)
	_kontrol("çim chunk var", CimAlani.chunk_sayisi() > 0)
	CimAlani.guncelle(Vector3(0.0, 0.0, 0.0))
	var gorunen := 0
	for c in cim_kok.find_children("*", "MultiMeshInstance3D", true, false):
		if (c as MultiMeshInstance3D).visible:
			gorunen += 1
	_kontrol("yakın çim görünür", gorunen > 0)
	CimAlani.guncelle(Vector3(10000.0, 0.0, 10000.0))
	var uzak_gorunen := 0
	for c in cim_kok.find_children("*", "MultiMeshInstance3D", true, false):
		if (c as MultiMeshInstance3D).visible:
			uzak_gorunen += 1
	_kontrol("uzak çim gizli", uzak_gorunen == 0)
	cim_kok.queue_free()

	# 9) Detay nesneleri.
	var detay_kok := Node3D.new()
	root.add_child(detay_kok)
	Detaylar.olustur(detay_kok)
	var detay := detay_kok.get_node_or_null("Detaylar")
	_kontrol("detay grubu var", detay != null)
	_kontrol("detay nesneleri var", detay != null and detay.get_child_count() >= 10)
	detay_kok.queue_free()

	# 10) Ağaç MultiMesh.
	var agac_kok := Node3D.new()
	root.add_child(agac_kok)
	Bitkiler.olustur(agac_kok)
	Bitkiler.agac_ekle(agac_kok, Vector3(10.0, 0.0, 5.0))
	Bitkiler.agaclari_olustur(agac_kok)
	var multimesh_sayisi := 0
	for c in agac_kok.get_children():
		if c is MultiMeshInstance3D:
			multimesh_sayisi += 1
		if c is Node3D and not (c is MultiMeshInstance3D):
			for cc in c.get_children():
				if cc is MultiMeshInstance3D:
					multimesh_sayisi += 1
	_kontrol("ağaç MultiMesh var", multimesh_sayisi >= 2)
	agac_kok.queue_free()

	# 11) Kaya mesh'i acisal ve kucuk.
	var kaya := Detaylar.kaya_meshi()
	_kontrol("kaya mesh var", kaya != null)
	_kontrol("kaya az yuzlu", kaya != null and kaya.get_faces().size() <= 60)

	# 12) Fizik aralama acik (kamera titremesi icin).
	_kontrol("fizik aralama acik",
		bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false)))

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
