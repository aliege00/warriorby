extends RefCounted
class_name KarakterUretici
# ============================================================
# FAZ N: İSKELETLİ KARAKTER ÜRETECİ
#
# InsanModeli'nin kurduğu görünmez eklem düğümlerini ve parça
# mesh'lerini alır:
#   1) Ortak iskeleti (Skeleton3D) kurar: kalça, bel, göğüs,
#      boyun, baş, omuz, üst kol, ön kol, el, uyluk, kaval, ayak.
#   2) Bütün gövde parçalarını TEK skinned mesh içinde birleştirir.
#   3) Her parçayı en yakın eklem kemiğine %100 ağırlıkla bağlar.
#   4) İskeletSenkron ile mevcut animasyon düğümlerini kemiğe yazar.
#
# Kıyafet katmanları (etek, önlük, pelerin, omuz zırhı, kask) ayrı
# görünür parça kalır; Ayarlar/kıyafet kodu onları gizleyebilsin.
# ============================================================

const SENKRON := preload("res://scripts/karakter/iskelet_senkron.gd")
const LOWPOLY := preload("res://scripts/modeller/lowpoly_insa.gd")


# ============================================================
# ANA GİRİŞ
# kemikler: [{"ad", "ebeveyn", "dugum"}], ebeveyn önce gelmeli.
# atlanan: birlestirmeye girmeyecek düğüm adları.
# ============================================================
static func birlestir(koken: Node3D, kemikler: Array, atlanan: Array,
		malzeme: Material) -> Dictionary:
	if koken == null or kemikler.is_empty():
		return {}

	var iskelet := Skeleton3D.new()
	iskelet.name = "Iskelet"
	koken.add_child(iskelet)

	var dugum_kemik: Dictionary = {}      # dugum instance id -> kemik indeksi
	var kemik_adlari: Array = []
	for i in kemikler.size():
		var kayit: Dictionary = kemikler[i]
		var dugum: Node3D = kayit["dugum"]
		iskelet.add_bone(str(kayit["ad"]))
		iskelet.set_bone_parent(i, int(kayit.get("ebeveyn", -1)))
		iskelet.set_bone_rest(i,
			Transform3D(Basis.IDENTITY, dugum.position))
		dugum_kemik[dugum.get_instance_id()] = i
		kemik_adlari.append(str(kayit["ad"]))

	# Dinlenme (rest) dünya dönüşümleri: skin bind pose için.
	var dinlenme: Array = []
	for i in kemikler.size():
		dinlenme.append(iskelet.get_bone_global_rest(i))

	# 1) Gövde parçalarını tek mesh'e topla.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meshler: Array = []
	_topla(koken, meshler, atlanan)
	var koken_ters := koken.global_transform.affine_inverse()
	var yuz := 0
	var islenen := 0

	for dugum in meshler:
		var mi := dugum as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var kemik := _kemik_bul(mi, dugum_kemik)
		if kemik < 0:
			continue
		var bind: Transform3D = dinlenme[kemik]
		var yerel := koken_ters * mi.global_transform
		var xform := bind.affine_inverse() * yerel
		var mat_rengi := _malzeme_rengi(mi)
		var islenen_yuzey := false

		for s in mi.mesh.get_surface_count():
			var d: Array = mi.mesh.surface_get_arrays(s)
			if d.size() <= Mesh.ARRAY_VERTEX:
				continue
			var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
			if v.is_empty():
				continue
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
				for k in range(0, v.size() - 2, 3):
					ucg.append(k)
					ucg.append(k + 1)
					ucg.append(k + 2)
			var sayi := ucg.size() / 3
			for t in sayi:
				var ia := ucg[t * 3]
				var ib := ucg[t * 3 + 1]
				var ic := ucg[t * 3 + 2]
				var a := xform * v[ia]
				var b := xform * v[ib]
				var c := xform * v[ic]
				# Düz normal her zaman üçgen geometrisinden hesaplanır;
				# ölçek bozuk olsa da vertex normali yüz normaline eşit kalır.
				var normal := (b - a).cross(c - a)
				if normal.length() < 0.000001:
					continue
				normal = normal.normalized()
				# Yönü kaynak normalin ortalama yönüyle aynı yap.
				if n.size() > ic:
					var mn := (xform.basis * n[ia]
						+ xform.basis * n[ib]
						+ xform.basis * n[ic]) / 3.0
					if mn.length() > 0.0001 and normal.dot(mn) < 0.0:
						normal = -normal
				yuz += 1
				var h := fposmod(sin(float(yuz) * 12.9898) * 43758.5453, 1.0)
				var ton := lerpf(0.94, 1.06, h)
				var renk := Color(mat_rengi.r * ton, mat_rengi.g * ton,
					mat_rengi.b * ton, mat_rengi.a)
				if col.size() > ic:
					renk = renk * col[ia]
				var uva := _uv(v[ia], uv, ia, normal)
				var uvb := _uv(v[ib], uv, ib, normal)
				var uvc := _uv(v[ic], uv, ic, normal)
				for ucgen in [[a, uva], [b, uvb], [c, uvc]]:
					st.set_normal(normal)
					st.set_color(renk)
					st.set_uv(ucgen[1])
					st.set_bones(PackedInt32Array([kemik, 0, 0, 0]))
					st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
					st.add_vertex(ucgen[0])
			if sayi > 0:
				islenen_yuzey = true

		if islenen_yuzey:
			islenen += 1
			# Eski parça artık çizilmesin, düğüm ağacında da kalmasın.
			var ebeveyn := mi.get_parent()
			if ebeveyn != null:
				ebeveyn.remove_child(mi)
			mi.queue_free()

	# 2) Tek skinned mesh.
	var mesh := st.commit()
	var govde_mesh := MeshInstance3D.new()
	govde_mesh.name = "GovdeMesh"
	govde_mesh.mesh = mesh
	govde_mesh.material_override = malzeme
	var skin := Skin.new()
	for i in kemikler.size():
		skin.add_bind(i, (dinlenme[i] as Transform3D).affine_inverse())
	govde_mesh.skin = skin
	govde_mesh.skeleton = NodePath("..")
	govde_mesh.transform = Transform3D.IDENTITY
	iskelet.add_child(govde_mesh)

	# 3) Kemik senkronu.
	var senkron = SENKRON.new()
	senkron.name = "IskeletSenkron"
	senkron.set("iskelet", iskelet)
	var kayitlar: Array = []
	for i in kemikler.size():
		var dugum: Node3D = kemikler[i]["dugum"]
		kayitlar.append({"i": i, "dugum": dugum,
			"dinlenme": (kemikler[i]["dugum"] as Node3D).position})
	senkron.set("kemikler", kayitlar)
	koken.add_child(senkron)

	return {
		"iskelet": iskelet,
		"mesh": govde_mesh,
		"kemik_sayisi": kemikler.size(),
		"kemik_adlari": kemik_adlari,
		"kaynak_parca": islenen,
		"ucgen": LOWPOLY.ucgen_sayisi(mesh),
	}


