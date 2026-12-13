extends SceneTree
# ============================================================
# TEST Q: UZAK KOYLU SEYREK CALISIR, YAKIN KOYLU HER KARE CALISIR
# Dusmandaki ayni yontem koylu icin de gecerli mi?
# Sayilar basiliyor; kural bozulursa test duser.
# ============================================================


func _initialize() -> void:
	call_deferred("_calis")


func _calis() -> void:
	await process_frame
	var sahne = load("res://scenes/main.tscn").instantiate()
	root.add_child(sahne)
	paused = false
	for i in 10:
		await process_frame
	sahne.gun_dongusu.call("prolog_bitir")

	# Fizigi calisan ilk koyluyu al.
	var k = null
	for koylu in sahne.koyluler:
		if koylu != null and is_instance_valid(koylu) and koylu.is_physics_processing():
			k = koylu
			break
	if k == null:
		print("HATA calisan koylu yok")
		quit(1)
		return

	var oyuncu = sahne.oyuncu
	k.hedef = oyuncu

	# 1) Uzak koylu: 3 cagri -> 1 tam calisma.
	k.global_position = oyuncu.global_position + Vector3(0.0, 0.0, 40.0)
	await process_frame
	k._seyrek_calisma = 0
	k._seyrek = 0
	for i in 3:
		k.call("_physics_process", 1.0 / 60.0)
	var uzak: int = k._seyrek_calisma
	print("uzak koylu: 3 cagride ", uzak, " tam calisma")

	# 2) Yakina gel: 3 cagri -> 3 tam calisma.
	k.global_position = oyuncu.global_position + Vector3(0.0, 0.0, 4.0)
	await process_frame
	k._seyrek_calisma = 0
	for i in 3:
		k.call("_physics_process", 1.0 / 60.0)
	var yakin: int = k._seyrek_calisma
	print("yakin koylu: 3 cagride ", yakin, " tam calisma")

	var hata := 0
	if uzak != 1:
		hata += 1
		print("HATA uzak koylu 1 kez calismaliydi")
	if yakin != 3:
		hata += 1
		print("HATA yakin koylu 3 kez calismaliydi")
	if hata == 0:
		print("SONUC: OK (2 kontrol)")
	else:
		print("SONUC: HATA (", hata, " / 2)")
	quit(0 if hata == 0 else 1)
