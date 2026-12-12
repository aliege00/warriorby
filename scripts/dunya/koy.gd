extends RefCounted
const MESH_BIRLESTIR := preload("res://scripts/dunya/mesh_birlestir.gd")
# ============================================================
# FAZ C: KÖY
#
# Köy tamamen kodla üretilir. Sokak boyunca iki sıra ev,
# sokağın kuzeyinde büyük bir HAN, ortada taş meydan, bir
# kuyu, iki pazar tezgâhı ve fener direkleri vardır.
#
# Evlerin duvarları taş, çatıları ahşap/kumaş kaplamadır.
# Her evin çarpışma kutusu vardır; oyuncu içinden geçemez.
# Kapı ve pencereler süstür (içeri girilmez).
#
# FAZ C: ev listesi burada; rengi, boyu ve yeri kolayca
# değiştirilebilir.
# ============================================================

# Her ev: konum (x, z), yon (kapının baktığı yön), boyutlar.
#   yon = -1  → doğu sırası, kapı batıya (sokağa) bakar
#   yon = +1  → batı sırası, kapı doğuya (sokağa) bakar
const EVLER := [
	{"konum": Vector2(11.0, -8.0), "yon": -1.0, "g": 6.0, "d": 5.2, "h": 3.2, "cati": 0},
	{"konum": Vector2(-11.0, -9.0), "yon": 1.0, "g": 5.4, "d": 5.0, "h": 3.0, "cati": 1},
	{"konum": Vector2(11.5, -19.0), "yon": -1.0, "g": 5.8, "d": 5.4, "h": 3.4, "cati": 2},
	{"konum": Vector2(-11.5, -20.0), "yon": 1.0, "g": 6.2, "d": 5.3, "h": 3.1, "cati": 0},
	{"konum": Vector2(11.0, -31.0), "yon": -1.0, "g": 5.6, "d": 5.0, "h": 3.3, "cati": 1},
	{"konum": Vector2(-11.0, -32.0), "yon": 1.0, "g": 6.0, "d": 5.2, "h": 3.0, "cati": 2},
	{"konum": Vector2(11.5, -43.0), "yon": -1.0, "g": 6.4, "d": 5.5, "h": 3.5, "cati": 0},
	{"konum": Vector2(-11.5, -44.0), "yon": 1.0, "g": 5.7, "d": 5.0, "h": 3.2, "cati": 1},
]

# Çatı renkleri: kiremit, saman ve koyu ahşap.
const CATI_RENKLERI := [
	Color(0.40, 0.20, 0.15),
	Color(0.48, 0.39, 0.22),
	Color(0.26, 0.30, 0.24),
]

const HAN := {"konum": Vector2(11.8, -55.0), "g": 8.5, "d": 6.5, "h": 4.2}
const KUYU := Vector2(5.0, -26.0)
const MEYDAN := Vector2(0.0, -26.0)
const MEYDAN_BOYU := Vector2(15.0, 17.0)
const STANTLAR := [Vector2(-5.2, -14.5), Vector2(5.2, -38.0)]
const FENERLER := [
	Vector2(-6.2, -6.0), Vector2(6.2, -6.0),
	Vector2(-6.2, -48.0), Vector2(6.2, -48.0),
]


# --- Köyün tamamını kur ---
static func olustur(ebeveyn: Node) -> void:
	var kok := _kok(ebeveyn)
	_meydan_olustur(kok)
	for i in EVLER.size():
		var veri: Dictionary = EVLER[i]
		_ev_olustur(kok, veri, "Ev%d" % (i + 1))
	_han_olustur(kok)
	_kuyu_olustur(kok)
	for i in STANTLAR.size():
		_stant_olustur(kok, STANTLAR[i], i)
	for yer in FENERLER:
		_fener_olustur(kok, yer)


# --- Köy düğümü: bütün köy tek isim altında toplanır ---
static func _kok(ebeveyn: Node) -> Node3D:
	var kok := Node3D.new()
	kok.name = "Koy"
	kok.add_to_group("koy")
	ebeveyn.add_child(kok)
	return kok


