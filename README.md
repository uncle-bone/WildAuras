# WildAuras

> **[Download WildAuras 0.1.0 - Latest Stable](https://github.com/uncle-bone/WildAuras/releases/download/v0.1.0/WildAuras-0.1.0.zip)** ([release notes](https://github.com/uncle-bone/WildAuras/releases/tag/v0.1.0))

**Latest stable release: 0.1.0 for World of Warcraft: Forever (interface 16001).** The package contains one install folder, `WildAuras`.

WildAuras is a class HUD add-on for World of Warcraft: Forever. It shows your class abilities, cooldowns, buffs, resources and cast bars near your character. The first class pack is Hunter. It also has Raid Reminder, raid markers, raid timers and raid tools, plus a bundled Spell Activation Overlay.

## Features

- **Hunter HUD:** Main Bar, Cooldown Bar, Stances & Auras, Items & Consumables, Ranged Shoot Bar with swing timer, Melee Swing Timers, Mana & Health Bar, Buffs & Procs, Pet Info, Cast Bar and Target Cast Bar. Only the spells you know show. Icons appear and collapse live.
- **Click-to-cast:** Click the HUD buttons to cast. Turn it on or off in the window or on the minimap button.
- **Raid Reminder:** One all-in-one reminder with two icons: your stance or self-buff, and Hunter's Mark. It shows in combat, in encounters, and in test and edit mode.
- **Raid bar and tools:** Pull timer, break timer, ready check, raid note, assignments, raid warnings, world marks and target marks, raid cast bar, raid power and shield bars, cooldown tank frame and boss berserk bar.
- **Raid timers, alerts and prewarns:** Boss ability timers for Forever raids, with alert bars and prewarn bars for each boss.
- **Spell Activation Overlay:** Spell alert icons, glowing action buttons and spell alert sounds, with its own options page. The overlay files are in `WildAuras/SpellActivationOverlay`. Turn off a separate SpellActivationOverlay add-on when you use this one.
- **Edit mode:** Move every group and snap it to a grid. Sounds are muted in edit mode. Test mode shows sample icons for every group.
- **Minimap button:** Left click opens settings, right click turns click-to-cast on or off. Hold the left mouse button and drag it around the minimap ring. The minimap buttons group of EllesmereUI also picks it up. You can also open WildAuras from the add-on list at the minimap.

## Downloads

Install the `WildAuras` folder from the ZIP into your `Interface/AddOns` folder. Do not install the ZIP file itself.

- [WildAuras 0.1.0](https://github.com/uncle-bone/WildAuras/releases/download/v0.1.0/WildAuras-0.1.0.zip)
- [Release notes](https://github.com/uncle-bone/WildAuras/releases/tag/v0.1.0)
- All releases: https://github.com/uncle-bone/WildAuras/releases

## Commands

| Command | |
|---|---|
| `/wa` or `/wildauras` | open the WildAuras window |
| `/wa test` | turn test mode on or off |
| `/wa click on` / `off` | turn click-to-cast on or off |
| `/wa maxlevel on` / `off` | show only max-level spells |
| `/wa vertical <bar> on` / `off` | turn a bar vertical |
| `/wa raid on` / `off` / `test` | turn raid packs, timers, alerts, prewarns or sounds on or off |
| `/wa pull <sec>`, `/rpull`, `/pull <sec>` | start a pull timer |
| `/wbreak <min>` | start a break timer |
| `/wa reset` | reset settings and window position |
| `/wa debug` | print diagnostic lines in chat |

## Links

- Addon folder: [WildAuras/](WildAuras/)
- WildSpark: https://github.com/uncle-bone/WildSpark
- WildFPS: https://github.com/uncle-bone/WildFPS

## What's new in 0.1.0

- First release of WildAuras for World of Warcraft: Forever (interface 16001).
- Hunter class HUD: Main Bar, Cooldown Bar, Stances & Auras, Items & Consumables, Ranged Shoot Bar, Melee Swing Timers, Mana & Health Bar, Buffs & Procs, Pet Info, Cast Bar and Target Cast Bar. All bars merge into single groups with live icon collapse.
- Raid Reminder shows two icons: stance or self-buff, and Hunter's Mark. It shows in combat, in encounters, and in test and edit mode.
- Raid bar and tools: pull timer, break timer, ready check, raid note, assignments, raid warnings, world marks, target marks, raid cast bar, raid power bar, raid shield bar, cooldown tank frame and boss berserk bar.
- Raid timers, alert bars and prewarn bars for Forever raids. Edit mode mutes raid sounds.
- Bundled Spell Activation Overlay 3.2.5 with its own options page: spell alert icons, glowing buttons and sounds. Turn off a separate SpellActivationOverlay add-on when you use it.
- Minimap button with left click for settings and right click for click-to-cast. Drag it around the minimap ring. Links into the EllesmereUI minimap buttons group, and into the add-on list at the minimap.
- Package checks passed; live in-game behavior was not tested.
