# WildAuras

> **[Download WildAuras 2.1.27 - Latest Stable](https://github.com/uncle-bone/WildAuras/releases/download/v2.1.27/WildAuras-2.1.27.zip)** ([release notes](https://github.com/uncle-bone/WildAuras/releases/tag/v2.1.27))

**Latest stable release: 2.1.27 for World of Warcraft: Forever (interface 16001).** The package contains one install folder, `WildAuras`.

WildAuras is a class HUD add-on for World of Warcraft: Forever. It shows your class abilities, cooldowns, buffs, resources and cast bars near your character. Class packs and class bars cover all 9 classes. It also has Raid Reminder, raid markers, raid timers, raid tools, settings import and export, a Boss Info page, and one themed window that holds the Dungeon Journal, the Codex loot browser and the BiS Manager with Level 60 plans and leveling BiS lists for every class and spec at every level, Gear & Trinkets with equipment sets, a trinket bar and automatic swaps, plus a bundled Spell Activation Overlay.

## Features

- **All 9 class packs:** Main Bar, Cooldown Bar, Healing Bar, Stances / Forms / Auras Bar, Items & Consumables, Ranged Swing Bar, Melee Swing Timers, Mana & Health Bar, Buffs & Procs, Pet Info, Cast Bar and Target Cast Bar. Only the spells you know show. Icons appear and collapse live. All known castable class spells are added to the bar lists automatically, and each bar list in Bars & Spells lets you disable or reorder slots with up and down buttons. Warrior Battle, Defensive and Berserker stances and Druid Caster, Bear, Cat, Travel, Aquatic and Moonkin forms each have their own editable Main Bar list that switches with your stance or form. Slots with several versions let you pick the spell that shows: Warlock Curses (Weakness, Elements, Recklessness, Tongues, Exhaustion, Idiocy) and Banes (Agony, Doom, Havoc), and Mage Polymorph forms. Class resource extras show Rogue and Druid Cat Form combo points as five pips with a live `N CP` label (including `0 CP`) in a row above the resource bars, visible even when the power bar is off, and Warlock soul shards. Paladin blessings, seals and hands, Shaman totem bar, weapon imbues and active totem effects, Rogue poisons and stance slots are included. Main bars show every known class ability, so off-spec spells such as Wrath, Starfire and Hurricane for Druids are not missing. A spell that belongs to a more specialized bar (Totem, Cooldown, Healing or Stance) is removed from the other automatic bars, so the same spell is not repeated. A Healing Bar shows known healing spells for every class that has them, in every form, and moves normal heals off the other automatic bars. Specialization is detected from talent points, so Demonology Warlocks get Soul Link on the Armor Bar even when the specialization API reports another spec. You can also pick the specialization by hand for every class, including separate Druid Bear and Cat choices. The choice is saved for that character and included in settings export and import. The Cooldown Bar includes the active racial abilities for every race, including class-specific Priest racial spells and both Skyborne races. Long bar names are cut with an ellipsis, and Pet Info text fits left of the pet action buttons. Energy resource bars are yellow and Rage resource bars are red, for Druids and Rogues and Warriors. An icon on any spell bar turns blue and dims when you do not have enough mana, rage or energy for it. Druid mana bars show white shapeshift cost lines and shifts left, and a thin mana bar shows in forms with the same lines.
- **Cast bar, target cast bar and swing timer styles:** The cast bar uses a slim 16 px default. Cast bars fill from empty to full for a cast, and channel bars drain. Cast bar and target cast bar have six preset styles (Slim, Compact, Classic, Bold, Minimal, Wide), color swatches, a show-icon switch, and sliders for width, height, icon size, text size, bar opacity, fill opacity and background opacity. Swing timers have six preset styles and sliders for width, ranged, main-hand and off-hand heights, text size, STOP window, bar opacity and ready opacity, plus icon and tag switches. Layout export and import include these style settings.
- **Click-to-cast:** Click the HUD buttons to cast. Main, cooldown, healing, stance, ranged and Shaman totem bars cast spells. Item icons use consumables. Pet Info has Attack, Follow, Stay and Passive pet action buttons. Turn click-to-cast on or off in the window or on the minimap button.
- **Raid Reminder:** Red reminder icons for missing class buffs, stances and tracked self buffs, for all 9 classes and your current specialization. The expanded list covers Hunter aspects, Hunter's Mark and Trueshot Aura, Paladin auras, blessings and Protection Righteous Fury, Warrior stances and Battle Shout, Rogue poisons and Slice and Dice, Priest buffs, Divine Spirit and Shadowform, Shaman shields and weapon imbues, Mage armors, Arcane Intellect, Amplify Magic, Dampen Magic and Ice Barrier, Warlock armors, Demonology Soul Link, Unending Breath and Detect Invisibility, and Druid Mark of the Wild, Thorns and Moonkin Form. Raid Reminder is set to **Anywhere** by default; old profiles move to Anywhere once, and you can still pick Anywhere, In combat, Dungeons & raids, or Combat or boss. The Raid Reminder page lists every built-in reminder spell and ability for your class and spec, plus your tracked self buffs by name or spell ID, such as Thorns on a bear druid. It works like Edit spells: use Remove to hide a built-in reminder (Restore puts it back), use ^ and v or drag rows to reorder, type a buff or spell name or ID and press Enter, or drag a spell from your spellbook into the list. Reset list restores the default order and keeps your custom buffs. Click a reminder icon to cast the missing buff or ability; this works even when click-to-cast is off. Self-only abilities and tracked self buffs cast on you, group buffs cast on a friendly target or on you when you have no friendly target, and Hunter's Mark casts on your target. In combat, when the client hides aura data, the reminder stays visible: a buff from the last readable scan or a spell you cast in combat keeps its reminder hidden until the buff ends, and a buff that cannot be found shows its reminder.
- **Raid bar and tools:** Pull timer, break timer, raid note, assignments, raid warnings, world marks and target marks, raid cast bar, raid power and shield bars, cooldown tank frame and boss berserk bar. Raid extras include a cooldown tracker with automatic announce for your long cooldowns, kick rotation with automatic advance on interrupts, buff requests (Innervate, Power Infusion, Mana Tide, Soulstone, Rebirth, Blessing of Protection, Blessing of Freedom) with replies and sounds, taunt alerts and target swap warnings. Open the Raid Tools menu and use the Extras buttons.
- **Group tools:** Healer mana panel lists group healers from lowest mana to highest, with class colors, a drink icon and Dead/Offline states. Co-tank frame shows a clickable class-colored health bar, the tank name and up to three debuffs for the other tank while you are tanking. Crowd control announce sends party, raid or battleground chat a short message with the ability and time left when you are stunned, feared, rooted, silenced, charmed, confused or possessed. These options live on the new Group Tools page under Raid Tools, with HEALER MANA and CO-TANK FRAME anchors in edit mode.
- **Items & Consumables and Bars & Spells:** The Items & Consumables bar tracks an expanded library of health, mana, protection and combat potions, bandages, flasks, elixirs, runes, food, water, conjured water and food, Thistle Tea, Healthstones, Soulstones and Mana Gems. Each group shows when you carry that item, with the total bag count. Add custom items by name or item ID in Bars & Spells; custom items stay on the bar at 0 count. Bars & Spells has bar visibility switches, shows how many spells are on screen now for each bar, and keeps the spell list and add/remove rows in sync with the automatic bars. Each main bar card has size `-` / `%` / `+` controls, a Vertical/Horizontal switch, and `<` / `>` spell version controls. Bar sizes are saved per character and included in layout export and import.
- **Raid and dungeon packs:** Barrow Deeps (9 encounters, including optional Umbrinoth), Hyjal Summit (13 encounters), Onyxia's Lair (1 encounter), and dungeon packs with Scarlet Monastery, Dire Maul and Stratholme wings. The raid packs have updated abilities, timers, callouts and mechanics. Shared-map wings pick the wing by its boss. A world boss hook is ready for when world bosses open.
- **Raid timers, alerts and prewarns:** Boss ability timers for Forever raids, with rounded timer cards, accent strips, correct ability icons, gloss, cast pulse and time colors. Timer bars and prewarn bars show hover tooltips with spell ID, timings, callout and boss tip. Key timers turn bright red near landing. Explicit text callouts use compact yellow text. Dungeon bosses with reference timings also get timed bars, 2 s prewarns and repeat times; the other dungeon abilities alert on cast.
- **Raid audio:** Four raid audio sets. Set 4 adds new alert, prewarn, berserk and pull sounds. Select it with `/wa raid set 4`.
- **Boss & Dungeon Info:** Boss frames for up to 5 bosses with health, percent and cast bars, with the boss journal portrait or boss icon, and readable text on the dark card and thin fill strips below. Boss frames also start from live `boss1` to `boss5` units without encounter detection, and keep working when unit names or health values are secret in combat. Boss tip panel shows the journal tip for 10 seconds at pull. Spell tooltips on raid timer bars, prewarn bars and the boss cast bar show spell ID, timings, callout and boss tip. Boss creatures add the journal tip to their unit tooltip. 270 of 317 raid and dungeon bosses have a journal tip. New anchors: BOSS FRAMES and BOSS TIP.
- **Boss Journal and Loot Browser:** a home list of 38 raids and dungeons with search, kind filters and My level filter. Each instance has Overview, Bosses, Loot, Quests and Wishlist tabs. Boss list rows show their item count, and drop rows show drop chance bars and required level. The Wishlist tab lists your BiS Manager picks that drop in that instance, with boss, item level, drop chance and owned or missing status. It covers 346 bosses (401 entries with trash and shared drops), 2,973 loot rows and 547 quests. Instance icons show on home cards, headers, search results and Loot Browser sources. Boss icons and portraits show across rosters, boss lists, boss details, boss frames and the boss tip panel. Umbrinoth has its own icon. Dedicated icons cover Trash Drops, Quest Rewards, Shared Drops, Unconfirmed Drops and chests. Item, ability, tracked ability, quest and tier set rows show icons. Overview shows the description, facts, boss roster with tags, quest list, raid player size and 18 raid tier sets. Boss cards show level, portrait or boss icon, group-worded boss tip, abilities with spell icons, spell IDs and tooltips, tracked timers, drops with estimated drop chances and quest reward links. The Loot tab sorts all instance drops by quality with filter chips and click-to-source. Quest cards show level, objective, experience, rewards, reward items, status, story chain, pick-up and turn-in details. The Loot Browser page searches every drop across all instances and tier sets, lists all sources with instance icons, filters by group and quality, and opens items on their source boss or expands tier set pieces. Hover a drop for its item tooltip with chance and source.
- **BiS Manager (level 60 and leveling):** ranked Best-in-Slot picks for all 28 class specializations, with trinkets and item sources built in, and no other add-on needed. A stage card switches between Level 60 BiS and Leveling BiS, and Auto follows your level. The Level 60 stage shows a spec card with progress bar, Drop alerts, Item tooltips and Missing only switches, then a two-column grid of all 17 gear slots with item icon, pick name, source and owned, equipped or missing status. Click a slot to open its editor: ranked picks with item level, item source and hover tooltip, or Add item to search and pick any fitting item from the native item catalog. Custom picks can be any item that fits the slot. Each character keeps its own spec and picks. The Leveling stage builds a plan for your class and level from WildAuras drops, quests, tier sets and BiS data: best item per slot at or below your level, weighted by class armor and primary stat, with item level gain over your worn gear. Click a slot to see the best items near your level, pin one, or add an item from the catalog. A live upgrades list shows items that beat the item level you wear now. Missing picks and leveling upgrades trigger a drop alert with a toast, chat line and sound when loot opens.
- **Loot Finder and Loot Browser:** the Loot Finder filters every dungeon and raid drop by slot, armor type, character stats and resistances, puts wishlist picks first, marks wishlist rows in gold and opens a result's source boss in the Boss Journal. A For You card adds Only upgrades and Wish listed filters. Rows show slot, item level, required level, source, a drop chance bar and, for upgrades, the item level gain. The Loot Browser searches every drop across all instances and item sets, lists all sources with instance icons, filters by group and quality, and has Wishlist and Upgrades filter chips; Upgrades shows items with a higher item level than your worn gear at your level, best item level gain first. `/wa bis loot` opens the Loot Browser with the Wishlist filter. Item tooltips also show your wishlist status, leveling pick, source and upgrade gain.
- **Gear & Trinkets sets:** a movable equipment-set bar with click to equip (queued safely in combat), Shift-click to save current gear, Ctrl-click to rename and right-click for settings. Turn on **Click equipped set to take it off** to click the equipped set again and restore the gear you wore before it. Sets show equipped and missing-item borders, and a `+` button creates a new set from your current gear. `/wa gear equip <set name>` equips a set by name.
- **Trinket and weapon bar:** a movable secure bar for trinket slots and, optionally, weapon slots. Each icon shows the equipped item with a cooldown sweep and countdown, works in combat, and supports right-click to choose a fitting item from your bags. Empty slots show placeholders in edit mode so you can position the bar before gearing up.
- **Automatic swaps:** optional rules swap gear on mount, while drinking, in Druid forms, in dungeons, raids and battlegrounds, for professions and gathering, while resting, by primary or secondary spec, and in the open world. Each rule picks a saved set, shows the active rule in the bar, and restores your previous gear when you leave the rule. The active automatic swap and its previous-gear backup are saved in your profile, so the restore also works after a reload. The Gear Sets and Automatic Swaps pages are in the WildAuras options window.
- **Settings import and export:** export your character settings as a WAS1 code and import a code to Character, Spec, Class or Account scope. Spec, class and account imports also become the starting settings for new characters. Invalid or damaged codes are rejected, and import needs two clicks to confirm. The Profiles page also has **Export layout**, which creates a WAL1 layout-only code with anchors, HUD scale, bar direction and bar sizes, group visibility, vertical bars, swing options and style, bar text and resource bar parts. Paste a WAL1 code and press Import settings twice to apply that layout to every character and to new characters of any class, without changing class bars, click options, raid settings or tools.
- **Buffs & Procs extras:** Watch any buff on you or debuff on your target by name or spell ID. Hide single auras by name or spell ID without hiding a whole category.
- **Spell Activation Overlay:** Spell alert icons, glowing action buttons and spell alert sounds, with its own options page. The overlay files are in `WildAuras/SpellActivationOverlay`. Turn off a separate SpellActivationOverlay add-on when you use this one.
- **Edit mode, locks and auto-positioning:** Move every group and snap it to a grid. Hover a group to see the controls: hold left click to move, **Right Click locks or unlocks that module in place**, Shift + Left Click opens that module's settings page and exits edit mode, and Shift + Right Click disables the module on the spot without opening settings. A locked module shows an amber box and `(LOCKED)` on its name chip. It cannot be dragged, Reset Positions skips it, and automatic reflow does not push it. Right-click it again in edit mode to unlock it. Done returns to the settings page where edit mode started. Sounds are muted in edit mode. Test mode shows sample icons for every group. Opening edit mode, test mode or the level 60 preview never moves saved anchors, and the refresh when they close does not move them either. During normal play, when a bar changes size (for example when you turn the health part of the resource bar on or off), groups that directly touch it move to make room, the shift continues only through groups that touch each other, and locked groups never move. Other groups do not move.
- **Settings search and window placement:** Search shows matching settings with their page and section. Click a result to open that page, scroll it to the setting, and show a blue glow around the setting for about 2 seconds. The settings window always stays inside the screen, and an old off-screen saved position moves back on screen.
- **Minimap button:** Left click opens settings, right click turns click-to-cast on or off. Hold the left mouse button and drag it around the minimap ring. The minimap buttons group of EllesmereUI also picks it up. You can also open WildAuras from the add-on list at the minimap.

## Downloads

Install the `WildAuras` folder from the ZIP into your `Interface/AddOns` folder. Do not install the ZIP file itself.

- [WildAuras 2.1.14](https://github.com/uncle-bone/WildAuras/releases/download/v2.1.14/WildAuras-2.1.14.zip)
- [Release notes](https://github.com/uncle-bone/WildAuras/releases/tag/v2.1.14)
- All releases: https://github.com/uncle-bone/WildAuras/releases

## Commands

| Command | |
|---|---|
| `/wa` or `/wildauras` | open the WildAuras window |
| `/wa test` | turn test mode on or off |
| `/wa click on` / `off` | turn click-to-cast on or off |
| `/wa maxlevel on` / `off` | show the level 60 preview slots |
| `/wa vertical <bar> on` / `off` | turn a bar vertical |
| `/wa gear` / `on` / `off` / `gathering` / `auto on` / `auto off` / `equip <set name>` | open, toggle or control Gear & Trinkets |
| `/wa bis` / `open` / `loot` / `leveling` / `endgame` | open the BiS Manager page (with the Leveling tab for per-level lists), or the Codex loot page for `loot` |
| `/wa raid on` / `off` / `test` / `timers` / `alerts` / `prewarns` / `sounds` | turn raid packs, timers, alerts, prewarns or sounds on or off |
| `/wa raid set <1-4>` | select the raid audio set |
| `/wa pull <sec>`, `/rpull`, `/pull <sec>` | start a pull timer |
| `/wbreak <min>` | start a break timer |
| `/wa rt cd <spellID> [seconds]` | announce a class cooldown to the group |
| `/wa rt kick <name1> <name2> ...` | set the kick rotation |
| `/wa rt kicknext` | move to the next player in the kick rotation |
| `/wa rt kickreset` / `kickclear` | reset or clear the kick rotation |
| `/wa rt req innervate` / `pi` / `manatide` / `soulstone` / `rebirth` / `bop` / `freedom` | ask the group for a buff |
| `/wa rt reply [kind]` | tell the group you can give that buff |
| `/wa rt taunttest` | show a sample taunt alert in the RAID REQUESTS banner |
| `/wa rt cd <spellID>` | announce a cooldown manually (long class cooldowns also announce automatically) |
| `/wa reset` | reset settings and window position |
| `/wa debug` | print diagnostic lines in chat |

## Links

- Addon folder: [WildAuras/](WildAuras/)
- WildSpark: https://github.com/uncle-bone/WildSpark
- WildFPS: https://github.com/uncle-bone/WildFPS

## What's new in 2.1.27

- **Thorns on Buffs & Procs:** Druid Buffs & Procs now tracks Thorns in the Class buff category. Every Thorns rank shows on the bar.
- **Chat table lines:** WildAuras no longer prints raw `table: 0x...` lines in chat. A message that is a table or another object with no chat text is skipped, and a short call stack is saved to find the caller.

## What's new in 2.1.26

- **Combo points are now a separate row:** Rogues and Druid Cat Form show five combo point pips and an `N CP` label in a row above the resource bars. Before, combo points were only small text at the right end of the power bar and disappeared when the power bar was off. Pips fill gold as combo points build, and the row stays visible when the health or power bar is hidden. In edit mode the row shows for Druids in every form so you can place it.
- **Resource bar options text:** the Resource bar page now says where combo points show.

## What's new in 2.1.25

- **Co-tank frame fix:** The co-tank health frame now shows the tank name above the health bar. Before, the bar fill covered the name. The frame also shows up to three debuffs for each co-tank, with time left or stack count. Before, it had no debuffs.
- **Ready check removed:** WildAuras no longer has its own ready check menu entry, panel, anchor, chat summary or settings. Use the game's ready check.

## What's new in 2.1.24

- **Druid Travel Form Main Bar fix:** The Main Bar icons now show in Travel Form. Before, the bar could be shown without placed frames when its icon count and sizes matched the previous form bar, while its click areas stayed in place.
- **Druid form detection fix:** The Main Bar now uses the form index when the form ID is empty or not mapped.

## What's new in 2.1.23

- **Group XP window removed:** The tracker window and its Group XP, Campfires and Gold per hour parts are gone. Their settings, key bindings, chat commands and saved defaults were removed too. Rested XP on the Characters page (`/fc alts`), the popout bar, the max level screenshot and group invites stay.

## What's new in 2.1.22

- **Addon message channel fix:** Version checks, specialization sharing, dungeon clear sharing, Dungeon Journal messages, Raid Tools sync and crowd control announce now use party chat in dungeon and open-world parties, raid chat in PvE raids and raid groups, and the battleground channel in battlegrounds and arenas. They no longer send to instance chat in dungeon groups. Group messages that arrive on a different group channel are ignored. Specialization sharing also starts in dungeon instance groups.

## What's new in 2.1.21

- **Crowd control chat channel fix:** Crowd control messages now use party chat in dungeon and open-world groups, raid chat in raids, and battleground chat in battlegrounds. A dungeon group no longer sends these messages to instance chat. The Forever client has no `BATTLEGROUND` chat type: its battleground channel (`/bg`, `/battleground`, `/i`, `/instance`, `/instance_chat`) is `INSTANCE_CHAT`, and party and raid chat are `PARTY` and `RAID`.

## What's new in 2.1.20

- **Startup error fix:** The raid module no longer registers a combat log event that this client blocks for add-ons. Dungeon timer cast alerts and resets now use unit cast start and success events. The raid timer update loop starts normally again.
- **Group Tools in dungeon groups:** The healer mana panel and co-tank frame now find group members in dungeon finder and other instance groups. Role and class values are cached when the client hides them, and hidden panels show again on the next update. Crowd control chat messages also send to instance chat in instance groups.
- **Safer module startup:** Each module starts in its own timer callback. A blocked call in one module cannot stop the other modules from starting.

## What's new in 2.1.19

- **Dungeon boss frame health fix:** Boss frames in dungeon encounters now fill their health bar and show the health percent. WildAuras now reads the client's percent health value for the bar and text, because raw health values are secret and cannot set a bar range. If a dungeon boss has no boss unit token, the frame now uses your hostile target or an elite nameplate so the bar is not empty. The co-tank frame uses the same percent value for its health bars.
- **Crowd control announce fix:** When the client hides loss-of-control details, WildAuras now sends `I'm CC'd.` to your group. Readable details still include the ability and time left. Solo, chat lockdown and startup checks still apply, and generic messages have a short rate limit.
- **Dungeon timer fix:** Dungeon timers no longer run an invented repeating schedule. Abilities without reference timings alert from real creature casts. Many dungeon bosses now start with a real first-cast countdown from known timings, and an actual cast resets the timer.
- **Click-to-cast with bar tooltips off:** Form and stance buttons on the Main Bar now stay visible and armed when bar tooltips are off. Changing the bar tooltip switch also refreshes the click overlay.
- **Settings search freeze fix:** Typing in settings search no longer stops with `script ran too long`. The Journal, Loot Codex and BiS Manager are indexed by title and subtitle only, so their large pages are not built during search.
- **Raid alert bar rework:** The raid alert bar is now shorter, mostly transparent and sizes to its text. Compact yellow text callouts are narrower too.

## What's new in 2.1.18

- **Group Tools fix:** The healer mana panel, co-tank frame and crowd control announce now load at login. The HEALER MANA and CO-TANK FRAME anchors now show in edit mode. WildAuras no longer tries to register an event that this client does not have, so startup no longer stops before the Group Tools update loop starts.

## What's new in 2.1.17

- **Crowd control chat announce:** when you are stunned, feared, rooted, silenced, charmed, confused or possessed, WildAuras now sends your group a short message with the ability name and time left, such as `I'm CC'd by Polymorph for 8s.` It sends to party chat, raid chat or instance chat automatically for dungeons, battlegrounds and arenas. It stays quiet when you are solo, when chat is locked or when the feature is off. Existing effects on login or reload are not announced.
- **Healer mana panel:** a new HEALER MANA panel lists group healers and their mana from lowest to highest. Rows use class colors, show a drink icon for drinking healers and show Dead, Offline or `--` when a value is not available. You can include your own row. The panel hides when solo or when there are no healers.
- **Co-tank frame:** a new CO-TANK FRAME panel shows a class-colored health bar for the other tank, or two other tanks in a raid, while you are tanking. It works from your tank role, tank forms or Paladin Righteous Fury, and finds other tanks from the tank role or Main Tank assignment. Click a bar to target that tank. Changes wait for combat to end, and sample rows show in edit mode and raid test mode.
- **Group Tools settings page:** new switches under Raid Tools for the healer panel, self row, drink marker, co-tank frame and crowd control announce. Edit mode shows the HEALER MANA and CO-TANK FRAME anchors.

## What's new in 2.1.16

- **World map dungeon button removed:** WildAuras no longer adds the Dungeon map button and its dropdown to the top of the world map. The Dungeon Journal pages inside the WildAuras window are unchanged.

## What's new in 2.1.15

- **Healing timers on spell slots:** Rejuvenation, Regrowth, Renew, Mend Pet and the other heal-over-time abilities now show their countdown on the Main, Healing and Cooldown bars, for yourself, your pet and your target. Heal casts are kept in combat memory so the timer still runs when auras are hidden, and a heal cast on another player does not start a self timer.
- **Combo points visible:** the `N CP` readout for Rogues and Druid Cat Form moved to the right end of the power bar so the bar fill no longer covers it, and secret combo point values are drawn instead of dropped. Tree of Life and unknown Druid form IDs no longer switch the bars to travel form.
- **Shapeshift notches and shifts left:** the mana bar draws the white cost lines and the shifts-left text again. Shapeshift cost falls back to the 35% (bear, cat) and 13% (travel, aquatic, moonkin) base mana values when the cost API returns nothing, and cached maximum and percent values keep the lines and label in combat.
- **Boss frame health:** the boss frame draws health from secret `UnitHealth` and `UnitHealthMax` values, so the health bar fills in dungeons and raids instead of staying empty.
- **Dungeon and raid timers:** dungeon packs and trigger-only raid abilities now run on a pull schedule (first cast at 6 seconds plus 4 seconds per ability, 1.5 second cast, 24 second repeat), because Forever hides enemy casts. Dungeon bosses with encounter IDs start even when their name is secret, and zone detection checks both instance and map IDs.

## What's new in 2.1.14

- **Raid Reminder cast memory works from the start of a fight:** with scope set to In combat or Combat or boss, the cast hook and reminder spell prewarm now run out of combat while the reminder is hidden. Spells cast in the first moments of a fight are remembered, so their reminder hides correctly.
- **Spec changes update bars at once:** the 2-second spec detection cache is cleared on specialization and talent events, and a failed spec read is not cached.
- **Aura snapshot name lookup fixed:** if two tracked buffs share a name and the first one expired, the snapshot name index now picks the live one. An expired indexed aura falls back to a live scan of the snapshot.
- **Spell rank names retry:** an unresolved spell name in the rank list is asked again after 30 seconds.
- **Raid panel timing fixed:** Raid Tools keep the fractional time between ticks, so other panels stay near 10 per second and Raid Reminder and raid debuff rows near 5 per second. Icon tint colors are written only when the color changes.
- **Cleaner buff cache:** removed unused name and ID set fields from the buff list cache.

## What's new in 2.1.13

- **Long-fight tooltip stutter fixed:** in combat, a buff list item ID that has no spell name no longer builds a spell tooltip after 5 minutes. Tooltip name lookups in combat are limited to 4 per second and run only when the client hides the name, so a long boss fight does not get a burst of tooltip builds.
- **Bar rebuilds no longer leak frames:** a spellbook change, shapeshift or bar edit rebuilds the spell bars. Old slot frames are now released and removed from the runtime list instead of staying hidden in memory. Rebuilding the bars 5 times keeps the slot count and the HUD frame count the same.
- **Combat refresh is lighter:** spellbook scans wait until combat ends, rank lists are cached per spellbook, spec detection is cached for 2 seconds, aura snapshots use lookup tables, and the raw aura list is indexed once per refresh instead of scanned for every buff ID. Cast bar and target cast bar timer text and names are written only when they change, not every frame.
- **Timer text with a duration object:** buff slots with readable start and duration now show the countdown text instead of a blank timer. The duration object is used only when the numeric time is missing.
- **Raid Tools, Raid Reminder and Raid timers:** panel updates run at 10 per second instead of 20, Raid Reminder is checked 5 times per second and only when it is shown, and raid timer rows write only changed text, colors and positions. The cast bar stays at the full tick rate.
- **Unused global events removed:** WildAuras no longer registers health, power, bag and cooldown update events that no feature used, so those events cost nothing in combat.

## What's new in 2.1.12

- **Major stutter fixed:** the 2.1.11 spell tooltip name fallback ran on every refresh for hundreds of item IDs in buff lists that have no spell name, and the cast memory warmup read every spellbook tooltip in one frame. Together they could allocate 3 to 5 MB and freeze the game for 50 to 114 ms several times per second. The tooltip fallback now runs only when the client hides spell names in combat, plain misses are cached, and spell warmup reads 8 spells per refresh instead of all at once.
- **Aura reads back off in combat:** after the client refuses an aura read, WildAuras waits 5 seconds before asking again, instead of failing many times per second. Aura reads resume right after combat ends. The aura snapshot uses one cached read per unit and filter.
- **Lighter refresh:** fewer repeated spell API calls in combat when values are hidden, buff list names cached once per spellbook, and timer text and cooldown widget calls only when something changed. In-combat Main Bar debuff timers from 2.1.11 are unchanged.

## What's new in 2.1.11

- **Main Bar target debuff timers in combat fixed:** in combat the client can hide the unit token on an aura change event. The cast memory code compared that hidden token directly, which raised an error and stopped cast memory, so Main Bar debuffs (Druid Lacerate, Rip, Rake, Faerie Fire, Moonfire, Demoralizing Roar and all other classes) did not show in combat. Hidden tokens are now handled safely and the player and target aura changes are both checked.
- **Timers start even when no aura event arrives:** a cast now starts its debuff timer after a short fallback delay when the target aura event is missing, and several fast casts are kept in a queue.
- **Exact bleed durations:** spell duration reading now takes the longest time on a tooltip line, so Lacerate reads 15 seconds instead of its 3 second tick period. Tooltip lines that mention casting time or cooldown are no longer skipped, so Curse of Tongues and similar spells get their duration.
- **No false timers from helpful spells:** helpful Main Bar spells go to player buff memory, harmful spells to target debuff memory. Spell names and durations are pre-cached for every known spell, and a hidden spell name is read from the spell tooltip.
- **Timer text shows even when the cooldown widget call fails:** the countdown text is set before the cooldown widget call, which is protected on Forever.

## What's new in 2.1.10

- **Main Bar tracks target debuffs for all class abilities:** the Main Bar now shows the debuff timer on a slot for any ability that puts a debuff on your target, not only the small class debuff list. Matching uses the spell rank IDs, the spell name and close names such as Judgement to Judgement of Wisdom. It works out of combat and in combat: when the client hides target auras, the last readable target snapshot and harmful cast memory keep the timer on the slot. Self buffs and instant nukes do not create a false target timer.
- **Turn bar tooltips off:** a new **Show tooltips on bars** switch in **Layout & Anchors** hides all spell and item tooltips on the HUD bars, including click-to-cast icons.
- **Accurate spell durations:** spell duration reading now ignores cast time, channel time and cooldown lines, so a cast-time spell is not saved as a target debuff.

## What's new in 2.1.9

- **Buffs & Procs in combat fixed for all 9 classes:** when the client hid aura data in combat, the pre-combat buff snapshot could label a cached buff aura with the wrong spell (on Warlocks the first class buff, Fel Domination, appeared in place of your real buffs) and the snapshot did not read number icons. Each cached aura now keeps its own spell ID and icon, so real buffs keep their icon and tooltip in combat.
- **No false buffs from other casts:** spell name matching compared two empty names as equal in combat. Any cast could then be saved as the first tracked buff (Fel Domination for Warlocks). Name matching now needs a real name and uses saved spell names in combat.
- **Combat snapshot hardened:** the readable buff snapshot is built from the raw aura list, the readable aura list or the aura map, also when aura fields are marked secret. Buff icons and spell names are saved before combat and reused in combat. Combat cast memory is used only while the client hides buff data, so it no longer lingers out of combat.
- **Raid Reminder saved buffs hardened:** the last readable buff scan also falls back to the readable aura list and aura map.

## What's new in 2.1.8

- **Raid Reminder stays visible in combat:** when the client hides aura data in combat, reminders no longer disappear. A buff that was active in the last readable scan stays known until its end time, and a reminder spell you cast in combat is remembered for its duration, so its reminder hides until the buff ends. A reminder that cannot be found this way shows again. Hunter's Mark hides after you cast it and shows again when you change target. An empty aura list in combat no longer clears the saved active buffs.

## What's new in 2.1.7

- **Raid Reminder is now customizable like Edit spells:** the Raid Reminder page has one editable reminder list for your class and spec. Use Remove to hide a built-in reminder and Restore to show it again, use ^ and v or drag rows to reorder, and type a buff or spell name or ID with Enter, or drag a spell from your spellbook onto the card, to add a reminder. A duplicate of a built-in or custom reminder is rejected. Reset list restores the default order and keeps your custom buffs. Edits are saved for that character.
- **Buffs & Procs stays visible in combat:** when the client hides buff data in combat, the bar now keeps its readable pre-combat snapshot instead of replacing it with an empty list. The snapshot is also used in combat when the client returns an empty aura list without secret fields. Cached spell names are used for raw aura name matching, and snapshot matching now also works through the tracked spell names.

## What's new in 2.1.6

- **Codex scroll fixed:** the Loot Codex no longer jumps back to the top when you scroll down. Item names that load late now update in their rows in place, without rebuilding the page, so the list keeps its scroll position.
- **Wishlist click keeps your place:** clicking Add or Wishlist on an item row now keeps the list at the same scroll position.
- **Journal scroll fixed:** the same late item name update in the Journal Bosses and Loot tabs now also updates in place and no longer resets the page.

## What's new in 2.1.5

- **Full Loot Codex:** the WildAuras Codex page now has all eight tabs: Dungeons, Raids, Reputations, PvP, Vendors, World bosses, Item sets and Wishlist. The tabs are compact so all eight fit on one row of the WildAuras window.
- **Reputations:** each faction is in the dropdown; the side column lists its standing tiers (Friendly, Honored, Revered, Exalted) and the item rows show the standing needed, rank, cost in gold or currency, and the Wishlist button.
- **PvP:** the Honour rewards list for your side, grouped by reward tier, with rank or cost and the Wishlist button.
- **Vendors:** vendor lists for your side, with price, requirement and the Wishlist button.
- **World bosses:** Azuregos, Lord Kazzak, Ysondre, Lethon, Emeriss and Taerar in the side column, grouped items and drop chance for each item.
- **Item sets:** Dungeon sets, Raid tier sets, PvP sets and Other sets in the dropdown; the side column lists the sets and the right side shows the pieces of the chosen set.
- **Wishlist:** the Wishlist tab shows the items you added. Click Add on any loot row to add an item, and click the item in the Wishlist tab to remove it. The wishlist is saved per character.
- **Grouped item rows:** the boss or tier group name now shows as a header row above its items when All bosses or All items is selected.
- **Search:** the search box is in the picker row. It searches every item in the current tab across all lists and shows the list and group for each hit.

## What's new in 2.1.4

- **Tab labels show again:** the tab buttons on the BiS Manager, Loot Codex and Journal pages had hidden text. They now read Plan, Leveling, Settings, Dungeons, Raids, My plan wishlist, Bosses, Loot and Quests.
- **Item rows fixed:** in the Codex and Journal the item name and its details (slot, item level, requirement, boss) no longer draw on top of each other. Each row shows the name on line one and the details on line two.
- **BiS slot cards fixed:** "Choose item" and "Click to pick gear for this slot" no longer overlap. Empty slots show a clean WildAuras glyph in place of the broken green square.
- **Wishlist button:** the star symbol did not draw in the game font and showed as a box. Codex rows now read "Add" or "In plan" instead.
- **Class icon:** the class button uses the correct class icon path.
- **Less stutter:** below level 60 the Leveling tab no longer asks the game for world drop, crafted and vendor item data that is not loaded yet. The late-load check now runs at most twice, so the page does not redraw in a loop.
- Checks: Lua 5.1 syntax check, reference check, banned-name scan and the page render stub test passed. Live in-game rendering and frame time were not viewed.

## What's new in 2.1.3

- **BiS Manager crash fixed:** the error `Library.lua:101: bad argument #1 to 'SetSize'` no longer occurs when the BiS Manager page opens. The Leveling tab now draws.
- **Leveling list fixed:** the Leveling tab only shows items you can get at the chosen level. It now uses the quest required level and the dungeon level range, not only the item's own required level. Level 6 Hunters no longer see level 50+ quest rewards, raid drops or epics. When no item fits, the card shows the next level that has one.
- **Stutter reduced:** the Leveling tab no longer asks the game to load item data for high-level items. When new item data arrives, only that slot is sorted again instead of every slot. The page also refreshes when late item data arrives, so "Loading items..." clears.
- Checks: Lua 5.1 syntax check, reference check, banned-name scan, page render stub test and a ranking stub test passed. Live in-game speed and rendering were not viewed.

## What's new in 2.1.2

- **Journal crash fixed:** the `attempt to call a nil value` error in the journal shell header no longer occurs when you open the journal from the loot browser or a slash command.
- **Pages load on the first click:** opening BiS Manager, Loot Codex or Journal now shows the full page at once. You no longer have to click away and back, and the page no longer shows partial tabs and empty space.
- **New WildAuras pages:** BiS Manager, Loot Codex and Journal are rebuilt as native WildAuras pages. They use the WildAuras widget style (navy cards, azure pills, gold marks, own icons and layout) and the same data and features as before:
  - **BiS Manager:** Plan, Leveling and Settings tabs. Pick gear for each slot on the left, switch spec in the centre, set options on the right. The Leveling tab shows per-level lists and has its own **Create plan** button. Plan tabs show your gear at a glance.
  - **Loot Codex:** Dungeons, Raids and My plan wishlist tabs with search, a boss column with boss portraits, and item rows with icon, slot, item level, drop chance and a wishlist star. Click a row to show the item tooltip; click the star to add or remove it from your plan wishlist.
  - **Journal:** pick a dungeon or raid, then switch between Bosses, Loot and Quests. The Bosses tab shows abilities and tips, the Loot tab lists drops with sources and chances, and the Quests tab lists quests with gives and needs.
- **Journal link fixed:** clicking a journal link in the Codex opens the Journal page inside the WildAuras window.
- Checks: Lua 5.1 syntax check, reference check, banned-name scan and a stub render test of all three pages (every tab) passed. Live in-game rendering was not viewed.

## What's new in 2.1.1

- **Error fixed:** the journal no longer throws `Clears.lua:138: attempt to index local 'db'` when a game event arrives before the saved data is loaded. The journal data now loads before any event handler runs, and the clear-times table has a fallback.
- **WildAuras skin for the new pages:** the BiS Manager, Codex and Journal now use the WildAuras look: deep navy panels, azure light with violet and gold marks, the WildAuras crest in window headers, and the WildAuras logo in place of the old F mark. Window headers get an azure wash and an azure-to-violet top line.
- **Separate windows re-skinned:** pop-out windows (BiS Manager, Journal, prompts and text windows) use the same WildAuras header, crest, top line and colours. They are now titled WildAuras BiS Manager and WildAuras Journal.
- **Leveling tab fixed:** the Leveling tab no longer shows raw text keys such as `PLAN_LEVELING_CREATE` or `PLAN_TAB_LEVELING`. All labels are now real text: Leveling, My character, Create plan, Top pick, Equipped, Stored, iLvl, Req and the hint line.
- **Leveling tab layout fixed:** the Leveling tab is on its own layer below the tabs, so the Plan tab slots, character model and buttons no longer show through it. Slot cards have clean rows with icon, name, item level, required level and source.
- Checks: Lua 5.1 syntax check, reference check, banned-name scan, locale key check and the Leveling tab stub test passed. Live in-game behavior was not tested.

## What's new in 2.1.0

- **One WildAuras window:** the BiS Manager, the Codex loot browser and the Dungeon Journal are built into the WildAuras window. No second window opens. `/wa`, `/wa bis` and the minimap button all open this same window, and the pages sit in the sidebar next to Boss Info under **Journal & Gear**.
- **BiS Manager:** a themed planner with Plan, Leveling and Settings tabs; class and spec menus for all 9 classes; plan tabs (new, copy, rename, delete), Templates, Import and Export, stat weights, hit cap, enemy type and phase 1 to 5; a character model with spec pills; slot cards in two side columns plus weapons below, with Equipped, Stored and missing status; item drawer with ranked picks, upgrades, enchants, sources and stat changes; tooltips and drop alerts.
- **Leveling BiS tab:** pick any class, any spec and any level from 1 to 60. For each slot it ranks the best items you can use at that level and shows the top picks with item level, required level and source, plus Equipped and Stored marks. **Create plan** makes a new plan from the top picks for that class, spec and level.
- **Leveling rules fixed:** required level is now always checked, so high-level gear no longer shows at low level. Armor proficiency is checked by level: Hunters and Shamans wear Leather below level 40, and Warriors and Paladins wear Mail below level 40. Items with an unknown required level stay out until their data loads.
- **Codex (loot browser):** tabs for Dungeons, Raids, Reputations, PvP, Vendors, World bosses, Item sets and Wishlist, with icon tabs and search; instance banner with level range and zone; boss sidebar with portraits and item counts (including All bosses); two-column item cards with icon, name, slot, armor, level, New tag and drop chance; view modes and Wishlist filter.
- **Dungeon Journal:** dungeon and raid pages with banner and crest, level range, boss count, Overview, Map, Quests, Party, Routes, Leaderboard and Wishlist tabs; boss sidebar with level badges and item counts; boss card with portrait, abilities list and items with drop-chance bars and percentage.
- **Notes:** the new pages come from the bundled WildAuras UI layer under the MIT licence (see `WildAuras/UI/THIRD_PARTY_NOTICES.txt`). The old plain BiS Wishlist, Loot Finder, Loot Browser and Boss Journal pages are retired, and their old tooltip and alert hooks are off so nothing fires twice.
- Checks: Lua 5.1 syntax check, reference check, banned-name scan, and a stub test of the Leveling tab (level 6 Hunter: no Mail, no high-level gear, dual-wield and two-hand rules, plan creation) passed. Live in-game behavior was not tested.

## What's new in 1.4.0

- **No Forever Leveling BiS requirement:** WildAuras no longer lists `ForeverLevelingBiS` as an optional dependency, reads its API or needs it installed. The Leveling stage, Loot Browser upgrades, Loot Finder For You filters, tooltip lines and drop alerts now use the new native item catalog built from WildAuras data.
- **Native item catalog (`Data/Catalog.lua`):** indexes 3,158 items from WildAuras drops, quest rewards, tier sets, BiS lists and item stats, then combines them with item info from the game client: item name, quality, item level, required level, equip location and icon. It maps items to gear slots, filters by class armor and primary stat, compares items with your worn gear by item level, and builds per-slot leveling picks for your class and level. Item data loads while the BiS Manager page is open and updates when it arrives.
- **BiS Manager:** the BiS page is now a slot-based planner. A two-column grid shows all 17 slots with icon, pick, source and owned, equipped or missing status. Click a slot to open its editor with ranked picks (item level, source, tooltip), Top pick, or Add item to search and pick any fitting item from the catalog. Custom picks can be any item that fits the slot. Tooltips show the new leveling pick and item level upgrade lines. Drop alerts now fire for wishlist picks and for items at least 1 item level above what you wear.
- **Native Leveling BiS:** the Leveling stage shows your class, armor type and primary stat, a 17-slot leveling plan with item level compared with your worn gear (green gain, red loss), a slot editor with the best items at or below your level, pinning, an Add item catalog search, and a live upgrades list ranked by item level gain. Pinned picks are saved per character.
- **Loot Browser:** rows now have two lines: name with drop chance text and chance bar, then slot, armor, item level, required level and source. A Wishlist chip replaces My BiS, Upgrades now uses the native catalog, Item sets replaces Tier sets, and the Upgrades list sorts by item level gain with a `+N iLvl` tag.
- **Boss Journal:** Boss list rows show the item count for each boss. The Loot tab rows show boss, required level, drop chance text and a chance bar. Each instance has a new Wishlist tab that lists your BiS Manager picks that drop there, sorted missing first, with boss, item level, chance bar, owned or missing status and click to open the boss.
- **Loot Finder:** the For You card is always available with the native catalog, with Only upgrades (item level over worn gear) and Wish listed (BiS Manager picks) filters, item level gain tags, and two-line rows with drop chance bars.
- Checks: Lua 5.1 syntax check for 82 files, reference check, banned-name scan and a mock harness for the catalog, BiS Manager (both stages, slot editors, item picker, custom picks), Loot Browser, Loot Finder and Boss Journal tabs passed. Live in-game behavior was not tested.

## What's new in 1.2.2

- **Edit mode no longer moves your bars:** sample icons change bar sizes in edit mode, test mode and the level 60 preview. Those size changes no longer run the auto-position reflow while the mode is on or while the bars refresh as the mode opens or closes, so saved anchors stay where you put them.
- **Right-click lock for every module in edit mode:** right-click a module box to lock it in place. A locked module has an amber border and a `(LOCKED)` name chip. It cannot be dragged, Reset Positions skips it, and auto-positioning never pushes it. Right-click it again to unlock it. Lock state is saved per character and included in layout codes.
- **Health and mana bar values show again:** the client can report player health and power as secret values. The resource bar now passes those values straight to the bar and text widgets instead of dropping them, so the bars fill and show `current / max` text again.
- **No more `?` icons on class bars:** spell icons now fall back to the spell name, the full spell info and the spellbook's own icon, and auto-known spells keep the spellbook icon. A spell ID with no client name and no icon is hidden instead of showing a red question mark.
- Lua 5.1 syntax check, reference check, focused mock tests for edit-mode reflow, module locks, secret resource values and icon fallbacks, and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 1.2.1

- **Fixed the BiS Wishlist load error:** `Gear/BiS.lua` now adds its item tooltip lines with the client's `TooltipDataProcessor` instead of the `OnTooltipSetItem` tooltip script, which this client rejects. The older tooltip hook stays as a safe fallback. The BiS page, spec selector, picker, Loot Browser `My BiS` filter, drop alerts and `/wa bis` commands load again.
- **Item tooltips:** BiS wishlist status, rank and source lines show on item hover again, and the tooltip marker resets when a tooltip closes.
- Lua 5.1 syntax check, reference check, focused tooltip hook mock test and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 1.2.0

- **BiS Wishlist page and picker:** added ranked BiS lists for all 28 specializations, with a per-character spec selector that detects your current spec (including separate Druid Bear and Cat choices). Keep the default top pick or choose another ranked item for each slot. The page under Boss & Dungeon Info shows owned, equipped and missing status, progress totals and item sources, with a toast, chat message and sound when a missing pick drops. Missing item data is requested from the client and the page refreshes when it arrives.
- **Loot Finder page:** a new page under Boss & Dungeon Info filters every dungeon and raid drop by slot, armor type, stats and resistances, puts missing BiS picks first, marks BiS rows in gold and opens the source boss in the Boss Journal on click.
- **Loot Browser My BiS filter:** the Loot Browser now has a `My BiS` chip that shows one row per unique pick, includes matching tier sets, sorts missing picks first, marks BiS rows in gold and adds unique pick counts to the summary. Item tooltips show wishlist status, rank and source.
- **Gear & Trinkets module:** two movable anchors, GEAR SETS and TRINKETS, with new settings pages for Gear Sets and Automatic Swaps. The sets bar equips on click, queues in combat, saves with Shift-click, renames with Ctrl-click, shows equipped and missing-item borders and creates new sets with `+`. The **Click equipped set to take it off** option restores previous gear when you click the equipped set again. The trinket bar shows equipped trinkets and weapons with cooldown sweeps, works in combat and opens a bag picker on right-click.
- **Automatic swaps:** rules for mount, drinking, Druid forms, dungeon, raid, battleground, profession, gathering, resting, primary spec, secondary spec and open world choose a saved set by priority. Swaps made outside the open world restore your previous gear when the rule ends. Failed equips are retried, and the active rule and previous-gear backup are saved in your profile so the restore survives a reload. Gathering mode can be toggled from the page or with `/wa gear gathering`.
- Lua 5.1 syntax check, reference check, focused mock tests for BiS picks/status/tooltips/alerts/spec matching/item data requests, Loot Finder filters, My BiS dedupe and tier sets, Gear sets/combat queue/restore/auto swap retry and reload persistence/picker/trinket bar/pages, and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 1.1.1

- **Boss frames work without encounter detection:** Boss frames now show from live `boss1` to `boss5` units even when no raid encounter is active. Unit checks accept both boolean and numeric results. When boss unit names or health values are secret in combat, frames use the encounter name, a lookup by NPC ID, or a numbered fallback name, and stay separate for each boss.
- **Combo points for Rogue and Cat Form:** Combo points now show as a separate top-right `N CP` label on the resource bar, including `0 CP`, for Rogue and Druid Cat Form. It does not depend on `UnitPower` alone: it takes the highest readable value from `UnitPower`, `C_Spell.GetComboPoints` and `GetComboPoints`. The label hides in other Druid forms.
- **Raid Reminder no longer shows false icons in combat:** When the client makes aura names, spell IDs or other aura fields secret in combat, missing reminders that cannot be confirmed stay hidden. Active buffs from the last readable scan are remembered with their expiry time, readable aura IDs and names still match, and weapon enchant or target aura checks treat secret results as unknown instead of missing.
- **Bars keep tracking in combat:** Buffs & Procs, proc glow, stance checks and target timers now use a readable pre-combat aura snapshot and player cast memory when aura fields are secret in combat. Target changes clear old target timers, and target debuff memory works without a readable target GUID. Health and power bars read the percent curve and show a percent value instead of `0` or a stale value when exact numbers are secret.
- Lua 5.1 syntax check, reference check, focused mock tests for combo points, boss frames, Raid Reminder, combat aura tracking and resource percent fallback, and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 1.1.0

- **Fixed the combat action-blocked errors:** switching Druid form in combat could call `Frame:Hide()` on a protected slot, and Raid Reminder anchor updates could call `Frame:ClearAllPoints()` on a protected group frame in combat. Protected slot visibility, bounds and anchor moves now wait until combat ends. Secure click buttons are anchored to the screen instead of the icon frame, and form and stance click buttons use secure state drivers for the active list.
- **Fixed combo points:** Rogue and Druid Cat Form combo points now show as `N CP` in the resource bar, including `0 CP` when you have no points. The value is read with the combo point power type first, with older API fallbacks.
- **Raid timers reliability:** encounter start and boss unit checks now handle secret values safely, zone lookup falls back to instance and real zone names when the map ID is missing or wrong, and each module starts in its own protected call so a class module error cannot stop raid timers from starting. Encounter events use the same safe name lookup. Hyjal Summit and other multi-boss packs need a readable encounter ID or boss name to pick the boss.
- **Separate bars for Warrior stances and Druid forms:** Battle, Defensive and Berserker stances, and Caster, Bear, Cat, Travel, Aquatic and Moonkin forms, each have their own editable Main Bar list. The bar switches to the active stance or form list. Travel and Aquatic Form include the caster form spells and Dash.
- **Spell versions:** Warlock Curse and Bane slots and Mage Polymorph slots let you choose which version shows, with `<` and `>` controls and a version label on each slot row.
- **More bar customization:** all known castable class abilities are added to the slot list automatically. Every list has disable and up/down reorder controls, and each main bar card has size `-` / `%` / `+` controls and a Vertical/Horizontal switch. Bar sizes are saved and included in layout export and import.
- Lua 5.1 syntax check, reference check, focused mock tests for Druid, Warrior, Warlock, Mage, Rogue and Hunter, and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 1.0.1

- Fixed the Boss & Dungeon Info unit tooltip error in combat with secret unit values. The tooltip no longer compares secret strings, and it falls back to the hovered unit when tooltip unit data is secret.
- Lua 5.1 syntax check, reference check, focused secret-string tooltip test and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 1.0.0

WildAuras 1.0.0 is the new stable release. It builds on the stable 0.7.5 base and adds the newest raid, class HUD, settings and audio updates. Older builds are kept for reference.

- Resource bars now use the right colors: energy is yellow for Cat Form and Rogues, rage is red for Bear Form and Warriors, and mana is blue. An icon on any spell bar turns blue and dims when you do not have enough mana, rage or energy for it.
- Fixed the Druid shapeshift cost lines on mana bars, including the thin form mana bar. Cast bars now fill from empty to full for casts; channel bars drain.
- Added a Healing Bar for every class with healing spells. It shows normal heals in every form, and cooldown heals stay on the Cooldown Bar.
- Main bars now show every known class ability, so Druid caster spells such as Wrath, Starfire and Hurricane show out of form and on any specialization. Automatic duplicates are removed across bars: a spell appears only on its highest-priority bar (Totem, Cooldown, Healing, Stance or Main). Manual additions in Bars & Spells are still allowed.
- Bars & Spells is reworked with bar visibility switches, live on-screen spell counts per bar and spell lists that match the automatic bars. Items & Consumables has an expanded tracking list and lets you add or remove custom items.
- Raid Reminder lists more built-in spells and abilities for each class and spec. Clicking a reminder casts self-only abilities on you, casts group buffs on a friendly target or on you, and casts Hunter's Mark on your target.
- Settings search results now scroll to the matched setting and glow around it for about 2 seconds. The settings window is clamped on screen, and old off-screen saved positions are repaired.
- Turning a bar part on or off now shifts directly touching groups to make room, and only through groups in the touching chain. Unrelated groups on the other side of the screen do not move.
- Added a manual specialization selector to Class HUD for all 9 classes, with separate Druid Bear and Cat choices. The choice is saved per character and included in settings export and import. Druid mana bars also show shifts left.
- Updated Barrow Deeps, Hyjal Summit and Onyxia's Lair raid packs. Barrow Deeps has 9 encounters and 76 tracked abilities, Hyjal Summit has 13 encounters and 123 tracked abilities, and Onyxia's Lair has 1 encounter and 13 tracked abilities. Mechanics and callouts are updated.
- Fixed the icons for raid timers, Boss Tip and boss frames. Every raid timer has the correct ability icon, including the pack icons for berserk, Wild King Beast Form, Umbrinoth portals and the Onyxia whelp. Boss Tip and boss frames show the boss journal portrait, with the boss icon fallback.
- Fixed the Circles feature. The CIRCLES anchor now shows a colored countdown ring with the pack callout, such as SPREAD, MOVE, MOVE OUT or Dodge Slam, instead of a generic red glow. Hyjal Summit calls for Putrefaction, Starfall, Soul Rip and Savage Slam match the pack, and Lunar Fire or Umbral Fire shows MOVE OUT with a 20 s ring. Test mode shows the SPREAD sample from the pack options preview.
- Restored rounded timer cards with accent strips, icons, gloss, cast pulse and time colors. Timer bars and prewarn bars keep hover tooltips. Key timers turn red near landing, and explicit text callouts use yellow text.
- Added a fourth raid audio set (Set 4) with new alert, prewarn, berserk and pull sounds. Select it with `/wa raid set 4`.
- Fixed the secret-number error in text fitting. Health and mana text now stay visible while values are secret, and extra resource text skips fitting when it is secret.
- The level 60 preview switch now updates all class bars immediately, in combat and out of combat, with no reload.
- Cast bar, target cast bar and all swing timer bars now have six preset styles and live sliders, switches and color swatches. The default cast bar is now 16 px high instead of the old thick bar.
- Audited every class and specialization main bar and cooldown bar against Forever spell data and added missing abilities for Paladin, Shaman, Mage, Warlock, Druid, Warrior, Rogue, Priest and Hunter, with correct rank IDs.
- Audited proc glow, icons, Spell Activation Overlay textures and button glow art. Added missing initial glow sizes, fixed the button glow ants animation and frame size, cropped the overlay info icon, and mapped overlay textures that have no local file to existing client art.
- Lua 5.1 syntax check, mock test suite and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 0.7.4

- Edit mode Done now reopens the settings page where you clicked Edit layout or Enter edit mode. Home, Class HUD, Layout & Anchors and Boss Info entry buttons all remember their page.
- Edit mode hover tooltips now list all controls: Hold Left Click to move, Shift + Left Click to open settings for that module, and Shift + Right Click to disable that module.
- Shift + Left Click on a module box exits edit mode and opens its settings page: class groups open Layout & Anchors, Spell Activation Overlay opens Class HUD, Boss Frames and Boss Tip open Boss Info, Raid Timers, Alerts, Prewarns and Pull Timer open Raid & Dungeon, Raid Tools groups open Raid Tools, Raid Reminder opens Raid Reminder, and the extra bars open Raid Extras.
- Shift + Right Click disables the module on the spot without opening settings. Class groups, raid groups, boss frames, raid tools and the Spell Activation Overlay turn off through their normal saved switches. On-demand boxes such as Break Timer and Assignments hide until they are used again. Edit mode stays open so you can disable more modules.
- Raid Reminder icons are now clickable. Hover shows the missing buff or ability and Left Click casts it through a secure button, even when click-to-cast is off. Click buttons hide in edit mode and while the settings window is open.
- Lua 5.1 syntax check, mock test suite and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 0.7.3

- Fixed spec recognition. The addon now reads talent points from the talent tabs before it trusts the specialization API, with a talent-info fallback, then the API, then the known-spell fallback. A Warlock with 5/28/0 points now shows as Demonology, not Affliction.
- Fixed Warlock Soul Link on the Armor Bar: the slot now includes the learnable spell 19028 and the buff 25228, and it shows for Demonology. Soul Fire and Howl of Terror are now shown for all Warlock specs, and Shadow Bolt and Searing Pain are on the Warlock main bar. Removed the wrong Elemental gate from Shaman Nature's Swiftness.
- Added racial cooldown icons for all races: Human, Dwarf, Night Elf, Gnome, Orc, Undead, Tauren, Troll, High Order Skyborne and Windshaper Skyborne, including class-specific Priest racial spells. Unknown racial spells stay hidden.
- Raid Reminder now defaults to Anywhere. Old profiles that used the old default move to Anywhere once, and later scope choices are kept.
- The Raid Reminder page now lists every built-in reminder spell and ability for your class and spec, including Demon Armor, Demon Skin and Soul Link for Demonology, with the rule for each. Tracked self buffs remain listed with their status.
- Fixed unreadable bar text. Added text fitting with an ellipsis and explicit text widths for Pet Info, Cast Bar, Target Cast Bar, Health & Mana Bar, Swing Timers, Boss Cast Bar, Raid Power and Shield bars, Raid Cooldown rows, Kick bar, Break timer, Boss warning and Raid Requests. Pet Info text no longer runs under the pet action buttons, and long target cast names no longer overlap the timer.
- Lua 5.1 syntax check, mock test suite and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 0.7.2

- Fixed the gold dashed rectangle grid around the HUD after a layout import enabled the Spell Activation Overlay proc glow. The glowing button border now shows one animated frame at the icon edge instead of the whole 256x256 atlas sheet.
- Added a self-contained ant-border animation so the proc glow does not depend on the global texture animation helper.
- Lua 5.1 syntax check, mock test suite and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 0.7.1

- Fixed the Profiles page settings code box. It is now a single-line EditBox that scrolls sideways, so long WAS1 and WAL1 codes no longer wrap down and cover the Export settings, Export layout, Import settings and Clear buttons or the Saved data section.
- Moved the button row and status line up and reduced the code card height to fit the single-line box. The default note says that the code box shows one line and scrolls sideways.
- Lua 5.1 syntax check, mock test suite and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 0.7.0

- Added icons across the Boss Journal and Loot Browser: dungeon and raid icons on home cards, instance headers, search results and Loot Browser sources; boss icons on rosters, boss lists, boss detail headers, boss frames and the boss tip panel; and a dedicated icon for Umbrinoth. Wide instance art is cropped to a square icon.
- Added dedicated icons for Trash Drops (skull), Quest Rewards (book), Shared Drops (bag), Unconfirmed Drops (question mark) and chests. Regular bosses without a journal icon use a neutral boss icon.
- Added item icons to every loot row, quest reward row, tier set piece and search result with a safe fallback. Boss abilities and tracked abilities show spell icons. Boss cast bars show the casting ability icon. Quest rows, quest details, tier set rows and tier set results show icons.
- Reworded boss tips that only spoke to the tank, healers or ranged players so they read as advice for the whole group. Boss tip panels and tooltips use the journal tip as the one canonical tip, so old and new text no longer mix or duplicate.
- Added Export layout on the Profiles page. It puts a WAL1 layout-only code in the code box with anchors, HUD scale, bar direction, group visibility, vertical bars, swing options and style, bar text and resource bar parts. Paste that code on any character and press Import settings twice to apply the layout to every character and to new characters of any class. Class bars, click options, raid settings, tools and other class settings stay unchanged. Full WAS1 settings export and import is unchanged.
- Lua 5.1 syntax check, mock test suite and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 0.6.1

- Fixed the search box font call on the Boss Journal home page and the Loot Browser page. The EditBox font call now passes a flags value and has a safe fallback font.
- This removes the "bad argument #3 to 'SetFont'" error when the Boss Journal home page opens.
- Lua 5.1 syntax check, mock test suite and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 0.6.0

- Rebuilt Boss Journal and new Loot Browser for every dungeon and raid, with our own layout, data format and search.
- Boss Journal home has a text search (Enter or Search), All / Dungeons / Raids filters, All levels / My level filter, and a Loot Browser button. Search finds bosses, items and quests across all 38 instances.
- Instance pages now include Overview, Bosses, Loot and Quests tabs. Overview shows facts, description, boss roster tags, quest list, raid player size and raid tier sets. Bosses show a full selector list plus detail card with level, portrait, boss tip, abilities, tracked timers and drops. Loot is a sortable browser with All / Epic / Rare / Uncommon / Other filter chips and click-to-source. Quests show a full quest list, status, compact story chain, objectives, rewards and pick-up and turn-in details.
- New Loot Browser page: search all drops by item, boss, instance or item ID; browse all 38 instance sources; filter by All / Dungeons / Raids / Tier sets and by quality; open a drop on its source boss in the Boss Journal; open a tier set to see its 6 pieces and 4 crafted alternatives.
- Refreshed loot and drop chances with merged data: 346 bosses, 401 entries, 2,973 loot rows and 547 quests. New bosses include Pyroguard Emberseer, Goraluk Anvilcrack, Mor Grayhoof and more. Bosses have level and portrait data where known.
- Drop chances show estimated values with a ~ prefix and tooltip source line. Observed, Wowhead Forever, Icy Veins and community estimates are ranked, and every row keeps its source and sample where known. Shared drops and trash drops have their own entries.
- Added 18 raid tier sets with 6 set pieces and 4 crafted alternatives each, plus Coldflame Saber and other missing loot.
- Loot data credits: LibForeverLoot (MIT) and Wowhead Forever / Icy Veins snapshots.
- Lua 5.1 syntax check, mock test suite and banned-name scan passed. Live in-game behavior was not tested.

## What's new in 0.5.0

- Settings import and export on the Profiles page. Export settings puts the current character profile in the code box as a WAS1 code. Paste a code, pick Character, Spec, Class or Account, then click Import settings twice to confirm. Character changes one character; Spec also updates other saved characters of your class and spec; Class updates every saved character of your class; Account updates every saved character.
- Spec, class and account imports become starting presets for new characters. A class import clears older spec presets for your class. An account import clears class and spec presets. WildAuras records the class and spec of each saved character at login to match scopes.
- Imported codes are checked and cleaned. Unknown fields are dropped, types are checked, scale is limited to 0.25x-3.00x, test mode is cleared, and damaged codes are rejected with a clear message.
- Full Boss Journal: a home list of 38 raids and dungeons, with Overview, Bosses and Quests tabs. The window search finds journal bosses, drops and quests. It covers 343 bosses, 2,424 drops and 547 quests, with 171 boss tips and 1,142 boss abilities. Overview shows the boss roster with summoned, secret, chest, trash and reward tags.
- Boss cards now show boss tips, abilities with spell IDs and hover spell tooltips, drop chances in percent on rows and item tooltips, quest reward links, trash drops, and raid Unconfirmed Drops and Quest Rewards entries.
- Quest cards now show quest experience, objective, level, rewards, reward items, notes, and pick-up and turn-in details.
- Journal data refreshed with updated bosses, split bosses, summoned and extra bosses, updated trash lists, quest lists and drop odds. Existing boss notes, instance descriptions and rich quest details are kept.
- Package checks passed; live in-game behavior was not tested.

## What's new in 0.4.0

- Per-character settings: your profile binds to your character name and realm when the player name is ready at login (including when the name arrives late). Positions, scale, switches, raid tools, reminder scope and tracked buffs no longer transfer between characters. Existing settings saved under the old shared profile move to the first character that logs in.
- Raid test mode is now session-only. Starting a raid test on one character no longer turns it on for another character. The old saved test flag is cleared on load.
- Raid Reminder scope: new Raid Reminder page with four scope buttons: Anywhere, In combat, Dungeons & raids, and Combat or boss (the old behaviour and the default). Test mode and edit mode always show sample icons.
- Boss frames readable layout: the boss name, health percent and cast text now sit on the dark card, and the health and cast fill are thin strips below the text, like the raid timer bars. Boss frames are 56 px tall.
- Paladin: removed the old yellow seal twist marker and its option from the melee swing timer. Unsealed Wrath echoes show in Buffs & Procs and the bundled Spell Activation Overlay. Raid Reminder now counts every Paladin aura (including Retribution Aura and Sanctity Aura, all ranks) as an aura, so it no longer says Devotion Aura is missing while another aura is on.
- Raid Reminder covers all 9 classes and specs: Hunter aspects and Hunter's Mark; Paladin auras and Protection Righteous Fury; Warrior spec stances; Rogue poisons; Priest Inner Fire, Fortitude, Shadow Protection and Shadowform for Shadow; Shaman shields and weapon imbues; Mage armors and Arcane Intellect; Warlock armors and Demonology Soul Link; Druid Mark of the Wild.
- Tracked self buffs: add your own self buffs by spell name or spell ID, such as Thorns (467) on a bear druid or Mark of the Wild. Each row shows if the buff is on you now and has a Remove button. Saved per character.
- Fixed Forever spell IDs for the reminder and armor bar: Mage armors (Frost Armor 168, Ice Armor 7302, Mage Armor 6117 families), Shaman Water Shield 408510. Removed spells that are not in Forever (Molten Armor, Fel Armor, Earth Shield, Aspect of the Viper, Crusader Aura).
- Raid Reminder also checks raw aura names when the client hides aura IDs in combat, so active buffs do not show as missing.
- Raid Reminder icon row now holds up to 8 icons.
- Package checks passed; live in-game behavior was not tested.

## What's new in 0.3.0

- New module: Boss & Dungeon Info, with its own Boss Info and Boss Journal pages in the WildAuras window.
- Boss frames: up to 5 compact frames with a health bar, boss name, health percent and a cast bar with icon, cast name and time left. They scan boss1-boss5, your target, focus and nameplates during an encounter. Left-click a frame to target the boss, hover it for the boss tip. If no unit matches, one frame shows the encounter name.
- Boss tip panel: shows the boss journal tip on screen for 10 seconds when an encounter starts. The old Tip alert is replaced by this panel and comes back if you turn the panel off.
- More journal tips: 147 bosses get a journal tip (125 dungeon bosses and 22 raid bosses). 270 of 317 raid and dungeon bosses now have a tip. 47 optional and rare bosses still say "No journal tip yet."
- Spell tooltips: hover a raid timer bar, a prewarn bar or the BOSS CAST bar to see the ability name, boss and pack, spell ID, timeline, first or repeat time, cast time, prewarn, callout and the boss tip.
- Journal tips in unit tooltips: hover a boss creature in the world to add its journal tip to the game tooltip.
- Boss Journal page: lists every pack and boss with tip, ability count and timed ability count. Hover a boss row to see its tracked ability names.
- Boss Info page: five switches (module, boss frames, boss tip panel, spell tooltips, unit tooltips), test button, edit mode button and reset positions button.
- New anchors: BOSS FRAMES (default left of the screen) and BOSS TIP (default bottom center). Test mode and edit mode show sample frames and a sample tip.
- The window sidebar now scrolls when there are more pages, with a small scroll bar.
- Package checks passed; live in-game behavior was not tested.

## What's new in 0.2.0

- Spec-specific main bars for all 9 classes: each main bar shows the abilities for your current specialization (for example Arms shows Mortal Strike, Fury shows Bloodthirst, Protection shows Shield Slam). Shared abilities stay visible.
- Shaman Totem Bar: 13 totem icons (Earthbind, Stoneclaw, Stoneskin, Strength of Earth, Healing Stream, Mana Spring, Disease Cleansing, Tremor, Grounding, Windfury, Grace of Air, Mana Tide, Searing). Mana Tide Totem shows for Restoration only. The bar has its own anchor, direction option and click-to-cast switch.
- Dungeon timed bars: 52 abilities on 26 dungeon bosses now have timed bars with first times, repeat times or both, plus a 2 s prewarn. The other dungeon abilities keep cast alerts.
- Class extras: Paladin Auras, Seals & Blessings Bar with self blessings (Might, Wisdom, Kings, Light, Sacrifice), Blessing of Sacrifice and Hand of Sacrifice on the cooldown bar, and more spec-gated stances and abilities (Blessing of Light, Soul Link, Molten Armor, Moonkin Form). Priest Fade stays visible for every spec.
- Buffs & Procs: add custom watched buffs (on you) and debuffs (on your target) by any spell name or spell ID, even spells outside your class pack. Hide single auras by name or spell ID without hiding the whole category. New controls are on the Class HUD page.
- Raid Tools extras: auto-announce your cooldowns of 60 s or more, auto-advance the kick rotation when your target is interrupted, ask for Mana Tide, Soulstone or Rebirth, reply that you can give a requested buff, request and reply sounds, and target swap warnings. New switches are on the Raid Extras page. New command: `/wa rt reply [kind]`.
- Click-to-cast: item icons click-use consumables, and the Pet Info bar has Attack, Follow, Stay and Passive pet action buttons. Shaman totems are clickable too.
- Package checks passed; live in-game behavior was not tested.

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
- Raid bar and tools: pull timer, break timer, raid note, assignments, raid warnings, world marks, target marks, raid cast bar, raid power bar, raid shield bar, cooldown tank frame and boss berserk bar.
- Raid timers, alert bars and prewarn bars for Forever raids. Edit mode mutes raid sounds.
- Bundled Spell Activation Overlay 3.2.5 with its own options page: spell alert icons, glowing buttons and sounds. Turn off a separate SpellActivationOverlay add-on when you use it.
- Minimap button with left click for settings and right click for click-to-cast. Drag it around the minimap ring. Links into the EllesmereUI minimap buttons group, and into the add-on list at the minimap.
- Package checks passed; live in-game behavior was not tested.
