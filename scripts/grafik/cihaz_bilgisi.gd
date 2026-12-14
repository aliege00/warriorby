extends RefCounted
class_name CihazBilgisi
# ============================================================
# FAZ M: CIHAZ BILGISI VE ON AYAR ONERISI
#
# Oyun acilirken GPU, Vulkan surumu ve RAM okunur. RAM'e gore
# grafik on ayari onerilir:
#   - 3 GB ve alti  -> dusuk  (2-3 GB telefonlar)
#   - 5 GB ve alti  -> orta
#   - daha fazlasi   -> yuksek
# Telefonda GPU adi ve Vulkan surumu de Ayarlar'da gosterilir.
# Bu yalnizca bir oneridir; kullanici Ayarlar'dan degistirebilir.
# ============================================================

const RAM_DUSUK_MB := 3500        # 3 GB'a kadar sayilir
const RAM_ORTA_MB := 5500         # 5 GB'a kadar sayilir


# --- Cihaz bilgisini oku ---
static func bilgi() -> Dictionary:
	var ram_mb := 0
	if OS.has_method("get_memory_info"):
		var bellek: Dictionary = OS.get_memory_info()
		ram_mb = int(float(bellek.get("physical", 0)) / 1048576.0)
	elif OS.has_method("get_static_memory_usage"):
		# Son care: statik bellek kullanimi. Fiziksel RAM kadar
		# dogru degildir, yalnizca bos deger kalmasin.
		ram_mb = int(OS.get_static_memory_usage() / 1048576.0)

	var gpu := str(RenderingServer.get_video_adapter_name()).strip_edges()
	var api := str(RenderingServer.get_video_adapter_api_version()).strip_edges()
	var surucu := " ".join(OS.get_video_adapter_driver_info())
	if gpu.is_empty():
		gpu = "bilinmiyor (headless)"

	return {
		"gpu": gpu,
		"api": api,
		"surucu": surucu,
		"ram_mb": ram_mb,
		"os": OS.get_name() + " " + OS.get_version(),
		"islemci": OS.get_processor_name(),
		"cekirdek": OS.get_processor_count(),
		"onerilen": onerilen_onayar(ram_mb),
	}


# --- RAM'e gore on ayar: 0 dusuk, 1 orta, 2 yuksek ---
static func onerilen_onayar(ram_mb: int) -> int:
	if ram_mb <= 0:
		return 1                     # okunamadi: guvenli orta
	if ram_mb <= RAM_DUSUK_MB:
		return 0
	if ram_mb <= RAM_ORTA_MB:
		return 1
	return 2


# --- Ayarlar panelinde gosterilecek tek satir ---
static func metin(bilgi: Dictionary) -> String:
	var ram_mb := int(bilgi.get("ram_mb", 0))
	var ram := ("%.1f GB" % (float(ram_mb) / 1024.0)) if ram_mb > 0 else "bilinmiyor"
	var onerilen: String = ["Düşük", "Orta", "Yüksek"][
		clampi(int(bilgi.get("onerilen", 1)), 0, 2)]
	return "GPU: %s | RAM: %s | %s" % [
		str(bilgi.get("gpu", "bilinmiyor")), ram, onerilen]
