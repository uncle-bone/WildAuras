# WildAuras

> **[Download WildAuras 0.1.3 - Latest Stable](https://github.com/uncle-bone/WildAuras/releases/download/v0.1.3/WildAuras-0.1.3.zip)** ([release notes](https://github.com/uncle-bone/WildAuras/releases/tag/v0.1.3))

**Latest stable release: 0.1.3 for World of Warcraft: Forever (interface 16001).** The package contains one install folder, `WildAuras`.

WildAuras is a class HUD add-on for World of Warcraft: Forever. It shows your class abilities, cooldowns, buffs, resources and cast bars near your character. Class packs and class bars cover all 9 classes. It also has Raid Reminder, raid markers, raid timers and raid tools, plus a bundled Spell Activation Overlay.

## Features

- **All 9 class packs:** Main Bar, Cooldown Bar, Stances / Forms / Auras Bar, Items & Consumables, Ranged Swing Bar, Melee Swing Timers, Mana & Health Bar, Buffs & Procs, Pet Info, Cast Bar and Target Cast Bar. Only the spells you know show. Icons appear and collapse live. Class resource extras show Rogue and Druid combo points and Warlock soul shards. Paladin seals, Shaman weapon imbues and active totem effects, Rogue poisons and spec-specific stance slots are included.
- **Click-to-cast:** Click the HUD buttons to cast. Turn it on or off in the window or on the minimap button.
- **Raid Reminder:** One all-in-one reminder with two icons: your stance or self-buff, and Hunter's Mark. It shows in combat, in encounters, and in test and edit mode.
- **Raid bar and tools:** Pull timer, break timer, ready check, raid note, assignments, raid warnings, world marks and target marks, raid cast bar, raid power and shield bars, cooldown tank frame and boss berserk bar. Raid extras include a cooldown tracker, kick rotation, Innervate and Power Infusion requests, and taunt alerts. Open the Raid Tools menu and use the Extras buttons: Announce cooldown, Kick rotation, Ask for Innervate, Ask for Power Infusion and Test taunt alert.
- **Raid and dungeon packs:** Barrow Deeps (8 bosses plus optional Umbrinoth), Hyjal Summit, Onyxia's Lair, and dungeon packs with Scarlet Monastery, Dire Maul and Stratholme wings. Shared-map wings pick the wing by its boss. A world boss hook is ready for when world bosses open.
- **Raid timers, alerts and prewarns:** Boss ability timers for Forever raids, with alert bars and prewarn bars for each boss.
- **Spell Activation Overlay:** Spell alert icons, glowing action buttons and spell alert sounds, with its own options page. The overlay files are in `WildAuras/SpellActivationOverlay`. Turn off a separate SpellActivationOverlay add-on when you use this one.
- **Edit mode:** Move every group and snap it to a grid. Sounds are muted in edit mode. Test mode shows sample icons for every group.
- **Minimap button:** Left click opens settings, right click turns click-to-cast on or off. Hold the left mouse button and drag it around the minimap ring. The minimap buttons group of EllesmereUI also picks it up. You can also open WildAuras from the add-on list at the minimap.

## Downloads

Install the `WildAuras` folder from the ZIP into your `Interface/AddOns` folder. Do not install the ZIP file itself.

- [WildAuras 0.1.3](https://github.com/uncle-bone/WildAuras/releases/download/v0.1.3/WildAuras-0.1.3.zip)
- [Release notes](https://github.com/uncle-bone/WildAuras/releases/tag/v0.1.3)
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
| `/wa rt cd <spellID> [seconds]` | announce a class cooldown to the group |
| `/wa rt kick <name1> <name2> ...` | set the kick rotation |
| `/wa rt kicknext` | move to the next player in the kick rotation |
| `/wa rt kickreset` / `kickclear` | reset or clear the kick rotation |
| `/wa rt req innervate` or `/wa rt req pi` | ask the group for Innervate or Power Infusion |
| `/wa rt taunttest` | show a sample taunt alert in the RAID REQUESTS banner |
| `/wa reset` | reset settings and window position |
| `/wa debug` | print diagnostic lines in chat |

## Links

- Addon folder: [WildAuras/](WildAuras/)
- WildSpark: https://github.com/uncle-bone/WildSpark
- WildFPS: https://github.com/uncle-bone/WildFPS

## What's new in 0.1.3

- Edit mode: every module now sits centered in its blue box. Group frames match the anchor bounds, so debuff rows, reminder icons, swing bars and other edge-anchored modules no longer drift to the left of their box.
- Raid Tools menu: new Extras buttons for cooldown announcements (spell list for your class), kick rotation (Next kicker, Reset to first, Clear rotation), Innervate and Power Infusion requests, and Test taunt alert.
- Class extras: Paladin Auras & Seals Bar, Shaman Shields & Imbues Bar with active totem effects in the buffs bar, and Rogue Poisons & Buffs Bar. Spec-specific stance slots are supported (Shadowform shows in Shadow spec only), with fallback spec detection by known talent spells.
- Dungeon packs: 53 extra cast-triggered boss abilities for 32 bosses, for 902 dungeon boss alerts in total.
- New commands: `/wa rt taunttest`, `/wa rt kickreset`, `/wa rt kickclear`.
- Package checks passed; live in-game behavior was not tested.

## What's new in 0.1.2

- Fixed the Raid Tools error on login: taunt alerts no longer use the blocked combat log event. They now hear group member spell casts.
- Raid packs track more abilities: 106 new entries for The Barrow Deeps, Hyjal Summit and Onyxia's Lair. 43 have timed or one-shot bars from the guide first and repeat times; 63 alert when the boss casts the ability. New callout lines are short and simple. Existing abilities and timelines are unchanged.
- Package checks passed; live in-game behavior was not tested.

## What's new in 0.1.1

- Dungeon pack loading fixed for wings that share a map: Scarlet Monastery, Dire Maul and Stratholme pick the wing by the boss you engage. Open-world zones no longer load a dungeon pack.
- Barrow Deeps pack checked: 8 bosses plus optional Umbrinoth (9 encounters), every boss has timers.
- Raid Tools extras: raid cooldown tracker (`/wa rt cd`), kick rotation (`/wa rt kick`, `/wa rt kicknext`), Innervate and Power Infusion requests (`/wa rt req`), and taunt alerts. New anchors: RAID COOLDOWNS, KICK ROTATION, RAID REQUESTS.
- Class support for all 9 classes verified, with combo points for Rogue and Druid and soul shard count for Warlock.
- World boss hook ready in `RaidData.worldBosses` for future world bosses.
- Package checks passed; live in-game behavior was not tested.

## What's new in 0.1.0

- First release of WildAuras for World of Warcraft: Forever (interface 16001).
- Hunter class HUD: Main Bar, Cooldown Bar, Stances & Auras, Items & Consumables, Ranged Shoot Bar, Melee Swing Timers, Mana & Health Bar, Buffs & Procs, Pet Info, Cast Bar and Target Cast Bar. All bars merge into single groups with live icon collapse.
- Raid Reminder shows two icons: stance or self-buff, and Hunter's Mark. It shows in combat, in encounters, and in test and edit mode.
- Raid bar and tools: pull timer, break timer, ready check, raid note, assignments, raid warnings, world marks, target marks, raid cast bar, raid power bar, raid shield bar, cooldown tank frame and boss berserk bar.
- Raid timers, alert bars and prewarn bars for Forever raids. Edit mode mutes raid sounds.
- Bundled Spell Activation Overlay 3.2.5 with its own options page: spell alert icons, glowing buttons and sounds. Turn off a separate SpellActivationOverlay add-on when you use it.
- Minimap button with left click for settings and right click for click-to-cast. Drag it around the minimap ring. Links into the EllesmereUI minimap buttons group, and into the add-on list at the minimap.
- Package checks passed; live in-game behavior was not tested.
