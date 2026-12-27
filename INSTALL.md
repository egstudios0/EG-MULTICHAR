# Installation

You need **ox_lib**, **oxmysql**, OneSync and one framework: Qbox, QBCore or ESX Legacy 1.10 or newer.

## 1. Copy the folder
Put the folder into `resources` and call it `eg-multichar`. A zip from GitHub is called `EG-MULTICHAR-main`: **rename it**.

## 2. Turn the old character screen off

**Qbox**: in `qbx_core/config/client.lua` set
```lua
useExternalCharacters = true
```

**QBCore**: remove `ensure qb-multicharacter` from `server.cfg`. If your server starts the whole `[qb]` folder, take `qb-multicharacter` out of it.

**ESX**: take `esx_multicharacter` out of `[core]` and set `Config.Multichar = true` in `es_extended/shared/config/main.lua` (older versions: `es_extended/config.lua`).

## 3. Add it to server.cfg
Below your framework and your clothing script:

```cfg
ensure ox_lib
ensure oxmysql
# ... your framework and your clothing script ...
ensure eg-multichar
```

## 4. Open config.lua
Choose the language: `en`, `tr`, `de`, `es`, `fr` or `pt`. Write the name of your server at `server`. The rest can stay.

## 5. Restart the server
The console shows one line like this:

```
framework qbx | language en
```

If something is missing, the line below it says what to do.

## Moving a place
Type `/charscene` in the game (admins only). The keys are on the screen. Enter saves the place for everybody.

## Something does not work?

| What you see in the console or the game | What to do |
| --- | --- |
| `No framework was found` | Move `ensure eg-multichar` below your framework |
| `Set useExternalCharacters = true` | Step 2, Qbox |
| `qb-multicharacter is still running` or `esx_multicharacter is still running` | Step 2, turn the old one off |
| `Set Config.Multichar = true` | Step 2, ESX |
| Texts look like `head.choose` | The language in `config.lua` has no file in `locales/` |
| `Couldn't find resource eg-multichar` | The folder has another name than the `ensure` line, call it `eg-multichar` |

Still stuck? Send the line that starts with `framework` to [our Discord](https://discord.com/invite/mhUcjX6zDM), with what you did and what you saw.