# --- Taş meydan: sokağın ortasında ince, açık renkli plaka ---
static func _meydan_olustur(ebeveyn: Node) -> void:
	# Meydanın kendisi kök düğümün altında değil; sade görünsün.
	var kutu := BoxMesh.new()
	kutu.size = Vector3(MEYDAN_BOYU.x, 0.06, MEYDAN_BOYU.y)
	var plaka := MeshInstance3D.new()
	plaka.name = "Meydan"
	plaka.mesh = kutu
	# FAZ E: yerden 3 cm yukarıda durur; zeminle z-fighting olmaz.
	plaka.position = Vector3(MEYDAN.x, 0.06, MEYDAN.y)
	plaka.material_override = Dokular.tas(true)
	ebeveyn.add_child(plaka)

	# Meydanın çevresine alçak taş bordür (çarpışmasız süs).
	var bordur := Dokular.tas(false)
	for yon in [-1.0, 1.0]:
		_parca(ebeveyn, Vector3(MEYDAN.x, 0.12, MEYDAN.y + yon * MEYDAN_BOYU.y * 0.5),
			Vector3(MEYDAN_BOYU.x + 0.6, 0.24, 0.3), bordur)
		_parca(ebeveyn, Vector3(MEYDAN.x + yon * MEYDAN_BOYU.x * 0.5, 0.12, MEYDAN.y),
			Vector3(0.3, 0.24, MEYDAN_BOYU.y + 0.6), bordur)


# ============================================================
# EV
# ============================================================
static func _ev_olustur(ebeveyn: Node, veri: Dictionary, ad: String) -> void:
	var konum: Vector2 = veri["konum"]
	var yon: float = veri["yon"]
	var g: float = veri["g"]
	var d: float = veri["d"]
	var h: float = veri["h"]
	var tohum := int(absf(konum.x * 7.0 + konum.y * 13.0)) + 1
	var cati_rengi: Color = CATI_RENKLERI[int(veri.get("cati", 0)) % CATI_RENKLERI.size()]
	cati_rengi = cati_rengi.lightened(float(tohum % 7) * 0.015)

	var ev := Node3D.new()
	ev.name = ad
	ev.position = Vector3(konum.x, 0.0, konum.y)
	# Kapı yerel +Z yönünde. yon = -1 ise -X'e (sokağa) döner.
	ev.rotation_degrees.y = -90.0 * yon
	ev.add_to_group("evler")
	ebeveyn.add_child(ev)

	# 1) Fizik: evin tamamı tek bir kutu. İçeri girilmez.
	var govde := StaticBody3D.new()
	govde.name = "Carpisma"
	var sekil := BoxShape3D.new()
	sekil.size = Vector3(g, h, d)
	var kutu := CollisionShape3D.new()
	kutu.shape = sekil
	kutu.position = Vector3(0.0, h * 0.5, 0.0)
	govde.add_child(kutu)
	ev.add_child(govde)

	# 2) Taş duvarlar. FAZ E: her ev biraz farklı taş tonunda.
	var duvar_tonu := Palet.ton("tas", tohum, 0.07)
	_parca(ev, Vector3(0.0, h * 0.5, 0.0), Vector3(g, h, d),
		Dokular.tas_renk(duvar_tonu))

	# 3) Ahşap köşe kirişleri ve üst kuşak.
	var ahsap := Dokular.ahsap()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_parca(ev, Vector3(sx * (g * 0.5 - 0.06), h * 0.5, sz * (d * 0.5 - 0.06)),
				Vector3(0.2, h, 0.2), ahsap)
	_parca(ev, Vector3(0.0, h - 0.08, 0.0), Vector3(g + 0.06, 0.16, d + 0.06), ahsap)
	_parca(ev, Vector3(0.0, h * 0.52, 0.0), Vector3(g + 0.04, 0.12, d + 0.04), ahsap)

	# 4) Beşik çatı: iki eğik panel + mahya.
	var egim := deg_to_rad(33.0)
	var yari_derinlik := d * 0.5
	var cati_yuk := yari_derinlik * tan(egim)
	var panel_boy := yari_derinlik / cos(egim)
	var cati := Dokular.kumas(cati_rengi)
	for taraf in [-1.0, 1.0]:
		var panel := BoxMesh.new()
		panel.size = Vector3(g + 0.9, 0.16, panel_boy)
		var parca := MeshInstance3D.new()
		parca.mesh = panel
		parca.position = Vector3(0.0, h + cati_yuk * 0.5, taraf * yari_derinlik * 0.5)
		parca.rotation_degrees.x = -rad_to_deg(egim) * taraf
		parca.material_override = cati
		ev.add_child(parca)
	_parca(ev, Vector3(0.0, h + cati_yuk, 0.0), Vector3(g + 0.95, 0.12, 0.24), ahsap)

	# 5) Baca.
	_parca(ev, Vector3(g * 0.28, h + cati_yuk * 0.55, 0.0),
		Vector3(0.55, cati_yuk + 1.0, 0.55), Dokular.tas(true))

	# 6) Kapı: koyu ahşap kanat, çerçeve ve taş basamak.
	var koyu_ahsap := Dokular.ahsap()
	_parca(ev, Vector3(0.0, 1.05, d * 0.5 + 0.06), Vector3(1.15, 2.1, 0.14), koyu_ahsap)
	_parca(ev, Vector3(-0.64, 1.1, d * 0.5 + 0.05), Vector3(0.14, 2.2, 0.2), ahsap)
	_parca(ev, Vector3(0.64, 1.1, d * 0.5 + 0.05), Vector3(0.14, 2.2, 0.2), ahsap)
	_parca(ev, Vector3(0.0, 2.22, d * 0.5 + 0.05), Vector3(1.45, 0.16, 0.2), ahsap)
	_parca(ev, Vector3(0.0, 0.08, d * 0.5 + 0.34), Vector3(1.7, 0.16, 0.55), Dokular.tas(true))

	# 7) Pencereler: kapının iki yanında ve yan duvarlarda.
	_pencere(ev, Vector3(-g * 0.30, 1.65, d * 0.5 + 0.02), 0.8, 0.72)
	_pencere(ev, Vector3(g * 0.30, 1.65, d * 0.5 + 0.02), 0.8, 0.72)
	_pencere(ev, Vector3(-g * 0.5 - 0.02, 1.6, 0.0), 0.72, 0.8)
	_pencere(ev, Vector3(g * 0.5 + 0.02, 1.6, 0.0), 0.72, 0.8)

	# 8) Pencere altı çiçek kutuları: küçük renk dokunuşları.
	var yesil := Dokular.kumas(Palet.ton("yosun", tohum + 3, 0.05))
	_parca(ev, Vector3(-g * 0.30, 1.24, d * 0.5 + 0.10), Vector3(0.92, 0.16, 0.24), yesil)
	_parca(ev, Vector3(g * 0.30, 1.24, d * 0.5 + 0.10), Vector3(0.92, 0.16, 0.24), yesil)

	# 9) FAZ E: bütün statik parçaları tek mesh'e birleştir.
	MESH_BIRLESTIR.birlestir(ev)


