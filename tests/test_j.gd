extends SceneTree
# ============================================================
# MADEN KESME ZİNCİRİ TESTİ (headless, uçtan uca)
# Kazma seçimi -> cevher canı düşer -> cevher kırılır ->
# cevher parçaları düşer -> toplanınca envantere cevher girer.
# ============================================================

const EKONOMI := preload("res://scripts/ekonomi/ekonomi.gd")
const CEVHER := preload("res://scripts/dunya/cevher.gd")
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

	# 1) Kazma seçimi.
	var sahip := CharacterBody3D.new()
	kok.add_child(sahip)
	var kilic = KILIC.new()
	kilic.set("sahip", sahip)
	kok.add_child(kilic)
	await process_frame
	kilic.call("alet_degistir", "kazma")
	_kontrol("kazma seçildi", str(kilic.call("alet_adi")) == "kazma")
	_kontrol("kazma hasar çarpanı 1.35",
		is_equal_approx(float(kilic.get("hasar_carpani")), 1.35))

	# 2) Kazma vuruşu cevher canını düşürsün.
	var damar := CEVHER.new()
	kok.add_child(damar)
	await process_frame
	_kontrol("cevher canı dolu", is_equal_approx(float(damar.can), CEVHER.CAN))
	kilic.call("_hedefe_vur", damar, 20.0, Vector3.ZERO)
	_kontrol("kazma vuruşu can düşürdü", float(damar.can) < CEVHER.CAN)
	_kontrol("can 60 civarı", is_equal_approx(float(damar.can), CEVHER.CAN - 20.0))

	# 3) Cevher kırılsın, parçalar düşsün.
	damar.call("hasar_al", 100.0)
	await process_frame
	await process_frame
	_kontrol("cevher kırıldı", float(damar.can) <= 0.0)
	var parcalar: Array = []
	for c in kok.get_children():
		if c is Area3D and str(c.get("tur")) == "cevher":
			parcalar.append(c)
	_kontrol("cevher parçaları düştü", parcalar.size() == CEVHER.CEVHER_ADET)

	# 4) Parça toplanınca envantere cevher girsin.
	for p in parcalar:
		p.call("_giris", oyuncu_mock)
	await process_frame
	await process_frame
	_kontrol("envanterde cevher var",
		ekonomi.envanter_sayisi("cevher") == CEVHER.CEVHER_ADET)
	_kontrol("envanter metni cevher içerir",
		str(ekonomi.envanter_metni()).find("CEVHER") >= 0)

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)