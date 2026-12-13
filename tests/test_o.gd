extends SceneTree
# ============================================================
# TEST O: GORUS MESAFESI ILE YUKLEME MESAFESI AYNI MI?
#
# Amac: agac ve kayalar gorunmez oldugu mesafede yuklensin.
# Boylece sinirda ani belirme veya ani kaybolma olmaz.
#
# Yontem: oyuncu 2 m adimlarla yurur. Her adimda yuklu parca
# listesi karsilastirilir:
#   - yeni yuklenen parcanin en yakin noktasi kac metre?
#   - silinen parcanin en yakin noktasi kac metre?
# Sayilar basiliyor; sinir ihlali testi dusurur.
# ============================================================

const DUNYA := preload("res://scripts/dunya/dunya_dilimi.gd")
const ADIM := 2.0
const BASLANGIC := -160.0
const BITIS := 160.0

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


# --- Parcanin en yakin noktasina uzaklik (test kendi hesaplar) ---
func _en_yakin(konum: Vector3, koord: Vector2i) -> float:
	var yari := DUNYA.CHUNK_BOYU * 0.5
	var merkez := Vector2(
		(float(koord.x) + 0.5) * DUNYA.CHUNK_BOYU,
		(float(koord.y) + 0.5) * DUNYA.CHUNK_BOYU)
	var dx := maxf(absf(konum.x - merkez.x) - yari, 0.0)
	var dz := maxf(absf(konum.z - merkez.y) - yari, 0.0)
	return Vector2(dx, dz).length()


func _calis() -> void:
	await process_frame
	var kok := Node3D.new()
	root.add_child(kok)
	DUNYA.kur(kok, [], [])
	await process_frame

	var gorus: float = float(DUNYA.GORUS_MESAFESI)
	var yukleme: float = float(DUNYA.YUKLEME_MESAFESI)
	var bosaltma: float = float(DUNYA.BOSALTMA_MESAFESI)
	print("GORUS ", gorus, " | YUKLEME ", yukleme, " | BOSALTMA ", bosaltma)

	var en_yakin_yukleme := 1.0e9
	var en_yakin_silme := 1.0e9
	var yuklenen := 0
	var silinen := 0
	# Baslangic parcalari olcume girmez: oyuncu parcanin icinde duruyor.
	var pos := Vector3(BASLANGIC, 0.0, 0.0)
	DUNYA.guncelle(pos)
	var adet := int((BITIS - BASLANGIC) / ADIM)
	for i in adet + 1:
		pos = Vector3(BASLANGIC + float(i) * ADIM, 0.0, 0.0)
		var onceki: Array = DUNYA.yuklu_koordlar()
		DUNYA.guncelle(pos)
		var sonra: Array = DUNYA.yuklu_koordlar()
		for k in sonra:
			if onceki.has(k):
				continue
			yuklenen += 1
			en_yakin_yukleme = minf(en_yakin_yukleme, _en_yakin(pos, k))
		for k in onceki:
			if sonra.has(k):
				continue
			silinen += 1
			en_yakin_silme = minf(en_yakin_silme, _en_yakin(pos, k))

	print("yuklenen parca ", yuklenen, " | silinen parca ", silinen)
	print("en yakin yukleme mesafesi %.2f m" % en_yakin_yukleme)
	print("en yakin silme mesafesi  %.2f m" % en_yakin_silme)
	print("yuklu parca sayisi ", DUNYA.parca_sayisi())

	# 1) Yukleme yaricapi gorus mesafesiyle ayni.
	_kontrol("yukleme mesafesi gorus mesafesine esit",
		is_equal_approx(yukleme, gorus))
	# 2) Parca, gorus mesafesinin icinde yuklenmez.
	_kontrol("yeni parca gorus mesafesinde veya otesinde yuklenir",
		en_yakin_yukleme >= gorus - ADIM)
	# 3) Silme, parca gorunmez olduktan sonra olur.
	_kontrol("parca gorunmez olduktan sonra silinir",
		en_yakin_silme > gorus)
	# 4) Yuklu agac/kaya dugumlerinde yumusak silinme ayari var.
	var fade := 0
	var mesafe_ok := true
	var yumusak_ok := true
	var kok_dugum := get_first_node_in_group("dunya_parcalari")
	_kontrol("dunya parca koku var", kok_dugum != null)
	for dugum in kok_dugum.get_children() if kok_dugum != null else []:
		for alt in dugum.get_children():
			if not (alt is MultiMeshInstance3D):
				continue
			if alt.visibility_range_end <= 0.0:
				continue
			fade += 1
			if alt.visibility_range_end > gorus + 0.01:
				mesafe_ok = false
			if alt.visibility_range_fade_mode \
					!= GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF:
				yumusak_ok = false
			if alt.visibility_range_end_margin < 10.0:
				yumusak_ok = false
	print("yumusak silinen dugum ", fade)
	_kontrol("agac ve kaya dugumleri var", fade > 0)
	_kontrol("dugumler gorus mesafesinde siliniyor", mesafe_ok)
	_kontrol("dugumler yumusakca siliniyor (fade + pay)", yumusak_ok)

	await process_frame
	if hata == 0:
		print("SONUC: OK (", kontrol, " kontrol)")
	else:
		print("SONUC: HATA (", hata, " / ", kontrol, ")")
	quit(0 if hata == 0 else 1)
