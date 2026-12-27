# EG-MULTICHAR

**A free character selection for FiveM. Three characters sit together in one of five places. Pick one and the camera glides over. Press play and it flies you to your last location.**

[![EG-MULTICHAR trailer](docs/cover.jpg)](https://www.youtube.com/watch?v=BioB9Kd9NBI)

[![Join our Discord](https://img.shields.io/badge/Join_our_Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.com/invite/mhUcjX6zDM)

[Watch the trailer](https://www.youtube.com/watch?v=BioB9Kd9NBI) | [What you get](#what-you-get) | [Install](#install) | [Settings](#settings) | [Discord](https://discord.com/invite/mhUcjX6zDM)

![The camera glides from one character to the next](docs/preview.gif)

The scenes in the pictures are from the game and the menus are the real ones. The names are examples. The camp at the start and the end of the trailer is a game screenshot that was animated with AI.

## What you get

- **Five places**: the living room of a villa, a night camp in the forest, a glass house above the city, an old couch in the street, the end of the pier at sunset. Each has its own time, weather, light, opening shot and camera angle for every seat
- **They feel alive**: the characters sit on real furniture, talk, drink coffee, look at each other. The chosen one looks at you and greets, the others are see-through
- **The way in**: the camera flies from the character screen to the place where your character went to sleep, like changing the character in the story of the game. No spawn menu
- **New characters** in the same screen: the ped changes with the choice, names in every alphabet, checked again on the server
- **Deleting** only works after typing the last name
- More than three characters: more pages
- Mouse and keyboard, every screen size from 5:4 to 21:9
- English, Turkish, German, Spanish, French, Portuguese
- `/charscene`: move a place or a single character inside the game, saved for everybody

| | |
| --- | --- |
| ![Night camp in the forest](docs/camp.jpg) | ![Glass house above the city](docs/hills.jpg) |
| ![Old couch in the street](docs/grove.jpg) | ![The pier at sunset](docs/pier.jpg) |
| ![A new character](docs/create.jpg) | ![Deleting a character](docs/delete.jpg) |
| ![The villa](docs/villa.jpg) | ![Moving a place with /charscene](docs/editor.jpg) |

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib)
- [oxmysql](https://github.com/overextended/oxmysql)
- OneSync
- One framework: Qbox, QBCore or ESX Legacy 1.10 or newer

> **How far it is tested:** the places, the cameras and the character form were played on Qbox with illenium-appearance. The flight to the character is new in 1.2.0, and QBCore and ESX support is written from their current source code. Both ran in our test setup but not on a live server yet. If you try them, tell us how it goes on [Discord](https://discord.com/invite/mhUcjX6zDM).

## Install

1. Download the files (green **Code** button, **Download ZIP**), rename the folder to `eg-multichar` and put it into your `resources` folder. The name has to match the `ensure` line in step 3.
2. Turn the old character screen off:

   | Framework | What to do |
   | --- | --- |
   | Qbox | `qbx_core/config/client.lua`: `useExternalCharacters = true` |
   | QBCore | Remove `ensure qb-multicharacter` from `server.cfg`, or take the folder out of `[qb]` |
   | ESX | Take `esx_multicharacter` out of `[core]` and set `Config.Multichar = true` in `es_extended/shared/config/main.lua` (older versions: `es_extended/config.lua`) |

3. Add it to `server.cfg`, below your framework and your clothing script:
   ```cfg
   ensure eg-multichar
   ```
4. Open `config.lua` and choose the language.
5. Restart the server. The console shows `framework qbx | language en`. If something is missing, the line below it says what to do.

Your characters stay: nothing is changed in the database.

Step by step, with a list of common problems: [INSTALL.md](INSTALL.md) (Turkish: [KURULUM.md](KURULUM.md)).

## Settings

| File | What is in it |
| --- | --- |
| `config.lua` | Language, framework, number of characters, how see-through the others are, deleting, the way down, commands |
| `locales/` | All texts. Your own language: copy `en.json`, translate it, write its name in `config.lua` |
| `data/scenes.lua` | The places: furniture, seats, camera, light, time |
| `data/poses.lua` | The ways to sit |
| `data/nationalities.lua` | The list in the form |
| `bridge/` | Everything that talks to other scripts: framework, clothes, weather |

## What it works with

| | Found on its own |
| --- | --- |
| Framework | qbx_core, qb-core, es_extended |
| Clothes | illenium-appearance, fivem-appearance, qb-clothing, skinchanger with esx_skin |
| Weather | Renewed-Weathersync, qb-weathersync, cd_easytime, vSync |
| Apartments for new characters | qbx_properties, qbx_apartments, qb-apartments |
| Starter items (QBCore) | ox_inventory, qb-inventory |

## Commands

| Command | Who | What it does |
| --- | --- | --- |
| `/charscene` | Admin | Look at every place, move it or one character. Enter saves it for everybody |
| `/relog` | Admin, or everyone | Back to the character screen (QBCore and ESX, Qbox has `/logout`) |

## For developers

- `client/stage.lua` opens and changes places, `client/modules/` holds its parts: map, furniture, characters, camera
- `client/arrival.lua` is the way into the world
- `client/main.lua` is the way of the player through the screen
- While the screen is open `LocalPlayer.state.laMenu` is true, so your HUD can hide

## Questions

**Is it free?** Yes. You do not have to join anything to download it.

**Do my players lose their characters?** No. It reads the characters your framework already has.

**Can I add my own place?** Yes. Copy one in `data/scenes.lua`, give it a new name and put it in the right spot with `/charscene`.

**Can I use my own spawn menu?** On Qbox and QBCore yes: set `spawn.existing = 'menu'` in `config.lua` and keep `qbx_spawn` or `qb-spawn` running.

## Join us on Discord

[![Join our Discord](https://img.shields.io/badge/Join_our_Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.com/invite/mhUcjX6zDM)

- Get help with the installation
- Hear about new versions first
- Tell us which place we should build next
- Show us the character screen of your server
- See our other scripts, like the free [EG-HOUSING](https://github.com/egstudios0/EG-HOUSING)

If you like the script, a star on this page helps other server owners find it.

---

Made by EG Studios. Not affiliated with or endorsed by Rockstar Games or Cfx.re.