# --- Han: evden büyük, iki katlı görünümlü, tabelalı yapı ---
static func _han_olustur(ebeveyn: Node) -> void:
	var veri := {
		"konum": HAN["konum"],
		"yon": -1.0,
		"g": HAN["g"],
		"d": HAN["d"],
		"h": HAN["h"],
		"cati": 0,
	}
	_ev_olustur(ebeveyn, veri, "Han")

	# Han düğümünü bul ve tabela ekle.
	var han: Node3D = null
	for cocuk in ebeveyn.get_children():
		if cocuk.name == "Han":
			han = cocuk
			break
	if han == null:
		return
	var g: float = HAN["g"]
	var d: float = HAN["d"]
	var h: float = HAN["h"]

	# Tabela: koyu tahta + altın çerçeve.
	var tahta := Dokular.ahsap()
	var altin := StandardMaterial3D.new()
	altin.albedo_color = Color(0.82, 0.66, 0.30)
	altin.metallic = 0.5
	altin.roughness = 0.4
	_parca(han, Vector3(0.0, h - 0.55, d * 0.5 + 0.10), Vector3(2.6, 0.85, 0.12), tahta)
	_parca(han, Vector3(0.0, h - 0.10, d * 0.5 + 0.10), Vector3(2.75, 0.10, 0.16), altin)
	_parca(han, Vector3(0.0, h - 1.0, d * 0.5 + 0.10), Vector3(2.75, 0.10, 0.16), altin)
	_parca(han, Vector3(-1.32, h - 0.55, d * 0.5 + 0.10), Vector3(0.10, 0.85, 0.16), altin)
	_parca(han, Vector3(1.32, h - 0.55, d * 0.5 + 0.10), Vector3(0.10, 0.85, 0.16), altin)

	# Hanın kapısı evden geniş olsun: ek kanatlar.
	_parca(han, Vector3(-1.5, 1.1, d * 0.5 + 0.06), Vector3(1.1, 2.2, 0.12), tahta)
	_parca(han, Vector3(1.5, 1.1, d * 0.5 + 0.06), Vector3(1.1, 2.2, 0.12), tahta)
	_pencere(han, Vector3(-2.0, 2.9, d * 0.5 + 0.02), 0.8, 0.7)
	_pencere(han, Vector3(0.0, 2.9, d * 0.5 + 0.02), 0.8, 0.7)
	_pencere(han, Vector3(2.0, 2.9, d * 0.5 + 0.02), 0.8, 0.7)
	# FAZ E: hanın parçalarını da birleştir.
	MESH_BIRLESTIR.birlestir(han)


