#!/usr/bin/env python3
# ============================================================
# FAZ D3: KELİME VEKTÖRÜ (EMBEDDING) VERİSİ ÜRETİCİ
#
# Kullanılan model: atasoglu/1mb-turkish-embeddings (Model2Vec)
#   - 32.000 WordPiece parçası, her biri 8 boyutlu vektör
#   - toplam ağırlık dosyası 1 MB, MIT lisansı
#   - tamamen çevrimdışı: oyun açılırken model çalışmaz,
#     sadece hazır kelime tablosu okunur
#
# Bu araç iki dosya üretir:
#   data/kelime_vektorleri.bin  -> kelime -> 8 boyutlu int8 vektör
#   data/niyet_embedding.json   -> kategori merkez vektörleri
#
# Kullanım (model dosyaları /tmp/emb içinde):
#   python3 tools/embedding_uret.py
# ============================================================

import collections
import json
import math
import os
import struct
import sys
import urllib.request

MODEL_URL = "https://huggingface.co/atasoglu/1mb-turkish-embeddings/resolve/main/"
MODEL_DOSYA = "/tmp/emb"
BOY = 8
OLCEK = 0.40          # int8 ölçeği: ±0.40 aralığı kafidir
SINIR = 127
# 1-en-yakın komşu benzerliği bu eşiğin altındaysa "anlaşılmadı".
# Test setinde 0.75–0.86 arası her eşik aynı sonucu verdi.
ESIK = 0.86

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

TR_HARF = {
    "İ": "i", "I": "ı", "ç": "c", "ğ": "g", "ı": "i", "ö": "o",
    "ş": "s", "ü": "u", "â": "a", "î": "i", "û": "u", "é": "e",
}


def sade(metin):
    metin = metin.replace("İ", "i").replace("I", "ı").lower()
    for a, b in TR_HARF.items():
        metin = metin.replace(a.lower() if len(a) == 1 else a, b)
    return metin


def indir(ad):
    yol = os.path.join(MODEL_DOSYA, ad)
    if not os.path.exists(yol):
        os.makedirs(MODEL_DOSYA, exist_ok=True)
        print("indiriliyor:", ad)
        urllib.request.urlretrieve(MODEL_URL + ad, yol)
    return yol


def safetensors_oku(yol):
    with open(yol, "rb") as f:
        ham = f.read()
    uzunluk = struct.unpack("<Q", ham[:8])[0]
    baslik = json.loads(ham[8:8 + uzunluk].decode("utf-8"))
    veri_basi = 8 + uzunluk
    ad, bilgi = next(iter(baslik.items()))
    assert bilgi["dtype"] == "F32", bilgi["dtype"]
    boyutlar = bilgi["shape"]
    bas = bilgi["data_offsets"][0]
    sayi = boyutlar[0] * boyutlar[1]
    degerler = struct.unpack("<%df" % sayi, ham[veri_basi + bas:veri_basi + bas + 4 * sayi])
    return [list(degerler[i * boyutlar[1]:(i + 1) * boyutlar[1]]) for i in range(boyutlar[0])]


def tokenizer_oku(yol):
    with open(yol, encoding="utf-8") as f:
        d = json.load(f)
    vocab = d["model"]["vocab"]
    return vocab, d["model"].get("continuing_subword_prefix", "##")


def kelimeleri_ayir(metin):
    """BertPreTokenizer: boşluk ve noktalama sınırı."""
    kelimeler = []
    mevcut = ""
    for c in metin:
        if c.isalnum():
            mevcut += c
        else:
            if mevcut:
                kelimeler.append(mevcut)
                mevcut = ""
    if mevcut:
        kelimeler.append(mevcut)
    return kelimeler


def wordpiece(kelime, vocab, onek):
    """Uzun parçadan kısa parçaya greedy WordPiece."""
    parcalar = []
    bas = 0
    while bas < len(kelime):
        son = len(kelime)
        bulundu = None
        while son > bas:
            parca = kelime[bas:son] if bas == 0 else onek + kelime[bas:son]
            if parca in vocab:
                bulundu = parca
                break
            son -= 1
        if bulundu is None:
            return None
        parcalar.append(bulundu)
        bas = son
    return parcalar


def normal(v):
    uzun = math.sqrt(sum(x * x for x in v))
    if uzun <= 0.0:
        return [0.0] * len(v)
    return [x / uzun for x in v]


def ortalama(liste):
    if not liste:
        return [0.0] * BOY
    v = [0.0] * BOY
    for satir in liste:
        for i in range(BOY):
            v[i] += satir[i]
    return normal([x / len(liste) for x in v])


