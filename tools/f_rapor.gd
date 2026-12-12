extends SceneTree
# FAZ F: sahne kontrol raporu. Başsız (headless) çalışır.
# Görüntü ve dokunma burada test edilemez.

const DUNYA_DILIMI := preload("res://scripts/dunya/dunya_dilimi.gd")

func _initialize() -> void:
	call_deferred("_calis")


func _calis() -> void:
	var paket := load("res://scenes/main.tscn") as PackedScene
	var sahne: Node = paket.instantiate()
	root.add_child(sahne)
	for i in 4:
		await process_frame
	sahne.call("_oyun_istendi", "hikaye", 0)
	for i in 6:
		await process_frame
	var dugum := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var nesne := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var koylu := 0
	var koyluler = sahne.get("koyluler")
	if koyluler is Array:
		koylu = koyluler.size()
	var saat := -1.0
	if sahne.get("gun_dongusu") != null:
		saat = float(sahne.get("gun_dongusu").call("saat"))
	var kinli := false
	if sahne.get("kilic") != null:
		kinli = bool(sahne.get("kilic").call("kinli_mi"))
	print("RAPOR dugum=%d nesne=%d koylu=%d saat=%.2f kinli=%s parca=%d" % [
		dugum, nesne, koylu, saat, str(kinli),
		int(DUNYA_DILIMI.parca_sayisi())])
	quit(0)