# --- Kuyu: taş bilezik, kova direkleri ve küçük çatı ---
static func _kuyu_olustur(ebeveyn: Node) -> void:
	var kuyu := Node3D.new()
	kuyu.name = "Kuyu"
	kuyu.position = Vector3(KUYU.x, 0.0, KUYU.y)
	ebeveyn.add_child(kuyu)

	# Taş bilezik (içi boş görünsün diye iki silindir).
	var govde := StaticBody3D.new()
	var silindir_carpisma := CylinderShape3D.new()
	silindir_carpisma.radius = 1.0
	silindir_carpisma.height = 1.0
	var carpisma := CollisionShape3D.new()
	carpisma.shape = silindir_carpisma
	carpisma.position.y = 0.5
	govde.add_child(carpisma)
	kuyu.add_child(govde)

	var dis := CylinderMesh.new()
	dis.top_radius = 1.0
	dis.bottom_radius = 1.05
	dis.height = 1.0
	dis.radial_segments = 16
	var tas := MeshInstance3D.new()
	tas.mesh = dis
	tas.position.y = 0.5
	tas.material_override = Dokular.tas(false)
	kuyu.add_child(tas)

	var ic := CylinderMesh.new()
	ic.top_radius = 0.72
	ic.bottom_radius = 0.72
	ic.height = 0.2
	ic.radial_segments = 16
	var su := MeshInstance3D.new()
	su.mesh = ic
	su.position.y = 0.95
	su.material_override = _su_malzemesi()
	kuyu.add_child(su)

	# Direkler ve çatı.
	var ahsap := Dokular.ahsap()
	for sx in [-0.85, 0.85]:
		_parca(kuyu, Vector3(sx, 1.55, 0.0), Vector3(0.14, 2.1, 0.14), ahsap)
	var cati := CylinderMesh.new()
	cati.top_radius = 0.08
	cati.bottom_radius = 1.25
	cati.height = 0.9
	cati.radial_segments = 4
	var cati_parca := MeshInstance3D.new()
	cati_parca.mesh = cati
	cati_parca.position.y = 3.05
	cati_parca.rotation_degrees.y = 45.0
	cati_parca.material_override = Dokular.kumas(CATI_RENKLERI[1])
	kuyu.add_child(cati_parca)

	# Kova ve halat.
	var halat := CylinderMesh.new()
	halat.top_radius = 0.02
	halat.bottom_radius = 0.02
	halat.height = 1.1
	halat.radial_segments = 6
	var ip := MeshInstance3D.new()
	ip.mesh = halat
	ip.position.y = 2.0
	ip.material_override = Dokular.kumas(Color(0.55, 0.46, 0.30))
	kuyu.add_child(ip)
	_parca(kuyu, Vector3(0.0, 1.42, 0.0), Vector3(0.34, 0.30, 0.34), ahsap)


# --- Pazar tezgâhı: masa, direkler ve eğik bez tente ---
static func _stant_olustur(ebeveyn: Node, yer: Vector2, indeks: int) -> void:
	var stant := Node3D.new()
	stant.name = "Stant%d" % (indeks + 1)
	stant.position = Vector3(yer.x, 0.0, yer.y)
	stant.add_to_group("stantlar")
	ebeveyn.add_child(stant)

	var ahsap := Dokular.ahsap()
	# Tezgâh masası.
	_parca(stant, Vector3(0.0, 0.9, 0.0), Vector3(2.4, 0.16, 1.1), ahsap)
	_parca(stant, Vector3(-1.05, 0.45, 0.0), Vector3(0.14, 0.9, 0.9), ahsap)
	_parca(stant, Vector3(1.05, 0.45, 0.0), Vector3(0.14, 0.9, 0.9), ahsap)
	# Direkler.
	for sx in [-1.15, 1.15]:
		for sz in [-0.55, 0.55]:
			_parca(stant, Vector3(sx, 1.35, sz), Vector3(0.1, 2.7, 0.1), ahsap)
	# Eğik tente.
	var renkler := [Color(0.45, 0.16, 0.14), Color(0.16, 0.25, 0.42)]
	var tente := BoxMesh.new()
	tente.size = Vector3(2.8, 0.08, 1.6)
	var bez := MeshInstance3D.new()
	bez.mesh = tente
	bez.position = Vector3(0.0, 2.62, 0.0)
	bez.rotation_degrees.x = -8.0
	bez.material_override = Dokular.kumas(renkler[indeks % renkler.size()])
	stant.add_child(bez)
	# Tezgâhtaki kasalar ve sebzeler.
	_parca(stant, Vector3(-0.6, 1.1, 0.1), Vector3(0.5, 0.3, 0.45), ahsap)
	_parca(stant, Vector3(0.35, 1.08, -0.1), Vector3(0.6, 0.26, 0.4), ahsap)
	var urun := SphereMesh.new()
	urun.radius = 0.11
	urun.height = 0.22
	urun.radial_segments = 8
	urun.rings = 4
	for i in 4:
		var meyve := MeshInstance3D.new()
		meyve.mesh = urun
		meyve.position = Vector3(-0.75 + float(i) * 0.11, 1.33, 0.05)
		meyve.material_override = Dokular.kumas(Color(0.48, 0.22, 0.12))
		stant.add_child(meyve)