def main():
    satirlar = []           # (kelime, vektor)
    vocab, onek = tokenizer_oku(indir("tokenizer.json"))
    vektorler = safetensors_oku(indir("model.safetensors"))
    assert len(vektorler) == len(vocab), (len(vektorler), len(vocab))

    # 1) Sözlükteki tam kelimeler (## ile başlamayanlar).
    ozel = {"[PAD]", "[UNK]", "[CLS]", "[SEP]", "[MASK]"}
    for parca, sira in vocab.items():
        if parca in ozel or parca.startswith(onek) or parca.startswith("["):
            continue
        kelime = sade(parca)
        if not kelime or not all(c.isalnum() for c in kelime):
            continue
        satirlar.append((kelime, normal(vektorler[sira])))

    tablo = {}
    for kelime, v in satirlar:
        tablo[kelime] = v

    # 2) Referans cümlelerde geçen, sözlükte olmayan kelimeleri
    #    alt parçalarına bölüp ortalamasını al.
    with open(os.path.join(KOK, "data", "niyet_referans.json"), encoding="utf-8") as f:
        referans = json.load(f)["kategoriler"]
    eksik = set()
    for cumleler in referans.values():
        for cumle in cumleler:
            for k in kelimeleri_ayir(sade(cumle)):
                if k not in tablo:
                    eksik.add(k)
    for kelime in sorted(eksik):
        parcalar = wordpiece(kelime, vocab, onek)
        if parcalar is None:
            continue
        tablo[kelime] = normal(ortalama([vektorler[vocab[p]] for p in parcalar]))

    # 3) İkili dosya: kelime tablosu.
    ogeler = sorted(tablo.items())
    os.makedirs(os.path.join(KOK, "data"), exist_ok=True)
    with open(os.path.join(KOK, "data", "kelime_vektorleri.bin"), "wb") as f:
        f.write(b"KVK1")
        f.write(struct.pack("<HI", BOY, len(ogeler)))
        for kelime, v in ogeler:
            ham = kelime.encode("utf-8")
            f.write(struct.pack("<H", len(ham)))
            f.write(ham)
            for x in v:
                q = int(round(max(-1.0, min(1.0, x / OLCEK)) * SINIR))
                f.write(struct.pack("<b", max(-SINIR, min(SINIR, q))))

    # 4) IDF ağırlıkları: referans cümlede geçen her kelime için.
    #    Sık geçen kelime ("sen", "çok") az, ayırt edici kelime çok ağırlık alır.
    df = collections.Counter()
    for cumleler in referans.values():
        for cumle in cumleler:
            for k in set(kelimeleri_ayir(sade(cumle))):
                if k in tablo:
                    df[k] += 1
    toplam = sum(len(c) for c in referans.values())
    idf = {k: math.log((toplam + 1.0) / (d + 1.0)) + 1.0 for k, d in df.items()}

    def agirlik(kelime):
        return idf.get(kelime, 3.0)

    def cumle_vektoru(cumle):
        v = [0.0] * BOY
        bulundu = 0
        for k in kelimeleri_ayir(sade(cumle)):
            if k not in tablo:
                continue
            bulundu += 1
            a = agirlik(k)
            for i in range(BOY):
                v[i] += tablo[k][i] * a
        return normal(v) if bulundu else None

    # 5) Örnek (referans) cümle vektörleri: 1-en-yakın komşu sınıflandırması.
    ornekler = []
    for ad, cumleler in referans.items():
        for cumle in cumleler:
            v = cumle_vektoru(cumle)
            if v is not None:
                ornekler.append([ad, [round(x, 5) for x in v]])

    with open(os.path.join(KOK, "data", "niyet_embedding.json"), "w", encoding="utf-8") as f:
        json.dump({
            "surum": 1,
            "model": "atasoglu/1mb-turkish-embeddings (Model2Vec, MIT)",
            "boy": BOY,
            "olcek": OLCEK,
            "esik": ESIK,
            "varsayilan_agirlik": 3.0,
            "idf": {k: round(v, 4) for k, v in idf.items()},
            "ornekler": ornekler,
        }, f, ensure_ascii=False, indent=1)

    boyut = os.path.getsize(os.path.join(KOK, "data", "kelime_vektorleri.bin"))
    print("kelime tablosu: %d kelime, %.1f KB" % (len(ogeler), boyut / 1024.0))
    print("ornek cumle: %d, esik: %.2f" % (len(ornekler), ESIK))


if __name__ == "__main__":
    main()
