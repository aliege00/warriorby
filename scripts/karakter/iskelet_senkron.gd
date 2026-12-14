extends Node
# ============================================================
# FAZ N: İSKELET SENKRONU
#
# Karakter animasyonu eskisi gibi görünmez eklem düğümlerini
# döndürür. Bu düğüm, aynı hareketi Skeleton3D kemiklerine
# yazar. Böylece görünen tek skinned mesh iskeleti izler;
# mevcut animasyon, vuruş ve IK kodu bozulmaz.
# ============================================================

var iskelet: Skeleton3D = null
# Her kayıt: {"i": kemik indeksi, "dugum": Node3D, "dinlenme": Vector3}
var kemikler: Array = []


func _process(_delta: float) -> void:
	if iskelet == null or not is_instance_valid(iskelet):
		return
	# Görünmeyen uzak karakterde kemik yazımı yapılmaz.
	var kok := get_parent() as Node3D
	if kok != null and not kok.is_visible_in_tree():
		return
	for kayit in kemikler:
		var dugum = kayit["dugum"]
		if dugum == null or not is_instance_valid(dugum):
			continue
		var i: int = int(kayit["i"])
		iskelet.set_bone_pose_position(i,
			dugum.position - (kayit["dinlenme"] as Vector3))
		iskelet.set_bone_pose_rotation(i, dugum.quaternion)
		iskelet.set_bone_pose_scale(i, Vector3.ONE)
