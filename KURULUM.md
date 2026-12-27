# Kurulum

Gerekenler: **ox_lib**, **oxmysql**, OneSync ve bir altyapı: Qbox, QBCore ya da ESX Legacy 1.10 ve üstü.

## 1. Klasörü kopyala
Klasörü `resources` içine koy, adı `eg-multichar` olsun. GitHub'dan inen zipin klasör adı `EG-MULTICHAR-main` olur: **adını değiştir**.

## 2. Eski karakter ekranını kapat

**Qbox**: `qbx_core/config/client.lua` içinde
```lua
useExternalCharacters = true
```

**QBCore**: `server.cfg` içinden `ensure qb-multicharacter` satırını sil. Sunucun `[qb]` klasörünü toptan başlatıyorsa `qb-multicharacter` klasörünü oradan çıkar.

**ESX**: `esx_multicharacter` klasörünü `[core]` içinden çıkar, `es_extended/shared/config/main.lua` (eski sürümlerde `es_extended/config.lua`) içinde `Config.Multichar = true` yap.

## 3. server.cfg'ye ekle
Altyapının ve kıyafet scriptinin altına:

```cfg
ensure ox_lib
ensure oxmysql
# ... altyapın ve kıyafet scriptin ...
ensure eg-multichar
```

## 4. config.lua'yı aç
Dili seç: `language = 'tr'`. Sunucunun adını `server` satırına yaz. Gerisi böyle kalabilir.

## 5. Sunucuyu yeniden başlat
Konsolda şöyle bir satır çıkar:

```
framework qbx | language tr
```

Eksik bir şey varsa altındaki satır ne yapman gerektiğini yazar.

## Mekânı taşımak
Oyunda `/charscene` yaz (sadece admin). Tuşlar ekranda yazar, Enter herkes için kaydeder.

## Çalışmıyor mu?

| Gördüğün | Yapılacak |
| --- | --- |
| `No framework was found` | `ensure eg-multichar` satırını altyapının altına al |
| `Set useExternalCharacters = true` | 2. adım, Qbox |
| `qb-multicharacter is still running` ya da `esx_multicharacter is still running` | 2. adım, eskisini kapat |
| `Set Config.Multichar = true` | 2. adım, ESX |
| Yazılar `head.choose` gibi görünüyor | `config.lua` içindeki dilin `locales/` içinde dosyası yok |
| `Couldn't find resource eg-multichar` | Klasörün adı `ensure` satırıyla aynı değil, `eg-multichar` yap |

Çözemedin mi? Konsoldaki `framework` ile başlayan satırı, ne yaptığını ve ne gördüğünü [Discord sunucumuza](https://discord.com/invite/mhUcjX6zDM) yaz.
