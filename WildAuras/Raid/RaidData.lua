-- WildAuras - original raid and dungeon pack data.
-- Combined from raid pack ability lists, timelines, prewarns and callouts
-- plus encounter timing notes, rewritten in WildAuras format.
-- Each timer: first = seconds after pull (number or {min,max}), script = exact
-- timeline times, cd = seconds between repeats (number or {min,max}), cast =
-- cast/channel length, resetOn = spell IDs that reset the timer, pw = prewarn
-- seconds, kind = danger/warn/info. noAuto = wait for triggerOn spell events.
-- maxCount limits repeats. script timelines are fixed pull-relative times.
local _, WA = ...

WA.RaidData = {
    zones = { [3052] = "barrow", [2981] = "hyjal", [249] = "onyxia" },
    -- World bosses are not live on Forever realms yet. No add-on change is
    -- needed when one opens: add a pack here with world = true, key, name,
    -- zone, map, aliases and encounters (same timer format as packs). The
    -- module detects it by boss name outside an instance, for example:
    --   { world = true, key = "azuregos", name = "Azuregos", zone = 16, map = 16,
    --     aliases = { "Azuregos" }, encounters = { { key = "Azuregos", name = "Azuregos",
    --     npc = 6109, aliases = { "Azuregos" }, timers = { ... } } } }
    -- Dormant candidates: Azuregos, Lord Kazzak, Prince Thunderaan and the
    -- Emerald Dragons (Emeriss, Lethon, Taerar, Ysondre).
    worldBosses = {},
    packs = {
        {
            key = "barrow",
            name = "The Barrow Deeps",
            short = "Barrow Deeps",
            zone = 3052,
            map = 3052,
            aliases = { "barrow deeps", "barrow" },
            desc = "Eight boss encounters plus the optional boss Umbrinoth (nine in total) in the Barrow Deeps raid. Timelines, callouts, cooldowns and enrage timers are combined in one pack.",
            encounters = {
                {
                    key = "Chillhowl", name = "Chillhowl", encounterID = 3491, npc = 259867,
                    aliases = { "Chillhowl" },
                    timers = {
                        { key = "squall", name = "Frigid Squall", ids = { 1302882 }, script = { 30.1 }, cd = { 50.5, 51.1 }, cast = 10, pw = 3, kind = "danger", alert = "Frigid Squall - move out of the pull" },
                        { key = "smash", name = "Furious Smash", ids = { 1304936 }, first = 48, cd = { 50.5, 51.1 }, cast = 11, kind = "warn", alert = "Furious Smash - tank hit" },
                        { key = "rime", name = "Rime Slam", ids = { 1302623 }, script = { 8.4, 18.2, 27.9 }, cd = 9.7, pw = 3, kind = "danger", alert = "Rime Slam - tank hit" },
                        { key = "stalagmite", name = "Stalagmite Upheaval", ids = { 1302987 }, script = { 12.0 }, kind = "warn", alert = "Stalagmite Upheaval - move away" },
                        { key = "toss", name = "Snowlder Toss", ids = { 1302770 }, script = { 15.8 }, cd = 18.5, pw = 3, kind = "warn", alert = "Snowlder Toss - dodge the snowball", resetOn = { 1302770 } },
                    },
                },
                {
                    key = "WellofSorrow", name = "Well of Sorrow", encounterID = 3483, npc = 259866,
                    aliases = { "Well of Sorrow" },
                    timers = {
                        { key = "power", name = "Power Overwhelming", ids = { 1311134 }, script = { 10.9, 41.3, 71.7, 102.1, 132.5, 162.9, 193.3, 223.8 }, cd = 30.3, pw = 3, kind = "warn", alert = "Power Overwhelming - raid DoT" },
                        { key = "flood", name = "Merciless Flood", ids = { 1293569 }, first = 25.5, cd = 27.3, cast = 2, pw = 3, kind = "danger", alert = "Merciless Flood - raid frost damage" },
                        { key = "tears", name = "Summon Tears", ids = { 1293400 }, script = { 30.4, 70.7, 111.4 }, cd = 40, pw = 3, kind = "info", alert = "Summon Tears - kill the Corrupted Tears" },
                        { key = "berserk", name = "Berserk", first = 240, kind = "danger", alert = "Berserk soon" },
                    },
                },
                {
                    key = "Amethrax", name = "Amethrax", encounterID = 3484, npc = 259907,
                    aliases = { "Amethrax" },
                    timers = {
                        { key = "pulse", name = "Geode Pulse", ids = { 1305867 }, first = 5.8, cd = 12.1, cast = 1.9, maxCount = 2, pw = 3, kind = "warn", alert = "Geode Pulse - raid DoT" },
                        { key = "attune", name = "Amethyst Attunement", ids = { 1304518 }, first = 31.2, cast = 3, kind = "warn", alert = "Amethyst Attunement - move for the cast" },
                        { key = "breaker", name = "Crystal Breaker", ids = { 1322304 }, noAuto = true, cd = 9.7, cast = 1, maxCount = 3, kind = "danger", alert = "Crystal Breaker - tank frontal" },
                        { key = "expel", name = "Amethyst Expulsion", ids = { 1305127 }, noAuto = true, cast = 3, pw = 3, kind = "danger", alert = "Amethyst Expulsion - move away" },
                    },
                },
                {
                    key = "ElderTangleclaw", name = "Elder Tangleclaw", encounterID = 3486, npc = 259904,
                    aliases = { "Elder Tangleclaw", "Tangleclaw" },
                    timers = {
                        { key = "totem", name = "Summon Totem", ids = { 1298801 }, script = { 14.3 }, cd = { 42.6, 52.3 }, kind = "warn", alert = "Summon Totem - switch to the totems" },
                        { key = "chain", name = "Chain Lightning", ids = { 1302131 }, script = { 5.8 }, cd = { 12.2, 15.8 }, kind = "info", alert = "Chain Lightning" },
                    },
                },
                {
                    key = "TormentoftheSayaad", name = "Ravus and Darlissa", encounterID = 3485, npc = 259905,
                    aliases = { "Ravus", "Darlissa", "Torment of the Sayaad" },
                    timers = {
                        { key = "bang", name = "Out With a Bang", ids = { 1292397 }, first = 15.75, cd = 30.33, kind = "danger", alert = "Out With a Bang - run out with the bomb" },
                        { key = "attract", name = "Primal Attraction", ids = { 1292375 }, first = 25.5, cd = 40, kind = "warn", alert = "Primal Attraction - kill the soulmates" },
                    },
                },
                {
                    key = "SonyaDarkhallow", name = "Sonya Darkhallow", encounterID = 3490, npc = 259912,
                    aliases = { "Sonya Darkhallow", "Sonya" },
                    timers = {
                        { key = "kick", name = "Forceful Kick", ids = { 1292753 }, first = 15.7, cd = { 20.5, 21.9 }, kind = "danger", alert = "Forceful Kick - tank knockback" },
                        { key = "fan", name = "Fan of Knives", ids = { 1292396 }, first = 21.0, cd = { 30.1, 30.6 }, kind = "warn", alert = "Fan of Knives - raid bleed" },
                        { key = "enveloping", name = "Enveloping Shadows", ids = { 1292989 }, noAuto = true, triggerOn = { 1292989 }, cast = 3, kind = "danger", alert = "Enveloping Shadows - dark phase" },
                        { key = "deepening", name = "Deepening Shadows", ids = { 1305053 }, noAuto = true, cast = 22, kind = "danger", alert = "Deepening Shadows - 22 s of Shadow Barrage" },
                        { key = "barrage", name = "Shadow Barrage", ids = { 1305053 }, noAuto = true, cd = 6.05, maxCount = 3, kind = "danger", alert = "Shadow Barrage - dodge the knives" },
                    },
                },
                {
                    key = "KhaliththeDreadspinner", name = "Khalith the Dreadspinner", encounterID = 3489, npc = 259902,
                    aliases = { "Khalith", "Arrax" },
                    timers = {
                        { key = "pierce", name = "Dreadful Pierce", ids = { 1292327 }, script = { 10.7 }, cd = { 13.3, 17.0 }, cast = 2, pw = 3, kind = "danger", alert = "Dreadful Pierce - tank hit" },
                        { key = "blight", name = "Ruinous Blight", ids = { 1292328 }, script = { 20.5, 46.0, 71.7, 97.2 }, cd = 25.5, pw = 3, kind = "warn", alert = "Ruinous Blight - raid poison" },
                        { key = "fixate", name = "Fixate", ids = { 1308207 }, first = 21, cd = { 21.0, 21.9 }, kind = "warn", alert = "Fixate - kite Khalith" },
                        { key = "gallows", name = "Coiled Gallows", ids = { 1308194 }, noAuto = true, cast = 4, kind = "danger", alert = "Coiled Gallows - break the web on the fixated player" },
                    },
                },
                {
                    key = "DellynarSongwood", name = "Del'lynar Songwood", encounterID = 3487, npc = 259911,
                    aliases = { "Del'lynar", "Dellynar" },
                    timers = {
                        { key = "orb", name = "Arcane Orb", ids = { 1295752 }, first = { 19.6, 20.5 }, cd = { 20.7, 23.0 }, cast = 3.5, kind = "warn", alerts = { "Arcane Orb - Group 1 soak (odd orb)", "Arcane Orb - Group 2 soak (even orb)" } },
                        { key = "tempest", name = "Runic Tempest", ids = { 1296873 }, first = { 25.7, 26.6 }, cd = 40, kind = "danger", alert = "Runic Tempest - run out with the rune" },
                        { key = "advance", name = "Inexorable Advance", ids = { 1296945 }, first = { 46.4, 54.5 }, cd = 52, kind = "warn", alert = "Inexorable Advance - move to the boss" },
                        { key = "cascade", name = "Arcane Cascade", ids = { 1295636 }, noAuto = true, kind = "danger", alert = "Arcane Cascade - dodge the Arcane Images" },
                    },
                },
                {
                    key = "Umbrinoth", name = "Umbrinoth", encounterID = 3488, npc = 0,
                    aliases = { "Umbrinoth" },
                    timers = {
                        { key = "berserk", name = "Berserk", first = 514, kind = "danger", alert = "Berserk soon" },
                    },
                },
            },
        },
        {
            key = "hyjal",
            name = "Hyjal Summit",
            short = "Hyjal Summit",
            zone = 2981,
            map = 2981,
            aliases = { "hyjal summit", "hyjal" },
            desc = "Thirteen encounters in the Hyjal Summit raid. Timelines, prewarns, callouts and cooldowns are combined in one pack.",
            encounters = {
                {
                    key = "Bandalar", name = "Bandalar, Summit Guardian", encounterID = 3337, npc = 249790,
                    aliases = { "Bandalar" },
                    timers = {
                        { key = "nature", name = "Force of Nature", ids = { 1250316 }, script = { 20.6, 81.3, 142.0, 202.7, 263.4 }, cd = 60.7, cast = 10, pw = 3, kind = "warn", alert = "Force of Nature - kill the Treants" },
                        { key = "roots", name = "Entangling Roots", ids = { 1250381 }, script = { 46.0, 106.7, 167.4, 228.2 }, cd = 60.7, pw = 3, kind = "warn", alert = "Entangling Roots - dispel the magic" },
                        { key = "wrath", name = "Heaven's Wrath", ids = { 1250387 }, script = { 49.7, 110.4, 171.1, 231.9 }, cd = 60.7, pw = 3, kind = "danger", alert = "Heaven's Wrath - spread out" },
                        { key = "slash", name = "Wild Slash", ids = { 1250494 }, first = { 13.7, 14.3 }, cd = { 17.2, 20.9 }, kind = "danger", alert = "Wild Slash - tank hit" },
                    },
                },
                {
                    key = "OldGloomlurker", name = "Old Gloomlurker", encounterID = 3338, npc = 250070,
                    aliases = { "Old Gloomlurker", "Gloomlurker" },
                    timers = {
                        { key = "beseech", name = "Beseech the Mists", ids = { 1315307 }, script = { 30.4, 74.1, 117.8, 161.5 }, cd = 43.7, cast = 3, kind = "danger", alert = "Beseech the Mists - kill the Mist-Forgotten Horror" },
                        { key = "blow", name = "Mournful Blow", ids = { 1306438 }, script = { 35.2, 70.4, 105.6, 141.0 }, cd = 35.7, kind = "danger", alert = "Mournful Blow - tank hit" },
                        { key = "wail", name = "Gruesome Wail", ids = { 1271848 }, first = { 15.8, 19.4 }, kind = "warn", alert = "Gruesome Wail - raid damage" },
                    },
                },
                {
                    key = "TimeLostBattalion", name = "Time-Lost Battalion", encounterID = 3339, npc = 0,
                    aliases = { "Time-Lost Battalion", "Vaelorian", "Basaltus", "Astraea" },
                    timers = {
                        { key = "boulder", name = "Boulder Toss", ids = { 1291080 }, noAuto = true, triggerOn = { 1291080 }, kind = "danger", alert = "Boulder Toss - dodge the rolling boulder" },
                    },
                },
                {
                    key = "SylvestrisandStormwraith", name = "Sylvestris and Stormwraith", encounterID = 3340, npc = 0,
                    aliases = { "Sylvestris", "Stormwraith" },
                    timers = {
                        { key = "ricochet", name = "Ricochet", ids = { 1272758 }, first = 9.8, cd = { 8.5, 13.3 }, cast = 2, kind = "warn", alert = "Ricochet - spread out" },
                        { key = "charged", name = "Charged Shot", ids = { 1272771 }, first = 11.8, cd = { 15.8, 21.9 }, cast = 4, kind = "danger", alert = "Charged Shot - tank hit" },
                    },
                },
                {
                    key = "PriestessoftheEclipse", name = "Priestess of the Eclipse", encounterID = 3341, npc = 0,
                    aliases = { "Priestess of the Eclipse", "Anara" },
                    timers = {
                        { key = "lunarmark", name = "Lunar Mark", ids = { 1286114, 1271351 }, script = { 6.0, 27.8, 49.6, 147.8, 169.6 }, cd = { 21.8, 24.2 }, kind = "warn", alert = "Lunar Mark - move out, then dispel" },
                        { key = "lunarfire", name = "Lunar Fire", ids = { 1270650 }, script = { 10.7, 42.3, 152.5, 184.0 }, cd = { 31.6, 32.4 }, kind = "danger", alert = "Lunar Fire - tank dispel" },
                        { key = "starfall", name = "Starfall", ids = { 1286114 }, script = { 15.7, 33.9, 52.1, 157.5, 175.7, 193.8 }, cd = { 18.2, 19.5 }, cast = 5.5, kind = "danger", alert = "Starfall - spread out" },
                        { key = "bulwark", name = "Astral Bulwark", ids = { 1271632 }, script = { 60.5, 202.6 }, kind = "warn", alert = "Astral Bulwark - transition cast" },
                        { key = "cascade", name = "Lunar Cascade", ids = { 1288388 }, script = { 64.2, 206.3 }, cast = 11, kind = "danger", alert = "Lunar Cascade - run away from the stars" },
                        { key = "umbralmark", name = "Umbral Mark", ids = { 1271352 }, script = { 81.1, 112.7 }, cd = 31.6, kind = "warn", alert = "Umbral Mark - move out, then dispel" },
                        { key = "umbralfire", name = "Umbral Fire", ids = { 1270651 }, script = { 90.9, 122.6 }, cd = 31.6, kind = "danger", alert = "Umbral Fire - tank dispel" },
                        { key = "singularity", name = "Singularity", ids = { 1293989 }, script = { 139.3 }, cast = 3, kind = "danger", alert = "Singularity - run out of the pull" },
                    },
                },
                {
                    key = "RestorationofAlaro", name = "The Restoration of Ala'ro", encounterID = 3342, npc = 0,
                    aliases = { "Restoration of Ala'ro", "Ala'ro", "Minderel" },
                    timers = {
                        { key = "lucent", name = "Lucent Beam", ids = { 1288490 }, script = { 15.9, 47.5 }, cd = { 22.2, 25.5 }, pw = 3, kind = "warn", alert = "Lucent Beam - dodge the beam" },
                        { key = "debilitate", name = "Debilitate", ids = { 1307882 }, script = { 35.0, 65.6, 95.3, 125.3 }, cd = 29.9, pw = 3, kind = "warn", alert = "Debilitate - heal Ala'ro" },
                        { key = "bears", name = "Druids of the Claw", ids = { 1289546 }, first = { 62.8, 66.1 }, cd = 60.7, kind = "warn", alert = "Druids of the Claw - bears incoming" },
                        { key = "lunarrage", name = "Lunar Rage", ids = { 1306794 }, noAuto = true, triggerOn = { 1306794 }, cast = 5, kind = "danger", alert = "Lunar Rage - dodge the beams" },
                        { key = "cyclone", name = "Cyclone", ids = { 1289916 }, noAuto = true, triggerOn = { 1289916 }, cd = { 22.2, 25.5 }, kind = "danger", alert = "Cyclone - dodge the cyclone" },
                    },
                },
                {
                    key = "TrackerStillwind", name = "Tracker Stillwind", encounterID = 3343, npc = 0,
                    aliases = { "Tracker Stillwind", "Stillwind" },
                    timers = {
                        { key = "multishot", name = "Multi-Shot", ids = { 1293958 }, script = { 10.8, 31.4, 103.0, 123.6, 195.3, 215.9 }, cd = { 20.6, 20.7 }, cast = 0.5, kind = "danger", alert = "Multi-Shot - move out of the cone" },
                        { key = "frosted", name = "Frosted Armaments", ids = { 1294274 }, script = { 45.9, 138.1, 230.3 }, pw = 3, kind = "warn", alert = "Frosted Armaments - kill or dispel" },
                        { key = "howling", name = "Howling Wind", ids = { 1285990 }, script = { 56.8, 85.9, 149.0, 178.2, 241.3 }, cd = 32, cast = 3, pw = 3, kind = "danger", alert = "Howling Wind - move out of the winds" },
                        { key = "pierce", name = "Pierce Armor", ids = { 1288908 }, script = { 61.7, 153.8, 246.2 }, pw = 3, kind = "warn", alert = "Pierce Armor - tank debuff" },
                        { key = "fiery", name = "Fiery Armaments", ids = { 1294270 }, script = { 92.0, 184.2 }, kind = "warn", alert = "Fiery Armaments - kill or dispel" },
                    },
                },
                {
                    key = "AncientofDecay", name = "Ancient of Decay", encounterID = 3344, npc = 250076,
                    aliases = { "Ancient of Decay" },
                    timers = {
                        { key = "rotbreath", name = "Rotting Breath", ids = { 1258572 }, script = { 15.7, 34.3 }, cd = 18.6, pw = 3, kind = "danger", alert = "Rotting Breath - tank stacks" },
                        { key = "putrefaction", name = "Putrefaction", ids = { 1258974 }, script = { 23.7 }, first = 23.7, cd = { 49.3, 53.5 }, cast = 8, kind = "danger", alert = "Dodge mushrooms - Putrefaction" },
                    },
                },
                {
                    key = "GharalistheAbyssal", name = "Gharalis the Abyssal", encounterID = 3345, npc = 250075,
                    aliases = { "Gharalis" },
                    timers = {
                        { key = "spit", name = "Rotting Spit", ids = { 1263726 }, script = { 8.3 }, cd = { 12.8, 16.4 }, cast = 3, pw = 3, kind = "danger", alert = "Rotting Spit - tank hit and pool" },
                        { key = "scream", name = "Boiling Scream", ids = { 1263086 }, script = { 12.0 }, pw = 3, kind = "warn", alert = "Boiling Scream - raid damage" },
                        { key = "miasma", name = "Reeking Miasma", ids = { 1298627 }, script = { 14.4, 32.8 }, kind = "warn", alert = "Reeking Miasma - jump in the water" },
                        { key = "bite", name = "Vicious Bite", ids = { 1263129 }, script = { 20.5, 42.2 }, pw = 3, kind = "warn", alert = "Vicious Bite - tank debuff" },
                    },
                },
                {
                    key = "KathristheHaunted", name = "Kathris the Haunted", encounterID = 3346, npc = 250077,
                    aliases = { "Kathris" },
                    timers = {
                        { key = "shrouding", name = "Shrouding Bolt", ids = { 1269404 }, script = { 4.9 }, kind = "warn", alert = "Shrouding Bolt" },
                        { key = "shriek", name = "Shriek", ids = { 1269546 }, script = { 7.3 }, kind = "warn", alert = "Shriek - raid damage" },
                        { key = "tether", name = "Soul Tether", ids = { 1270498 }, noAuto = true, triggerOn = { 1270498 }, cast = 3, kind = "danger", alert = "Soul Tether - Fragmented Souls spawn in 8 s" },
                    },
                },
                {
                    key = "CouncilofThorns", name = "Council of Thorns", encounterID = 3347, npc = 0,
                    aliases = { "Council of Thorns", "Baelin Ashleaf", "Baelin" },
                    timers = {
                        { key = "cat", name = "Dire Cat Form", ids = { 1289136 }, script = { 6.0, 76.4, 146.8, 217.2, 287.6 }, kind = "warn", alert = "Dire Cat Form" },
                        { key = "barkskin", name = "Barkskin", ids = { 1289128 }, script = { 10.9, 34.0, 54.6, 75.3, 95.9, 116.6, 137.2, 157.8, 178.5, 199.1 }, pw = 3, kind = "warn", alert = "Barkskin" },
                        { key = "tranq", name = "Tranquility", ids = { 1280634 }, script = { 20.6, 42.5 }, pw = 3, kind = "danger", alert = "Tranquility - raid heal" },
                        { key = "fury", name = "Tiger's Fury", ids = { 1289238 }, first = 22.1, cd = 70.3, kind = "warn", alert = "Baelin's Tiger's Fury - Tranquilizing Shot" },
                        { key = "hurricane", name = "Hurricane", ids = { 1289129 }, script = { 30.4, 64.3, 98.3, 132.3, 166.3, 200.3, 234.4 }, pw = 3, kind = "danger", alert = "Hurricane - move out" },
                        { key = "bear", name = "Dire Bear Form", ids = { 1289137 }, script = { 36.0, 106.4, 176.8, 247.2 }, pw = 3, kind = "warn", alert = "Dire Bear Form" },
                        { key = "swarm", name = "Mass Insect Swarm", ids = { 1289133 }, script = { 47.4, 95.8 }, kind = "warn", alert = "Mass Insect Swarm" },
                        { key = "roar", name = "Empowering Roar", ids = { 1289145 }, script = { 61.8, 132.2, 202.6, 273.0 }, kind = "warn", alert = "Empowering Roar" },
                    },
                },
                {
                    key = "NythustheDreambound", name = "Nythus the Dreambound", encounterID = 3348, npc = 0,
                    aliases = { "Nythus" },
                    timers = {
                        { key = "lightning", name = "Emerald Lightning", ids = { 1296416 }, script = { 9.7 }, kind = "warn", alert = "Emerald Lightning" },
                        { key = "breath", name = "Breath of Decay", ids = { 1315237 }, script = { 14.3, 31.5 }, kind = "warn", alert = "Breath of Decay - tank debuff" },
                        { key = "embrace", name = "Crushing Embrace", ids = { 1334278 }, script = { 30.3 }, pw = 3, kind = "danger", alert = "Crushing Embrace" },
                        { key = "waking", name = "Dreamless Waking", ids = { 1270648 }, noAuto = true, triggerOn = { 1270648 }, cast = 3, pw = 3, kind = "danger", alert = "Dreamless Waking - big hit" },
                        { key = "brambles", name = "Crushing Brambles", ids = { 1271000 }, noAuto = true, triggerOn = { 1271000 }, kind = "danger", alert = "Crushing Brambles - move out" },
                    },
                },
                {
                    key = "TheWildKing", name = "The Wild King", encounterID = 3349, npc = 0,
                    aliases = { "The Wild King", "Wild King" },
                    timers = {
                        { key = "form", name = "Form Change", ids = {}, script = { 20.6, 58.2, 103.2, 140.8, 185.6, 222.0 }, kind = "warn", alert = "Form Change" },
                        { key = "dreamfall", name = "Dreamfall", ids = { 1269045 }, script = { 54.6 }, kind = "danger", alert = "Dreamfall" },
                        { key = "convoke", name = "Convoke the Spirits", ids = { 1269047 }, script = { 137.2 }, kind = "danger", alert = "Convoke the Spirits" },
                        { key = "wildform", name = "Wild Form", ids = { 1269150 }, noAuto = true, triggerOn = { 1269150 }, kind = "warn", alert = "Wild Form" },
                        { key = "screech", name = "Dreadful Screech", ids = { 1269585 }, noAuto = true, triggerOn = { 1269585 }, kind = "danger", alert = "Dreadful Screech - dodge the fear" },
                        { key = "assimilation", name = "Assimilation", ids = { 1269048 }, noAuto = true, triggerOn = { 1269048 }, kind = "danger", alert = "Assimilation - move out" },
                        { key = "laceration", name = "Dire Laceration", ids = { 1269603 }, noAuto = true, triggerOn = { 1269603 }, kind = "warn", alert = "Dire Laceration - tank debuff" },
                        { key = "chain", name = "Chain Lightning", ids = { 1269904 }, noAuto = true, triggerOn = { 1269904 }, kind = "warn", alert = "Chain Lightning" },
                    },
                },
            },
        },
        {
            key = "onyxia",
            name = "Onyxia's Lair",
            short = "Onyxia",
            zone = 249,
            map = 249,
            aliases = { "onyxia's lair", "onyxia" },
            desc = "Onyxia in her lair. Flame Breath and Wing Buffet timers plus cast alerts for Deep Breath, Bellowing Roar, Blast Nova, Ignite Weapon and guard casts.",
            encounters = {
                {
                    key = "Onyxia", name = "Onyxia", encounterID = 1084, npc = 10184,
                    aliases = { "Onyxia" },
                    tip = "Stand beside Onyxia, clear of her tail. Move sideways out of Deep Breath and run clear of Blast Nova.",
                    timers = {
                        { key = "flamebreath", name = "Flame Breath", ids = { 18435 }, first = 10.5, cd = 12.1, cast = 2, pw = 3, kind = "danger", alert = "Flame Breath - move out of the frontal cone" },
                        { key = "wingbuffet", name = "Wing Buffet", ids = { 18500 }, first = { 11.3, 24.5 }, cd = { 17.8, 32.4 }, kind = "warn", alert = "Wing Buffet - tank knockback" },
                        { key = "deepbreath", name = "Deep Breath", ids = { 1297517 }, noAuto = true, triggerOn = { 1297517, 17086 }, cast = 5, pw = 3, kind = "danger", alert = "Deep Breath - move sideways out of the breath" },
                        { key = "roar", name = "Bellowing Roar", ids = { 22686 }, noAuto = true, triggerOn = { 22686, 18431 }, cast = 1.5, pw = 3, kind = "danger", alert = "Bellowing Roar - fear soon" },
                        { key = "fireball", name = "Fireball", ids = { 18392 }, noAuto = true, triggerOn = { 18392 }, kind = "info", alert = "Fireball - spread out from the target" },
                        { key = "blastnova", name = "Blast Nova", ids = { 1298428 }, noAuto = true, triggerOn = { 1298428 }, cast = 5, kind = "danger", alert = "Blast Nova - run out of the Lair Guard" },
                        { key = "ignite", name = "Ignite Weapon", ids = { 1298437 }, noAuto = true, triggerOn = { 1298437 }, cast = 2, kind = "warn", alert = "Ignite Weapon - tank or kill the Lair Guard" },
                        { key = "tail", name = "Tail Sweep", ids = { 15847 }, noAuto = true, triggerOn = { 15847 }, kind = "info", alert = "Tail Sweep - stay out of the tail" },
                        { key = "knock", name = "Knock Away", ids = { 19633 }, noAuto = true, triggerOn = { 19633 }, kind = "warn", alert = "Knock Away - watch your position" },
                    },
                },
            },
        },
    },
}
