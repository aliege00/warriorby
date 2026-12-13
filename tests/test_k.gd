extends SceneTree
# ============================================================
# FAZ OPT TESTI: DUSUK GRAFIK KARAKTER VE DINAMIK CIM
#
# Gercek goruntu burada yok (headless). Yine de kaynak hatayi
# ve cim shader'inin bagli oldugunu veriyle kontrol eder:
#   - Karakter parcalari malzemeli ve parca bazli gizlemesiz.
#   - Dunya shader'i dogru normal matrisi kullanir.
#   - Cim materialine oyuncu konumu, hizi ve yonu yazilir.
#   - Cim MultiMesh olarak cizilir.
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

	# 1) Butun grafik on ayarlari hatasiz uygulanir.
	for onayar in [0, 1, 2]:
		sahne.grafik_onayar = onayar
		sahne.golge_kalitesi = 1
		sahne.msaa = 0 if onayar == 0 else 1
		sahne.cozunurluk_olcegi = 0.6 if onayar == 0 else 0.85
		sahne.call("_grafik_uygula")
		# Gun-gece dongusu on ayarin isik tabanini korur (test_l).
		var taban: Dictionary = GrafikAyarlari.isik_tabani(onayar)
		_kontrol("on ayar %d ortam isigi tabani" % onayar,
			float(sahne.ortam.ambient_light_energy) >= float(taban["ortam"]) - 0.001)
		_kontrol("on ayar %d gunes isigi tabani" % onayar,
			float(sahne.gunes.light_energy) >= float(taban["gunes"]) - 0.001)
		_kontrol("on ayar %d gunes isigi pozitif" % onayar,
			float(sahne.gunes.light_energy) > 0.35)

	# 2) Dusuk on ayar: karakter parcalari gorunur malzemeli.
	sahne.grafik_onayar = 0
	sahne.golge_kalitesi = 1
	sahne.msaa = 0
	sahne.cozunurluk_olcegi = 0.6
	sahne.call("_grafik_uygula")
	_kontrol("dusuk on ayar secili", int(sahne.grafik_onayar) == 0)
	_kontrol("dusuk on ayar golge acik", bool(sahne.gunes.shadow_enabled))

	var koylu = sahne.koyluler[1] if sahne.koyluler.size() > 1 else null
	_kontrol("test koylusu var", koylu != null)
	if koylu != null:
		var parcalar: Array = koylu.find_children("*", "MeshInstance3D", true, false)
		_kontrol("koylu mesh parcalari var", parcalar.size() > 0)
		var malzemesiz := 0
		var gizleme_araligi := 0
		var bos_geometri := 0
		for parca in parcalar:
			var mesh := parca as MeshInstance3D
			if mesh.material_override == null:
				malzemesiz += 1
			if mesh.visibility_range_end > 0.0:
				gizleme_araligi += 1
			if mesh.mesh == null or mesh.mesh.get_faces().is_empty():
				bos_geometri += 1
		_kontrol("butun koylu parcalari malzemeli", malzemesiz == 0)
		_kontrol("parca bazli gorus gizlemesi yok", gizleme_araligi == 0)
		_kontrol("koylu mesh geometrisi dolu", bos_geometri == 0)

	# 3) Dunya shader'i egik olcekli parcalarda dogru normal kullanir.
	var dunya_shader := load("res://shaders/ps1_dunya.gdshader") as Shader
	_kontrol("dunya shader yuklendi", dunya_shader != null)
	if dunya_shader != null:
		_kontrol("normal matrisi kullanilir",
			dunya_shader.code.contains("MODEL_NORMAL_MATRIX"))
		_kontrol("arka yuzler kapali (cull_back)",
			dunya_shader.code.contains("cull_back"))

	# 4) Cim shader'i oyuncu hareketine bagli.
	var cim_shader := load("res://shaders/cim.gdshader") as Shader
	_kontrol("cim shader yuklendi", cim_shader != null)
	if cim_shader != null:
		_kontrol("cim konum parametresi var",
			cim_shader.code.contains("oyuncu_konum"))
		_kontrol("cim hiz parametresi var",
			cim_shader.code.contains("oyuncu_hiz"))
		_kontrol("cim yon parametresi var",
			cim_shader.code.contains("oyuncu_yon"))
		_kontrol("cim yumusak itme kullanir",
			cim_shader.code.contains("smoothstep"))

	var malzeme = CimAlani.malzeme()
	_kontrol("cim materiali var", malzeme is ShaderMaterial)
	if malzeme is ShaderMaterial:
		CimAlani.guncelle(Vector3(4.0, 0.0, 5.0), 5.0, Vector3(1.0, 0.0, 0.0))
		var konum: Vector3 = malzeme.get_shader_parameter("oyuncu_konum")
		var hiz: float = malzeme.get_shader_parameter("oyuncu_hiz")
		var yon: Vector2 = malzeme.get_shader_parameter("oyuncu_yon")
		_kontrol("cim oyuncu konumunu alir",
			konum.distance_to(Vector3(4.0, 0.0, 5.0)) < 0.01)
		_kontrol("cim oyuncu hizini alir", is_equal_approx(hiz, 5.0))
		_kontrol("cim oyuncu yonunu alir",
			yon.distance_to(Vector2(1.0, 0.0)) < 0.01)

	# 5) Cim tek MultiMesh yoluyla, tek materialle cizilir.
	var chunklar: Array = CimAlani.chunk_listesi()
	_kontrol("cim chunk var", chunklar.size() > 0)
	var multimesh_hepsi := true
	var ortak_malzeme := true
	for veri in chunklar:
		var dugum = veri["dugum"]
		if not (dugum is MultiMeshInstance3D):
			multimesh_hepsi = false
			continue
		if dugum.material_override != malzeme:
			ortak_malzeme = false
	_kontrol("butun cim chunklari MultiMesh", multimesh_hepsi)
	_kontrol("butun cim chunklari tek material", ortak_malzeme)

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
