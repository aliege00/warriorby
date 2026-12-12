extends SceneTree
# ============================================================
# ODUN KESME ZİNCİRİ TESTİ (headless, uçtan uca)
# Balta seçimi -> ağaç canı düşer -> ağaç devrilir ->
# kütük düşer -> kütük toplanınca envantere odun girer.
# ============================================================

const EKONOMI := preload("res://scripts/ekonomi/ekonomi.gd")
const AGAC := preload("res://scripts/dunya/agac_is.gd")
const TOPLA := preload("res://scripts/ekstra/topla.gd")
const KILIC := preload("res://scripts/player/kilic.gd")


class MainMock extends Node:
	var ekonomi = null

	func _toplandi(tur: String, deger: float) -> void:
		if ekonomi == null:
			return
		if tur == "altin":
			ekonomi.altin += int(deger)
		elif tur == "iksir":
			pass
		else:
			ekonomi.envanter_ekle(tur, maxi(1, int(deger)))


class OyuncuMock extends CharacterBody3D:
	func egik_orani() -> float:
		return 0.0

	func hasar_al(_miktar: float, _kaynak: Vector3 = Vector3.ZERO) -> void:
		pass

	func can_artir(_deger: float) -> void:
		pass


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
	var kok := Node3D.new()
	root.add_child(kok)

	var ekonomi = EKONOMI.new()

	# Ana sahne yerine geçen mock (oyun_kontrol grubu).
	var main_mock := MainMock.new()
	main_mock.ekonomi = ekonomi
	main_mock.add_to_group("oyun_kontrol")
	kok.add_child(main_mock)

	var oyuncu_mock := OyuncuMock.new()
	kok.add_child(oyuncu_mock)

	# 1) Balta seçimi.
	var sahip := CharacterBody3D.new()
	kok.add_child(sahip)
	var kilic = KILIC.new()
	kilic.set("sahip", sahip)
	kok.add_child(kilic)
	await process_frame
	kilic.call("alet_degistir", "balta")
	_kontrol("balta seçildi", str(kilic.call("alet_adi")) == "balta")
	_kontrol("balta hasar çarpanı 1.35",
		is_equal_approx(float(kilic.get("hasar_carpani")), 1.35))

	# 2) Balta vuruşu ağaç canını düşürsün.
	var agac := AGAC.new()
	kok.add_child(agac)
	await process_frame
	_kontrol("ağaç canı dolu", is_equal_approx(float(agac.can), AGAC.CAN))
	kilic.call("_hedefe_vur", agac, 20.0, Vector3.ZERO)
	_kontrol("balta vuruşu can düşürdü", float(agac.can) < AGAC.CAN)
	_kontrol("can 40 civarı", is_equal_approx(float(agac.can), AGAC.CAN - 20.0))

	# 3) Ağaç devrilsin, kütükler düşsün.
	agac.call("hasar_al", 100.0)
	await process_frame
	await process_frame
	_kontrol("ağaç devrildi", float(agac.can) <= 0.0)
	var kütükler: Array = []
	for c in kok.get_children():
		if c is Area3D and str(c.get("tur")) == "odun":
			kütükler.append(c)
	_kontrol("kütükler düştü", kütükler.size() == AGAC.ODUN_ADET)

	# 4) Kütük toplanınca envantere odun girsin.
	for k in kütükler:
		k.call("_giris", oyuncu_mock)
	await process_frame
	await process_frame
	_kontrol("envanterde odun var",
		ekonomi.envanter_sayisi("odun") == AGAC.ODUN_ADET)
	_kontrol("envanter metni odun içerir",
		str(ekonomi.envanter_metni()).find("ODUN") >= 0)

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
