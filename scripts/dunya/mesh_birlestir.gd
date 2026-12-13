extends RefCounted
class_name MeshBirlestir
# ============================================================
# FAZ E: STATIK PARCALARI BIRLESTIRME
#
# Bir düğümün altındaki bütün MeshInstance3D parçalarını tek bir
# ArrayMesh içinde toplar. Malzeme başına bir yüzey (surface) olur.
# Böylece ev başına onlarca çizim çağrısı birkaç çağrıya iner.
#
# Kullanım: MeshBirlestir.birlestir(ev_dugumu)
# Çarpışma gövdelerine ve ışıklara dokunmaz.
# ============================================================

# ============================================================
# ALT AGACDAKI BUTUN GORSELLERI BIRLESTIR
# StaticBody icindeki MeshInstance'lar da dahildir; carpisma
# sekilleri yerinde kalir. Kule gibi cok parcali yapilar icin.
# Donen deger: birlestirilen gorsel sayisi.
# ============================================================
static func tumunu_birlestir(kok: Node3D) -> int:
	if kok == null:
		return 0
	var parcalar: Array = []
	_topla(kok, parcalar)
	if parcalar.is_empty():
		return 0

	var ters := kok.global_transform.affine_inverse()
	var gruplar: Dictionary = {}
	var malzemeler: Dictionary = {}
	for parca in parcalar:
		var mi := parca as MeshInstance3D
		if mi.mesh == null:
			continue
		var xform := ters * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var mat: Material = null
			if mi.material_override != null:
				mat = mi.material_override
			elif mi.get_surface_override_material(s) != null:
				mat = mi.get_surface_override_material(s)
			else:
				mat = mi.mesh.surface_get_material(s)
			var anahtar := 0
			if mat != null:
				anahtar = mat.get_instance_id()
				malzemeler[anahtar] = mat
			if not gruplar.has(anahtar):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				gruplar[anahtar] = st
			(gruplar[anahtar] as SurfaceTool).append_from(mi.mesh, s, xform)

	var birlesik := ArrayMesh.new()
	for anahtar in gruplar:
		var st: SurfaceTool = gruplar[anahtar]
		st.index()
		var diziler: Array = st.commit_to_arrays()
		if diziler.is_empty():
			continue
		var yuzey := birlesik.get_surface_count()
		birlesik.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, diziler)
		if malzemeler.has(anahtar):
			birlesik.surface_set_material(yuzey, malzemeler[anahtar])

	for parca in parcalar:
		var ebeveyn := (parca as Node).get_parent()
		if ebeveyn != null:
			ebeveyn.remove_child(parca)
		(parca as Node).queue_free()

	var sonuc := MeshInstance3D.new()
	sonuc.name = "BirlesikMesh"
	sonuc.mesh = birlesik
	kok.add_child(sonuc)
	return parcalar.size()


static func _topla(dugum: Node, liste: Array) -> void:
	for cocuk in dugum.get_children():
		if cocuk is MeshInstance3D:
			liste.append(cocuk)
		else:
			_topla(cocuk, liste)


static func birlestir(kok: Node3D) -> MeshInstance3D:
	if kok == null:
		return null

	# Malzeme kimliği -> SurfaceTool
	var gruplar: Dictionary = {}
	var malzemeler: Dictionary = {}
	var parcalar: Array = []

	for cocuk in kok.get_children():
		if cocuk is MeshInstance3D and cocuk.mesh != null:
			parcalar.append(cocuk)

	for parca in parcalar:
		var mi := parca as MeshInstance3D
		var mesh := mi.mesh
		for s in mesh.get_surface_count():
			var mat: Material = null
			if mi.material_override != null:
				mat = mi.material_override
			elif mi.get_surface_override_material(s) != null:
				mat = mi.get_surface_override_material(s)
			else:
				mat = mesh.surface_get_material(s)
			var anahtar := 0
			if mat != null:
				anahtar = mat.get_instance_id()
				malzemeler[anahtar] = mat
			if not gruplar.has(anahtar):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				gruplar[anahtar] = st
			var st2: SurfaceTool = gruplar[anahtar]
			st2.append_from(mesh, s, mi.transform)

	if gruplar.is_empty():
		return null

	var birlesik := ArrayMesh.new()
	for anahtar in gruplar:
		var st: SurfaceTool = gruplar[anahtar]
		st.index()
		var diziler: Array = st.commit_to_arrays()
		if diziler.is_empty():
			continue
		var yuzey := birlesik.get_surface_count()
		birlesik.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, diziler)
		if malzemeler.has(anahtar):
			birlesik.surface_set_material(yuzey, malzemeler[anahtar])

	# Eski parçaları kaldır.
	for parca in parcalar:
		parca.queue_free()
		kok.remove_child(parca)

	var sonuc := MeshInstance3D.new()
	sonuc.name = "BirlesikMesh"
	sonuc.mesh = birlesik
	sonuc.visibility_range_end = 260.0
	sonuc.visibility_range_end_margin = 20.0
	kok.add_child(sonuc)
	return sonuc
