extends RefCounted
class_name LowPolyInsa
# ============================================================
# FAZ N: PS2 TARZI AÇISAL MODEL KÜTÜPHANESİ
#
# Tüm görünür modeller bu kütüphaneden üretilir. Hazır yuvarlak
# primitifler (SphereMesh, CylinderMesh, CapsuleMesh, TorusMesh,
# PrismMesh) kullanılmaz.
#
# Kurallar:
#   - Her yüz kendi normaline sahip (vertex paylaşılmaz, smooth yok).
#   - Yüz başına hafif renk farkı (pişmiş ışık) vertex rengine yazılır.
#   - Gövde kesitleri 6-8, kafa 8-10 kenarlı.
#   - Karakterler için tek mesh + kemik ağırlığı (Skeleton3D).
# ============================================================

# --- Yüz tonu: her yüz azıcık farklı (el boyaması hissi) ---
const TON_ALTI := 0.93
const TON_UST := 1.07


# ============================================================
# MESH PARÇASI ÜRETİCİ (tek mesh içinde birleştirir)
# ============================================================
class Parca:
	var st: SurfaceTool
	var renk := Color.WHITE
	var kemik := -1                 # -1 = kemiksiz, >= 0 = Skeleton3D indeksi
	var uv_olcek := 2.0
	var _yuz := 0

	func _init() -> void:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func renk_ayarla(yeni: Color) -> void:
		renk = yeni

	func kemik_ayarla(yeni: int) -> void:
		kemik = yeni

	# --- Tek üçgen: düz normal + yüz tonu + kemik ---
	func _ucgen(a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
		# Godot'ta ön yüz sarımı: çapraz çarpım normalin tersi.
		var cr := (b - a).cross(c - a)
		if cr.dot(normal) > 0.0:
			var gecici := b
			b = c
			c = gecici
		_yuz += 1
		# Gerçek yüz normali: eğik yüzlerde (koni, küre) verilen
		# yaklaşık normal değil, üçgenin kendi normali kullanılır.
		var duz := (b - a).cross(c - a).normalized()
		if duz.dot(normal) < 0.0:
			duz = -duz
		normal = duz
		var h := fposmod(sin(float(_yuz) * 12.9898) * 43758.5453, 1.0)
		var carpan := lerpf(TON_ALTI, TON_UST, h)
		var yuz_rengi := Color(renk.r * carpan, renk.g * carpan,
			renk.b * carpan, renk.a)
		var uv_a := _uv(a, normal)
		var uv_b := _uv(b, normal)
		var uv_c := _uv(c, normal)
		# Not: normal artık üçgenin düz normalidir.
		for nokta in [[a, uv_a], [b, uv_b], [c, uv_c]]:
			st.set_normal(normal)
			st.set_color(yuz_rengi)
			st.set_uv(nokta[1])
			if kemik >= 0:
				st.set_bones(PackedInt32Array([kemik, 0, 0, 0]))
				st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
			st.add_vertex(nokta[0])

	# --- Yüz için düz UV (baskın eksene göre) ---
	func _uv(nokta: Vector3, normal: Vector3) -> Vector2:
		var n := normal.abs()
		if n.y >= n.x and n.y >= n.z:
			return Vector2(nokta.x, nokta.z) * uv_olcek
		if n.x >= n.z:
			return Vector2(nokta.z, nokta.y) * uv_olcek
		return Vector2(nokta.x, nokta.y) * uv_olcek

	# --- Dörtgen iki üçgen ---
	func _dortgen(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
			normal: Vector3) -> void:
		_ucgen(a, b, c, normal)
		_ucgen(a, c, d, normal)

	# --- Kutu: 8 köşe, 12 üçgen, düz yüzler ---
	func kutu(boyut: Vector3, konum: Vector3 = Vector3.ZERO,
			donus: Vector3 = Vector3.ZERO) -> void:
		var yari := boyut * 0.5
		var kok := Transform3D(Basis.from_euler(donus), konum)
		var p := [
			kok * Vector3(-yari.x, -yari.y, -yari.z),
			kok * Vector3(yari.x, -yari.y, -yari.z),
			kok * Vector3(yari.x, yari.y, -yari.z),
			kok * Vector3(-yari.x, yari.y, -yari.z),
			kok * Vector3(-yari.x, -yari.y, yari.z),
			kok * Vector3(yari.x, -yari.y, yari.z),
			kok * Vector3(yari.x, yari.y, yari.z),
			kok * Vector3(-yari.x, yari.y, yari.z),
		]
		var on := (kok.basis * Vector3(0, 0, 1)).normalized()
		var arka := -on
		var sag := (kok.basis * Vector3(1, 0, 0)).normalized()
		var sol := -sag
		var ust := (kok.basis * Vector3(0, 1, 0)).normalized()
		var alt := -ust
		_dortgen(p[4], p[5], p[6], p[7], on)
		_dortgen(p[1], p[0], p[3], p[2], arka)
		_dortgen(p[5], p[1], p[2], p[6], sag)
		_dortgen(p[0], p[4], p[7], p[3], sol)
		_dortgen(p[3], p[7], p[6], p[2], ust)
		_dortgen(p[0], p[1], p[5], p[4], alt)

	# --- Prizma: n kenarlı, üst/alt yarıçaplı (silindir yerine) ---
	func prizma(ust_r: float, alt_r: float, boy: float, kenar: int = 6,
			konum: Vector3 = Vector3.ZERO, donus: Vector3 = Vector3.ZERO,
			ust_kapak: bool = true, alt_kapak: bool = true) -> void:
		var n: int = clampi(kenar, 3, 8)
		var kok := Transform3D(Basis.from_euler(donus), konum)
		var yari := boy * 0.5
		var alt: Array = []
		var ust: Array = []
		for i in n:
			var a := TAU * float(i) / float(n)
			alt.append(kok * Vector3(cos(a) * alt_r, -yari, sin(a) * alt_r))
			ust.append(kok * Vector3(cos(a) * ust_r, yari, sin(a) * ust_r))
		for i in n:
			var j := (i + 1) % n
			var a := TAU * (float(i) + 0.5) / float(n)
			var normal := (kok.basis * Vector3(cos(a), 0.0, sin(a))).normalized()
			_dortgen(alt[i], alt[j], ust[j], ust[i], normal)
		if ust_kapak and ust_r > 0.0001:
			var merkez := kok * Vector3(0.0, yari, 0.0)
			var ust_n := (kok.basis * Vector3.UP).normalized()
			for i in n:
				_ucgen(merkez, ust[i], ust[(i + 1) % n], ust_n)
		if alt_kapak and alt_r > 0.0001:
			var merkez := kok * Vector3(0.0, -yari, 0.0)
			var alt_n := (kok.basis * Vector3.DOWN).normalized()
			for i in n:
				_ucgen(merkez, alt[(i + 1) % n], alt[i], alt_n)

	# --- Piramit / koni (4-8 kenar) ---
	func piramit(yaricap: float, boy: float, kenar: int = 4,
			konum: Vector3 = Vector3.ZERO,
			donus: Vector3 = Vector3.ZERO) -> void:
		prizma(0.001, yaricap, boy, kenar, konum, donus, false, true)

	# --- Açısal küre (kafa, meyve, alev): 6-10 kenar, 3-5 halka ---
	func kure(yaricap: float, kenar: int = 8, halka: int = 4,
			konum: Vector3 = Vector3.ZERO,
			donus: Vector3 = Vector3.ZERO,
			olcek: Vector3 = Vector3.ONE) -> void:
		var n: int = clampi(kenar, 6, 10)
		var h: int = clampi(halka, 3, 5)
		var kok := Transform3D(Basis.from_euler(donus), konum)
		var ust := kok * Vector3(0.0, yaricap * olcek.y, 0.0)
		var alt := kok * Vector3(0.0, -yaricap * olcek.y, 0.0)
		var halkalar: Array = []
		for j in h + 1:
			var phi := PI * float(j) / float(h)
			var y := cos(phi) * yaricap * olcek.y
			var r := sin(phi) * yaricap
			var sira: Array = []
			for i in n:
				var a := TAU * float(i) / float(n)
				sira.append(kok * Vector3(cos(a) * r * olcek.x, y,
					sin(a) * r * olcek.z))
			halkalar.append(sira)
		for j in h:
			var ust_h: Array = halkalar[j]
			var alt_h: Array = halkalar[j + 1]
			for i in n:
				var k := (i + 1) % n
				var orta: Vector3 = (ust_h[i] + ust_h[k] + alt_h[i] + alt_h[k]) * 0.25
				var normal := (orta - konum)
				normal.y /= maxf(olcek.y, 0.2)
				if normal.length() < 0.0001:
					normal = Vector3.UP
				normal = normal.normalized()
				_dortgen(ust_h[i], ust_h[k], alt_h[k], alt_h[i], normal)
		# Kutuplar.
		var ilk: Array = halkalar[1]
		var son: Array = halkalar[h - 1]
		for i in n:
			var k := (i + 1) % n
			var nrm_u := (kok.basis * Vector3(0, 1, 0)).normalized()
			_ucgen(ust, ilk[k], ilk[i], nrm_u)
			var nrm_a := (kok.basis * Vector3(0, -1, 0)).normalized()
			_ucgen(alt, son[i], son[k], nrm_a)

	# --- Halka (kalkan çemberi, bayrak tepesi): 8-12 kenar ---
	func halka(dis_r: float, ic_r: float, kalinlik: float, kenar: int = 12,
			konum: Vector3 = Vector3.ZERO,
			donus: Vector3 = Vector3.ZERO) -> void:
		var n: int = clampi(kenar, 8, 12)
		var kok := Transform3D(Basis.from_euler(donus), konum)
		var yari := kalinlik * 0.5
		for i in n:
			var a0 := TAU * float(i) / float(n)
			var a1 := TAU * float(i + 1) / float(n)
			var p := [
				kok * Vector3(cos(a0) * dis_r, -yari, sin(a0) * dis_r),
				kok * Vector3(cos(a1) * dis_r, -yari, sin(a1) * dis_r),
				kok * Vector3(cos(a1) * dis_r, yari, sin(a1) * dis_r),
				kok * Vector3(cos(a0) * dis_r, yari, sin(a0) * dis_r),
			]
			var q := [
				kok * Vector3(cos(a0) * ic_r, -yari, sin(a0) * ic_r),
				kok * Vector3(cos(a1) * ic_r, -yari, sin(a1) * ic_r),
				kok * Vector3(cos(a1) * ic_r, yari, sin(a1) * ic_r),
				kok * Vector3(cos(a0) * ic_r, yari, sin(a0) * ic_r),
			]
			var orta: Vector3 = (p[0] + p[1]) * 0.5
			var dis_n := (kok.basis * Vector3(orta.x, 0.0, orta.z)).normalized()
			_dortgen(p[0], p[1], p[2], p[3], dis_n)
			_dortgen(q[3], q[2], q[1], q[0], -dis_n)
			var ust_n := (kok.basis * Vector3.UP).normalized()
			_dortgen(p[3], p[2], q[2], q[3], ust_n)
			_dortgen(p[0], q[0], q[1], p[1], -ust_n)

	# --- Eğimli levha (çatı paneli, kapak) ---
	func levha(boyut: Vector3, konum: Vector3 = Vector3.ZERO,
			donus: Vector3 = Vector3.ZERO) -> void:
		kutu(boyut, konum, donus)

	# --- Kama (üçgen kesitli blok) ---
	func kama(boyut: Vector3, konum: Vector3 = Vector3.ZERO,
			donus: Vector3 = Vector3.ZERO) -> void:
		var yari := boyut * 0.5
		var kok := Transform3D(Basis.from_euler(donus), konum)
		var a := kok * Vector3(-yari.x, -yari.y, -yari.z)
		var b := kok * Vector3(yari.x, -yari.y, -yari.z)
		var c := kok * Vector3(0.0, yari.y, -yari.z)
		var d := kok * Vector3(-yari.x, -yari.y, yari.z)
		var e := kok * Vector3(yari.x, -yari.y, yari.z)
		var f := kok * Vector3(0.0, yari.y, yari.z)
		var on := (kok.basis * Vector3(0, 0, 1)).normalized()
		_ucgen(a, b, c, -on)
		_ucgen(d, f, e, on)
		_dortgen(a, d, e, b, -kok.basis.y.normalized())
		var sol_n := (kok.basis * Vector3(-1, 1, 0)).normalized()
		var sag_n := (kok.basis * Vector3(1, 1, 0)).normalized()
		_dortgen(a, c, f, d, sol_n)
		_dortgen(b, e, f, c, sag_n)

	# --- Beşik çatı: iki eğimli panel + mahya ---
	func cati(genislik: float, derinlik: float, yukseklik: float,
			konum: Vector3 = Vector3.ZERO) -> void:
		var yari := derinlik * 0.5
		var egim := atan2(yukseklik, yari)
		var panel := sqrt(yari * yari + yukseklik * yukseklik)
		for taraf in [-1.0, 1.0]:
			kutu(Vector3(genislik, 0.14, panel), konum + Vector3(
				0.0, yukseklik * 0.5, taraf * yari * 0.5),
				Vector3(egim * taraf, 0.0, 0.0))

	# --- Mesh'i bitir ---
	func bitir() -> ArrayMesh:
		return st.commit()


# ============================================================
# KISA YOL: TEK PARÇA MESH'LER
# ============================================================
static func yeni(renk: Color = Color.WHITE, kemik: int = -1) -> Parca:
	var p := Parca.new()
	p.renk = renk
	p.kemik = kemik
	return p


static func kutu_mesh(boyut: Vector3, renk: Color = Color.WHITE) -> ArrayMesh:
	var p := yeni(renk)
	p.kutu(boyut)
	return p.bitir()


static func prizma_mesh(ust_r: float, alt_r: float, boy: float,
		kenar: int = 6, renk: Color = Color.WHITE) -> ArrayMesh:
	var p := yeni(renk)
	p.prizma(ust_r, alt_r, boy, kenar)
	return p.bitir()


static func kure_mesh(yaricap: float, kenar: int = 8, halka: int = 4,
		renk: Color = Color.WHITE) -> ArrayMesh:
	var p := yeni(renk)
	p.kure(yaricap, kenar, halka)
	return p.bitir()


static func piramit_mesh(yaricap: float, boy: float, kenar: int = 4,
		renk: Color = Color.WHITE) -> ArrayMesh:
	var p := yeni(renk)
	p.piramit(yaricap, boy, kenar)
	return p.bitir()


static func halka_mesh(dis_r: float, ic_r: float, kalinlik: float,
		kenar: int = 12, renk: Color = Color.WHITE) -> ArrayMesh:
	var p := yeni(renk)
	p.halka(dis_r, ic_r, kalinlik, kenar)
	return p.bitir()


static func kama_mesh(boyut: Vector3, renk: Color = Color.WHITE) -> ArrayMesh:
	var p := yeni(renk)
	p.kama(boyut)
	return p.bitir()


static func cati_mesh(genislik: float, derinlik: float, yukseklik: float,
		renk: Color = Color.WHITE) -> ArrayMesh:
	var p := yeni(renk)
	p.cati(genislik, derinlik, yukseklik)
	return p.bitir()


# --- Bir mesh'in üçgen sayısı (bütçe aracı için) ---
static func ucgen_sayisi(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var toplam := 0
	for s in mesh.get_surface_count():
		var d: Array = mesh.surface_get_arrays(s)
		if d.size() <= Mesh.ARRAY_VERTEX:
			continue
		var idx = d[Mesh.ARRAY_INDEX]
		if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
			toplam += (idx as PackedInt32Array).size() / 3
		else:
			toplam += (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return toplam