# --- Alt ağaçtaki mesh'leri topla; atlanan kıyafetleri geç ---
static func _topla(dugum: Node, liste: Array, atlanan: Array) -> void:
	for cocuk in dugum.get_children():
		if atlanan.has(str(cocuk.name)):
			continue
		if cocuk is MeshInstance3D:
			liste.append(cocuk)
		else:
			_topla(cocuk, liste, atlanan)


# --- Mesh'in bağlı olduğu eklem kemiği ---
static func _kemik_bul(dugum: Node, dugum_kemik: Dictionary) -> int:
	var ebeveyn := dugum.get_parent()
	while ebeveyn != null:
		var kimlik := ebeveyn.get_instance_id()
		if dugum_kemik.has(kimlik):
			return int(dugum_kemik[kimlik])
		ebeveyn = ebeveyn.get_parent()
	return -1


static func _malzeme_rengi(mi: MeshInstance3D) -> Color:
	var m: Material = mi.material_override
	if m == null and mi.mesh.get_surface_count() > 0:
		m = mi.mesh.surface_get_material(0)
	if m is ShaderMaterial:
		var c = (m as ShaderMaterial).get_shader_parameter("renk")
		if c is Color:
			return c
	if m is StandardMaterial3D:
		var s := m as StandardMaterial3D
		if s.vertex_color_use_as_albedo:
			return Color.WHITE
		return s.albedo_color
	return Color.WHITE


static func _uv(nokta: Vector3, uv: PackedVector2Array, i: int,
		normal: Vector3) -> Vector2:
	if uv.size() > i:
		return uv[i]
	var n := normal.abs()
	if n.y >= n.x and n.y >= n.z:
		return Vector2(nokta.x, nokta.z) * 2.0
	if n.x >= n.z:
		return Vector2(nokta.z, nokta.y) * 2.0
	return Vector2(nokta.x, nokta.y) * 2.0
