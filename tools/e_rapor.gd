extends SceneTree
# FAZ E: düğüm sayısı raporu. Başsız (headless) çalışır.
# Çizim çağrısı sayısı yalnızca gerçek ekranda ölçülebilir.

func _initialize() -> void:
	call_deferred("_calis")


func _calis() -> void:
	var paket := load("res://scenes/main.tscn") as PackedScene
	var sahne: Node = paket.instantiate()
	root.add_child(sahne)
	for i in 4:
		await process_frame
	var dugum := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var cizim := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var nesne := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	print("RAPOR dugum=%d nesne=%d cizim=%d" % [dugum, nesne, cizim])
	quit(0)
