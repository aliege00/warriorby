# KAYNAKLAR

Bu projede kullanilan dis varliklar ve lisanslari.

## Dokular

Tum dokular [ambientCG](https://ambientcg.com) sitesinden indirildi.

| Dosya | ambientCG kodu | Kullanim |
|---|---|---|
| `assets/dokular/cim_*.jpg` | Grass004 | Zemin / cim |
| `assets/dokular/toprak_*.jpg` | Ground037 | Toprak |
| `assets/dokular/tas_*.jpg` | Rock030 | Kule, tas duvar, kaya |
| `assets/dokular/ahsap_*.jpg` | Wood051 | Rampa, mizrak sapi, ahsap |
| `assets/dokular/deri_*.jpg` | Leather008 | Kabza, eldiven, kemer |
| `assets/dokular/kumas_*.jpg` | Fabric030 | Tunik, giysi, bayrak |
| `assets/dokular/metal_*.jpg` | Metal032 | Zirh, kilic, kalkan |

- Lisans: **CC0 1.0 Universal (Kamu Mali)**. Atif gerekmez, ticari
  kullanim serbesttir. https://ambientcg.com/license
- `*_renk.jpg`: albedo, `*_normal.jpg`: normal haritasi,
  `*_puruz.jpg`: puruzluluk, `*_ao.jpg`: ambient occlusion.
- Dosyalar 512x512 piksele kucultuldu (telefonda yeterli, depo kucuk
  kalsin diye). Gerekirse ayni adreslerden 2K/4K yeniden indirilebilir.

## Fontlar

Henuz dis font yok. Arayuz Godot'nun varsayilan fontunu kullaniyor.

## Ses

Dis ses dosyasi yok. Butun sesler `AudioStreamGenerator` ile kodda
sentezlenir (`scripts/efekt/efektler.gd`).

## Modeller

Dis 3B model yok. Butun karakterler, kiliclar ve kuleler kodla uretilir.
`assets/models/` klasoru ileride .glb/.fbx model eklemek icindir;
model varsa kod once onu yuklemeyi dener.
