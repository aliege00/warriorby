extends SceneTree
# ============================================================
# FAZ N TESTİ: PS2 STİLİ MODELLER
#
# Bu test sahneyi başsız (headless) kurar ve bütün görünür
# mesh'leri denetler:
#   1) Yasaklı hazır primitif (Capsule/Sphere/Cylinder/Torus/
#      Prism) yok.
#   2) Smooth normal / paylaşımlı vertex yok; her üçgen düz.
#   3) Üçgen sayıları ve bütçe aşımı tablosu yazılır.
#   4) Köylü ve şövalye tek skinned mesh + Skeleton3D kullanır.
#   5) LowPoly kütüphanesi düz normal üretir.
#
# GÖRSEL SONUÇ, DOKULARIN EKRANDAKİ GÖRÜNÜŞÜ VE TELEFON FPS'İ
# BURADA TEST EDİLEMEZ (GPU/X11 yok).
# ============================================================

const MODEL_KONTROL := preload("res://scripts/modeller/model_kontrol.gd")
const LOWPOLY := preload("res://scripts/modeller/lowpoly_insa.gd")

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

	# 1) LowPoly kütüphanesi kendi başına düz normal üretiyor mu?
	for mesh in [LOWPOLY.prizma_mesh(0.3, 0.4, 1.0, 8),
			LOWPOLY.piramit_mesh(0.5, 1.0, 6),
			LOWPOLY.kure_mesh(0.4, 6, 3),
			LOWPOLY.halka_mesh(0.5, 0.35, 0.1, 12)]:
		_kontrol("kütüphane mesh düz gölgeli", not MODEL_KONTROL._smooth_mu(mesh))
	_kontrol("8 kenarlı prizma üçgen bütçesi",
		LOWPOLY.ucgen_sayisi(LOWPOLY.prizma_mesh(0.3, 0.4, 1.0, 8)) <= 48)

	# 2) Sahneyi kur.
	var sahne: PackedScene = load("res://scenes/main.tscn")
	_kontrol("ana sahne yüklendi", sahne != null)
	if sahne == null:
		_sonuc()
		return
	var kok := sahne.instantiate()
	root.add_child(kok)
	for i in 8:
		await process_frame
	await physics_frame

	# 3) Bütün modelleri tara.
	var rapor: Dictionary = MODEL_KONTROL.tara(kok)
	_tablo_yaz(rapor)

	_kontrol("sahnede mesh var", int(rapor["mesh_sayisi"]) > 0)
	_kontrol("yasaklı hazır primitif yok", (rapor["yasakli"] as Array).is_empty())
	_kontrol("smooth / paylaşımlı vertex yok", (rapor["smooth"] as Array).is_empty())

	# 4) Bütçe aşımı yok.
	var asim: Array = rapor["butce_asimi"]
	_kontrol("model üçgen bütçeleri aşılmadı", asim.is_empty())
	for oge in asim:
		print("  BÜTÇE AŞIMI: %s [%s] %d > %d (+%d)" % [
			str(oge["ad"]), str(oge["kategori"]), int(oge["ucgen"]),
			int(oge["butce"]), int(oge["fazla"])])

	# 5) Karakterler: tek gövde mesh'i, skin ve 12 kemik.
	var koyluler := get_nodes_in_group("koyluler")
	var dusmanlar := get_nodes_in_group("dusmanlar")
	_kontrol("sahnede köylü var", koyluler.size() >= 5)
	_kontrol("sahnede şövalye var", dusmanlar.size() >= 1)
	var govde_hatasi := 0
	var kemik_hatasi := 0
	for grup in [koyluler, dusmanlar]:
		for k in grup:
			var iskelet := _bul(k, "Skeleton3D") as Skeleton3D
			if iskelet == null:
				govde_hatasi += 1
				continue
			if iskelet.get_bone_count() < 12:
				kemik_hatasi += 1
			var derili := 0
			for mi in _meshler(k):
				if mi.skin != null:
					derili += 1
			if derili != 1:
				govde_hatasi += 1
	_kontrol("her karakterde Skeleton3D + tek skinned gövde", govde_hatasi == 0)
	_kontrol("her iskelette en az 12 kemik", kemik_hatasi == 0)

	_sonuc()


func _bul(dugum: Node, sinif: String):
	if dugum.is_class(sinif):
		return dugum
	for cocuk in dugum.get_children():
		var alt = _bul(cocuk, sinif)
		if alt != null:
			return alt
	return null


func _meshler(dugum: Node) -> Array:
	var liste: Array = []
	if dugum is MeshInstance3D:
		liste.append(dugum)
	for cocuk in dugum.get_children():
		liste.append_array(_meshler(cocuk))
	return liste


func _tablo_yaz(rapor: Dictionary) -> void:
	print("")
	print("===== MODEL TABLOSU (FAZ N) =====")
	print("Mesh sayısı: %d   Toplam üçgen: %d" % [
		int(rapor["mesh_sayisi"]), int(rapor["toplam_ucgen"])])
	print("--- Sahip bazında toplam ---")
	var satirlar: Array = rapor["toplamlar"]
	satirlar.sort_custom(func(a, b): return int(a["ucgen"]) > int(b["ucgen"]))
	for oge in satirlar:
		var sinir := "-"
		if MODEL_KONTROL.BUTCE.has(str(oge["kategori"])):
			sinir = str(MODEL_KONTROL.BUTCE[str(oge["kategori"])])
		print("  %-5s %-24s %6d üçgen (bütçe %s)" % [
			str(oge["kategori"]), str(oge["ad"]), int(oge["ucgen"]), sinir])
	print("--- En büyük 15 mesh ---")
	var hepsi: Array = rapor["satirlar"]
	hepsi.sort_custom(func(a, b): return int(a["ucgen"]) > int(b["ucgen"]))
	for i in mini(15, hepsi.size()):
		var oge: Dictionary = hepsi[i]
		print("  %-28s %-16s %6d üçgen %s" % [
			str(oge["ad"]), str(oge["sinif"]), int(oge["ucgen"]),
			"SMOOTH" if bool(oge["smooth"]) else "düz"])
	print("=================================")
	print("")


func _sonuc() -> void:
	print("SONUC: ", "OK" if hata == 0 else "HATA", " (%d kontrol)" % kontrol)
	quit(0 if hata == 0 else 1)
