#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Etki tablosunu uretir: kategori x kisilik x iliski seviyesi.
Temel degerler tek cumlenin etkisidir. Oyun bu degerleri benzerlik,
tekrar ve bekleme kurallariyla olcekler.
Kullanim: python3 tools/etki_tablosu_uret.py
Cikti: data/etki_tablosu.json
"""
import json
import os

# Tek cumlenin temel etkisi (orta seviye, neseli kisilik = x1.0).
TEMEL = {
    "selamlasma":      {"guven": 0.4, "sevgi": 0.3, "mutluluk": 0.8, "ofke": 0.0,  "korku": 0.0, "hoslanma": 0.3, "yakinlik": 0.3},
    "iltifat":         {"guven": 0.6, "sevgi": 1.0, "mutluluk": 1.4, "ofke": 0.0,  "korku": 0.0, "hoslanma": 0.8, "yakinlik": 0.6},
    "flort":           {"guven": 0.5, "sevgi": 1.4, "mutluluk": 1.2, "ofke": 0.0,  "korku": 0.0, "hoslanma": 1.4, "yakinlik": 1.0},
    "hediye_tesekkur": {"guven": 0.8, "sevgi": 1.2, "mutluluk": 1.5, "ofke": 0.0,  "korku": 0.0, "hoslanma": 1.0, "yakinlik": 0.8},
    "yardim_teklifi":  {"guven": 1.2, "sevgi": 0.8, "mutluluk": 1.0, "ofke": 0.0,  "korku": 0.0, "hoslanma": 0.5, "yakinlik": 0.7},
    "yardim_isteme":   {"guven": 0.7, "sevgi": 0.4, "mutluluk": 0.3, "ofke": 0.0,  "korku": 0.0, "hoslanma": 0.2, "yakinlik": 0.4},
    "soru_sorma":      {"guven": 0.5, "sevgi": 0.2, "mutluluk": 0.2, "ofke": 0.0,  "korku": 0.0, "hoslanma": 0.1, "yakinlik": 0.2},
    "ozur":            {"guven": 1.0, "sevgi": 0.6, "mutluluk": 0.5, "ofke": -2.0, "korku": 0.0, "hoslanma": 0.3, "yakinlik": 0.5},
    "soz_verme":       {"guven": 1.2, "sevgi": 0.6, "mutluluk": 0.6, "ofke": 0.0,  "korku": 0.0, "hoslanma": 0.4, "yakinlik": 0.4},
    "saka":            {"guven": 0.3, "sevgi": 0.7, "mutluluk": 1.6, "ofke": 0.0,  "korku": 0.0, "hoslanma": 0.6, "yakinlik": 0.4},
    "hakaret":         {"guven": -4.0, "sevgi": -2.5, "mutluluk": -2.0, "ofke": 3.0, "korku": 0.5, "hoslanma": -1.5, "yakinlik": -1.5},
    "tehdit":          {"guven": -5.0, "sevgi": -3.0, "mutluluk": -2.5, "ofke": 3.0, "korku": 3.5, "hoslanma": -2.0, "yakinlik": -2.0},
    "kufur_kaba_dil":  {"guven": -2.0, "sevgi": -1.2, "mutluluk": -1.0, "ofke": 1.6, "korku": 0.3, "hoslanma": -0.8, "yakinlik": -0.8},
    "ilgisiz":         {"guven": 0.0, "sevgi": 0.0, "mutluluk": 0.0, "ofke": 0.0,  "korku": 0.0, "hoslanma": 0.0, "yakinlik": 0.0},
}

# Kisilige gore carpanlar.
KISILIK = {
    "utangac": {"guven": 0.9,  "sevgi": 0.8,  "mutluluk": 1.0,  "ofke": 1.1,  "korku": 1.3,  "hoslanma": 0.9,  "yakinlik": 0.8},
    "sert":    {"guven": 1.0,  "sevgi": 0.7,  "mutluluk": 0.8,  "ofke": 0.85, "korku": 0.5,  "hoslanma": 0.8,  "yakinlik": 0.7},
    "neseli":  {"guven": 1.0,  "sevgi": 1.1,  "mutluluk": 1.15, "ofke": 0.8,  "korku": 0.7,  "hoslanma": 1.05, "yakinlik": 1.0},
}

# Iliski seviyesine gore carpan: olumlu / olumsuz.
SEVIYE_OLUMLU = {"dusuk": 1.1, "orta": 1.0, "yuksek": 0.8}
SEVIYE_OLUMSUZ = {"dusuk": 1.2, "orta": 1.0, "yuksek": 1.3}


def uret():
    tablo = {"surum": 1, "aciklama": "kategori x kisilik x iliski seviyesi; tek cumlenin temel etkisi", "kategori": {}}
    for kat, temel in TEMEL.items():
        tablo["kategori"][kat] = {}
        for kisi, kcarpan in KISILIK.items():
            tablo["kategori"][kat][kisi] = {}
            for seviye in ("dusuk", "orta", "yuksek"):
                satir = {}
                for stat, deger in temel.items():
                    carpan = SEVIYE_OLUMLU[seviye] if deger > 0 else SEVIYE_OLUMSUZ[seviye]
                    satir[stat] = round(deger * kcarpan[stat] * carpan, 2)
                tablo["kategori"][kat][kisi][seviye] = satir
    return tablo


if __name__ == "__main__":
    kok = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    yol = os.path.join(kok, "data", "etki_tablosu.json")
    with open(yol, "w", encoding="utf-8") as f:
        json.dump(uret(), f, ensure_ascii=False, indent=1)
    print("yazildi:", yol)
