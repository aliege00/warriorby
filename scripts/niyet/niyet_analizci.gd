extends RefCounted
# ============================================================
# FAZ D2: NİYET ANALİZCİ (soyut taban sınıf)
# Bir metnin niyet kategorisini bulur.
# Bu sınıf doğrudan kullanılmaz; iki arka uç ondan türer:
#   1) KarakterNgramAnalizci — modelsiz, her zaman çalışır.
#   2) EmbeddingAnalizci — Faz D3 (isteğe bağlı).
# Her arka uç şu sözlüğü döndürür:
#   {
#     "kategori": String,          # en iyi kategori
#     "benzerlik": float,          # 0..1
#     "ikinci_kategori": String,   # ikinci en iyi
#     "ikinci_benzerlik": float,
#     "anlasildi": bool,
#     "olumsuz": bool,             # olumsuzluk yakalandı mı
#     "kaynak": String             # hangi arka uç
#   }
# ============================================================

# Alt sınıflar bunu doldurur.
func analiz(_metin: String) -> Dictionary:
	return {
		"kategori": "ilgisiz",
		"benzerlik": 0.0,
		"ikinci_kategori": "ilgisiz",
		"ikinci_benzerlik": 0.0,
		"anlasildi": false,
		"olumsuz": false,
		"kaynak": "yok",
	}


# Arka uç kullanıma hazır mı? (model dosyası var mı, vektörler yüklendi mi?)
func hazir_mi() -> bool:
	return false


# Ayarlarda gösterilecek ad.
func ad() -> String:
	return "Yok"
