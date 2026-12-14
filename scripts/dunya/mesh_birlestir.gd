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
			_ekle(gruplar[anahtar] as SurfaceTool, mi.mesh, s, xform)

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


# ============================================================
# TEK YÜZEY EKLE
# SurfaceTool.append_from normalleri ölçekli dönüşümde bozar
# (ör. sarmaşık Vector3(1, 0.7, 0.45) ölçeği). Burada normaller
# ters-transpoz ile dönüştürülür; böylece düz gölge korunur.
# ============================================================
static func _ekle(st: SurfaceTool, mesh: Mesh, s: int,
		xform: Transform3D) -> void:
	var d: Array = mesh.surface_get_arrays(s)
	if d.size() <= Mesh.ARRAY_VERTEX or d[Mesh.ARRAY_VERTEX] == null:
		return
	var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
	if v.is_empty():
		return
	var n := PackedVector3Array()
	if d.size() > Mesh.ARRAY_NORMAL and d[Mesh.ARRAY_NORMAL] != null:
		n = d[Mesh.ARRAY_NORMAL]
	var uv := PackedVector2Array()
	if d.size() > Mesh.ARRAY_TEX_UV and d[Mesh.ARRAY_TEX_UV] != null:
		uv = d[Mesh.ARRAY_TEX_UV]
	var col := PackedColorArray()
	if d.size() > Mesh.ARRAY_COLOR and d[Mesh.ARRAY_COLOR] != null:
		col = d[Mesh.ARRAY_COLOR]
	var idx = d[Mesh.ARRAY_INDEX] if d.size() > Mesh.ARRAY_INDEX else null
	var ucg := PackedInt32Array()
	if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
		ucg = idx as PackedInt32Array
	else:
		for i in range(0, v.size() - 2, 3):
			ucg.append(i)
			ucg.append(i + 1)
			ucg.append(i + 2)
	var normal_basis := xform.basis.inverse().transposed()
	for t in ucg.size() / 3:
		for k in 3:
			var i := ucg[t * 3 + k]
			if n.size() > i:
				st.set_normal((normal_basis * n[i]).normalized())
			else:
				st.set_normal(Vector3.UP)
			st.set_uv(uv[i] if uv.size() > i else Vector2.ZERO)
			st.set_color(col[i] if col.size() > i else Color.WHITE)
			st.add_vertex(xform * v[i])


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
			_ekle(st2, mesh, s, mi.transform)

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