# --- Fener direği: ahşap direk, demir kanca ve parlak cam ---
static func _fener_olustur(ebeveyn: Node, yer: Vector2) -> void:
	var fener := Node3D.new()
	fener.name = "Fener"
	fener.position = Vector3(yer.x, 0.0, yer.y)
	ebeveyn.add_child(fener)

	var ahsap := Dokular.ahsap()
	_parca(fener, Vector3(0.0, 1.35, 0.0), Vector3(0.13, 2.7, 0.13), ahsap)
	_parca(fener, Vector3(0.0, 2.72, 0.0), Vector3(0.5, 0.08, 0.5), ahsap)

	var cam := StandardMaterial3D.new()
	cam.albedo_color = Color(1.0, 0.82, 0.48)
	cam.emission_enabled = true
	cam.emission = Color(1.0, 0.68, 0.30)
	cam.emission_energy_multiplier = 1.8
	cam.roughness = 0.2
	var lamba := SphereMesh.new()
	lamba.radius = 0.17
	lamba.height = 0.34
	lamba.radial_segments = 10
	lamba.rings = 5
	var parca := MeshInstance3D.new()
	parca.mesh = lamba
	parca.position = Vector3(0.0, 2.5, 0.0)
	parca.material_override = cam
	fener.add_child(parca)


# --- Karanlık pencere: cam oyuk + ahşap çerçeve ---
static func _pencere(ebeveyn: Node, konum: Vector3, genislik: float, yukseklik: float) -> void:
	var cam := StandardMaterial3D.new()
	cam.albedo_color = Color(0.08, 0.11, 0.14)
	cam.metallic = 0.25
	cam.roughness = 0.25
	_parca(ebeveyn, konum, Vector3(genislik, yukseklik, 0.08), cam)

	var ahsap := Dokular.ahsap()
	var yari := genislik * 0.5
	_parca(ebeveyn, konum + Vector3(-yari - 0.05, 0.0, 0.02),
		Vector3(0.1, yukseklik + 0.16, 0.12), ahsap)
	_parca(ebeveyn, konum + Vector3(yari + 0.05, 0.0, 0.02),
		Vector3(0.1, yukseklik + 0.16, 0.12), ahsap)
	_parca(ebeveyn, konum + Vector3(0.0, yukseklik * 0.5 + 0.06, 0.02),
		Vector3(genislik + 0.2, 0.1, 0.12), ahsap)
	_parca(ebeveyn, konum + Vector3(0.0, -yukseklik * 0.5 - 0.06, 0.02),
		Vector3(genislik + 0.2, 0.1, 0.12), ahsap)
	_parca(ebeveyn, konum + Vector3(0.0, 0.0, 0.05),
		Vector3(0.06, yukseklik, 0.06), ahsap)


# --- Görsel parça (çarpışmasız) ---
static func _parca(ebeveyn: Node, konum: Vector3, boyut: Vector3,
		malzeme: Material) -> MeshInstance3D:
	var kutu := BoxMesh.new()
	kutu.size = boyut
	var parca := MeshInstance3D.new()
	parca.mesh = kutu
	parca.position = konum
	parca.material_override = malzeme
	ebeveyn.add_child(parca)
	return parca


# --- Kuyu suyu için koyu, hafif parlak malzeme ---
static func _su_malzemesi() -> StandardMaterial3D:
	var su := StandardMaterial3D.new()
	su.albedo_color = Color(0.12, 0.22, 0.26)
	su.metallic = 0.35
	su.roughness = 0.12
	return su
