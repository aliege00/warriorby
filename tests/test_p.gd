extends SceneTree
# ============================================================
# TEST P: UZAK DUSMAN SEYREK CALISIR, YAKIN DUSMAN HER KARE CALISIR
# Sayilar basiliyor; kural bozulursa test duser.
# ============================================================


func _initialize() -> void:
	call_deferred("_calis")


class OyuncuMock extends CharacterBody3D:
	func _ready() -> void:
		pass


func _calis() -> void:
	await process_frame
	var kok := Node3D.new()
	root.add_child(kok)

	var oyuncu := OyuncuMock.new()
	oyuncu.position = Vector3.ZERO
	kok.add_child(oyuncu)

	var d = load("res://scripts/enemy/dusman.gd").new()
	d.position = Vector3(0.0, 0.0, 300.0)
	kok.add_child(d)
	await process_frame
	d.hedef = oyuncu
	await process_frame

	# 1) Uzak dusman: 3 cagri -> 1 tam calisma.
	d._seyrek_calisma = 0
	d._seyrek = 0
	for i in 3:
		d.call("_physics_process", 1.0 / 60.0)
	var uzak: int = d._seyrek_calisma
	print("uzak dusman: 3 cagride ", uzak, " tam calisma")

	# 2) Yakina gel: 3 cagri -> 3 tam calisma.
	d.position = Vector3(0.0, 0.0, 5.0)
	d._seyrek_calisma = 0
	for i in 3:
		d.call("_physics_process", 1.0 / 60.0)
	var yakin: int = d._seyrek_calisma
	print("yakin dusman: 3 cagride ", yakin, " tam calisma")

	var hata := 0
	if uzak != 1:
		hata += 1
		print("HATA uzak dusman 1 kez calismaliydi")
	if yakin != 3:
		hata += 1
		print("HATA yakin dusman 3 kez calismaliydi")
	if hata == 0:
		print("SONUC: OK (2 kontrol)")
	else:
		print("SONUC: HATA (", hata, " / 2)")
	quit(0 if hata == 0 else 1)
