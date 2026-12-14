extends RefCounted
class_name ModelKontrol
# ============================================================
# FAZ N: MODEL DOĞRULAMA ARACI
#
# Sahnede görünen bütün MeshInstance3D'leri tarar:
#   a) Yasaklı hazır primitif var mı?
#      Capsule, Sphere, Cylinder, Torus, Prism.
#   b) Paylaşımlı vertex ile smooth normal var mı?
#      Her üçgenin düz normali, vertex normaliyle karşılaştırılır.
#   c) Modelin üçgen sayısı ve bütçe aşımı.
# Sonucu tablo olarak döndürür. Yasaklı mesh ya da smooth yüzey
# varsa "gecerli" false olur (test BAŞARISIZ).
# ============================================================

const YASAKLI := ["CapsuleMesh", "SphereMesh", "CylinderMesh",
	"TorusMesh", "PrismMesh"]
const LOWPOLY := preload("res://scripts/modeller/lowpoly_insa.gd")

# Bütçe: kategori -> en fazla üçgen (FAZ N listesi).
const BUTCE := {
	"NPC": 3000,
	"Sovalye": 3500,
	"Ev": 1200,
	"Han": 3000,
	"Kule": 60000,
	"Agac": 200,
	"Kaya": 80,
	"Oyuncu kilici": 2500,
}


# --- Bütün sahneyi tara ---
static func tara(kok: Node) -> Dictionary:
	if kok == null:
		return {"gecerli": false, "satirlar": [], "hatalar": ["kök yok"]}
	var satirlar: Array = []
	var yasakli: Array = []
	var smooth: Array = []
	_gez(kok, satirlar, yasakli, smooth)

	# Kategori toplamları (aynı karakteri/evi tek satırda topla).
	var toplamlar: Dictionary = {}      # sahip id -> {ad, kategori, ucgen}
	for satir in satirlar:
		var sahip = satir.get("sahip", null)
		if sahip == null:
			continue
		var kimlik: int = sahip.get_instance_id()
		if not toplamlar.has(kimlik):
			toplamlar[kimlik] = {
				"ad": str(sahip.name),
				"kategori": str(satir["kategori"]),
				"ucgen": 0,
			}
		toplamlar[kimlik]["ucgen"] += int(satir["ucgen"])

	var butce_asimi: Array = []
	for kimlik in toplamlar:
		var oge: Dictionary = toplamlar[kimlik]
		var kategori := str(oge["kategori"])
		if not BUTCE.has(kategori):
			continue
		var sinir := int(BUTCE[kategori])
		if int(oge["ucgen"]) > sinir:
			butce_asimi.append({
				"ad": str(oge["ad"]),
				"kategori": kategori,
				"ucgen": int(oge["ucgen"]),
				"butce": sinir,
				"fazla": int(oge["ucgen"]) - sinir,
			})

	var toplam_ucgen := 0
	for satir in satirlar:
		toplam_ucgen += int(satir["ucgen"])
	return {
		"gecerli": yasakli.is_empty() and smooth.is_empty(),
		"satirlar": satirlar,
		"toplamlar": toplamlar.values(),
		"yasakli": yasakli,
		"smooth": smooth,
		"butce_asimi": butce_asimi,
		"mesh_sayisi": satirlar.size(),
		"toplam_ucgen": toplam_ucgen,
	}


# --- Alt ağacı gez ---
static func _gez(dugum: Node, satirlar: Array, yasakli: Array,
		smooth: Array) -> void:
	if dugum is MeshInstance3D:
		var mi := dugum as MeshInstance3D
		if mi.mesh != null:
			_satir_ekle(mi, satirlar, yasakli, smooth)
		# MultiMeshInstance3D ayrı sınıftır; alt düğümlere in.
	for cocuk in dugum.get_children():
		_gez(cocuk, satirlar, yasakli, smooth)


static func _satir_ekle(mi: MeshInstance3D, satirlar: Array, yasakli: Array,
		smooth: Array) -> void:
	var mesh := mi.mesh
	var sinif := mesh.get_class()
	var ucgen := LOWPOLY.ucgen_sayisi(mesh)
	var yumusak := _smooth_mu(mesh)
	var sahip = _sahip_bul(mi)
	var kategori := _kategori(sahip, mi)
	satirlar.append({
		"ad": str(mi.name),
		"sinif": sinif,
		"ucgen": ucgen,
		"smooth": yumusak,
		"kategori": kategori,
		"sahip": sahip,
	})
	if YASAKLI.has(sinif):
		yasakli.append("%s (%s, %d üçgen)" % [str(mi.name), sinif, ucgen])
	if yumusak:
		smooth.append(str(mi.name))


# --- Düz gölge denetimi ---
# Üçgenin kendi normali ile köşe normalleri aynı olmalı.
static func _smooth_mu(mesh: Mesh) -> bool:
	for s in mesh.get_surface_count():
		var d: Array = mesh.surface_get_arrays(s)
		if d.size() <= Mesh.ARRAY_NORMAL or d[Mesh.ARRAY_NORMAL] == null:
			continue
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = d[Mesh.ARRAY_NORMAL]
		var idx = d[Mesh.ARRAY_INDEX]
		var ucg := PackedInt32Array()
		if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
			ucg = idx as PackedInt32Array
		else:
			for i in range(0, v.size() - 2, 3):
				ucg.append(i)
				ucg.append(i + 1)
				ucg.append(i + 2)
		for t in ucg.size() / 3:
			var ia := ucg[t * 3]
			var ib := ucg[t * 3 + 1]
			var ic := ucg[t * 3 + 2]
			var yuz := (v[ib] - v[ia]).cross(v[ic] - v[ia])
			if yuz.length() < 0.000001:
				continue
			yuz = yuz.normalized()
			for i in [ia, ib, ic]:
				if n[i].length() < 0.001:
					continue
				if absf(yuz.dot(n[i].normalized())) < 0.985:
					return true
	return false


# --- Mesh'in ait olduğu karakter / bina ---
static func _sahip_bul(dugum: Node) -> Node:
	var ebeveyn := dugum.get_parent()
	while ebeveyn != null:
		if ebeveyn.is_in_group("koyluler") or ebeveyn.is_in_group("dusmanlar") \
				or ebeveyn.is_in_group("evler") \
				or ebeveyn.is_in_group("kesilebilir_agaclar") \
				or ebeveyn.is_in_group("kayalar"):
			return ebeveyn
		if str(ebeveyn.name).begins_with("Kule") \
				and not str(ebeveyn.name).begins_with("KuleHedef"):
			return ebeveyn
		if str(ebeveyn.name) == "Kilic":
			return ebeveyn
		ebeveyn = ebeveyn.get_parent()
	return null


static func _kategori(sahip, mi: MeshInstance3D) -> String:
	if sahip == null:
		return ""
	if sahip.is_in_group("koyluler"):
		return "NPC"
	if sahip.is_in_group("dusmanlar"):
		return "Sovalye"
	if sahip.is_in_group("evler"):
		return "Han" if str(sahip.name) == "Han" else "Ev"
	if sahip.is_in_group("kesilebilir_agaclar"):
		return "Agac"
	if sahip.is_in_group("kayalar"):
		return "Kaya"
	if str(sahip.name).begins_with("Kule"):
		return "Kule"
	if str(sahip.name) == "Kilic":
		return "Oyuncu kilici"
	return ""
