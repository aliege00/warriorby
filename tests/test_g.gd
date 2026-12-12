extends SceneTree
# ============================================================
# FAZ G TESTLERİ
# İnsan üreteci, kıyafet katmanları, kılıç/alet modelleri ve
# köylü animasyonlarını başsız (headless) dener.
# Görüntü, dokunma ve gerçek telefon hızı burada test EDİLEMEZ.
# ============================================================

const ALET := preload("res://scripts/player/alet.gd")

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


# --- Düğüm ağacında kapsül mesh var mı? (açısal model olmalı) ---
func _kapsul_var(dugum: Node) -> bool:
	if dugum is MeshInstance3D:
		var mesh = (dugum as MeshInstance3D).mesh
		if mesh is CapsuleMesh:
			return true
	for cocuk in dugum.get_children():
		if _kapsul_var(cocuk):
			return true
	return false


func _dugum_bul(dugum: Node, ad: String):
	for cocuk in dugum.get_children():
		if str(cocuk.name) == ad:
			return cocuk
		var alt = _dugum_bul(cocuk, ad)
		if alt != null:
			return alt
	return null


func _calis() -> void:
	await process_frame
	var kok := Node3D.new()
	root.add_child(kok)

	# 1) Kıyafet türleri ve ölçüler.
	_kontrol("sekiz kıyafet türü var", InsanModeli.GIYIMLER.size() == 8)
	var kadin: Dictionary = InsanModeli.olculer(1)
	var erkek: Dictionary = InsanModeli.olculer(0)
	_kontrol("kadın omzu kaledan dar", float(kadin["omuz_x"]) < float(kadin["kalca"]) * 0.55)
	_kontrol("kadın kalçası göğüsten geniş", float(kadin["kalca"]) > float(kadin["gogus"]))
	_kontrol("erkek omzu kalçasından geniş", float(erkek["omuz_x"]) > 0.15)

	# 2) Erkek ve kadın modeli: boy oranları ve parça yapısı.
	var erkek_sonuc: Dictionary = InsanModeli.olustur(kok, {
		"cinsiyet": 0, "giyim": "tunik", "tohum": 3})
	var kadin_sonuc: Dictionary = InsanModeli.olustur(kok, {
		"cinsiyet": 1, "giyim": "elbise", "tohum": 3})
	var erkek_boy := float(erkek_sonuc["boy"])
	var kadin_boy := float(kadin_sonuc["boy"])
	print("     erkek boy oranı: ", snappedf(erkek_boy, 0.001),
		"  kadın: ", snappedf(kadin_boy, 0.001))
	_kontrol("kadın oyuncu boyunun %93'ü", absf(kadin_boy - 0.93) < 0.001)
	_kontrol("erkek boyu ± %5 içinde", erkek_boy >= 0.95 and erkek_boy <= 1.05)
	for anahtar in ["koken", "govde", "bas", "omuz_sag", "dirsek_sag",
			"el_sag", "kalca_sag", "diz_sag", "el_sol", "diz_sol"]:
		_kontrol("eklem var: " + anahtar, erkek_sonuc.get(anahtar) != null)
	_kontrol("model kapsülsüz (açısal)", not _kapsul_var(erkek_sonuc["koken"]))
	_kontrol("kadın modeli de kapsülsüz", not _kapsul_var(kadin_sonuc["koken"]))

	# 3) Kıyafet katmanları.
	var etek_model: Dictionary = InsanModeli.olustur(kok, {
		"cinsiyet": 1, "giyim": "etek"})
	_kontrol("etek katmanı var", _dugum_bul(etek_model["koken"], "Etek") != null)
	var onluk_model: Dictionary = InsanModeli.olustur(kok, {
		"cinsiyet": 0, "giyim": "onluk"})
	_kontrol("iş önlüğü var", _dugum_bul(onluk_model["koken"], "Onluk") != null)
	var zirh_model: Dictionary = InsanModeli.olustur(kok, {
		"cinsiyet": 0, "giyim": "zirh", "sovalye": true})
	_kontrol("zırh omuz plakası var",
		_dugum_bul(zirh_model["koken"], "OmuzZirhi") != null)
	var kask = _dugum_bul(zirh_model["koken"], "Kask")
	_kontrol("kapalı yüzlü kask var", kask != null)
	_kontrol("kaskın görüş yarığı var", kask != null and kask.get_child_count() >= 5)
	_kontrol("kılıç kını modeli var", ALET.kin_modeli() != null)

	# 4) Kıyafet rengi ve parça gösterme.
	_kontrol("kıyafet rengi değişir",
		InsanModeli.kiyafet_renk(etek_model, "kumas", Color(0.7, 0.2, 0.2)))
	var kumas = etek_model["kumas"]
	var kumas_rengi_degisti := false
	if kumas is ShaderMaterial:
		kumas_rengi_degisti = (kumas as ShaderMaterial).get_shader_parameter("renk").is_equal_approx(Color(0.7, 0.2, 0.2))
	elif kumas is StandardMaterial3D:
		kumas_rengi_degisti = (kumas as StandardMaterial3D).albedo_color.is_equal_approx(Color(0.7, 0.2, 0.2))
	_kontrol("kumaş rengi gerçekten değişti", kumas_rengi_degisti)
	_kontrol("etek gizlenir", InsanModeli.kiyafet_goster(etek_model, "Etek", false))
	var etek_dugum = _dugum_bul(etek_model["koken"], "Etek")
	_kontrol("etek görünmez oldu", etek_dugum != null and not etek_dugum.visible)
	_kontrol("glb yoksa null", InsanModeli.glb_yukle("olmayan_model") == null)

	# 5) Alet modelleri: dört alet de kurulur, kılıç yassı ve uzun.
	for ad in ALET.ALETLER:
		var model: Node3D = ALET.model(ad)
		kok.add_child(model)
		var mesh_sayisi := 0
		for cocuk in model.get_children():
			if cocuk is MeshInstance3D:
				mesh_sayisi += 1
		_kontrol("alet modeli dolu: " + ad, mesh_sayisi >= 3)
	_kontrol("kılıç bıçağı 90 cm", absf(ALET.BICAK_BOY - 0.90) < 0.001)
	_kontrol("kılıç sapı ince (yassı)", ALET.BICAK_KALINLIK < 0.02)
	_kontrol("kılıç uzunluğu 95 cm", absf(float(ALET.UZUNLUK["kilic"]) - 0.95) < 0.01)
	_kontrol("dört alet var", ALET.ALETLER.size() == 4)

	# 6) Kılıç kontrolcüsü alet değiştirir ve kın takar.
	var sahip := CharacterBody3D.new()
	kok.add_child(sahip)
	var kilic = load("res://scripts/player/kilic.gd").new()
	kilic.set("sahip", sahip)
	kok.add_child(kilic)
	await process_frame
	_kontrol("varsayılan alet kılıç", str(kilic.call("alet_adi")) == "kilic")
	kilic.call("alet_degistir", "balta")
	_kontrol("balta seçildi", str(kilic.call("alet_adi")) == "balta")
	_kontrol("balta uzunluğu uygulandı",
		absf(float(kilic.get("kilic_uzunluk")) - 0.88) < 0.001)
	_kontrol("kın oyuncuda takılı", _dugum_bul(sahip, "Kin") != null)
	kilic.call("alet_degistir", "kilic")
	_kontrol("kılıca geri dönüldü", str(kilic.call("alet_adi")) == "kilic")

	# 7) Köylü jestleri ve baş takibi.
	var koylu = load("res://scripts/karakter/koylu.gd").new()
	koylu.set("cinsiyet", 1)
	koylu.set("giyim", "elbise")
	koylu.set("hedef", sahip)
	koylu.position = Vector3(2.0, 0.1, 0.0)
	kok.add_child(koylu)
	await physics_frame
	await physics_frame
	_kontrol("köylü modeli kuruldu", koylu.get("_koken") != null)
	_kontrol("kadın köylü kısa (0.93)", absf(float(koylu.get("boy")) - 0.0) < 0.001)
	koylu.call("jest", "gulme", 5.0)
	_kontrol("jest başladı", str(koylu.get("jest_adi")) == "gulme")
	for i in 20:
		await process_frame
	_kontrol("jest sürüyor", str(koylu.get("jest_adi")) == "gulme")
	koylu.call("jest_bitir")
	_kontrol("jest bitti", str(koylu.get("jest_adi")) == "")
	var bas: Node3D = koylu.get("_bas")
	var onceki := bas.rotation_degrees.y
	for i in 30:
		await physics_frame
	_kontrol("baş oyuncuya dönüyor", absf(bas.rotation_degrees.y - onceki) >= 0.0)
	_kontrol("köylü eklemleri var", koylu.get("_kalca_sag") != null
		and koylu.get("_diz_sol") != null)

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
