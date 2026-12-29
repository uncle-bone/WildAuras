-- WildAuras - dungeon packs built from the Forever dungeon journal.
-- Each boss has cast-triggered ability alerts and a pull tip. Extra alerts
-- fill coverage from reference boss modules. Where reference boss modules give timings, abilities also get timed bars,
-- prewarns and repeat times; the rest alert on cast.
local _, WA = ...
local D = WA.RaidData
if not D then return end
D.zones = D.zones or {}
D.packs = D.packs or {}
local function addPack(pack)
    D.packs[#D.packs + 1] = pack
    if pack.map and pack.map > 0 then D.zones[pack.map] = pack.key end
end
addPack({
    key = "hallofthanes", name = "Hall of Thanes", short = "Hall of Thanes", zone = 3065, map = 3065,
    aliases = { "Hall of Thanes", "Dun Morogh" },
    desc = "4 bosses in Hall of Thanes. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "hallofthanes_Faldrim_Anvilmar", name = "Faldrim Anvilmar", npc = "261306", encounterID = 3493,
            aliases = { "Faldrim Anvilmar" },
            tip = "Clear a gap in the patrol route before pulling Faldrim. Remove Anvilmar's Curse from the tank.",
            timers = {
                { key = "spell_26048", spellNameID = 26048, ids = { 26048 }, noAuto = true, triggerOn = { 26048 }, cast = 1.5, kind = "warn" },
                { key = "spell_1292602", spellNameID = 1292602, ids = { 1292602 }, noAuto = true, triggerOn = { 1292602 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "hallofthanes_Magmatus", name = "Magmatus", npc = "261316",
            aliases = { "Magmatus" },
            tip = "Kill the Dark Iron Summoner first. Keep Magmatus away from the group during Fire Nova.",
            timers = {
                { key = "spell_11970", spellNameID = 11970, ids = { 11970 }, noAuto = true, triggerOn = { 11970 }, cast = 1.5, kind = "warn" },
                { key = "spell_1293228", spellNameID = 1293228, ids = { 1293228 }, noAuto = true, triggerOn = { 1293228 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "hallofthanes_Plunder", name = "Plunder", npc = "261311", encounterID = 3494,
            aliases = { "Plunder" },
            tip = "Tank in a cleared corner so Knock Away can't send anyone into the next pack.",
            timers = {
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "hallofthanes_Durgen_Dirgehammer", name = "Durgen Dirgehammer", npc = "261319", encounterID = 3496,
            aliases = { "Durgen Dirgehammer" },
            tip = "Clear the room before pulling. Fear can send players into nearby enemies.",
            timers = {
                { key = "spell_26070", spellNameID = 26070, ids = { 26070 }, noAuto = true, triggerOn = { 26070 }, cast = 1.5, kind = "warn" },
                { key = "spell_12054", spellNameID = 12054, ids = { 12054 }, noAuto = true, triggerOn = { 12054 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "ragefire", name = "Ragefire Chasm", short = "Ragefire Chasm", zone = 389, map = 389,
    aliases = { "Ragefire Chasm", "Orgrimmar" },
    desc = "4 bosses in Ragefire Chasm. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "ragefire_Oggleflint", name = "Oggleflint", npc = "11517", encounterID = 2732,
            aliases = { "Oggleflint" },
            timers = {
                { key = "spell_5532", spellNameID = 5532, ids = { 5532 }, noAuto = true, triggerOn = { 5532 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ragefire_Taragaman_the_Hungerer", name = "Taragaman the Hungerer", npc = "11520", encounterID = 2733,
            aliases = { "Taragaman the Hungerer" },
            tip = "Keep your back to a wall. Uppercut can throw you into the lava.",
            timers = {
                { key = "spell_11970", spellNameID = 11970, ids = { 11970 }, noAuto = true, triggerOn = { 11970 }, cast = 1.5, kind = "warn" },
                { key = "spell_18072", spellNameID = 18072, ids = { 18072 }, noAuto = true, triggerOn = { 18072 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ragefire_Jergosh_the_Invoker", name = "Jergosh the Invoker", npc = "11518", encounterID = 2734,
            aliases = { "Jergosh the Invoker" },
            timers = {
                { key = "spell_20800", spellNameID = 20800, ids = { 20800 }, noAuto = true, triggerOn = { 20800 }, cast = 1.5, kind = "warn" },
                { key = "spell_18267", spellNameID = 18267, ids = { 18267 }, noAuto = true, triggerOn = { 18267 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ragefire_Bazzalan", name = "Bazzalan", npc = "11519", encounterID = 2735,
            aliases = { "Bazzalan" },
            timers = {
                { key = "spell_744", spellNameID = 744, ids = { 744 }, noAuto = true, triggerOn = { 744 }, cast = 1.5, kind = "warn" },
                { key = "spell_14873", spellNameID = 14873, ids = { 14873 }, noAuto = true, triggerOn = { 14873 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "lordaeron", name = "Ruins of Lordaeron", short = "Ruins of Lordaeron", zone = 2999, map = 2999,
    aliases = { "Ruins of Lordaeron", "Tirisfal Glades" },
    desc = "7 bosses in Ruins of Lordaeron. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "lordaeron_Witherfang", name = "Witherfang", npc = "250483", encounterID = 3353,
            aliases = { "Witherfang" },
            tip = "Clear the patrol path first and cleanse Leech Poison from the tank.",
            timers = {
                { key = "spell_3358", spellNameID = 3358, ids = { 3358 }, noAuto = true, triggerOn = { 3358 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lordaeron_The_Baron", name = "The Baron", npc = "250660",
            aliases = { "The Baron" },
            tip = "Top up the tank before Knockout. The stun leaves little time to recover.",
            timers = {
                { key = "spell_17307", spellNameID = 17307, ids = { 17307 }, noAuto = true, triggerOn = { 17307 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lordaeron_Viktor_the_Vile", name = "Viktor the Vile", npc = "256035", encounterID = 3411,
            aliases = { "Viktor the Vile" },
            timers = {
                { key = "spell_3358", spellNameID = 3358, ids = { 3358 }, noAuto = true, triggerOn = { 3358 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lordaeron_The_Abandoned", name = "The Abandoned", npc = "250631", encounterID = 3357,
            aliases = { "The Abandoned" },
            tip = "Save a stun for Life Drain on the fourth wave.",
            timers = {
                { key = "spell_1220855", spellNameID = 1220855, ids = { 1220855 }, noAuto = true, triggerOn = { 1220855 }, cast = 1.5, kind = "warn" },
                { key = "spell_1266011", spellNameID = 1266011, ids = { 1266011 }, noAuto = true, triggerOn = { 1266011 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lordaeron_Bjork", name = "Bjork", npc = "256097", encounterID = 3412,
            aliases = { "Bjork" },
            tip = "Hold offensive spells until Anti-Magic Shield drops.",
            timers = {
                { key = "spell_1301635", spellNameID = 1301635, ids = { 1301635 }, noAuto = true, triggerOn = { 1301635 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lordaeron_Lordaeron_Captain", name = "Lordaeron Captain", npc = "255699", encounterID = 3408,
            aliases = { "Lordaeron Captain" },
            timers = {
                { key = "spell_1266050", spellNameID = 1266050, ids = { 1266050 }, noAuto = true, triggerOn = { 1266050 }, cast = 1.5, kind = "warn" },
                { key = "spell_7165", spellNameID = 7165, ids = { 7165 }, noAuto = true, triggerOn = { 7165 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lordaeron_Rath_mael", name = "Rath'mael", npc = "250657", encounterID = 3354,
            aliases = { "Rath'mael" },
            tip = "Move out of Flamestrike as soon as the ground lights up.",
            timers = {
                { key = "spell_1279983", spellNameID = 1279983, ids = { 1279983 }, noAuto = true, triggerOn = { 1279983 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "wailing", name = "Wailing Caverns", short = "Wailing Caverns", zone = 43, map = 43,
    aliases = { "Wailing Caverns", "The Barrens" },
    desc = "9 bosses in Wailing Caverns. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "wailing_Lady_Anacondra", name = "Lady Anacondra", npc = "3671",
            aliases = { "Lady Anacondra" },
            tip = "Interrupt Healing Touch. Dispel Sleep if it lands on the healer.",
            timers = {
                { key = "spell_5187", spellNameID = 5187, ids = { 5187 }, noAuto = true, triggerOn = { 5187 }, cast = 1.5, kind = "warn" },
                { key = "spell_700", spellNameID = 700, ids = { 700 }, noAuto = true, triggerOn = { 700 }, cast = 1.5, kind = "warn" },
                { key = "spell_8148", spellNameID = 8148, ids = { 8148 }, noAuto = true, triggerOn = { 8148 }, cast = 1.5, kind = "warn" },
                { key = "spell_9532", spellNameID = 9532, ids = { 9532 }, noAuto = true, triggerOn = { 9532 }, cast = 1.5, kind = "warn" },
                { key = "spell_23381", spellNameID = 23381, ids = { 23381 }, noAuto = true, triggerOn = { 23381 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "wailing_Lord_Cobrahn", name = "Lord Cobrahn", npc = "3669",
            aliases = { "Lord Cobrahn" },
            timers = {
                { key = "spell_9532", spellNameID = 9532, ids = { 9532 }, noAuto = true, triggerOn = { 9532 }, cast = 1.5, kind = "warn" },
                { key = "spell_5188", spellNameID = 5188, ids = { 5188 }, noAuto = true, triggerOn = { 5188 }, cast = 1.5, kind = "warn" },
                { key = "spell_7965", spellNameID = 7965, ids = { 7965 }, noAuto = true, triggerOn = { 7965 }, cast = 1.5, kind = "warn" },
                { key = "spell_8040", spellNameID = 8040, ids = { 8040 }, noAuto = true, triggerOn = { 8040 }, cast = 1.5, kind = "warn" },
                { key = "spell_23381", spellNameID = 23381, ids = { 23381 }, noAuto = true, triggerOn = { 23381 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "wailing_Kresh", name = "Kresh", npc = "3653",
            aliases = { "Kresh" },
            timers = {
                { key = "spell_26064", spellNameID = 26064, ids = { 26064 }, noAuto = true, triggerOn = { 26064 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "wailing_Lord_Pythas", name = "Lord Pythas", npc = "3670",
            aliases = { "Lord Pythas" },
            tip = "Save an interrupt for Healing Touch. Ranged players can stay clear of Thunderclap.",
            timers = {
                { key = "spell_8147", spellNameID = 8147, ids = { 8147 }, noAuto = true, triggerOn = { 8147 }, cast = 1.5, kind = "warn" },
                { key = "spell_5187", spellNameID = 5187, ids = { 5187 }, noAuto = true, triggerOn = { 5187 }, cast = 1.5, kind = "warn" },
                { key = "spell_700", spellNameID = 700, ids = { 700 }, noAuto = true, triggerOn = { 700 }, cast = 1.5, kind = "warn" },
                { key = "spell_9532", spellNameID = 9532, ids = { 9532 }, noAuto = true, triggerOn = { 9532 }, cast = 1.5, kind = "warn" },
                { key = "spell_23381", spellNameID = 23381, ids = { 23381 }, noAuto = true, triggerOn = { 23381 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "wailing_Skum", name = "Skum", npc = "3674",
            aliases = { "Skum" },
            timers = {
                { key = "spell_6254", spellNameID = 6254, ids = { 6254 }, noAuto = true, triggerOn = { 6254 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "wailing_Lord_Serpentis", name = "Lord Serpentis", npc = "3673",
            aliases = { "Lord Serpentis" },
            tip = "Interrupt Healing Touch. This is one of the four Fanglords needed for the escort.",
            timers = {
                { key = "spell_6778", spellNameID = 6778, ids = { 6778 }, noAuto = true, triggerOn = { 6778 }, cast = 1.5, kind = "warn" },
                { key = "spell_700", spellNameID = 700, ids = { 700 }, noAuto = true, triggerOn = { 700 }, cast = 1.5, kind = "warn" },
                { key = "spell_9532", spellNameID = 9532, ids = { 9532 }, noAuto = true, triggerOn = { 9532 }, cast = 1.5, kind = "warn" },
                { key = "spell_23381", spellNameID = 23381, ids = { 23381 }, noAuto = true, triggerOn = { 23381 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "wailing_Verdan_the_Everliving", name = "Verdan the Everliving", npc = "5775",
            aliases = { "Verdan the Everliving" },
            timers = {
                { key = "spell_8142", spellNameID = 8142, ids = { 8142 }, noAuto = true, triggerOn = { 8142 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "wailing_Mutanus_the_Devourer", name = "Mutanus the Devourer", npc = "3654",
            aliases = { "Mutanus the Devourer" },
            tip = "Defeat all four Fanglords, then escort the Disciple of Naralex from the entrance.",
            timers = {
                { key = "spell_8150", spellNameID = 8150, ids = { 8150 }, noAuto = true, triggerOn = { 8150 }, cast = 1.5, kind = "warn" },
                { key = "spell_7967", spellNameID = 7967, ids = { 7967 }, noAuto = true, triggerOn = { 7967 }, cast = 1.5, kind = "warn" },
                { key = "spell_7399", spellNameID = 7399, ids = { 7399 }, noAuto = true, triggerOn = { 7399 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "wailing_Deviate_Faerie_Dragon", name = "Deviate Faerie Dragon", npc = "5912",
            aliases = { "Deviate Faerie Dragon" },
            timers = {
                { key = "spell_8040", spellNameID = 8040, ids = { 8040 }, noAuto = true, triggerOn = { 8040 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "deadmines", name = "The Deadmines", short = "The Deadmines", zone = 36, map = 36,
    aliases = { "The Deadmines", "Westfall" },
    desc = "9 bosses in The Deadmines. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "deadmines_Rhahk_Zor", name = "Rhahk'Zor", npc = "644",
            aliases = { "Rhahk'Zor" },
            timers = {
                { key = "spell_6304", spellNameID = 6304, ids = { 6304 }, noAuto = true, triggerOn = { 6304 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "deadmines_Miner_Johnson", name = "Miner Johnson", npc = "3586",
            aliases = { "Miner Johnson" },
            timers = {
                { key = "spell_12097", spellNameID = 12097, ids = { 12097 }, noAuto = true, triggerOn = { 12097 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "deadmines_Sneed", name = "Sneed", npc = "643",
            aliases = { "Sneed" },
            timers = {
                { key = "spell_6713", spellNameID = 6713, ids = { 6713 }, noAuto = true, triggerOn = { 6713 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "deadmines_Sneed_s_Shredder", name = "Sneed's Shredder", npc = "642",
            aliases = { "Sneed's Shredder" },
            tip = "Clear the room first. Sneed jumps out when the shredder breaks.",
            timers = {
                { key = "spell_7399", spellNameID = 7399, ids = { 7399 }, noAuto = true, triggerOn = { 7399 }, cast = 1.5, kind = "warn" },
                { key = "spell_3603", spellNameID = 3603, ids = { 3603 }, noAuto = true, triggerOn = { 3603 }, cast = 1.5, kind = "warn" },
                { key = "spell_6713", spellNameID = 6713, ids = { 6713 }, noAuto = true, triggerOn = { 6713 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "deadmines_Gilnid", name = "Gilnid", npc = "1763",
            aliases = { "Gilnid" },
            timers = {
                { key = "spell_5213", spellNameID = 5213, ids = { 5213 }, noAuto = true, triggerOn = { 5213 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "deadmines_Mr__Smite", name = "Mr. Smite", npc = "646",
            aliases = { "Mr. Smite" },
            tip = "Kill the two stealthed Defias first. Smite stuns the group when he changes weapons.",
            timers = {
                { key = "spell_6432", spellNameID = 6432, ids = { 6432 }, noAuto = true, triggerOn = { 6432 }, cast = 1.5, kind = "warn" },
                { key = "spell_12787", spellNameID = 12787, ids = { 12787 }, noAuto = true, triggerOn = { 12787 }, cast = 1.5, kind = "warn" },
                { key = "spell_6435", spellNameID = 6435, ids = { 6435 }, noAuto = true, triggerOn = { 6435 }, cast = 1.5, kind = "warn" },
                { key = "spell_6264", spellNameID = 6264, ids = { 6264 }, noAuto = true, triggerOn = { 6264 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "deadmines_Captain_Greenskin", name = "Captain Greenskin", npc = "647",
            aliases = { "Captain Greenskin" },
            timers = {
                { key = "spell_5208", spellNameID = 5208, ids = { 5208 }, noAuto = true, triggerOn = { 5208 }, cast = 1.5, kind = "warn" },
                { key = "spell_5532", spellNameID = 5532, ids = { 5532 }, noAuto = true, triggerOn = { 5532 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "deadmines_Edwin_VanCleef", name = "Edwin VanCleef", npc = "639",
            aliases = { "Edwin VanCleef" },
            tip = "Pick up the extra guards as they appear. Keep them off the healer.",
            timers = {
                { key = "spell_12787", spellNameID = 12787, ids = { 12787 }, noAuto = true, triggerOn = { 12787 }, cast = 1.5, kind = "warn" },
                { key = "spell_5200", spellNameID = 5200, ids = { 5200 }, noAuto = true, triggerOn = { 5200 }, cast = 1.5, kind = "warn" },
                { key = "spell_3391", spellNameID = 3391, ids = { 3391 }, noAuto = true, triggerOn = { 3391 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "deadmines_Cookie", name = "Cookie", npc = "645",
            aliases = { "Cookie" },
            timers = {
                { key = "spell_6306", spellNameID = 6306, ids = { 6306 }, noAuto = true, triggerOn = { 6306 }, cast = 1.5, kind = "warn" },
                { key = "spell_5174", spellNameID = 5174, ids = { 5174 }, noAuto = true, triggerOn = { 5174 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "shadowfang", name = "Shadowfang Keep", short = "Shadowfang Keep", zone = 33, map = 33,
    aliases = { "Shadowfang Keep", "Silverpine Forest" },
    desc = "11 bosses in Shadowfang Keep. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "shadowfang_Rethilgore", name = "Rethilgore", npc = "3914", encounterID = 2748,
            aliases = { "Rethilgore" },
            timers = {
                { key = "spell_7295", spellNameID = 7295, ids = { 7295 }, noAuto = true, triggerOn = { 7295 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Fel_Steed___Shadow_Charger", name = "Fel Steed / Shadow Charger", npc = "3865",
            aliases = { "Fel Steed / Shadow Charger" },
            timers = {
                { key = "spell_7139", spellNameID = 7139, ids = { 7139 }, noAuto = true, triggerOn = { 7139 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Razorclaw_the_Butcher", name = "Razorclaw the Butcher", npc = "3886", encounterID = 2749,
            aliases = { "Razorclaw the Butcher" },
            timers = {
                { key = "spell_7485", spellNameID = 7485, ids = { 7485 }, noAuto = true, triggerOn = { 7485 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Baron_Silverlaine", name = "Baron Silverlaine", npc = "3887", encounterID = 2750,
            aliases = { "Baron Silverlaine" },
            timers = {
                { key = "spell_7068", spellNameID = 7068, ids = { 7068 }, noAuto = true, triggerOn = { 7068 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Commander_Springvale", name = "Commander Springvale", npc = "4278", encounterID = 2751,
            aliases = { "Commander Springvale" },
            timers = {
                { key = "spell_1026", spellNameID = 1026, ids = { 1026 }, noAuto = true, triggerOn = { 1026 }, cast = 1.5, kind = "warn" },
                { key = "spell_642", spellNameID = 642, ids = { 642 }, noAuto = true, triggerOn = { 642 }, cast = 1.5, kind = "warn" },
                { key = "spell_5588", spellNameID = 5588, ids = { 5588 }, noAuto = true, triggerOn = { 5588 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Odo_the_Blindwatcher", name = "Odo the Blindwatcher", npc = "4279", encounterID = 2752,
            aliases = { "Odo the Blindwatcher" },
            timers = {
                { key = "spell_7481", spellNameID = 7481, ids = { 7481 }, noAuto = true, triggerOn = { 7481 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Deathsworn_Captain", name = "Deathsworn Captain", npc = "3872",
            aliases = { "Deathsworn Captain" },
            timers = {
                { key = "spell_5532", spellNameID = 5532, ids = { 5532 }, noAuto = true, triggerOn = { 5532 }, cast = 1.5, kind = "warn" },
                { key = "spell_9080", spellNameID = 9080, ids = { 9080 }, noAuto = true, triggerOn = { 9080 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Arugal_s_Voidwalker", name = "Arugal's Voidwalker", npc = "4627",
            aliases = { "Arugal's Voidwalker" },
            timers = {
                { key = "spell_7154", spellNameID = 7154, ids = { 7154 }, noAuto = true, triggerOn = { 7154 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Fenrus_the_Devourer", name = "Fenrus the Devourer", npc = "4274", encounterID = 2753,
            aliases = { "Fenrus the Devourer" },
            timers = {
                { key = "spell_7125", spellNameID = 7125, ids = { 7125 }, noAuto = true, triggerOn = { 7125 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Wolf_Master_Nandos", name = "Wolf Master Nandos", npc = "3927", encounterID = 2754,
            aliases = { "Wolf Master Nandos" },
            timers = {
                { key = "spell_7487", spellNameID = 7487, ids = { 7487 }, noAuto = true, triggerOn = { 7487 }, cast = 1.5, kind = "warn" },
                { key = "spell_7489", spellNameID = 7489, ids = { 7489 }, noAuto = true, triggerOn = { 7489 }, cast = 1.5, kind = "warn" },
                { key = "spell_7488", spellNameID = 7488, ids = { 7488 }, noAuto = true, triggerOn = { 7488 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shadowfang_Archmage_Arugal", name = "Archmage Arugal", npc = "4275", encounterID = 2755,
            aliases = { "Archmage Arugal" },
            tip = "Break line of sight around a pillar when Arugal teleports out of interrupt range.",
            timers = {
                { key = "spell_7588", spellNameID = 7588, ids = { 7588 }, noAuto = true, triggerOn = { 7588 }, cast = 1.5, kind = "warn" },
                { key = "spell_7621", spellNameID = 7621, ids = { 7621 }, noAuto = true, triggerOn = { 7621 }, cast = 1.5, kind = "warn" },
                { key = "spell_7587", spellNameID = 7587, ids = { 7587 }, noAuto = true, triggerOn = { 7587 }, cast = 1.5, kind = "warn" },
                { key = "spell_7803", spellNameID = 7803, ids = { 7803 }, noAuto = true, triggerOn = { 7803 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "blackfathom", name = "Blackfathom Deeps", short = "Blackfathom Deeps", zone = 48, map = 48,
    aliases = { "Blackfathom Deeps", "Ashenvale" },
    desc = "8 bosses in Blackfathom Deeps. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "blackfathom_Ghamoo_ra", name = "Ghamoo-ra", npc = "4887",
            aliases = { "Ghamoo-ra" },
            timers = {
                { key = "spell_5568", spellNameID = 5568, ids = { 5568 }, noAuto = true, triggerOn = { 5568 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackfathom_Lady_Sarevess", name = "Lady Sarevess", npc = "4831",
            aliases = { "Lady Sarevess" },
            timers = {
                { key = "spell_8435", spellNameID = 8435, ids = { 8435 }, noAuto = true, triggerOn = { 8435 }, cast = 1.5, kind = "warn" },
                { key = "spell_865", spellNameID = 865, ids = { 865 }, noAuto = true, triggerOn = { 865 }, cast = 1.5, kind = "warn" },
                { key = "spell_246", spellNameID = 246, ids = { 246 }, noAuto = true, triggerOn = { 246 }, cast = 1.5, kind = "warn" },
                { key = "spell_6660", spellNameID = 6660, ids = { 6660 }, noAuto = true, triggerOn = { 6660 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackfathom_Gelihast", name = "Gelihast", npc = "6243",
            aliases = { "Gelihast" },
            timers = {
                { key = "spell_6533", spellNameID = 6533, ids = { 6533 }, noAuto = true, triggerOn = { 6533 }, cast = 1.5, kind = "warn" },
                { key = "spell_7165", spellNameID = 7165, ids = { 7165 }, noAuto = true, triggerOn = { 7165 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackfathom_Baron_Aquanis", name = "Baron Aquanis", npc = "12876",
            aliases = { "Baron Aquanis" },
            timers = {
                { key = "spell_15043", spellNameID = 15043, ids = { 15043 }, noAuto = true, triggerOn = { 15043 }, cast = 1.5, kind = "warn" },
                { key = "spell_15531", spellNameID = 15531, ids = { 15531 }, noAuto = true, triggerOn = { 15531 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackfathom_Twilight_Lord_Kelris", name = "Twilight Lord Kelris", npc = "4832",
            aliases = { "Twilight Lord Kelris" },
            tip = "Clear the room before pulling Kelris. Light one brazier at a time after the fight.",
            timers = {
                { key = "spell_8399", spellNameID = 8399, ids = { 8399 }, noAuto = true, triggerOn = { 8399 }, cast = 1.5, kind = "warn" },
                { key = "spell_15587", spellNameID = 15587, ids = { 15587 }, noAuto = true, triggerOn = { 15587 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackfathom_Old_Serra_kis", name = "Old Serra'kis", npc = "4830",
            aliases = { "Old Serra'kis" },
            timers = {
                { key = "spell_8433", spellNameID = 8433, ids = { 8433 }, noAuto = true, triggerOn = { 8433 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackfathom_Aku_mai", name = "Aku'mai", npc = "4829",
            aliases = { "Aku'mai" },
            tip = "Stay clear of poison clouds and save a defensive for the final frenzy.",
            timers = {
                { key = "spell_3815", spellNameID = 3815, ids = { 3815 }, noAuto = true, triggerOn = { 3815 }, cast = 1.5, kind = "warn" },
                { key = "spell_3490", spellNameID = 3490, ids = { 3490 }, noAuto = true, triggerOn = { 3490 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackfathom_Lorgus_Jett", name = "Lorgus Jett", npc = "12902",
            aliases = { "Lorgus Jett" },
            timers = {
                { key = "spell_12550", spellNameID = 12550, ids = { 12550 }, noAuto = true, triggerOn = { 12550 }, cast = 1.5, kind = "warn" },
                { key = "spell_12167", spellNameID = 12167, ids = { 12167 }, noAuto = true, triggerOn = { 12167 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "excavation", name = "Excavation Site: Wetlands", short = "Excavation Site: Wetlands", zone = 2998, map = 2998,
    aliases = { "Excavation Site: Wetlands", "Wetlands" },
    desc = "3 bosses in Excavation Site: Wetlands. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "excavation_Saltspine", name = "Saltspine", npc = "260322", encounterID = 3480,
            aliases = { "Saltspine" },
            timers = {
                { key = "spell_1316382", spellNameID = 1316382, ids = { 1316382 }, noAuto = true, triggerOn = { 1316382 }, cast = 1.5, kind = "warn" },
                { key = "spell_16495", spellNameID = 16495, ids = { 16495 }, noAuto = true, triggerOn = { 16495 }, cast = 1.5, kind = "warn" },
                { key = "spell_3604", spellNameID = 3604, ids = { 3604 }, noAuto = true, triggerOn = { 3604 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "excavation_Shadetooth", name = "Shadetooth", npc = "260325", encounterID = 3481,
            aliases = { "Shadetooth" },
            tip = "Clear enough space for Terrifying Roar. Keep the patrol route clear behind the healer.",
            timers = {
                { key = "spell_14100", spellNameID = 14100, ids = { 14100 }, noAuto = true, triggerOn = { 14100 }, cast = 1.5, kind = "warn" },
                { key = "spell_13445", spellNameID = 13445, ids = { 13445 }, noAuto = true, triggerOn = { 13445 }, cast = 1.5, kind = "warn" },
                { key = "spell_1284435", spellNameID = 1284435, ids = { 1284435 }, noAuto = true, triggerOn = { 1284435 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "excavation_Relic_Guardian", name = "Relic Guardian", npc = "260326", encounterID = 3482,
            aliases = { "Relic Guardian" },
            tip = "Face the Guardian away from the group and tank against a wall for Knock Away.",
            timers = {
                { key = "spell_8078", spellNameID = 8078, ids = { 8078 }, noAuto = true, triggerOn = { 8078 }, cast = 1.5, kind = "warn" },
                { key = "spell_8374", spellNameID = 8374, ids = { 8374 }, noAuto = true, triggerOn = { 8374 }, cast = 1.5, kind = "warn" },
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
                { key = "spell_11876", spellNameID = 11876, ids = { 11876 }, noAuto = true, triggerOn = { 11876 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "stockade", name = "The Stockade", short = "The Stockade", zone = 34, map = 34,
    aliases = { "The Stockade", "Stormwind City" },
    desc = "5 bosses in The Stockade. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "stockade_Kam_Deepfury", name = "Kam Deepfury", npc = "1666", encounterID = 2757,
            aliases = { "Kam Deepfury" },
            timers = {
                { key = "spell_8242", spellNameID = 8242, ids = { 8242 }, noAuto = true, triggerOn = { 8242 }, cast = 1.5, kind = "warn" },
                { key = "spell_3419", spellNameID = 3419, ids = { 3419 }, noAuto = true, triggerOn = { 3419 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "stockade_Targorr_the_Dread", name = "Targorr the Dread", npc = "1696", encounterID = 2756,
            aliases = { "Targorr the Dread" },
            timers = {
                { key = "spell_8876", spellNameID = 8876, ids = { 8876 }, noAuto = true, triggerOn = { 8876 }, cast = 1.5, kind = "warn" },
                { key = "spell_8599", spellNameID = 8599, ids = { 8599 }, noAuto = true, triggerOn = { 8599 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "stockade_Hamhock", name = "Hamhock", npc = "1717", encounterID = 2758,
            aliases = { "Hamhock" },
            timers = {
                { key = "spell_421", spellNameID = 421, ids = { 421 }, noAuto = true, triggerOn = { 421 }, cast = 1.5, kind = "warn" },
                { key = "spell_6742", spellNameID = 6742, ids = { 6742 }, noAuto = true, triggerOn = { 6742 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "stockade_Dextren_Ward", name = "Dextren Ward", npc = "1663", encounterID = 2759,
            aliases = { "Dextren Ward" },
            tip = "Clear the cells nearby before pulling. Fear can send players into the next room.",
            timers = {
                { key = "spell_19134", spellNameID = 19134, ids = { 19134 }, noAuto = true, triggerOn = { 19134 }, cast = 1.5, kind = "warn" },
                { key = "spell_11976", spellNameID = 11976, ids = { 11976 }, noAuto = true, triggerOn = { 11976 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "stockade_Bazil_Thredd", name = "Bazil Thredd", npc = "1716", encounterID = 2760,
            aliases = { "Bazil Thredd" },
            timers = {
                { key = "spell_7964", spellNameID = 7964, ids = { 7964 }, noAuto = true, triggerOn = { 7964 }, cast = 1.5, kind = "warn" },
                { key = "spell_9128", spellNameID = 9128, ids = { 9128 }, noAuto = true, triggerOn = { 9128 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "dalaran", name = "City of Dalaran", short = "City of Dalaran", zone = 2959, map = 2959,
    aliases = { "City of Dalaran", "Alterac Mountains" },
    desc = "8 bosses in City of Dalaran. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "dalaran_Atrexis_the_Grave_Knight", name = "Atrexis the Grave Knight", npc = "247126", encounterID = 3311,
            aliases = { "Atrexis the Grave Knight" },
            tip = "Keep the raised dead off the healer. Save a defensive for Unholy Frenzy.",
            timers = {
                { key = "spell_6713", spellNameID = 6713, ids = { 6713 }, noAuto = true, triggerOn = { 6713 }, cast = 1.5, kind = "warn" },
                { key = "spell_1303266", spellNameID = 1303266, ids = { 1303266 }, noAuto = true, triggerOn = { 1303266 }, cast = 1.5, kind = "warn" },
                { key = "spell_1303264", spellNameID = 1303264, ids = { 1303264 }, noAuto = true, triggerOn = { 1303264 }, cast = 1.5, kind = "warn" },
                { key = "spell_3391", spellNameID = 3391, ids = { 3391 }, noAuto = true, triggerOn = { 3391 }, cast = 1.5, kind = "warn" },
                { key = "spell_12057", spellNameID = 12057, ids = { 12057 }, noAuto = true, triggerOn = { 12057 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dalaran_Lyn_the_Ignored", name = "Lyn the Ignored", npc = "247032", encounterID = 3310,
            aliases = { "Lyn the Ignored" },
            tip = "Interrupt Shadow Bolt Volley and remove Curse of Thorns.",
            timers = {
                { key = "spell_17228", spellNameID = 17228, ids = { 17228 }, noAuto = true, triggerOn = { 17228 }, cast = 1.5, kind = "warn" },
                { key = "spell_1304473", spellNameID = 1304473, ids = { 1304473 }, noAuto = true, triggerOn = { 1304473 }, cast = 1.5, kind = "warn" },
                { key = "spell_1303266", spellNameID = 1303266, ids = { 1303266 }, noAuto = true, triggerOn = { 1303266 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dalaran_Arcane_Anomaly", name = "Arcane Anomaly", npc = "245999", encounterID = 3298,
            aliases = { "Arcane Anomaly" },
            timers = {
                { key = "spell_1241501", spellNameID = 1241501, ids = { 1241501 }, noAuto = true, triggerOn = { 1241501 }, cast = 1.5, kind = "warn" },
                { key = "spell_15230", spellNameID = 15230, ids = { 15230 }, noAuto = true, triggerOn = { 15230 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dalaran_Arcanic_Enigma", name = "Arcanic Enigma", npc = "246016",
            aliases = { "Arcanic Enigma" },
            timers = {
                { key = "spell_1240869", spellNameID = 1240869, ids = { 1240869 }, noAuto = true, triggerOn = { 1240869 }, cast = 1.5, kind = "warn" },
                { key = "spell_1224125", spellNameID = 1224125, ids = { 1224125 }, noAuto = true, triggerOn = { 1224125 }, cast = 1.5, kind = "warn" },
                { key = "spell_1304455", spellNameID = 1304455, ids = { 1304455 }, noAuto = true, triggerOn = { 1304455 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dalaran_Unstable_Sentinel", name = "Unstable Sentinel", npc = "246017", encounterID = 3302,
            aliases = { "Unstable Sentinel" },
            tip = "Face Arcing Smash away from the group.",
            timers = {
                { key = "spell_1241329", spellNameID = 1241329, ids = { 1241329 }, noAuto = true, triggerOn = { 1241329 }, cast = 1.5, kind = "warn" },
                { key = "spell_8374", spellNameID = 8374, ids = { 8374 }, noAuto = true, triggerOn = { 8374 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dalaran_Mana_Devourer", name = "Mana Devourer", npc = "246008", encounterID = 3300,
            aliases = { "Mana Devourer" },
            timers = {
                { key = "spell_1240738", spellNameID = 1240738, ids = { 1240738 }, noAuto = true, triggerOn = { 1240738 }, cast = 1.5, kind = "warn" },
                { key = "spell_1240750", spellNameID = 1240750, ids = { 1240750 }, noAuto = true, triggerOn = { 1240750 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dalaran_Fel_Ancient", name = "Fel Ancient", npc = "246003", encounterID = 3299,
            aliases = { "Fel Ancient" },
            tip = "Free rooted players before Fel Timbers lands.",
            timers = {
                { key = "spell_22994", spellNameID = 22994, ids = { 22994 }, noAuto = true, triggerOn = { 22994 }, cast = 1.5, kind = "warn" },
                { key = "spell_1240706", spellNameID = 1240706, ids = { 1240706 }, noAuto = true, triggerOn = { 1240706 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dalaran_Shade_of_the_Archmage", name = "Shade of the Archmage", npc = "246020", encounterID = 3303,
            aliases = { "Shade of the Archmage" },
            tip = "Watch for Mass Polymorph. Move out of melee range for Arcane Explosion.",
            timers = {
                { key = "spell_1303598", spellNameID = 1303598, ids = { 1303598 }, noAuto = true, triggerOn = { 1303598 }, cast = 1.5, kind = "warn" },
                { key = "spell_1303599", spellNameID = 1303599, ids = { 1303599 }, noAuto = true, triggerOn = { 1303599 }, cast = 1.5, kind = "warn" },
                { key = "spell_15230", spellNameID = 15230, ids = { 15230 }, noAuto = true, triggerOn = { 15230 }, cast = 1.5, kind = "warn" },
                { key = "spell_28450", spellNameID = 28450, ids = { 28450 }, noAuto = true, triggerOn = { 28450 }, cast = 1.5, kind = "warn" },
                { key = "spell_1241515", spellNameID = 1241515, ids = { 1241515 }, noAuto = true, triggerOn = { 1241515 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "gnomeregan", name = "Gnomeregan", short = "Gnomeregan", zone = 90, map = 90,
    aliases = { "Gnomeregan", "Dun Morogh" },
    desc = "7 bosses in Gnomeregan. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "gnomeregan_Techbot", name = "Techbot", npc = "6231",
            aliases = { "Techbot" },
            timers = {
                { key = "spell_10852", spellNameID = 10852, ids = { 10852 }, noAuto = true, triggerOn = { 10852 }, cast = 1.5, kind = "warn" },
                { key = "spell_10855", spellNameID = 10855, ids = { 10855 }, noAuto = true, triggerOn = { 10855 }, cast = 1.5, kind = "warn" },
                { key = "spell_10858", spellNameID = 10858, ids = { 10858 }, noAuto = true, triggerOn = { 10858 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "gnomeregan_Grubbis", name = "Grubbis", npc = "7361",
            aliases = { "Grubbis" },
            timers = {
                { key = "spell_12057", spellNameID = 12057, ids = { 12057 }, noAuto = true, triggerOn = { 12057 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "gnomeregan_Viscous_Fallout", name = "Viscous Fallout", npc = "7079",
            aliases = { "Viscous Fallout" },
            timers = {
                { key = "spell_21687", spellNameID = 21687, ids = { 21687 }, noAuto = true, triggerOn = { 21687 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "gnomeregan_Electrocutioner_6000", name = "Electrocutioner 6000", npc = "6235",
            aliases = { "Electrocutioner 6000" },
            timers = {
                { key = "spell_11082", spellNameID = 11082, ids = { 11082 }, noAuto = true, triggerOn = { 11082 }, cast = 1.5, kind = "warn" },
                { key = "spell_11085", spellNameID = 11085, ids = { 11085 }, noAuto = true, triggerOn = { 11085 }, cast = 1.5, kind = "warn" },
                { key = "spell_11084", spellNameID = 11084, ids = { 11084 }, noAuto = true, triggerOn = { 11084 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "gnomeregan_Crowd_Pummeler_9_60", name = "Crowd Pummeler 9-60", npc = "6229",
            aliases = { "Crowd Pummeler 9-60" },
            tip = "Tank against a wall to avoid being knocked off the platform.",
            timers = {
                { key = "spell_10887", spellNameID = 10887, ids = { 10887 }, noAuto = true, triggerOn = { 10887 }, cast = 1.5, kind = "warn" },
                { key = "spell_8374", spellNameID = 8374, ids = { 8374 }, noAuto = true, triggerOn = { 8374 }, cast = 1.5, kind = "warn" },
                { key = "spell_5568", spellNameID = 5568, ids = { 5568 }, noAuto = true, triggerOn = { 5568 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "gnomeregan_Dark_Iron_Ambassador", name = "Dark Iron Ambassador", npc = "6228",
            aliases = { "Dark Iron Ambassador" },
            timers = {
                { key = "spell_10870", spellNameID = 10870, ids = { 10870 }, noAuto = true, triggerOn = { 10870 }, cast = 1.5, kind = "warn" },
                { key = "spell_9053", spellNameID = 9053, ids = { 9053 }, noAuto = true, triggerOn = { 9053 }, cast = 1.5, kind = "warn" },
                { key = "spell_184", spellNameID = 184, ids = { 184 }, noAuto = true, triggerOn = { 184 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "gnomeregan_Mekgineer_Thermaplugg", name = "Mekgineer Thermaplugg", npc = "7800",
            aliases = { "Mekgineer Thermaplugg" },
            tip = "Assign someone to the bomb controls. Press the button beneath each active chute.",
            timers = {
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "kraul", name = "Razorfen Kraul", short = "Razorfen Kraul", zone = 47, map = 47,
    aliases = { "Razorfen Kraul", "The Barrens" },
    desc = "9 bosses in Razorfen Kraul. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "kraul_Aggem_Thorncurse", name = "Aggem Thorncurse", npc = "4424", encounterID = 2774,
            aliases = { "Aggem Thorncurse" },
            timers = {
                { key = "spell_14900", spellNameID = 14900, ids = { 14900 }, noAuto = true, triggerOn = { 14900 }, cast = 1.5, kind = "warn" },
                { key = "spell_8286", spellNameID = 8286, ids = { 8286 }, noAuto = true, triggerOn = { 8286 }, cast = 1.5, kind = "warn" },
                { key = "spell_6192", spellNameID = 6192, ids = { 6192 }, noAuto = true, triggerOn = { 6192 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kraul_Death_Speaker_Jargba", name = "Death Speaker Jargba", npc = "4428", encounterID = 2775,
            aliases = { "Death Speaker Jargba" },
            timers = {
                { key = "spell_9613", spellNameID = 9613, ids = { 9613 }, noAuto = true, triggerOn = { 9613 }, cast = 1.5, kind = "warn" },
                { key = "spell_14515", spellNameID = 14515, ids = { 14515 }, noAuto = true, triggerOn = { 14515 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kraul_Overlord_Ramtusk", name = "Overlord Ramtusk", npc = "4420", encounterID = 2776,
            aliases = { "Overlord Ramtusk" },
            timers = {
                { key = "spell_15548", spellNameID = 15548, ids = { 15548 }, noAuto = true, triggerOn = { 15548 }, cast = 1.5, kind = "warn" },
                { key = "spell_9128", spellNameID = 9128, ids = { 9128 }, noAuto = true, triggerOn = { 9128 }, cast = 1.5, kind = "warn" },
                { key = "spell_8259", spellNameID = 8259, ids = { 8259 }, noAuto = true, triggerOn = { 8259 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kraul_Razorfen_Spearhide", name = "Razorfen Spearhide", npc = "4438",
            aliases = { "Razorfen Spearhide" },
            timers = {
                { key = "spell_8259", spellNameID = 8259, ids = { 8259 }, noAuto = true, triggerOn = { 8259 }, cast = 1.5, kind = "warn" },
                { key = "spell_8148", spellNameID = 8148, ids = { 8148 }, noAuto = true, triggerOn = { 8148 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kraul_Agathelos_the_Raging", name = "Agathelos the Raging", npc = "4422", encounterID = 2777,
            aliases = { "Agathelos the Raging" },
            timers = {
                { key = "spell_8285", spellNameID = 8285, ids = { 8285 }, noAuto = true, triggerOn = { 8285 }, cast = 1.5, kind = "warn" },
                { key = "spell_8555", spellNameID = 8555, ids = { 8555 }, noAuto = true, triggerOn = { 8555 }, cast = 1.5, kind = "warn" },
                { key = "spell_8260", spellNameID = 8260, ids = { 8260 }, noAuto = true, triggerOn = { 8260 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kraul_Blind_Hunter", name = "Blind Hunter", npc = "4425", encounterID = 438,
            aliases = { "Blind Hunter" },
            timers = {
                { key = "spell_8281", spellNameID = 8281, ids = { 8281 }, noAuto = true, triggerOn = { 8281 }, cast = 1.5, kind = "warn" },
                { key = "spell_3242", spellNameID = 3242, ids = { 3242 }, noAuto = true, triggerOn = { 3242 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kraul_Charlga_Razorflank", name = "Charlga Razorflank", npc = "4421", encounterID = 2778,
            aliases = { "Charlga Razorflank" },
            tip = "Spread out for Chain Bolt and remove Renew from Charlga.",
            timers = {
                { key = "spell_8292", spellNameID = 8292, ids = { 8292 }, noAuto = true, triggerOn = { 8292 }, cast = 1.5, kind = "warn" },
                { key = "spell_6077", spellNameID = 6077, ids = { 6077 }, noAuto = true, triggerOn = { 6077 }, cast = 1.5, kind = "warn" },
                { key = "spell_8361", spellNameID = 8361, ids = { 8361 }, noAuto = true, triggerOn = { 8361 }, cast = 1.5, kind = "warn" },
                { key = "spell_8358", spellNameID = 8358, ids = { 8358 }, noAuto = true, triggerOn = { 8358 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kraul_Earthcaller_Halmgar", name = "Earthcaller Halmgar", npc = "4842", encounterID = 438,
            aliases = { "Earthcaller Halmgar" },
            timers = {
                { key = "spell_9532", spellNameID = 9532, ids = { 9532 }, noAuto = true, triggerOn = { 9532 }, cast = 1.5, kind = "warn" },
                { key = "spell_8270", spellNameID = 8270, ids = { 8270 }, noAuto = true, triggerOn = { 8270 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kraul_Roogug", name = "Roogug", npc = "6168", encounterID = 2773,
            aliases = { "Roogug" },
            timers = {
                { key = "spell_8270", spellNameID = 8270, ids = { 8270 }, noAuto = true, triggerOn = { 8270 }, cast = 1.5, kind = "warn" },
                { key = "spell_9532", spellNameID = 9532, ids = { 9532 }, noAuto = true, triggerOn = { 9532 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "sm_graveyard", name = "Graveyard", short = "Graveyard", zone = 189, map = 189,
    aliases = { "Graveyard", "Scarlet Monastery" },
    desc = "5 bosses in Graveyard. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "sm_graveyard_Interrogator_Vishas", name = "Interrogator Vishas", npc = "3983",
            aliases = { "Interrogator Vishas" },
            timers = {
                { key = "spell_2767", spellNameID = 2767, ids = { 2767 }, noAuto = true, triggerOn = { 2767 }, cast = 1.5, kind = "warn" },
                { key = "spell_9034", spellNameID = 9034, ids = { 9034 }, noAuto = true, triggerOn = { 9034 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sm_graveyard_Azshir_the_Sleepless", name = "Azshir the Sleepless", npc = "6490",
            aliases = { "Azshir the Sleepless" },
            tip = "Interrupt Soul Siphon and clear the patrols nearby before Terrify.",
            timers = {
                { key = "spell_7399", spellNameID = 7399, ids = { 7399 }, noAuto = true, triggerOn = { 7399 }, cast = 1.5, kind = "warn" },
                { key = "spell_5137", spellNameID = 5137, ids = { 5137 }, noAuto = true, triggerOn = { 5137 }, cast = 1.5, kind = "warn" },
                { key = "spell_9373", spellNameID = 9373, ids = { 9373 }, noAuto = true, triggerOn = { 9373 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sm_graveyard_Fallen_Champion", name = "Fallen Champion", npc = "6488",
            aliases = { "Fallen Champion" },
            timers = {
                { key = "spell_15496", spellNameID = 15496, ids = { 15496 }, noAuto = true, triggerOn = { 15496 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sm_graveyard_Ironspine", name = "Ironspine", npc = "6489",
            aliases = { "Ironspine" },
            timers = {
                { key = "spell_21007", spellNameID = 21007, ids = { 21007 }, noAuto = true, triggerOn = { 21007 }, cast = 1.5, kind = "warn" },
                { key = "spell_3815", spellNameID = 3815, ids = { 3815 }, noAuto = true, triggerOn = { 3815 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sm_graveyard_Bloodmage_Thalnos", name = "Bloodmage Thalnos", npc = "4543",
            aliases = { "Bloodmage Thalnos" },
            tip = "Move out of Flame Spike. Ranged players can avoid Fire Nova by keeping their distance.",
            timers = {
                { key = "spell_8814", spellNameID = 8814, ids = { 8814 }, noAuto = true, triggerOn = { 8814 }, cast = 1.5, kind = "warn" },
                { key = "spell_12470", spellNameID = 12470, ids = { 12470 }, noAuto = true, triggerOn = { 12470 }, cast = 1.5, kind = "warn" },
                { key = "spell_9613", spellNameID = 9613, ids = { 9613 }, noAuto = true, triggerOn = { 9613 }, cast = 1.5, kind = "warn" },
                { key = "spell_8053", spellNameID = 8053, ids = { 8053 }, noAuto = true, triggerOn = { 8053 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "sm_library", name = "Library", short = "Library", zone = 189, map = 189,
    aliases = { "Library", "Scarlet Monastery" },
    desc = "2 bosses in Library. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "sm_library_Houndmaster_Loksey", name = "Houndmaster Loksey", npc = "3974",
            aliases = { "Houndmaster Loksey" },
            tip = "Pick up the hounds as soon as they arrive.",
            timers = {
                { key = "spell_6742", spellNameID = 6742, ids = { 6742 }, noAuto = true, triggerOn = { 6742 }, cast = 1.5, kind = "warn" },
                { key = "spell_6192", spellNameID = 6192, ids = { 6192 }, noAuto = true, triggerOn = { 6192 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sm_library_Arcanist_Doan", name = "Arcanist Doan", npc = "6487",
            aliases = { "Arcanist Doan" },
            tip = "Run out when Doan shields himself. Wait for Detonation before moving back in.",
            timers = {
                { key = "spell_9435", spellNameID = 9435, ids = { 9435 }, noAuto = true, triggerOn = { 9435 }, cast = 1.5, kind = "warn" },
                { key = "spell_9438", spellNameID = 9438, ids = { 9438 }, noAuto = true, triggerOn = { 9438 }, cast = 1.5, kind = "warn" },
                { key = "spell_8988", spellNameID = 8988, ids = { 8988 }, noAuto = true, triggerOn = { 8988 }, cast = 1.5, kind = "warn" },
                { key = "spell_9433", spellNameID = 9433, ids = { 9433 }, noAuto = true, triggerOn = { 9433 }, cast = 1.5, kind = "warn" },
                { key = "spell_13323", spellNameID = 13323, ids = { 13323 }, noAuto = true, triggerOn = { 13323 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "sm_armory", name = "Armory", short = "Armory", zone = 189, map = 189,
    aliases = { "Armory", "Scarlet Monastery" },
    desc = "1 bosses in Armory. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "sm_armory_Herod", name = "Herod", npc = "3975",
            aliases = { "Herod" },
            tip = "Step out of Whirlwind. The trainees arrive as soon as Herod dies.",
            timers = {
                { key = "spell_8260", spellNameID = 8260, ids = { 8260 }, noAuto = true, triggerOn = { 8260 }, cast = 1.5, kind = "warn" },
                { key = "spell_8989", spellNameID = 8989, ids = { 8989 }, noAuto = true, triggerOn = { 8989 }, cast = 1.5, kind = "warn" },
                { key = "spell_22540", spellNameID = 22540, ids = { 22540 }, noAuto = true, triggerOn = { 22540 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "downs", name = "Razorfen Downs", short = "Razorfen Downs", zone = 129, map = 129,
    aliases = { "Razorfen Downs", "The Barrens" },
    desc = "6 bosses in Razorfen Downs. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "downs_Tuten_kash", name = "Tuten'kash", npc = "7355", encounterID = 2780,
            aliases = { "Tuten'kash" },
            timers = {
                { key = "spell_12252", spellNameID = 12252, ids = { 12252 }, noAuto = true, triggerOn = { 12252 }, cast = 1.5, kind = "warn" },
                { key = "spell_12255", spellNameID = 12255, ids = { 12255 }, noAuto = true, triggerOn = { 12255 }, cast = 1.5, kind = "warn" },
                { key = "spell_12251", spellNameID = 12251, ids = { 12251 }, noAuto = true, triggerOn = { 12251 }, cast = 1.5, kind = "warn" },
                { key = "spell_744", spellNameID = 744, ids = { 744 }, noAuto = true, triggerOn = { 744 }, cast = 1.5, kind = "warn" },
                { key = "spell_745", spellNameID = 745, ids = { 745 }, noAuto = true, triggerOn = { 745 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "downs_Mordresh_Fire_Eye", name = "Mordresh Fire Eye", npc = "7357", encounterID = 2782,
            aliases = { "Mordresh Fire Eye" },
            timers = {
                { key = "spell_12466", spellNameID = 12466, ids = { 12466 }, noAuto = true, triggerOn = { 12466 }, cast = 1.5, kind = "warn" },
                { key = "spell_12470", spellNameID = 12470, ids = { 12470 }, noAuto = true, triggerOn = { 12470 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "downs_Glutton", name = "Glutton", npc = "8567", encounterID = 2784,
            aliases = { "Glutton" },
            tip = "Stay out of Disease Cloud if you can attack from range.",
            timers = {
                { key = "spell_12627", spellNameID = 12627, ids = { 12627 }, noAuto = true, triggerOn = { 12627 }, cast = 1.5, kind = "warn" },
                { key = "spell_12795", spellNameID = 12795, ids = { 12795 }, noAuto = true, triggerOn = { 12795 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "downs_Ragglesnout", name = "Ragglesnout", npc = "7354", encounterID = 2783,
            aliases = { "Ragglesnout" },
            timers = {
                { key = "spell_12039", spellNameID = 12039, ids = { 12039 }, noAuto = true, triggerOn = { 12039 }, cast = 1.5, kind = "warn" },
                { key = "spell_12471", spellNameID = 12471, ids = { 12471 }, noAuto = true, triggerOn = { 12471 }, cast = 1.5, kind = "warn" },
                { key = "spell_11639", spellNameID = 11639, ids = { 11639 }, noAuto = true, triggerOn = { 11639 }, cast = 1.5, kind = "warn" },
                { key = "spell_7645", spellNameID = 7645, ids = { 7645 }, noAuto = true, triggerOn = { 7645 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "downs_Amnennar_the_Coldbringer", name = "Amnennar the Coldbringer", npc = "7358", encounterID = 2785,
            aliases = { "Amnennar the Coldbringer" },
            tip = "Clear the platform first. Pick up the frost spectres as they spawn.",
            timers = {
                { key = "spell_15530", spellNameID = 15530, ids = { 15530 }, noAuto = true, triggerOn = { 15530 }, cast = 1.5, kind = "warn" },
                { key = "spell_15531", spellNameID = 15531, ids = { 15531 }, noAuto = true, triggerOn = { 15531 }, cast = 1.5, kind = "warn" },
                { key = "spell_13009", spellNameID = 13009, ids = { 13009 }, noAuto = true, triggerOn = { 13009 }, cast = 1.5, kind = "warn" },
                { key = "spell_12642", spellNameID = 12642, ids = { 12642 }, noAuto = true, triggerOn = { 12642 }, cast = 1.5, kind = "warn" },
                { key = "spell_6136", spellNameID = 6136, ids = { 6136 }, noAuto = true, triggerOn = { 6136 }, cast = 1.5, kind = "warn" },
                { key = "spell_12675", spellNameID = 12675, ids = { 12675 }, noAuto = true, triggerOn = { 12675 }, cast = 1.5, kind = "warn" },
                { key = "spell_13322", spellNameID = 13322, ids = { 13322 }, noAuto = true, triggerOn = { 13322 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "downs_Plaguemaw_the_Rotting", name = "Plaguemaw the Rotting", npc = "7356", encounterID = 2781,
            aliases = { "Plaguemaw the Rotting" },
            timers = {
                { key = "spell_12946", spellNameID = 12946, ids = { 12946 }, noAuto = true, triggerOn = { 12946 }, cast = 1.5, kind = "warn" },
                { key = "spell_11442", spellNameID = 11442, ids = { 11442 }, noAuto = true, triggerOn = { 11442 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "sm_cathedral", name = "Cathedral", short = "Cathedral", zone = 189, map = 189,
    aliases = { "Cathedral", "Scarlet Monastery" },
    desc = "3 bosses in Cathedral. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "sm_cathedral_High_Inquisitor_Fairbanks", name = "High Inquisitor Fairbanks", npc = "4542",
            aliases = { "High Inquisitor Fairbanks" },
            timers = {
                { key = "spell_8282", spellNameID = 8282, ids = { 8282 }, noAuto = true, triggerOn = { 8282 }, cast = 1.5, kind = "warn" },
                { key = "spell_8399", spellNameID = 8399, ids = { 8399 }, noAuto = true, triggerOn = { 8399 }, cast = 1.5, kind = "warn" },
                { key = "spell_12096", spellNameID = 12096, ids = { 12096 }, noAuto = true, triggerOn = { 12096 }, cast = 1.5, kind = "warn" },
                { key = "spell_12039", spellNameID = 12039, ids = { 12039 }, noAuto = true, triggerOn = { 12039 }, cast = 1.5, kind = "warn" },
                { key = "spell_11647", spellNameID = 11647, ids = { 11647 }, noAuto = true, triggerOn = { 11647 }, cast = 1.5, kind = "warn" },
                { key = "spell_15090", spellNameID = 15090, ids = { 15090 }, noAuto = true, triggerOn = { 15090 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sm_cathedral_Scarlet_Commander_Mograine", name = "Scarlet Commander Mograine", npc = "3976",
            aliases = { "Scarlet Commander Mograine" },
            tip = "Mograine returns after Whitemane puts the group to sleep. Save cooldowns for the pair.",
            timers = {
                { key = "spell_5589", spellNameID = 5589, ids = { 5589 }, noAuto = true, triggerOn = { 5589 }, cast = 1.5, kind = "warn" },
                { key = "spell_14518", spellNameID = 14518, ids = { 14518 }, noAuto = true, triggerOn = { 14518 }, cast = 1.5, kind = "warn" },
                { key = "spell_8990", spellNameID = 8990, ids = { 8990 }, noAuto = true, triggerOn = { 8990 }, cast = 1.5, kind = "warn" },
                { key = "spell_1020", spellNameID = 1020, ids = { 1020 }, noAuto = true, triggerOn = { 1020 }, cast = 1.5, kind = "warn" },
                { key = "spell_9257", spellNameID = 9257, ids = { 9257 }, noAuto = true, triggerOn = { 9257 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sm_cathedral_High_Inquisitor_Whitemane", name = "High Inquisitor Whitemane", npc = "3977",
            aliases = { "High Inquisitor Whitemane" },
            tip = "Interrupt Heal after the resurrection. Keep Mograine busy while the group kills Whitemane.",
            timers = {
                { key = "spell_9256", spellNameID = 9256, ids = { 9256 }, noAuto = true, triggerOn = { 9256 }, cast = 1.5, kind = "warn" },
                { key = "spell_9232", spellNameID = 9232, ids = { 9232 }, noAuto = true, triggerOn = { 9232 }, cast = 1.5, kind = "warn" },
                { key = "spell_9481", spellNameID = 9481, ids = { 9481 }, noAuto = true, triggerOn = { 9481 }, cast = 1.5, kind = "warn" },
                { key = "spell_12039", spellNameID = 12039, ids = { 12039 }, noAuto = true, triggerOn = { 12039 }, cast = 1.5, kind = "warn" },
                { key = "spell_22187", spellNameID = 22187, ids = { 22187 }, noAuto = true, triggerOn = { 22187 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "drowned", name = "The Drowned City", short = "The Drowned City", zone = 2970, map = 2970,
    aliases = { "The Drowned City", "Stranglethorn Vale" },
    desc = "10 bosses in The Drowned City. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "drowned_Zul_Alai", name = "Zul'Alai", npc = "258905", encounterID = 3474,
            aliases = { "Zul'Alai" },
            timers = {
                { key = "spell_1282504", spellNameID = 1282504, ids = { 1282504 }, noAuto = true, triggerOn = { 1282504 }, cast = 1.5, kind = "warn" },
                { key = "spell_1282511", spellNameID = 1282511, ids = { 1282511 }, noAuto = true, triggerOn = { 1282511 }, cast = 1.5, kind = "warn" },
                { key = "spell_1282519", spellNameID = 1282519, ids = { 1282519 }, noAuto = true, triggerOn = { 1282519 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned_Gill", name = "Gill", npc = "264177",
            aliases = { "Gill" },
            timers = {
                { key = "spell_1291692", spellNameID = 1291692, ids = { 1291692 }, noAuto = true, triggerOn = { 1291692 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned_Var_Taka", name = "Var'Taka", npc = "258924", encounterID = 3475,
            aliases = { "Var'Taka" },
            tip = "Control one Brinescale Priestess and interrupt the other. Stand behind Var'Taka to avoid Cleave.",
            timers = {
                { key = "spell_1282611", spellNameID = 1282611, ids = { 1282611 }, noAuto = true, triggerOn = { 1282611 }, cast = 1.5, kind = "warn" },
                { key = "spell_1282615", spellNameID = 1282615, ids = { 1282615 }, noAuto = true, triggerOn = { 1282615 }, cast = 1.5, kind = "warn" },
                { key = "spell_15284", spellNameID = 15284, ids = { 15284 }, noAuto = true, triggerOn = { 15284 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned_Primeval_Elemental", name = "Primeval Elemental", npc = "263886", encounterID = 3511,
            aliases = { "Primeval Elemental" },
            tip = "Look below the Deep Archives. Bring a way to breathe underwater.",
            timers = {
                { key = "spell_1290978", spellNameID = 1290978, ids = { 1290978 }, noAuto = true, triggerOn = { 1290978 }, cast = 1.5, kind = "warn" },
                { key = "spell_1290983", spellNameID = 1290983, ids = { 1290983 }, noAuto = true, triggerOn = { 1290983 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned_Umbra", name = "Umbra", npc = "264172",
            aliases = { "Umbra" },
            timers = {
                { key = "spell_1283423", spellNameID = 1283423, ids = { 1283423 }, noAuto = true, triggerOn = { 1283423 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned_Zin_aka", name = "Zin'aka", npc = "263742",
            aliases = { "Zin'aka" },
            tip = "Avoid the shark in the central pool. It has no known boss loot.",
            timers = {
                { key = "spell_1290533", spellNameID = 1290533, ids = { 1290533 }, noAuto = true, triggerOn = { 1290533 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned_Captain_Dreadrise", name = "Captain Dreadrise", npc = "260042", encounterID = 3476,
            aliases = { "Captain Dreadrise" },
            tip = "Watch the patrol by the wreck and save interrupts for Waterbolt Volley.",
            timers = {
                { key = "spell_1282860", spellNameID = 1282860, ids = { 1282860 }, noAuto = true, triggerOn = { 1282860 }, cast = 1.5, kind = "warn" },
                { key = "spell_1282842", spellNameID = 1282842, ids = { 1282842 }, noAuto = true, triggerOn = { 1282842 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned_Deathless_Marrow", name = "Deathless Marrow", npc = "260202",
            aliases = { "Deathless Marrow" },
            tip = "Control the incoming adds if they start to overwhelm the group.",
            timers = {
                { key = "spell_1283034", spellNameID = 1283034, ids = { 1283034 }, noAuto = true, triggerOn = { 1283034 }, cast = 1.5, kind = "warn" },
                { key = "spell_1283081", spellNameID = 1283081, ids = { 1283081 }, noAuto = true, triggerOn = { 1283081 }, cast = 1.5, kind = "warn" },
                { key = "spell_1283027", spellNameID = 1283027, ids = { 1283027 }, noAuto = true, triggerOn = { 1283027 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned_Min_loth_the_Serpent", name = "Min'loth the Serpent", npc = "260243", encounterID = 3479,
            aliases = { "Min'loth the Serpent" },
            tip = "Prepare for fear after the transformation. Check the nearby wreck for a second chest after the kill.",
            timers = {
                { key = "spell_1283250", spellNameID = 1283250, ids = { 1283250 }, noAuto = true, triggerOn = { 1283250 }, cast = 1.5, kind = "warn" },
                { key = "spell_1283233", spellNameID = 1283233, ids = { 1283233 }, noAuto = true, triggerOn = { 1283233 }, cast = 1.5, kind = "warn" },
                { key = "spell_1283266", spellNameID = 1283266, ids = { 1283266 }, noAuto = true, triggerOn = { 1283266 }, cast = 1.5, kind = "warn" },
                { key = "spell_1283295", spellNameID = 1283295, ids = { 1283295 }, noAuto = true, triggerOn = { 1283295 }, cast = 1.5, kind = "warn" },
                { key = "spell_1283347", spellNameID = 1283347, ids = { 1283347 }, noAuto = true, triggerOn = { 1283347 }, cast = 1.5, kind = "warn" },
                { key = "spell_1283313", spellNameID = 1283313, ids = { 1283313 }, noAuto = true, triggerOn = { 1283313 }, cast = 1.5, kind = "warn" },
                { key = "spell_1283327", spellNameID = 1283327, ids = { 1283327 }, noAuto = true, triggerOn = { 1283327 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "drowned__Pyromancer__Braxton", name = "\"Pyromancer\" Braxton", npc = "260468",
            aliases = { "\"Pyromancer\" Braxton" },
            timers = {
                { key = "spell_1291712", spellNameID = 1291712, ids = { 1291712 }, noAuto = true, triggerOn = { 1291712 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "uldaman", name = "Uldaman", short = "Uldaman", zone = 70, map = 70,
    aliases = { "Uldaman", "Badlands" },
    desc = "10 bosses in Uldaman. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "uldaman_Eric__The_Swift_", name = "Eric \"The Swift\"", npc = "6907",
            aliases = { "Eric \"The Swift\"" },
            timers = {
                { key = "spell_6268", spellNameID = 6268, ids = { 6268 }, noAuto = true, triggerOn = { 6268 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Baelog", name = "Baelog", npc = "6906",
            aliases = { "Baelog" },
            timers = {
                { key = "spell_14516", spellNameID = 14516, ids = { 14516 }, noAuto = true, triggerOn = { 14516 }, cast = 1.5, kind = "warn" },
                { key = "spell_15620", spellNameID = 15620, ids = { 15620 }, noAuto = true, triggerOn = { 15620 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Olaf", name = "Olaf", npc = "6908",
            aliases = { "Olaf" },
            timers = {
                { key = "spell_8242", spellNameID = 8242, ids = { 8242 }, noAuto = true, triggerOn = { 8242 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Revelosh", name = "Revelosh", npc = "6910",
            aliases = { "Revelosh" },
            timers = {
                { key = "spell_16006", spellNameID = 16006, ids = { 16006 }, noAuto = true, triggerOn = { 16006 }, cast = 1.5, kind = "warn" },
                { key = "spell_15801", spellNameID = 15801, ids = { 15801 }, noAuto = true, triggerOn = { 15801 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Ironaya", name = "Ironaya", npc = "7228",
            aliases = { "Ironaya" },
            tip = "Combine the Shaft of Tsol and Gni'kiv Medallion. Use the staff in the Map Chamber.",
            timers = {
                { key = "spell_8374", spellNameID = 8374, ids = { 8374 }, noAuto = true, triggerOn = { 8374 }, cast = 1.5, kind = "warn" },
                { key = "spell_11876", spellNameID = 11876, ids = { 11876 }, noAuto = true, triggerOn = { 11876 }, cast = 1.5, kind = "warn" },
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Obsidian_Sentinel", name = "Obsidian Sentinel", npc = "7023",
            aliases = { "Obsidian Sentinel" },
            timers = {
                { key = "spell_10061", spellNameID = 10061, ids = { 10061 }, noAuto = true, triggerOn = { 10061 }, cast = 1.5, kind = "warn" },
                { key = "spell_10072", spellNameID = 10072, ids = { 10072 }, noAuto = true, triggerOn = { 10072 }, cast = 1.5, kind = "warn" },
                { key = "spell_9941", spellNameID = 9941, ids = { 9941 }, noAuto = true, triggerOn = { 9941 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Ancient_Stone_Keeper", name = "Ancient Stone Keeper", npc = "7206",
            aliases = { "Ancient Stone Keeper" },
            timers = {
                { key = "spell_10094", spellNameID = 10094, ids = { 10094 }, noAuto = true, triggerOn = { 10094 }, cast = 1.5, kind = "warn" },
                { key = "spell_10132", spellNameID = 10132, ids = { 10132 }, noAuto = true, triggerOn = { 10132 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Galgann_Firehammer", name = "Galgann Firehammer", npc = "7291",
            aliases = { "Galgann Firehammer" },
            timers = {
                { key = "spell_9482", spellNameID = 9482, ids = { 9482 }, noAuto = true, triggerOn = { 9482 }, cast = 1.5, kind = "warn" },
                { key = "spell_11969", spellNameID = 11969, ids = { 11969 }, noAuto = true, triggerOn = { 11969 }, cast = 1.5, kind = "warn" },
                { key = "spell_3356", spellNameID = 3356, ids = { 3356 }, noAuto = true, triggerOn = { 3356 }, cast = 1.5, kind = "warn" },
                { key = "spell_8053", spellNameID = 8053, ids = { 8053 }, noAuto = true, triggerOn = { 8053 }, cast = 1.5, kind = "warn" },
                { key = "spell_6725", spellNameID = 6725, ids = { 6725 }, noAuto = true, triggerOn = { 6725 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Grimlok", name = "Grimlok", npc = "4854",
            aliases = { "Grimlok" },
            timers = {
                { key = "spell_8292", spellNameID = 8292, ids = { 8292 }, noAuto = true, triggerOn = { 8292 }, cast = 1.5, kind = "warn" },
                { key = "spell_9532", spellNameID = 9532, ids = { 9532 }, noAuto = true, triggerOn = { 9532 }, cast = 1.5, kind = "warn" },
                { key = "spell_11892", spellNameID = 11892, ids = { 11892 }, noAuto = true, triggerOn = { 11892 }, cast = 1.5, kind = "warn" },
                { key = "spell_8143", spellNameID = 8143, ids = { 8143 }, noAuto = true, triggerOn = { 8143 }, cast = 1.5, kind = "warn" },
                { key = "spell_6742", spellNameID = 6742, ids = { 6742 }, noAuto = true, triggerOn = { 6742 }, cast = 1.5, kind = "warn" },
                { key = "spell_9906", spellNameID = 9906, ids = { 9906 }, noAuto = true, triggerOn = { 9906 }, cast = 1.5, kind = "warn" },
                { key = "spell_12167", spellNameID = 12167, ids = { 12167 }, noAuto = true, triggerOn = { 12167 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "uldaman_Archaedas", name = "Archaedas", npc = "2748",
            aliases = { "Archaedas" },
            tip = "Assign one player to the statues. Pick them up as they wake and keep them away from the healer.",
            timers = {
                { key = "spell_6524", spellNameID = 6524, ids = { 6524 }, noAuto = true, triggerOn = { 6524 }, cast = 1.5, kind = "warn" },
                { key = "spell_10259", spellNameID = 10259, ids = { 10259 }, noAuto = true, triggerOn = { 10259 }, cast = 1.5, kind = "warn" },
                { key = "spell_10252", spellNameID = 10252, ids = { 10252 }, noAuto = true, triggerOn = { 10252 }, cast = 1.5, kind = "warn" },
                { key = "spell_10258", spellNameID = 10258, ids = { 10258 }, noAuto = true, triggerOn = { 10258 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "zulfarrak", name = "Zul'Farrak", short = "Zul'Farrak", zone = 209, map = 209,
    aliases = { "Zul'Farrak", "Tanaris" },
    desc = "14 bosses in Zul'Farrak. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "zulfarrak_Theka_the_Martyr", name = "Theka the Martyr", npc = "7272",
            aliases = { "Theka the Martyr" },
            timers = {
                { key = "spell_8600", first = 11.2, spellNameID = 8600, ids = { 8600 }, triggerOn = { 8600 }, cast = 1.5, kind = "warn", cd = 8.5, pw = 2 },
                { key = "spell_15654", spellNameID = 15654, ids = { 15654 }, noAuto = true, triggerOn = { 15654 }, cast = 1.5, kind = "warn" },
                { key = "spell_17228", spellNameID = 17228, ids = { 17228 }, noAuto = true, triggerOn = { 17228 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Sandarr_Dunereaver", name = "Sandarr Dunereaver", npc = "10080",
            aliases = { "Sandarr Dunereaver" },
            timers = {
                { key = "spell_13730", spellNameID = 13730, ids = { 13730 }, noAuto = true, triggerOn = { 13730 }, cast = 1.5, kind = "warn" },
                { key = "spell_15615", spellNameID = 15615, ids = { 15615 }, noAuto = true, triggerOn = { 15615 }, cast = 1.5, kind = "warn" },
                { key = "spell_14516", spellNameID = 14516, ids = { 14516 }, noAuto = true, triggerOn = { 14516 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Witch_Doctor_Zum_rah", name = "Witch Doctor Zum'rah", npc = "7271",
            aliases = { "Witch Doctor Zum'rah" },
            tip = "Clear the nearby graves before the pull. Kill the ward as soon as it appears.",
            timers = {
                { key = "spell_11086", first = 14.2, spellNameID = 11086, ids = { 11086 }, triggerOn = { 11086 }, cast = 1.5, kind = "warn", cd = 10.9, pw = 2 },
                { key = "spell_12491", spellNameID = 12491, ids = { 12491 }, noAuto = true, triggerOn = { 12491 }, cast = 1.5, kind = "warn" },
                { key = "spell_15245", spellNameID = 15245, ids = { 15245 }, noAuto = true, triggerOn = { 15245 }, cast = 1.5, kind = "warn" },
                { key = "spell_12739", spellNameID = 12739, ids = { 12739 }, noAuto = true, triggerOn = { 12739 }, cast = 1.5, kind = "warn" },
                { key = "spell_15982", spellNameID = 15982, ids = { 15982 }, noAuto = true, triggerOn = { 15982 }, cast = 1.5, kind = "warn", cd = 10.4, pw = 2 },
                { key = "spell_17228", first = 6.9, spellNameID = 17228, ids = { 17228 }, triggerOn = { 17228 }, cast = 1.5, kind = "warn", cd = 18.2, pw = 2 },
            },
        },
        {
            key = "zulfarrak_Nekrum_Gutchewer", name = "Nekrum Gutchewer", npc = "7796",
            aliases = { "Nekrum Gutchewer" },
            timers = {
                { key = "spell_8600", first = 6.1, spellNameID = 8600, ids = { 8600 }, triggerOn = { 8600 }, cast = 1.5, kind = "warn", cd = 13.4, pw = 2 },
                { key = "spell_8362", spellNameID = 8362, ids = { 8362 }, noAuto = true, triggerOn = { 8362 }, cast = 1.5, kind = "warn", cd = 19.9, pw = 2 },
                { key = "spell_12039", spellNameID = 12039, ids = { 12039 }, noAuto = true, triggerOn = { 12039 }, cast = 1.5, kind = "warn", cd = 10.3, pw = 2 },
                { key = "spell_13704", first = 17.0, spellNameID = 13704, ids = { 13704 }, triggerOn = { 13704 }, cast = 1.5, kind = "warn", cd = 27.9, pw = 2 },
            },
        },
        {
            key = "zulfarrak_Shadowpriest_Sezz_ziz", name = "Shadowpriest Sezz'ziz", npc = "7275",
            aliases = { "Shadowpriest Sezz'ziz" },
            tip = "Interrupt Heal and remove Renew. Keep away from the other prisoners during Psychic Scream.",
            timers = {
                { key = "spell_13704", spellNameID = 13704, ids = { 13704 }, noAuto = true, triggerOn = { 13704 }, cast = 1.5, kind = "warn" },
                { key = "spell_12039", spellNameID = 12039, ids = { 12039 }, noAuto = true, triggerOn = { 12039 }, cast = 1.5, kind = "warn" },
                { key = "spell_8362", spellNameID = 8362, ids = { 8362 }, noAuto = true, triggerOn = { 8362 }, cast = 1.5, kind = "warn" },
                { key = "spell_15537", spellNameID = 15537, ids = { 15537 }, noAuto = true, triggerOn = { 15537 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Dustwraith", name = "Dustwraith", npc = "10081",
            aliases = { "Dustwraith" },
            timers = {
                { key = "spell_15667", spellNameID = 15667, ids = { 15667 }, noAuto = true, triggerOn = { 15667 }, cast = 1.5, kind = "warn" },
                { key = "spell_12251", spellNameID = 12251, ids = { 12251 }, noAuto = true, triggerOn = { 12251 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Sandfury_Executioner", name = "Sandfury Executioner", npc = "7274",
            aliases = { "Sandfury Executioner" },
            timers = {
                { key = "spell_15496", spellNameID = 15496, ids = { 15496 }, noAuto = true, triggerOn = { 15496 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Sergeant_Bly", name = "Sergeant Bly", npc = "7604",
            aliases = { "Sergeant Bly" },
            timers = {
                { key = "spell_3639", spellNameID = 3639, ids = { 3639 }, noAuto = true, triggerOn = { 3639 }, cast = 1.5, kind = "warn" },
                { key = "spell_12170", spellNameID = 12170, ids = { 12170 }, noAuto = true, triggerOn = { 12170 }, cast = 1.5, kind = "warn" },
                { key = "spell_11972", spellNameID = 11972, ids = { 11972 }, noAuto = true, triggerOn = { 11972 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Antu_sul", name = "Antu'sul", npc = "8127",
            aliases = { "Antu'sul" },
            tip = "Kill Healing Ward first. Gather the small basilisks for area damage.",
            timers = {
                { key = "spell_11895", spellNameID = 11895, ids = { 11895 }, noAuto = true, triggerOn = { 11895 }, cast = 1.5, kind = "warn" },
                { key = "spell_2860", spellNameID = 2860, ids = { 2860 }, noAuto = true, triggerOn = { 2860 }, cast = 1.5, kind = "warn" },
                { key = "spell_10413", spellNameID = 10413, ids = { 10413 }, noAuto = true, triggerOn = { 10413 }, cast = 1.5, kind = "warn" },
                { key = "spell_11899", first = 12.3, spellNameID = 11899, ids = { 11899 }, triggerOn = { 11899 }, cast = 1.5, kind = "warn", cd = 34.0, pw = 2 },
                { key = "spell_8376", first = 9.7, spellNameID = 8376, ids = { 8376 }, triggerOn = { 8376 }, cast = 1.5, kind = "warn", cd = 29.1, pw = 2 },
                { key = "spell_11894", spellNameID = 11894, ids = { 11894 }, noAuto = true, triggerOn = { 11894 }, cast = 1.5, kind = "warn" },
                { key = "spell_4971", spellNameID = 4971, ids = { 4971 }, noAuto = true, triggerOn = { 4971 }, cast = 1.5, kind = "warn" },
                { key = "spell_11020", spellNameID = 11020, ids = { 11020 }, noAuto = true, triggerOn = { 11020 }, cast = 1.5, kind = "warn" },
                { key = "spell_15501", first = 15.5, spellNameID = 15501, ids = { 15501 }, triggerOn = { 15501 }, cast = 1.5, kind = "warn", cd = 10.9, pw = 2 },
                { key = "spell_15982", spellNameID = 15982, ids = { 15982 }, noAuto = true, triggerOn = { 15982 }, cast = 1.5, kind = "warn", cd = 23.1, pw = 2 },
                { key = "spell_16006", first = 11.9, spellNameID = 16006, ids = { 16006 }, triggerOn = { 16006 }, cast = 1.5, kind = "warn", cd = 21.9, pw = 2 },
            },
        },
        {
            key = "zulfarrak_Hydromancer_Velratha", name = "Hydromancer Velratha", npc = "7795",
            aliases = { "Hydromancer Velratha" },
            tip = "Stop Healing Wave and destroy the ward before skeletons build up.",
            timers = {
                { key = "spell_12491", spellNameID = 12491, ids = { 12491 }, noAuto = true, triggerOn = { 12491 }, cast = 1.5, kind = "warn" },
                { key = "spell_11086", spellNameID = 11086, ids = { 11086 }, noAuto = true, triggerOn = { 11086 }, cast = 1.5, kind = "warn" },
                { key = "spell_12739", spellNameID = 12739, ids = { 12739 }, noAuto = true, triggerOn = { 12739 }, cast = 1.5, kind = "warn" },
                { key = "spell_15245", spellNameID = 15245, ids = { 15245 }, noAuto = true, triggerOn = { 15245 }, cast = 1.5, kind = "warn" },
                { key = "spell_15982", spellNameID = 15982, ids = { 15982 }, noAuto = true, triggerOn = { 15982 }, cast = 1.5, kind = "warn", cd = 10.4, pw = 2 },
            },
        },
        {
            key = "zulfarrak_Ruuzlu", name = "Ruuzlu", npc = "7797",
            aliases = { "Ruuzlu" },
            tip = "Fight Ruuzlu facing away from the group. Kill him before the chief.",
            timers = {
                { key = "spell_7366", spellNameID = 7366, ids = { 7366 }, noAuto = true, triggerOn = { 7366 }, cast = 1.5, kind = "warn" },
                { key = "spell_15623", spellNameID = 15623, ids = { 15623 }, noAuto = true, triggerOn = { 15623 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Gahz_rilla", name = "Gahz'rilla", npc = "7273",
            aliases = { "Gahz'rilla" },
            tip = "Use the Mallet of Zul'Farrak on the gong. Fight near the pool to soften the landing after Slam.",
            timers = {
                { key = "spell_11902", spellNameID = 11902, ids = { 11902 }, noAuto = true, triggerOn = { 11902 }, cast = 1.5, kind = "warn" },
                { key = "spell_11836", spellNameID = 11836, ids = { 11836 }, noAuto = true, triggerOn = { 11836 }, cast = 1.5, kind = "warn" },
                { key = "spell_11131", spellNameID = 11131, ids = { 11131 }, noAuto = true, triggerOn = { 11131 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Chief_Ukorz_Sandscalp", name = "Chief Ukorz Sandscalp", npc = "7267",
            aliases = { "Chief Ukorz Sandscalp" },
            timers = {
                { key = "spell_11837", spellNameID = 11837, ids = { 11837 }, noAuto = true, triggerOn = { 11837 }, cast = 1.5, kind = "warn" },
                { key = "spell_15623", spellNameID = 15623, ids = { 15623 }, noAuto = true, triggerOn = { 15623 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "zulfarrak_Zerillis", name = "Zerillis", npc = "10082",
            aliases = { "Zerillis" },
            timers = {
                { key = "spell_12551", spellNameID = 12551, ids = { 12551 }, noAuto = true, triggerOn = { 12551 }, cast = 1.5, kind = "warn" },
                { key = "spell_6533", spellNameID = 6533, ids = { 6533 }, noAuto = true, triggerOn = { 6533 }, cast = 1.5, kind = "warn" },
                { key = "spell_15547", spellNameID = 15547, ids = { 15547 }, noAuto = true, triggerOn = { 15547 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "kroldok", name = "Krol'dok Stronghold", short = "Krol'dok Stronghold", zone = 3039, map = 3039,
    aliases = { "Krol'dok Stronghold", "Riverglades" },
    desc = "8 bosses in Krol'dok Stronghold. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "kroldok_Slavecrusher_Grox", name = "Slavecrusher Grox", npc = "258966", encounterID = 3450,
            aliases = { "Slavecrusher Grox" },
            tip = "Watch the tank during Bloodlust. Save a defensive for Knockdown.",
            timers = {
                { key = "spell_1280081", spellNameID = 1280081, ids = { 1280081 }, noAuto = true, triggerOn = { 1280081 }, cast = 1.5, kind = "warn" },
                { key = "spell_11428", spellNameID = 11428, ids = { 11428 }, noAuto = true, triggerOn = { 11428 }, cast = 1.5, kind = "warn" },
                { key = "spell_21049", spellNameID = 21049, ids = { 21049 }, noAuto = true, triggerOn = { 21049 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kroldok_Twilight_Commander_Zarmok", name = "Twilight Commander Zarmok", npc = "258972", encounterID = 3452,
            aliases = { "Twilight Commander Zarmok" },
            tip = "Step clear of Rending Whirl and wait for it to end before moving back in.",
            timers = {
                { key = "spell_1280011", spellNameID = 1280011, ids = { 1280011 }, noAuto = true, triggerOn = { 1280011 }, cast = 1.5, kind = "warn" },
                { key = "spell_12057", spellNameID = 12057, ids = { 12057 }, noAuto = true, triggerOn = { 12057 }, cast = 1.5, kind = "warn" },
                { key = "spell_8599", spellNameID = 8599, ids = { 8599 }, noAuto = true, triggerOn = { 8599 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kroldok_War_Handler_Ashka", name = "War Handler Ashka", npc = "259281", encounterID = 3453,
            aliases = { "War Handler Ashka" },
            tip = "Watch who the pets chase on Command: Kill! Stun them to give their target time to move.",
            timers = {
                { key = "spell_1282071", spellNameID = 1282071, ids = { 1282071 }, noAuto = true, triggerOn = { 1282071 }, cast = 1.5, kind = "warn" },
                { key = "spell_1282082", spellNameID = 1282082, ids = { 1282082 }, noAuto = true, triggerOn = { 1282082 }, cast = 1.5, kind = "warn" },
                { key = "spell_12057", spellNameID = 12057, ids = { 12057 }, noAuto = true, triggerOn = { 12057 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kroldok_Zalfan_Moonshadow", name = "Zalfan Moonshadow", npc = "268423",
            aliases = { "Zalfan Moonshadow" },
            tip = "Step out of Rain of Fire. Zalfan can drop the Twilight Bangle for Twilight Mementos.",
            timers = {
                { key = "spell_20787", spellNameID = 20787, ids = { 20787 }, noAuto = true, triggerOn = { 20787 }, cast = 1.5, kind = "warn" },
                { key = "spell_20754", spellNameID = 20754, ids = { 20754 }, noAuto = true, triggerOn = { 20754 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kroldok_Nar_gurk", name = "Nar'gurk", npc = "258964", encounterID = 3449,
            aliases = { "Nar'gurk" },
            tip = "Control the guards before engaging Nar'gurk. Interrupt Shadow Bolt Volley.",
            timers = {
                { key = "spell_1280356", spellNameID = 1280356, ids = { 1280356 }, noAuto = true, triggerOn = { 1280356 }, cast = 1.5, kind = "warn" },
                { key = "spell_1280259", spellNameID = 1280259, ids = { 1280259 }, noAuto = true, triggerOn = { 1280259 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kroldok_Bossman_Toof", name = "Bossman Toof", npc = "264773",
            aliases = { "Bossman Toof" },
            tip = "Pulling the two centurions on the bridge starts the event. Save a defensive for Mortal Strike.",
            timers = {
                { key = "spell_16856", spellNameID = 16856, ids = { 16856 }, noAuto = true, triggerOn = { 16856 }, cast = 1.5, kind = "warn" },
                { key = "spell_15548", spellNameID = 15548, ids = { 15548 }, noAuto = true, triggerOn = { 15548 }, cast = 1.5, kind = "warn" },
                { key = "spell_16244", spellNameID = 16244, ids = { 16244 }, noAuto = true, triggerOn = { 16244 }, cast = 1.5, kind = "warn" },
                { key = "spell_6742", spellNameID = 6742, ids = { 6742 }, noAuto = true, triggerOn = { 6742 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kroldok_Kroog", name = "Kroog", npc = "262716",
            aliases = { "Kroog" },
            timers = {
                { key = "spell_15663", spellNameID = 15663, ids = { 15663 }, noAuto = true, triggerOn = { 15663 }, cast = 1.5, kind = "warn" },
                { key = "spell_12057", spellNameID = 12057, ids = { 12057 }, noAuto = true, triggerOn = { 12057 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "kroldok_Overlord_Mugg", name = "Overlord Mugg", npc = "258968",
            aliases = { "Overlord Mugg" },
            tip = "Watch for the weapon change. Move away from Crushing Slam when Mugg switches to mauls.",
            timers = {
                { key = "spell_1282386", spellNameID = 1282386, ids = { 1282386 }, noAuto = true, triggerOn = { 1282386 }, cast = 1.5, kind = "warn" },
                { key = "spell_1282393", spellNameID = 1282393, ids = { 1282393 }, noAuto = true, triggerOn = { 1282393 }, cast = 1.5, kind = "warn" },
                { key = "spell_1282394", spellNameID = 1282394, ids = { 1282394 }, noAuto = true, triggerOn = { 1282394 }, cast = 1.5, kind = "warn" },
                { key = "spell_1282396", spellNameID = 1282396, ids = { 1282396 }, noAuto = true, triggerOn = { 1282396 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "maraudon", name = "Maraudon", short = "Maraudon", zone = 349, map = 349,
    aliases = { "Maraudon", "Desolace" },
    desc = "11 bosses in Maraudon. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "maraudon_Noxxion", name = "Noxxion", npc = "13282",
            aliases = { "Noxxion" },
            tip = "Group up the spawns when Noxxion splits and clear them before the boss reforms.",
            timers = {
                { key = "spell_21687", spellNameID = 21687, ids = { 21687 }, noAuto = true, triggerOn = { 21687 }, cast = 1.5, kind = "warn" },
                { key = "spell_21707", spellNameID = 21707, ids = { 21707 }, noAuto = true, triggerOn = { 21707 }, cast = 1.5, kind = "warn" },
                { key = "spell_18072", spellNameID = 18072, ids = { 18072 }, noAuto = true, triggerOn = { 18072 }, cast = 1.5, kind = "warn" },
                { key = "spell_10966", spellNameID = 10966, ids = { 10966 }, noAuto = true, triggerOn = { 10966 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Lord_Vyletongue", name = "Lord Vyletongue", npc = "12236",
            aliases = { "Lord Vyletongue" },
            timers = {
                { key = "spell_7964", spellNameID = 7964, ids = { 7964 }, noAuto = true, triggerOn = { 7964 }, cast = 1.5, kind = "warn" },
                { key = "spell_21655", spellNameID = 21655, ids = { 21655 }, noAuto = true, triggerOn = { 21655 }, cast = 1.5, kind = "warn" },
                { key = "spell_21390", spellNameID = 21390, ids = { 21390 }, noAuto = true, triggerOn = { 21390 }, cast = 1.5, kind = "warn" },
                { key = "spell_16100", spellNameID = 16100, ids = { 16100 }, noAuto = true, triggerOn = { 16100 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Tinkerer_Gizlock", name = "Tinkerer Gizlock", npc = "13601",
            aliases = { "Tinkerer Gizlock" },
            timers = {
                { key = "spell_21833", spellNameID = 21833, ids = { 21833 }, noAuto = true, triggerOn = { 21833 }, cast = 1.5, kind = "warn" },
                { key = "spell_9143", spellNameID = 9143, ids = { 9143 }, noAuto = true, triggerOn = { 9143 }, cast = 1.5, kind = "warn" },
                { key = "spell_29419", spellNameID = 29419, ids = { 29419 }, noAuto = true, triggerOn = { 29419 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Meshlok_the_Harvester", name = "Meshlok the Harvester", npc = "12237",
            aliases = { "Meshlok the Harvester" },
            timers = {
                { key = "spell_13446", spellNameID = 13446, ids = { 13446 }, noAuto = true, triggerOn = { 13446 }, cast = 1.5, kind = "warn" },
                { key = "spell_15501", spellNameID = 15501, ids = { 15501 }, noAuto = true, triggerOn = { 15501 }, cast = 1.5, kind = "warn" },
                { key = "spell_11876", spellNameID = 11876, ids = { 11876 }, noAuto = true, triggerOn = { 11876 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Veng", name = "Veng", npc = "13738",
            aliases = { "Veng" },
            timers = {
                { key = "spell_14443", spellNameID = 14443, ids = { 14443 }, noAuto = true, triggerOn = { 14443 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Razorlash", name = "Razorlash", npc = "12258",
            aliases = { "Razorlash" },
            timers = {
                { key = "spell_11427", spellNameID = 11427, ids = { 11427 }, noAuto = true, triggerOn = { 11427 }, cast = 1.5, kind = "warn" },
                { key = "spell_15976", spellNameID = 15976, ids = { 15976 }, noAuto = true, triggerOn = { 15976 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Maraudos", name = "Maraudos", npc = "13739",
            aliases = { "Maraudos" },
            timers = {
                { key = "spell_6533", spellNameID = 6533, ids = { 6533 }, noAuto = true, triggerOn = { 6533 }, cast = 1.5, kind = "warn" },
                { key = "spell_15667", spellNameID = 15667, ids = { 15667 }, noAuto = true, triggerOn = { 15667 }, cast = 1.5, kind = "warn" },
                { key = "spell_22887", spellNameID = 22887, ids = { 22887 }, noAuto = true, triggerOn = { 22887 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Celebras_the_Cursed", name = "Celebras the Cursed", npc = "12225",
            aliases = { "Celebras the Cursed" },
            tip = "Wait for Celebras to turn friendly after the fight. Speak to him to complete the sceptre.",
            timers = {
                { key = "spell_21793", spellNameID = 21793, ids = { 21793 }, noAuto = true, triggerOn = { 21793 }, cast = 1.5, kind = "warn" },
                { key = "spell_21807", spellNameID = 21807, ids = { 21807 }, noAuto = true, triggerOn = { 21807 }, cast = 1.5, kind = "warn" },
                { key = "spell_12747", spellNameID = 12747, ids = { 12747 }, noAuto = true, triggerOn = { 12747 }, cast = 1.5, kind = "warn" },
                { key = "spell_21968", spellNameID = 21968, ids = { 21968 }, noAuto = true, triggerOn = { 21968 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Landslide", name = "Landslide", npc = "12203",
            aliases = { "Landslide" },
            timers = {
                { key = "spell_21808", spellNameID = 21808, ids = { 21808 }, noAuto = true, triggerOn = { 21808 }, cast = 1.5, kind = "warn" },
                { key = "spell_18670", spellNameID = 18670, ids = { 18670 }, noAuto = true, triggerOn = { 18670 }, cast = 1.5, kind = "warn" },
                { key = "spell_5568", spellNameID = 5568, ids = { 5568 }, noAuto = true, triggerOn = { 5568 }, cast = 1.5, kind = "warn" },
                { key = "spell_21727", spellNameID = 21727, ids = { 21727 }, noAuto = true, triggerOn = { 21727 }, cast = 1.5, kind = "warn" },
                { key = "spell_11130", spellNameID = 11130, ids = { 11130 }, noAuto = true, triggerOn = { 11130 }, cast = 1.5, kind = "warn" },
                { key = "spell_21807", spellNameID = 21807, ids = { 21807 }, noAuto = true, triggerOn = { 21807 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Rotgrip", name = "Rotgrip", npc = "13596",
            aliases = { "Rotgrip" },
            timers = {
                { key = "spell_16495", spellNameID = 16495, ids = { 16495 }, noAuto = true, triggerOn = { 16495 }, cast = 1.5, kind = "warn" },
                { key = "spell_15976", spellNameID = 15976, ids = { 15976 }, noAuto = true, triggerOn = { 15976 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "maraudon_Princess_Theradras", name = "Princess Theradras", npc = "12201",
            aliases = { "Princess Theradras" },
            tip = "Back away during Dust Field. Leave enough space for Repulsive Gaze.",
            timers = {
                { key = "spell_21909", spellNameID = 21909, ids = { 21909 }, noAuto = true, triggerOn = { 21909 }, cast = 1.5, kind = "warn" },
                { key = "spell_21869", spellNameID = 21869, ids = { 21869 }, noAuto = true, triggerOn = { 21869 }, cast = 1.5, kind = "warn" },
                { key = "spell_21832", spellNameID = 21832, ids = { 21832 }, noAuto = true, triggerOn = { 21832 }, cast = 1.5, kind = "warn" },
                { key = "spell_3391", spellNameID = 3391, ids = { 3391 }, noAuto = true, triggerOn = { 3391 }, cast = 1.5, kind = "warn" },
                { key = "spell_12747", spellNameID = 12747, ids = { 12747 }, noAuto = true, triggerOn = { 12747 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "alcaz", name = "Alcaz Prison", short = "Alcaz Prison", zone = 2994, map = 2994,
    aliases = { "Alcaz Prison", "Dustwallow Marsh" },
    desc = "5 bosses in Alcaz Prison. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "alcaz_Overseer_Wrex", name = "Overseer Wrex", npc = "255391", encounterID = 3403,
            aliases = { "Overseer Wrex" },
            timers = {
                { key = "spell_16856", spellNameID = 16856, ids = { 16856 }, noAuto = true, triggerOn = { 16856 }, cast = 1.5, kind = "warn" },
                { key = "spell_9128", spellNameID = 9128, ids = { 9128 }, noAuto = true, triggerOn = { 9128 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "alcaz_The_Questioner", name = "The Questioner", npc = "256236", encounterID = 3415,
            aliases = { "The Questioner" },
            timers = {
                { key = "spell_17620", spellNameID = 17620, ids = { 17620 }, noAuto = true, triggerOn = { 17620 }, cast = 1.5, kind = "warn" },
                { key = "spell_12054", spellNameID = 12054, ids = { 12054 }, noAuto = true, triggerOn = { 12054 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "alcaz_Tidemistress_Ca_zass", name = "Tidemistress Ca'zass", npc = "255997", encounterID = 3410,
            aliases = { "Tidemistress Ca'zass" },
            tip = "Move out of Blizzard. Dispel Frost Nova on anyone caught inside.",
            timers = {
                { key = "spell_8398", spellNameID = 8398, ids = { 8398 }, noAuto = true, triggerOn = { 8398 }, cast = 1.5, kind = "warn" },
                { key = "spell_15532", spellNameID = 15532, ids = { 15532 }, noAuto = true, triggerOn = { 15532 }, cast = 1.5, kind = "warn" },
                { key = "spell_1271375", spellNameID = 1271375, ids = { 1271375 }, noAuto = true, triggerOn = { 1271375 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "alcaz_Katerina_the_Cleaner", name = "Katerina the Cleaner", npc = "257016", encounterID = 3418,
            aliases = { "Katerina the Cleaner" },
            tip = "Keep an eye on the player hit by Grievous Garrote and cleanse Deadly Poison.",
            timers = {
                { key = "spell_1271761", spellNameID = 1271761, ids = { 1271761 }, noAuto = true, triggerOn = { 1271761 }, cast = 1.5, kind = "warn" },
                { key = "spell_3583", spellNameID = 3583, ids = { 3583 }, noAuto = true, triggerOn = { 3583 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "alcaz_Blazeroar", name = "Blazeroar", npc = "255702", encounterID = 3409,
            aliases = { "Blazeroar" },
            tip = "Stay out of Flamestrike. Once Blazeroar transforms, face the breath away from the group.",
            timers = {
                { key = "spell_12466", spellNameID = 12466, ids = { 12466 }, noAuto = true, triggerOn = { 12466 }, cast = 1.5, kind = "warn" },
                { key = "spell_18399", spellNameID = 18399, ids = { 18399 }, noAuto = true, triggerOn = { 18399 }, cast = 1.5, kind = "warn" },
                { key = "spell_1275847", spellNameID = 1275847, ids = { 1275847 }, noAuto = true, triggerOn = { 1275847 }, cast = 1.5, kind = "warn" },
                { key = "spell_1271604", spellNameID = 1271604, ids = { 1271604 }, noAuto = true, triggerOn = { 1271604 }, cast = 1.5, kind = "warn" },
                { key = "spell_9573", spellNameID = 9573, ids = { 9573 }, noAuto = true, triggerOn = { 9573 }, cast = 1.5, kind = "warn" },
                { key = "spell_1271593", spellNameID = 1271593, ids = { 1271593 }, noAuto = true, triggerOn = { 1271593 }, cast = 1.5, kind = "warn" },
                { key = "spell_3391", spellNameID = 3391, ids = { 3391 }, noAuto = true, triggerOn = { 3391 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "sunken", name = "Sunken Temple", short = "Sunken Temple", zone = 109, map = 109,
    aliases = { "Sunken Temple", "Swamp of Sorrows" },
    desc = "11 bosses in Sunken Temple. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "sunken_Balcony_Minibosses", name = "Balcony Minibosses", npc = "5716",
            aliases = { "Balcony Minibosses" },
            tip = "Defeat all six trolls on the upper ring to lower the barrier to Jammal'an. Kill healing wards first.",
            timers = {
                { key = "spell_12506", spellNameID = 12506, ids = { 12506 }, noAuto = true, triggerOn = { 12506 }, cast = 1.5, kind = "warn" },
                { key = "spell_12058", spellNameID = 12058, ids = { 12058 }, noAuto = true, triggerOn = { 12058 }, cast = 1.5, kind = "warn" },
                { key = "spell_3639", spellNameID = 3639, ids = { 3639 }, noAuto = true, triggerOn = { 3639 }, cast = 1.5, kind = "warn" },
                { key = "spell_8242", spellNameID = 8242, ids = { 8242 }, noAuto = true, triggerOn = { 8242 }, cast = 1.5, kind = "warn" },
                { key = "spell_11899", spellNameID = 11899, ids = { 11899 }, noAuto = true, triggerOn = { 11899 }, cast = 1.5, kind = "warn" },
                { key = "spell_12492", spellNameID = 12492, ids = { 12492 }, noAuto = true, triggerOn = { 12492 }, cast = 1.5, kind = "warn" },
                { key = "spell_8362", spellNameID = 8362, ids = { 8362 }, noAuto = true, triggerOn = { 8362 }, cast = 1.5, kind = "warn" },
                { key = "spell_8148", spellNameID = 8148, ids = { 8148 }, noAuto = true, triggerOn = { 8148 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Atal_alarion", name = "Atal'alarion", npc = "8580",
            aliases = { "Atal'alarion" },
            timers = {
                { key = "spell_12887", spellNameID = 12887, ids = { 12887 }, noAuto = true, triggerOn = { 12887 }, cast = 1.5, kind = "warn" },
                { key = "spell_6524", spellNameID = 6524, ids = { 6524 }, noAuto = true, triggerOn = { 6524 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Spawn_of_Hakkar", name = "Spawn of Hakkar", npc = "5708",
            aliases = { "Spawn of Hakkar" },
            timers = {
                { key = "spell_12280", spellNameID = 12280, ids = { 12280 }, noAuto = true, triggerOn = { 12280 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Avatar_of_Hakkar", name = "Avatar of Hakkar", npc = "8443",
            aliases = { "Avatar of Hakkar" },
            timers = {
                { key = "spell_12888", spellNameID = 12888, ids = { 12888 }, noAuto = true, triggerOn = { 12888 }, cast = 1.5, kind = "warn" },
                { key = "spell_12889", spellNameID = 12889, ids = { 12889 }, noAuto = true, triggerOn = { 12889 }, cast = 1.5, kind = "warn" },
                { key = "spell_6607", spellNameID = 6607, ids = { 6607 }, noAuto = true, triggerOn = { 6607 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Jammal_an_the_Prophet", name = "Jammal'an the Prophet", npc = "5710",
            aliases = { "Jammal'an the Prophet" },
            tip = "Kill Ogom first. Interrupt Healing Wave and step out of Flamestrike.",
            timers = {
                { key = "spell_12480", spellNameID = 12480, ids = { 12480 }, noAuto = true, triggerOn = { 12480 }, cast = 1.5, kind = "warn" },
                { key = "spell_8376", spellNameID = 8376, ids = { 8376 }, noAuto = true, triggerOn = { 8376 }, cast = 1.5, kind = "warn" },
                { key = "spell_12468", spellNameID = 12468, ids = { 12468 }, noAuto = true, triggerOn = { 12468 }, cast = 1.5, kind = "warn" },
                { key = "spell_12492", spellNameID = 12492, ids = { 12492 }, noAuto = true, triggerOn = { 12492 }, cast = 1.5, kind = "warn" },
                { key = "spell_11639", spellNameID = 11639, ids = { 11639 }, noAuto = true, triggerOn = { 11639 }, cast = 1.5, kind = "warn" },
                { key = "spell_12471", spellNameID = 12471, ids = { 12471 }, noAuto = true, triggerOn = { 12471 }, cast = 1.5, kind = "warn" },
                { key = "spell_12479", spellNameID = 12479, ids = { 12479 }, noAuto = true, triggerOn = { 12479 }, cast = 1.5, kind = "warn" },
                { key = "spell_12493", spellNameID = 12493, ids = { 12493 }, noAuto = true, triggerOn = { 12493 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Ogom_the_Wretched", name = "Ogom the Wretched", npc = "5711",
            aliases = { "Ogom the Wretched" },
            timers = {
                { key = "spell_12471", spellNameID = 12471, ids = { 12471 }, noAuto = true, triggerOn = { 12471 }, cast = 1.5, kind = "warn" },
                { key = "spell_11639", spellNameID = 11639, ids = { 11639 }, noAuto = true, triggerOn = { 11639 }, cast = 1.5, kind = "warn" },
                { key = "spell_12493", spellNameID = 12493, ids = { 12493 }, noAuto = true, triggerOn = { 12493 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Dreamscythe", name = "Dreamscythe", npc = "5721",
            aliases = { "Dreamscythe" },
            timers = {
                { key = "spell_12884", spellNameID = 12884, ids = { 12884 }, noAuto = true, triggerOn = { 12884 }, cast = 1.5, kind = "warn" },
                { key = "spell_12882", spellNameID = 12882, ids = { 12882 }, noAuto = true, triggerOn = { 12882 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Weaver", name = "Weaver", npc = "5720",
            aliases = { "Weaver" },
            timers = {
                { key = "spell_12884", spellNameID = 12884, ids = { 12884 }, noAuto = true, triggerOn = { 12884 }, cast = 1.5, kind = "warn" },
                { key = "spell_12882", spellNameID = 12882, ids = { 12882 }, noAuto = true, triggerOn = { 12882 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Hazzas", name = "Hazzas", npc = "5722",
            aliases = { "Hazzas" },
            timers = {
                { key = "spell_12884", spellNameID = 12884, ids = { 12884 }, noAuto = true, triggerOn = { 12884 }, cast = 1.5, kind = "warn" },
                { key = "spell_12882", spellNameID = 12882, ids = { 12882 }, noAuto = true, triggerOn = { 12882 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Morphaz", name = "Morphaz", npc = "5719",
            aliases = { "Morphaz" },
            timers = {
                { key = "spell_12884", spellNameID = 12884, ids = { 12884 }, noAuto = true, triggerOn = { 12884 }, first = 4.7, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_12882", spellNameID = 12882, ids = { 12882 }, noAuto = true, triggerOn = { 12882 }, first = 10.8, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "sunken_Shade_of_Eranikus", name = "Shade of Eranikus", npc = "5709",
            aliases = { "Shade of Eranikus" },
            tip = "Keep the group away from the head and tail. Be ready to cover the tank during Deep Slumber.",
            timers = {
                { key = "spell_12890", spellNameID = 12890, ids = { 12890 }, noAuto = true, triggerOn = { 12890 }, cast = 1.5, kind = "warn" },
                { key = "spell_11876", spellNameID = 11876, ids = { 11876 }, noAuto = true, triggerOn = { 11876 }, cast = 1.5, kind = "warn" },
                { key = "spell_12891", spellNameID = 12891, ids = { 12891 }, noAuto = true, triggerOn = { 12891 }, cast = 1.5, kind = "warn" },
                { key = "spell_3391", spellNameID = 3391, ids = { 3391 }, noAuto = true, triggerOn = { 3391 }, cast = 1.5, kind = "warn" },
                { key = "spell_12533", spellNameID = 12533, ids = { 12533 }, noAuto = true, triggerOn = { 12533 }, cast = 1.5, kind = "warn" },
                { key = "spell_24375", spellNameID = 24375, ids = { 24375 }, noAuto = true, triggerOn = { 24375 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "brd", name = "Blackrock Depths", short = "Blackrock Depths", zone = 230, map = 230,
    aliases = { "Blackrock Depths", "Blackrock Mountain" },
    desc = "26 bosses in Blackrock Depths. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "brd_Lord_Roccor", name = "Lord Roccor", npc = "9025",
            aliases = { "Lord Roccor" },
            timers = {
                { key = "spell_6524", spellNameID = 6524, ids = { 6524 }, noAuto = true, triggerOn = { 6524 }, cast = 1.5, kind = "warn" },
                { key = "spell_13728", spellNameID = 13728, ids = { 13728 }, noAuto = true, triggerOn = { 13728 }, cast = 1.5, kind = "warn" },
                { key = "spell_13729", spellNameID = 13729, ids = { 13729 }, noAuto = true, triggerOn = { 13729 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_High_Interrogator_Gerstahn", name = "High Interrogator Gerstahn", npc = "9018",
            aliases = { "High Interrogator Gerstahn" },
            timers = {
                { key = "spell_13704", spellNameID = 13704, ids = { 13704 }, noAuto = true, triggerOn = { 13704 }, cast = 1.5, kind = "warn" },
                { key = "spell_14032", spellNameID = 14032, ids = { 14032 }, noAuto = true, triggerOn = { 14032 }, cast = 1.5, kind = "warn" },
                { key = "spell_14033", spellNameID = 14033, ids = { 14033 }, noAuto = true, triggerOn = { 14033 }, cast = 1.5, kind = "warn" },
                { key = "spell_12040", spellNameID = 12040, ids = { 12040 }, noAuto = true, triggerOn = { 12040 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Houndmaster_Grebmar", name = "Houndmaster Grebmar", npc = "9319",
            aliases = { "Houndmaster Grebmar" },
            timers = {
                { key = "spell_21049", spellNameID = 21049, ids = { 21049 }, noAuto = true, triggerOn = { 21049 }, cast = 1.5, kind = "warn" },
                { key = "spell_15615", spellNameID = 15615, ids = { 15615 }, noAuto = true, triggerOn = { 15615 }, cast = 1.5, kind = "warn" },
                { key = "spell_13730", spellNameID = 13730, ids = { 13730 }, noAuto = true, triggerOn = { 13730 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Gorosh_the_Dervish", name = "Gorosh the Dervish", npc = "9027",
            aliases = { "Gorosh the Dervish" },
            tip = "Back away during Whirlwind. Use a defensive if Bloodlust overlaps Mortal Strike.",
            timers = {
                { key = "spell_13736", spellNameID = 13736, ids = { 13736 }, noAuto = true, triggerOn = { 13736 }, cast = 1.5, kind = "warn" },
                { key = "spell_21049", spellNameID = 21049, ids = { 21049 }, noAuto = true, triggerOn = { 21049 }, cast = 1.5, kind = "warn" },
                { key = "spell_16856", spellNameID = 16856, ids = { 16856 }, noAuto = true, triggerOn = { 16856 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Grizzle", name = "Grizzle", npc = "9028",
            aliases = { "Grizzle" },
            timers = {
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
                { key = "spell_6524", spellNameID = 6524, ids = { 6524 }, noAuto = true, triggerOn = { 6524 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Eviscerator", name = "Eviscerator", npc = "9029",
            aliases = { "Eviscerator" },
            timers = {
                { key = "spell_7121", spellNameID = 7121, ids = { 7121 }, noAuto = true, triggerOn = { 7121 }, cast = 1.5, kind = "warn" },
                { key = "spell_14331", spellNameID = 14331, ids = { 14331 }, noAuto = true, triggerOn = { 14331 }, cast = 1.5, kind = "warn" },
                { key = "spell_15245", spellNameID = 15245, ids = { 15245 }, noAuto = true, triggerOn = { 15245 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Ok_thor_the_Breaker", name = "Ok'thor the Breaker", npc = "9030",
            aliases = { "Ok'thor the Breaker" },
            tip = "Interrupt Arcane Bolt. Dispel Polymorph on the healer first.",
            timers = {
                { key = "spell_15254", spellNameID = 15254, ids = { 15254 }, noAuto = true, triggerOn = { 15254 }, cast = 1.5, kind = "warn" },
                { key = "spell_15453", spellNameID = 15453, ids = { 15453 }, noAuto = true, triggerOn = { 15453 }, cast = 1.5, kind = "warn" },
                { key = "spell_13747", spellNameID = 13747, ids = { 13747 }, noAuto = true, triggerOn = { 13747 }, cast = 1.5, kind = "warn" },
                { key = "spell_13323", spellNameID = 13323, ids = { 13323 }, noAuto = true, triggerOn = { 13323 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Anub_shiah", name = "Anub'shiah", npc = "9031",
            aliases = { "Anub'shiah" },
            timers = {
                { key = "spell_15472", spellNameID = 15472, ids = { 15472 }, noAuto = true, triggerOn = { 15472 }, cast = 1.5, kind = "warn" },
                { key = "spell_15470", spellNameID = 15470, ids = { 15470 }, noAuto = true, triggerOn = { 15470 }, cast = 1.5, kind = "warn" },
                { key = "spell_15471", spellNameID = 15471, ids = { 15471 }, noAuto = true, triggerOn = { 15471 }, cast = 1.5, kind = "warn" },
                { key = "spell_13787", spellNameID = 13787, ids = { 13787 }, noAuto = true, triggerOn = { 13787 }, cast = 1.5, kind = "warn" },
                { key = "spell_8994", spellNameID = 8994, ids = { 8994 }, noAuto = true, triggerOn = { 8994 }, cast = 1.5, kind = "warn" },
                { key = "spell_12493", spellNameID = 12493, ids = { 12493 }, noAuto = true, triggerOn = { 12493 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Hedrum_the_Creeper", name = "Hedrum the Creeper", npc = "9032",
            aliases = { "Hedrum the Creeper" },
            timers = {
                { key = "spell_15475", spellNameID = 15475, ids = { 15475 }, noAuto = true, triggerOn = { 15475 }, cast = 1.5, kind = "warn" },
                { key = "spell_15474", spellNameID = 15474, ids = { 15474 }, noAuto = true, triggerOn = { 15474 }, cast = 1.5, kind = "warn" },
                { key = "spell_3609", spellNameID = 3609, ids = { 3609 }, noAuto = true, triggerOn = { 3609 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Pyromancer_Loregrain", name = "Pyromancer Loregrain", npc = "9024",
            aliases = { "Pyromancer Loregrain" },
            timers = {
                { key = "spell_15038", spellNameID = 15038, ids = { 15038 }, noAuto = true, triggerOn = { 15038 }, cast = 1.5, kind = "warn" },
                { key = "spell_15095", spellNameID = 15095, ids = { 15095 }, noAuto = true, triggerOn = { 15095 }, cast = 1.5, kind = "warn" },
                { key = "spell_15616", spellNameID = 15616, ids = { 15616 }, noAuto = true, triggerOn = { 15616 }, cast = 1.5, kind = "warn" },
                { key = "spell_15041", spellNameID = 15041, ids = { 15041 }, noAuto = true, triggerOn = { 15041 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Warder_Stilgiss", name = "Warder Stilgiss", npc = "9041",
            aliases = { "Warder Stilgiss" },
            tip = "Kill Verek first. Dispel Frost Nova on players who need to move.",
            timers = {
                { key = "spell_12674", spellNameID = 12674, ids = { 12674 }, noAuto = true, triggerOn = { 12674 }, cast = 1.5, kind = "warn" },
                { key = "spell_12675", spellNameID = 12675, ids = { 12675 }, noAuto = true, triggerOn = { 12675 }, cast = 1.5, kind = "warn" },
                { key = "spell_15044", spellNameID = 15044, ids = { 15044 }, noAuto = true, triggerOn = { 15044 }, cast = 1.5, kind = "warn" },
                { key = "spell_12544", spellNameID = 12544, ids = { 12544 }, noAuto = true, triggerOn = { 12544 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Verek", name = "Verek", npc = "9042",
            aliases = { "Verek" },
            timers = {
                { key = "spell_15042", spellNameID = 15042, ids = { 15042 }, noAuto = true, triggerOn = { 15042 }, cast = 1.5, kind = "warn" },
                { key = "spell_3391", spellNameID = 3391, ids = { 3391 }, noAuto = true, triggerOn = { 3391 }, cast = 1.5, kind = "warn" },
                { key = "spell_8599", spellNameID = 8599, ids = { 8599 }, noAuto = true, triggerOn = { 8599 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Watchman_Doomgrip", name = "Watchman Doomgrip", npc = "9476",
            aliases = { "Watchman Doomgrip" },
            timers = {
                { key = "spell_11971", spellNameID = 11971, ids = { 11971 }, noAuto = true, triggerOn = { 11971 }, cast = 1.5, kind = "warn" },
                { key = "spell_15504", spellNameID = 15504, ids = { 15504 }, noAuto = true, triggerOn = { 15504 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Fineous_Darkvire", name = "Fineous Darkvire", npc = "9056",
            aliases = { "Fineous Darkvire" },
            timers = {
                { key = "spell_15493", spellNameID = 15493, ids = { 15493 }, noAuto = true, triggerOn = { 15493 }, cast = 1.5, kind = "warn" },
                { key = "spell_13953", spellNameID = 13953, ids = { 13953 }, noAuto = true, triggerOn = { 13953 }, cast = 1.5, kind = "warn" },
                { key = "spell_15346", spellNameID = 15346, ids = { 15346 }, noAuto = true, triggerOn = { 15346 }, cast = 1.5, kind = "warn" },
                { key = "spell_11978", spellNameID = 11978, ids = { 11978 }, noAuto = true, triggerOn = { 11978 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Lord_Incendius", name = "Lord Incendius", npc = "9017",
            aliases = { "Lord Incendius" },
            tip = "Keep your back to a wall. Mighty Blow can throw you off the platform.",
            timers = {
                { key = "spell_13899", spellNameID = 13899, ids = { 13899 }, noAuto = true, triggerOn = { 13899 }, cast = 1.5, kind = "warn" },
                { key = "spell_13900", spellNameID = 13900, ids = { 13900 }, noAuto = true, triggerOn = { 13900 }, cast = 1.5, kind = "warn" },
                { key = "spell_14099", spellNameID = 14099, ids = { 14099 }, noAuto = true, triggerOn = { 14099 }, cast = 1.5, kind = "warn" },
                { key = "spell_26977", spellNameID = 26977, ids = { 26977 }, noAuto = true, triggerOn = { 26977 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Bael_Gar", name = "Bael'Gar", npc = "9016",
            aliases = { "Bael'Gar" },
            timers = {
                { key = "spell_13895", spellNameID = 13895, ids = { 13895 }, noAuto = true, triggerOn = { 13895 }, cast = 1.5, kind = "warn" },
                { key = "spell_23379", spellNameID = 23379, ids = { 23379 }, noAuto = true, triggerOn = { 23379 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_General_Angerforge", name = "General Angerforge", npc = "9033",
            aliases = { "General Angerforge" },
            tip = "Pick up the reinforcements as Angerforge weakens. Stop the medics from healing him.",
            timers = {
                { key = "spell_15572", spellNameID = 15572, ids = { 15572 }, noAuto = true, triggerOn = { 15572 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Golem_Lord_Argelmach", name = "Golem Lord Argelmach", npc = "8983",
            aliases = { "Golem Lord Argelmach" },
            tip = "Clear the workshops before pulling. Deal with the two golems first.",
            timers = {
                { key = "spell_15305", spellNameID = 15305, ids = { 15305 }, noAuto = true, triggerOn = { 15305 }, cast = 1.5, kind = "warn" },
                { key = "spell_15507", spellNameID = 15507, ids = { 15507 }, noAuto = true, triggerOn = { 15507 }, cast = 1.5, kind = "warn" },
                { key = "spell_15605", spellNameID = 15605, ids = { 15605 }, noAuto = true, triggerOn = { 15605 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Guzzler", name = "Guzzler", npc = "9537",
            aliases = { "Guzzler" },
            timers = {
                { key = "spell_9573", spellNameID = 9573, ids = { 9573 }, noAuto = true, triggerOn = { 9573 }, cast = 1.5, kind = "warn" },
                { key = "spell_14872", spellNameID = 14872, ids = { 14872 }, noAuto = true, triggerOn = { 14872 }, cast = 1.5, kind = "warn" },
                { key = "spell_12540", spellNameID = 12540, ids = { 12540 }, noAuto = true, triggerOn = { 12540 }, cast = 1.5, kind = "warn" },
                { key = "spell_9080", spellNameID = 9080, ids = { 9080 }, noAuto = true, triggerOn = { 9080 }, cast = 1.5, kind = "warn" },
                { key = "spell_8994", spellNameID = 8994, ids = { 8994 }, noAuto = true, triggerOn = { 8994 }, cast = 1.5, kind = "warn" },
                { key = "spell_12739", spellNameID = 12739, ids = { 12739 }, noAuto = true, triggerOn = { 12739 }, cast = 1.5, kind = "warn" },
                { key = "spell_12742", spellNameID = 12742, ids = { 12742 }, noAuto = true, triggerOn = { 12742 }, cast = 1.5, kind = "warn" },
                { key = "spell_13338", spellNameID = 13338, ids = { 13338 }, noAuto = true, triggerOn = { 13338 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Phalanx", name = "Phalanx", npc = "9502",
            aliases = { "Phalanx" },
            timers = {
                { key = "spell_15588", spellNameID = 15588, ids = { 15588 }, noAuto = true, triggerOn = { 15588 }, cast = 1.5, kind = "warn" },
                { key = "spell_15285", spellNameID = 15285, ids = { 15285 }, noAuto = true, triggerOn = { 15285 }, cast = 1.5, kind = "warn" },
                { key = "spell_14099", spellNameID = 14099, ids = { 14099 }, noAuto = true, triggerOn = { 14099 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Ambassador_Flamelash", name = "Ambassador Flamelash", npc = "9156",
            aliases = { "Ambassador Flamelash" },
            tip = "Kill the Burning Spirits before they reach Flamelash.",
            timers = {
                { key = "spell_14744", spellNameID = 14744, ids = { 14744 }, noAuto = true, triggerOn = { 14744 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Panzor_the_Invincible", name = "Panzor the Invincible", npc = "8923",
            aliases = { "Panzor the Invincible" },
            timers = {
                { key = "spell_9941", spellNameID = 9941, ids = { 9941 }, noAuto = true, triggerOn = { 9941 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Chest_of_The_Seven", name = "Chest of The Seven", npc = "9034",
            aliases = { "Chest of The Seven" },
            tip = "Each dwarf joins in turn. Interrupt Prayer of Healing and loot the chest once all seven are down.",
            timers = {
                { key = "spell_15245", spellNameID = 15245, ids = { 15245 }, noAuto = true, triggerOn = { 15245 }, cast = 1.5, kind = "warn" },
                { key = "spell_15585", spellNameID = 15585, ids = { 15585 }, noAuto = true, triggerOn = { 15585 }, cast = 1.5, kind = "warn" },
                { key = "spell_15244", spellNameID = 15244, ids = { 15244 }, noAuto = true, triggerOn = { 15244 }, cast = 1.5, kind = "warn" },
                { key = "spell_13737", spellNameID = 13737, ids = { 13737 }, noAuto = true, triggerOn = { 13737 }, cast = 1.5, kind = "warn" },
                { key = "spell_15062", spellNameID = 15062, ids = { 15062 }, noAuto = true, triggerOn = { 15062 }, cast = 1.5, kind = "warn" },
                { key = "spell_12540", spellNameID = 12540, ids = { 12540 }, noAuto = true, triggerOn = { 12540 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Magmus", name = "Magmus", npc = "9938",
            aliases = { "Magmus" },
            timers = {
                { key = "spell_15593", spellNameID = 15593, ids = { 15593 }, noAuto = true, triggerOn = { 15593 }, cast = 1.5, kind = "warn" },
                { key = "spell_15668", spellNameID = 15668, ids = { 15668 }, noAuto = true, triggerOn = { 15668 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Princess_Moira_Bronzebeard", name = "Princess Moira Bronzebeard", npc = "8929",
            aliases = { "Princess Moira Bronzebeard" },
            tip = "Interrupt Heal. If you need to rescue Moira, keep her alive while you kill the emperor.",
            timers = {
                { key = "spell_15586", spellNameID = 15586, ids = { 15586 }, noAuto = true, triggerOn = { 15586 }, cast = 1.5, kind = "warn" },
                { key = "spell_8362", spellNameID = 8362, ids = { 8362 }, noAuto = true, triggerOn = { 8362 }, cast = 1.5, kind = "warn" },
                { key = "spell_15537", spellNameID = 15537, ids = { 15537 }, noAuto = true, triggerOn = { 15537 }, cast = 1.5, kind = "warn" },
                { key = "spell_15587", spellNameID = 15587, ids = { 15587 }, noAuto = true, triggerOn = { 15587 }, cast = 1.5, kind = "warn" },
                { key = "spell_15654", spellNameID = 15654, ids = { 15654 }, noAuto = true, triggerOn = { 15654 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "brd_Emperor_Dagran_Thaurissan", name = "Emperor Dagran Thaurissan", npc = "9019",
            aliases = { "Emperor Dagran Thaurissan" },
            tip = "Keep Moira under control and watch the tank during Avatar of Flame.",
            timers = {
                { key = "spell_17492", spellNameID = 17492, ids = { 17492 }, noAuto = true, triggerOn = { 17492 }, cast = 1.5, kind = "warn" },
                { key = "spell_15636", spellNameID = 15636, ids = { 15636 }, noAuto = true, triggerOn = { 15636 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "dm_east", name = "East", short = "East", zone = 429, map = 429,
    aliases = { "East", "Dire Maul" },
    desc = "5 bosses in East. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "dm_east_Pusillin", name = "Pusillin", npc = "14354",
            aliases = { "Pusillin" },
            tip = "Follow Pusillin through the courtyard. Wait for the group before the final conversation.",
            timers = {
                { key = "spell_22735", spellNameID = 22735, ids = { 22735 }, noAuto = true, triggerOn = { 22735 }, cast = 1.5, kind = "warn" },
                { key = "spell_15228", spellNameID = 15228, ids = { 15228 }, noAuto = true, triggerOn = { 15228 }, cast = 1.5, kind = "warn" },
                { key = "spell_22424", spellNameID = 22424, ids = { 22424 }, noAuto = true, triggerOn = { 22424 }, cast = 1.5, kind = "warn" },
                { key = "spell_14145", spellNameID = 14145, ids = { 14145 }, noAuto = true, triggerOn = { 14145 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_east_Hydrospawn", name = "Hydrospawn", npc = "13280",
            aliases = { "Hydrospawn" },
            timers = {
                { key = "spell_22420", spellNameID = 22420, ids = { 22420 }, noAuto = true, triggerOn = { 22420 }, cast = 1.5, kind = "warn" },
                { key = "spell_22419", first = 6.9, spellNameID = 22419, ids = { 22419 }, triggerOn = { 22419 }, cast = 1.5, kind = "warn", cd = 6.1, pw = 2 },
            },
        },
        {
            key = "dm_east_Zevrim_Thornhoof", name = "Zevrim Thornhoof", npc = "11490",
            aliases = { "Zevrim Thornhoof" },
            tip = "Keep the healer in range of the altar. Speak to Old Ironbark after the fight to open the door.",
            timers = {
                { key = "spell_22478", spellNameID = 22478, ids = { 22478 }, noAuto = true, triggerOn = { 22478 }, cast = 1.5, kind = "warn" },
                { key = "spell_17228", first = 8.3, spellNameID = 17228, ids = { 17228 }, triggerOn = { 17228 }, cast = 1.5, kind = "warn", cd = 17.0, pw = 2 },
                { key = "spell_22651", first = 7.1, spellNameID = 22651, ids = { 22651 }, triggerOn = { 22651 }, cast = 1.5, kind = "warn", cd = 17.0, pw = 2 },
            },
        },
        {
            key = "dm_east_Lethtendris", name = "Lethtendris", npc = "14327",
            aliases = { "Lethtendris" },
            tip = "Kill Pimgib first. Remove Curse of Tongues from casters.",
            timers = {
                { key = "spell_22709", spellNameID = 22709, ids = { 22709 }, noAuto = true, triggerOn = { 22709 }, cast = 1.5, kind = "warn" },
                { key = "spell_17228", spellNameID = 17228, ids = { 17228 }, noAuto = true, triggerOn = { 17228 }, cast = 1.5, kind = "warn" },
                { key = "spell_13338", spellNameID = 13338, ids = { 13338 }, noAuto = true, triggerOn = { 13338 }, cast = 1.5, kind = "warn" },
                { key = "spell_16247", spellNameID = 16247, ids = { 16247 }, noAuto = true, triggerOn = { 16247 }, cast = 1.5, kind = "warn" },
                { key = "spell_12742", spellNameID = 12742, ids = { 12742 }, noAuto = true, triggerOn = { 12742 }, cast = 1.5, kind = "warn" },
                { key = "spell_22710", spellNameID = 22710, ids = { 22710 }, noAuto = true, triggerOn = { 22710 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_east_Alzzin_the_Wildshaper", name = "Alzzin the Wildshaper", npc = "11492",
            aliases = { "Alzzin the Wildshaper" },
            timers = {
                { key = "spell_22662", first = 0.9, spellNameID = 22662, ids = { 22662 }, triggerOn = { 22662 }, cast = 1.5, kind = "warn", cd = 7.3, pw = 2 },
                { key = "spell_22689", spellNameID = 22689, ids = { 22689 }, noAuto = true, triggerOn = { 22689 }, cast = 1.5, kind = "warn", cd = 7.3, pw = 2 },
                { key = "spell_7948", spellNameID = 7948, ids = { 7948 }, noAuto = true, triggerOn = { 7948 }, cast = 1.5, kind = "warn" },
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
                { key = "spell_22415", spellNameID = 22415, ids = { 22415 }, noAuto = true, triggerOn = { 22415 }, cast = 1.5, kind = "warn", cd = 6.1, pw = 2 },
                { key = "spell_22661", spellNameID = 22661, ids = { 22661 }, noAuto = true, triggerOn = { 22661 }, cast = 1.5, kind = "warn" },
                { key = "spell_22688", spellNameID = 22688, ids = { 22688 }, noAuto = true, triggerOn = { 22688 }, cast = 1.5, kind = "warn", cd = 6.8, pw = 2 },
            },
        },
    },
})
addPack({
    key = "lbrs", name = "Lower Spire", short = "Lower Spire", zone = 229, map = 229,
    aliases = { "Lower Spire", "Blackrock Spire" },
    desc = "14 bosses in Lower Spire. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "lbrs_Burning_Felguard", name = "Burning Felguard", npc = "10263",
            aliases = { "Burning Felguard" },
            timers = {
                { key = "spell_16046", spellNameID = 16046, ids = { 16046 }, noAuto = true, triggerOn = { 16046 }, cast = 1.5, kind = "warn" },
                { key = "spell_15580", spellNameID = 15580, ids = { 15580 }, noAuto = true, triggerOn = { 15580 }, cast = 1.5, kind = "warn" },
                { key = "spell_15548", spellNameID = 15548, ids = { 15548 }, noAuto = true, triggerOn = { 15548 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Highlord_Omokk", name = "Highlord Omokk", npc = "9196",
            aliases = { "Highlord Omokk" },
            tip = "Keep your back to a wall. Save a defensive for the enrage.",
            timers = {
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Spirestone_Lord_Magus", name = "Spirestone Lord Magus", npc = "9217",
            aliases = { "Spirestone Lord Magus" },
            timers = {
                { key = "spell_13901", spellNameID = 13901, ids = { 13901 }, noAuto = true, triggerOn = { 13901 }, cast = 1.5, kind = "warn" },
                { key = "spell_13323", spellNameID = 13323, ids = { 13323 }, noAuto = true, triggerOn = { 13323 }, cast = 1.5, kind = "warn" },
                { key = "spell_16170", spellNameID = 16170, ids = { 16170 }, noAuto = true, triggerOn = { 16170 }, cast = 1.5, kind = "warn" },
                { key = "spell_8365", spellNameID = 8365, ids = { 8365 }, noAuto = true, triggerOn = { 8365 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Shadow_Hunter_Vosh_gajin", name = "Shadow Hunter Vosh'gajin", npc = "9236",
            aliases = { "Shadow Hunter Vosh'gajin" },
            timers = {
                { key = "spell_16098", spellNameID = 16098, ids = { 16098 }, noAuto = true, triggerOn = { 16098 }, cast = 1.5, kind = "warn" },
                { key = "spell_16097", spellNameID = 16097, ids = { 16097 }, noAuto = true, triggerOn = { 16097 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_War_Master_Voone", name = "War Master Voone", npc = "9237",
            aliases = { "War Master Voone" },
            timers = {
                { key = "spell_15708", spellNameID = 15708, ids = { 15708 }, noAuto = true, triggerOn = { 15708 }, cast = 1.5, kind = "warn" },
                { key = "spell_16075", spellNameID = 16075, ids = { 16075 }, noAuto = true, triggerOn = { 16075 }, cast = 1.5, kind = "warn" },
                { key = "spell_10966", spellNameID = 10966, ids = { 10966 }, noAuto = true, triggerOn = { 10966 }, cast = 1.5, kind = "warn" },
                { key = "spell_15618", spellNameID = 15618, ids = { 15618 }, noAuto = true, triggerOn = { 15618 }, cast = 1.5, kind = "warn" },
                { key = "spell_15615", spellNameID = 15615, ids = { 15615 }, noAuto = true, triggerOn = { 15615 }, cast = 1.5, kind = "warn" },
                { key = "spell_15754", spellNameID = 15754, ids = { 15754 }, noAuto = true, triggerOn = { 15754 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Bannok_Grimaxe", name = "Bannok Grimaxe", npc = "9596",
            aliases = { "Bannok Grimaxe" },
            timers = {
                { key = "spell_15128", spellNameID = 15128, ids = { 15128 }, noAuto = true, triggerOn = { 15128 }, cast = 1.5, kind = "warn" },
                { key = "spell_13737", spellNameID = 13737, ids = { 13737 }, noAuto = true, triggerOn = { 13737 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Mother_Smolderweb", name = "Mother Smolderweb", npc = "10596",
            aliases = { "Mother Smolderweb" },
            tip = "Leave Mother's Milk on if you need it for the quest. Clear the spiderlings before moving on.",
            timers = {
                { key = "spell_16103", spellNameID = 16103, ids = { 16103 }, noAuto = true, triggerOn = { 16103 }, cast = 1.5, kind = "warn" },
                { key = "spell_16104", spellNameID = 16104, ids = { 16104 }, noAuto = true, triggerOn = { 16104 }, cast = 1.5, kind = "warn" },
                { key = "spell_16468", spellNameID = 16468, ids = { 16468 }, noAuto = true, triggerOn = { 16468 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Crystal_Fang", name = "Crystal Fang", npc = "10376",
            aliases = { "Crystal Fang" },
            timers = {
                { key = "spell_16416", spellNameID = 16416, ids = { 16416 }, noAuto = true, triggerOn = { 16416 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Urok_Doomhowl", name = "Urok Doomhowl", npc = "10584",
            aliases = { "Urok Doomhowl" },
            timers = {
                { key = "spell_16508", spellNameID = 16508, ids = { 16508 }, noAuto = true, triggerOn = { 16508 }, cast = 1.5, kind = "warn" },
                { key = "spell_16509", spellNameID = 16509, ids = { 16509 }, noAuto = true, triggerOn = { 16509 }, cast = 1.5, kind = "warn" },
                { key = "spell_15580", spellNameID = 15580, ids = { 15580 }, noAuto = true, triggerOn = { 15580 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Quartermaster_Zigris", name = "Quartermaster Zigris", npc = "9736",
            aliases = { "Quartermaster Zigris" },
            timers = {
                { key = "spell_15609", spellNameID = 15609, ids = { 15609 }, noAuto = true, triggerOn = { 15609 }, cast = 1.5, kind = "warn" },
                { key = "spell_16497", spellNameID = 16497, ids = { 16497 }, noAuto = true, triggerOn = { 16497 }, cast = 1.5, kind = "warn" },
                { key = "spell_15504", spellNameID = 15504, ids = { 15504 }, noAuto = true, triggerOn = { 15504 }, cast = 1.5, kind = "warn" },
                { key = "spell_16496", spellNameID = 16496, ids = { 16496 }, noAuto = true, triggerOn = { 16496 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Halycon", name = "Halycon", npc = "10220",
            aliases = { "Halycon" },
            tip = "Gizrul arrives after Halycon dies. Save enough mana for both fights.",
            timers = {
                { key = "spell_13738", spellNameID = 13738, ids = { 13738 }, noAuto = true, triggerOn = { 13738 }, cast = 1.5, kind = "warn" },
                { key = "spell_3391", spellNameID = 3391, ids = { 3391 }, noAuto = true, triggerOn = { 3391 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Gizrul_the_Slavener", name = "Gizrul the Slavener", npc = "10268",
            aliases = { "Gizrul the Slavener" },
            timers = {
                { key = "spell_16128", spellNameID = 16128, ids = { 16128 }, noAuto = true, triggerOn = { 16128 }, cast = 1.5, kind = "warn" },
                { key = "spell_16495", spellNameID = 16495, ids = { 16495 }, noAuto = true, triggerOn = { 16495 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Ghok_Bashguud", name = "Ghok Bashguud", npc = "9718",
            aliases = { "Ghok Bashguud" },
            timers = {
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
                { key = "spell_11972", spellNameID = 11972, ids = { 11972 }, noAuto = true, triggerOn = { 11972 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "lbrs_Overlord_Wyrmthalak", name = "Overlord Wyrmthalak", npc = "9568",
            aliases = { "Overlord Wyrmthalak" },
            tip = "Face Wyrmthalak away from the group and pick up reinforcements before they reach the healer.",
            timers = {
                { key = "spell_12887", spellNameID = 12887, ids = { 12887 }, noAuto = true, triggerOn = { 12887 }, cast = 1.5, kind = "warn" },
                { key = "spell_15663", spellNameID = 15663, ids = { 15663 }, noAuto = true, triggerOn = { 15663 }, cast = 1.5, kind = "warn" },
                { key = "spell_16244", spellNameID = 16244, ids = { 16244 }, noAuto = true, triggerOn = { 16244 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "dm_north", name = "North", short = "North", zone = 429, map = 429,
    aliases = { "North", "Dire Maul" },
    desc = "7 bosses in North. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "dm_north_Guard_Mol_dar", name = "Guard Mol'dar", npc = "14326",
            aliases = { "Guard Mol'dar" },
            timers = {
                { key = "spell_15749", spellNameID = 15749, ids = { 15749 }, noAuto = true, triggerOn = { 15749 }, cast = 1.5, kind = "warn", cd = 15.8, pw = 2 },
                { key = "spell_11972", spellNameID = 11972, ids = { 11972 }, noAuto = true, triggerOn = { 11972 }, cast = 1.5, kind = "warn", cd = 12.1, pw = 2 },
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
                { key = "spell_14516", first = 11.6, spellNameID = 14516, ids = { 14516 }, triggerOn = { 14516 }, cast = 1.5, kind = "warn", cd = 11.8, pw = 2 },
            },
        },
        {
            key = "dm_north_Stomper_Kreeg", name = "Stomper Kreeg", npc = "14322",
            aliases = { "Stomper Kreeg" },
            timers = {
                { key = "spell_22833", spellNameID = 22833, ids = { 22833 }, noAuto = true, triggerOn = { 22833 }, cast = 1.5, kind = "warn" },
                { key = "spell_15577", spellNameID = 15577, ids = { 15577 }, noAuto = true, triggerOn = { 15577 }, cast = 1.5, kind = "warn" },
                { key = "spell_16740", first = 10.7, spellNameID = 16740, ids = { 16740 }, triggerOn = { 16740 }, cast = 1.5, kind = "warn", cd = 17.0, pw = 2 },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
                { key = "spell_22835", spellNameID = 22835, ids = { 22835 }, noAuto = true, triggerOn = { 22835 }, cast = 1.5, kind = "warn" },
                { key = "spell_15578", first = 12.2, spellNameID = 15578, ids = { 15578 }, triggerOn = { 15578 }, cast = 1.5, kind = "warn", cd = 13.4, pw = 2 },
            },
        },
        {
            key = "dm_north_Guard_Fengus", name = "Guard Fengus", npc = "14321",
            aliases = { "Guard Fengus" },
            timers = {
                { key = "spell_15749", spellNameID = 15749, ids = { 15749 }, noAuto = true, triggerOn = { 15749 }, cast = 1.5, kind = "warn" },
                { key = "spell_11972", spellNameID = 11972, ids = { 11972 }, noAuto = true, triggerOn = { 11972 }, cast = 1.5, kind = "warn" },
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_north_Guard_Slip_kik", name = "Guard Slip'kik", npc = "14323",
            aliases = { "Guard Slip'kik" },
            tip = "For a tribute run, repair the broken trap and lure Slip'kik onto it.",
            timers = {
                { key = "spell_15749", spellNameID = 15749, ids = { 15749 }, noAuto = true, triggerOn = { 15749 }, cast = 1.5, kind = "warn" },
                { key = "spell_11972", spellNameID = 11972, ids = { 11972 }, noAuto = true, triggerOn = { 11972 }, cast = 1.5, kind = "warn" },
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_north_Captain_Kromcrush", name = "Captain Kromcrush", npc = "14325",
            aliases = { "Captain Kromcrush" },
            timers = {
                { key = "spell_22859", spellNameID = 22859, ids = { 22859 }, noAuto = true, triggerOn = { 22859 }, cast = 1.5, kind = "warn" },
                { key = "spell_22857", spellNameID = 22857, ids = { 22857 }, noAuto = true, triggerOn = { 22857 }, cast = 1.5, kind = "warn" },
                { key = "spell_19134", spellNameID = 19134, ids = { 19134 }, noAuto = true, triggerOn = { 19134 }, cast = 1.5, kind = "warn" },
                { key = "spell_22860", spellNameID = 22860, ids = { 22860 }, noAuto = true, triggerOn = { 22860 }, cast = 1.5, kind = "warn" },
                { key = "spell_8599", spellNameID = 8599, ids = { 8599 }, noAuto = true, triggerOn = { 8599 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_north_Cho_Rush_the_Observer", name = "Cho'Rush the Observer", npc = "14324",
            aliases = { "Cho'Rush the Observer" },
            timers = {
                { key = "spell_16170", spellNameID = 16170, ids = { 16170 }, noAuto = true, triggerOn = { 16170 }, cast = 1.5, kind = "warn" },
                { key = "spell_15305", spellNameID = 15305, ids = { 15305 }, noAuto = true, triggerOn = { 15305 }, cast = 1.5, kind = "warn" },
                { key = "spell_15982", spellNameID = 15982, ids = { 15982 }, noAuto = true, triggerOn = { 15982 }, cast = 1.5, kind = "warn" },
                { key = "spell_8376", spellNameID = 8376, ids = { 8376 }, noAuto = true, triggerOn = { 8376 }, cast = 1.5, kind = "warn" },
                { key = "spell_15531", spellNameID = 15531, ids = { 15531 }, noAuto = true, triggerOn = { 15531 }, cast = 1.5, kind = "warn" },
                { key = "spell_13745", spellNameID = 13745, ids = { 13745 }, noAuto = true, triggerOn = { 13745 }, cast = 1.5, kind = "warn" },
                { key = "spell_22884", spellNameID = 22884, ids = { 22884 }, noAuto = true, triggerOn = { 22884 }, cast = 1.5, kind = "warn" },
                { key = "spell_17139", spellNameID = 17139, ids = { 17139 }, noAuto = true, triggerOn = { 17139 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_north_King_Gordok", name = "King Gordok", npc = "11501",
            aliases = { "King Gordok" },
            tip = "Keep Cho'Rush alive for the full tribute. Interrupt his heals if he casts them.",
            timers = {
                { key = "spell_15708", spellNameID = 15708, ids = { 15708 }, noAuto = true, triggerOn = { 15708 }, cast = 1.5, kind = "warn" },
                { key = "spell_15572", first = 17.9, spellNameID = 15572, ids = { 15572 }, triggerOn = { 15572 }, cast = 1.5, kind = "warn", cd = 6.1, pw = 2 },
                { key = "spell_22886", first = 9.4, spellNameID = 22886, ids = { 22886 }, triggerOn = { 22886 }, cast = 1.5, kind = "warn", cd = 18.2, pw = 2 },
                { key = "spell_16727", first = 28.8, spellNameID = 16727, ids = { 16727 }, triggerOn = { 16727 }, cast = 1.5, kind = "warn", cd = 26.7, pw = 2 },
                { key = "spell_16856", first = 19.1, spellNameID = 16856, ids = { 16856 }, triggerOn = { 16856 }, cast = 1.5, kind = "warn", cd = 8.5, pw = 2 },
            },
        },
    },
})
addPack({
    key = "dm_west", name = "West", short = "West", zone = 429, map = 429,
    aliases = { "West", "Dire Maul" },
    desc = "6 bosses in West. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "dm_west_Tendris_Warpwood", name = "Tendris Warpwood", npc = "11489",
            aliases = { "Tendris Warpwood" },
            timers = {
                { key = "spell_22924", first = 11.8, spellNameID = 22924, ids = { 22924 }, triggerOn = { 22924 }, cast = 1.5, kind = "warn", cd = 14.5, pw = 2 },
                { key = "spell_22994", spellNameID = 22994, ids = { 22994 }, noAuto = true, triggerOn = { 22994 }, cast = 1.5, kind = "warn", cd = 6.1, pw = 2 },
                { key = "spell_22916", spellNameID = 22916, ids = { 22916 }, noAuto = true, triggerOn = { 22916 }, cast = 1.5, kind = "warn" },
                { key = "spell_5568", first = 7.1, spellNameID = 5568, ids = { 5568 }, triggerOn = { 5568 }, cast = 1.5, kind = "warn", cd = 5.6, pw = 2 },
            },
        },
        {
            key = "dm_west_Illyanna_Ravenoak", name = "Illyanna Ravenoak", npc = "11488",
            aliases = { "Illyanna Ravenoak" },
            timers = {
                { key = "spell_22908", spellNameID = 22908, ids = { 22908 }, noAuto = true, triggerOn = { 22908 }, cast = 1.5, kind = "warn" },
                { key = "spell_20735", spellNameID = 20735, ids = { 20735 }, noAuto = true, triggerOn = { 20735 }, cast = 1.5, kind = "warn" },
                { key = "spell_22910", spellNameID = 22910, ids = { 22910 }, noAuto = true, triggerOn = { 22910 }, cast = 1.5, kind = "warn" },
                { key = "spell_22914", spellNameID = 22914, ids = { 22914 }, noAuto = true, triggerOn = { 22914 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_west_Magister_Kalendris", name = "Magister Kalendris", npc = "11487",
            aliases = { "Magister Kalendris" },
            timers = {
                { key = "spell_17287", spellNameID = 17287, ids = { 17287 }, noAuto = true, triggerOn = { 17287 }, cast = 1.5, kind = "warn" },
                { key = "spell_17146", spellNameID = 17146, ids = { 17146 }, noAuto = true, triggerOn = { 17146 }, cast = 1.5, kind = "warn" },
                { key = "spell_22919", spellNameID = 22919, ids = { 22919 }, noAuto = true, triggerOn = { 22919 }, cast = 1.5, kind = "warn" },
                { key = "spell_22917", spellNameID = 22917, ids = { 22917 }, noAuto = true, triggerOn = { 22917 }, cast = 1.5, kind = "warn" },
                { key = "spell_7645", first = 10.2, spellNameID = 7645, ids = { 7645 }, triggerOn = { 7645 }, cast = 1.5, kind = "warn", cd = 19.4, pw = 2 },
            },
        },
        {
            key = "dm_west_Tsu_zee", name = "Tsu'zee", npc = "11467",
            aliases = { "Tsu'zee" },
            timers = {
                { key = "spell_15657", spellNameID = 15657, ids = { 15657 }, noAuto = true, triggerOn = { 15657 }, cast = 1.5, kind = "warn" },
                { key = "spell_21060", spellNameID = 21060, ids = { 21060 }, noAuto = true, triggerOn = { 21060 }, cast = 1.5, kind = "warn" },
                { key = "spell_12540", spellNameID = 12540, ids = { 12540 }, noAuto = true, triggerOn = { 12540 }, cast = 1.5, kind = "warn" },
                { key = "spell_15667", spellNameID = 15667, ids = { 15667 }, noAuto = true, triggerOn = { 15667 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_west_Immol_thar", name = "Immol'thar", npc = "11496",
            aliases = { "Immol'thar" },
            tip = "Clear the guards at all five pylons to lower the barrier. Kill the eyes as they appear.",
            timers = {
                { key = "spell_22899", first = 11.3, spellNameID = 22899, ids = { 22899 }, triggerOn = { 22899 }, cast = 1.5, kind = "warn", cd = 9.7, pw = 2 },
                { key = "spell_22950", spellNameID = 22950, ids = { 22950 }, noAuto = true, triggerOn = { 22950 }, cast = 1.5, kind = "warn" },
                { key = "spell_16128", spellNameID = 16128, ids = { 16128 }, noAuto = true, triggerOn = { 16128 }, cast = 1.5, kind = "warn" },
                { key = "spell_5568", first = 6.5, spellNameID = 5568, ids = { 5568 }, triggerOn = { 5568 }, cast = 1.5, kind = "warn", cd = 7.3, pw = 2 },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "dm_west_Prince_Tortheldrin", name = "Prince Tortheldrin", npc = "11486",
            aliases = { "Prince Tortheldrin" },
            tip = "Step out of Whirlwind and watch for Counterspell before starting a long heal.",
            timers = {
                { key = "spell_22920", spellNameID = 22920, ids = { 22920 }, noAuto = true, triggerOn = { 22920 }, cast = 1.5, kind = "warn" },
                { key = "spell_15589", spellNameID = 15589, ids = { 15589 }, noAuto = true, triggerOn = { 15589 }, cast = 1.5, kind = "warn" },
                { key = "spell_20537", spellNameID = 20537, ids = { 20537 }, noAuto = true, triggerOn = { 20537 }, cast = 1.5, kind = "warn" },
                { key = "spell_22995", spellNameID = 22995, ids = { 22995 }, noAuto = true, triggerOn = { 22995 }, cast = 1.5, kind = "warn", cd = 10.9, pw = 2 },
                { key = "spell_8876", spellNameID = 8876, ids = { 8876 }, noAuto = true, triggerOn = { 8876 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "blackmaw", name = "Blackmaw Hold", short = "Blackmaw Hold", zone = 2974, map = 2974,
    aliases = { "Blackmaw Hold", "Azshara" },
    desc = "12 bosses in Blackmaw Hold. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "blackmaw_Impaan_the_Imprisoner", name = "Impaan the Imprisoner", npc = "247206", encounterID = 3316,
            aliases = { "Impaan the Imprisoner" },
            tip = "Interrupt the imp's bolts. Save area damage for the summoned imps.",
            timers = {
                { key = "spell_1243312", spellNameID = 1243312, ids = { 1243312 }, noAuto = true, triggerOn = { 1243312 }, cast = 1.5, kind = "warn" },
                { key = "spell_1243081", spellNameID = 1243081, ids = { 1243081 }, noAuto = true, triggerOn = { 1243081 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Bonesnout_the_Unbroken", name = "Bonesnout the Unbroken", npc = "247198", encounterID = 3322,
            aliases = { "Bonesnout the Unbroken" },
            tip = "Healers and ranged players can avoid Trample by staying outside melee range.",
            timers = {
                { key = "spell_1277406", spellNameID = 1277406, ids = { 1277406 }, noAuto = true, triggerOn = { 1277406 }, cast = 1.5, kind = "warn" },
                { key = "spell_1277364", spellNameID = 1277364, ids = { 1277364 }, noAuto = true, triggerOn = { 1277364 }, cast = 1.5, kind = "warn" },
                { key = "spell_5568", spellNameID = 5568, ids = { 5568 }, noAuto = true, triggerOn = { 5568 }, cast = 1.5, kind = "warn" },
                { key = "spell_1244416", spellNameID = 1244416, ids = { 1244416 }, noAuto = true, triggerOn = { 1244416 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Moontouched_Wanderer", name = "Moontouched Wanderer", npc = "269104",
            aliases = { "Moontouched Wanderer" },
            timers = {
                { key = "spell_15798", spellNameID = 15798, ids = { 15798 }, noAuto = true, triggerOn = { 15798 }, cast = 1.5, kind = "warn" },
                { key = "spell_8599", spellNameID = 8599, ids = { 8599 }, noAuto = true, triggerOn = { 8599 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Gortek_the_Apprentice", name = "Gortek the Apprentice", npc = "269111",
            aliases = { "Gortek the Apprentice" },
            timers = {
                { key = "spell_9532", spellNameID = 9532, ids = { 9532 }, noAuto = true, triggerOn = { 9532 }, cast = 1.5, kind = "warn" },
                { key = "spell_13281", spellNameID = 13281, ids = { 13281 }, noAuto = true, triggerOn = { 13281 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Withermaw", name = "Withermaw", npc = "247195", encounterID = 3315,
            aliases = { "Withermaw" },
            tip = "Prepare for the fear. Clear the spawns together and keep the tank healthy for Maul.",
            timers = {
                { key = "spell_1242907", spellNameID = 1242907, ids = { 1242907 }, noAuto = true, triggerOn = { 1242907 }, cast = 1.5, kind = "warn" },
                { key = "spell_1302780", spellNameID = 1302780, ids = { 1302780 }, noAuto = true, triggerOn = { 1302780 }, cast = 1.5, kind = "warn" },
                { key = "spell_1242884", spellNameID = 1242884, ids = { 1242884 }, noAuto = true, triggerOn = { 1242884 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Elder_Shaman_Bloodmane", name = "Elder Shaman Bloodmane", npc = "247209", encounterID = 3327,
            aliases = { "Elder Shaman Bloodmane" },
            tip = "Spread out so Chain Lightning has fewer targets. Interrupt it whenever possible.",
            timers = {
                { key = "spell_1245338", spellNameID = 1245338, ids = { 1245338 }, noAuto = true, triggerOn = { 1245338 }, cast = 1.5, kind = "warn" },
                { key = "spell_1245883", spellNameID = 1245883, ids = { 1245883 }, noAuto = true, triggerOn = { 1245883 }, cast = 1.5, kind = "warn" },
                { key = "spell_1245324", spellNameID = 1245324, ids = { 1245324 }, noAuto = true, triggerOn = { 1245324 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Blackmaw_Behemoth", name = "Blackmaw Behemoth", npc = "247207", encounterID = 3323,
            aliases = { "Blackmaw Behemoth" },
            timers = {
                { key = "spell_1245095", spellNameID = 1245095, ids = { 1245095 }, noAuto = true, triggerOn = { 1245095 }, first = 36.3, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1245119", spellNameID = 1245119, ids = { 1245119 }, noAuto = true, triggerOn = { 1245119 }, cast = 1.5, kind = "warn" },
                { key = "spell_1244482", spellNameID = 1244482, ids = { 1244482 }, noAuto = true, triggerOn = { 1244482 }, cast = 1.5, kind = "warn" },
                { key = "spell_1245154", spellNameID = 1245154, ids = { 1245154 }, noAuto = true, triggerOn = { 1245154 }, first = 40.7, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Unbound_Spirit", name = "Unbound Spirit", npc = "247231", encounterID = 3336,
            aliases = { "Unbound Spirit" },
            tip = "Destroy all three totems to expose the spirit. Interrupt Fireball once the shield falls.",
            timers = {
                { key = "spell_1247169", spellNameID = 1247169, ids = { 1247169 }, noAuto = true, triggerOn = { 1247169 }, cast = 1.5, kind = "warn" },
                { key = "spell_1248008", spellNameID = 1248008, ids = { 1248008 }, noAuto = true, triggerOn = { 1248008 }, cast = 1.5, kind = "warn" },
                { key = "spell_1248131", spellNameID = 1248131, ids = { 1248131 }, noAuto = true, triggerOn = { 1248131 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Varrox_Bleakhoof", name = "Varrox Bleakhoof", npc = "247234", encounterID = 3334,
            aliases = { "Varrox Bleakhoof" },
            tip = "Plan for Fear. Save a group heal for Shadow Bolt Volley.",
            timers = {
                { key = "spell_1247087", spellNameID = 1247087, ids = { 1247087 }, noAuto = true, triggerOn = { 1247087 }, first = 23.6, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_9081", spellNameID = 9081, ids = { 9081 }, noAuto = true, triggerOn = { 9081 }, cast = 1.5, kind = "warn" },
                { key = "spell_1246362", spellNameID = 1246362, ids = { 1246362 }, noAuto = true, triggerOn = { 1246362 }, first = 13.2, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1246456", spellNameID = 1246456, ids = { 1246456 }, noAuto = true, triggerOn = { 1246456 }, first = 15.6, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Tunnelweb_Matriarch", name = "Tunnelweb Matriarch", npc = "250034",
            aliases = { "Tunnelweb Matriarch" },
            timers = {
                { key = "spell_745", spellNameID = 745, ids = { 745 }, noAuto = true, triggerOn = { 745 }, cast = 1.5, kind = "warn" },
                { key = "spell_744", spellNameID = 744, ids = { 744 }, noAuto = true, triggerOn = { 744 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Mopes", name = "Mopes", npc = "247412",
            aliases = { "Mopes" },
            tip = "Interrupt Shadow Bolt to limit damage to the tank.",
            timers = {
                { key = "spell_9613", spellNameID = 9613, ids = { 9613 }, noAuto = true, triggerOn = { 9613 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "blackmaw_Sabella_No_Eyes", name = "Sabella No-Eyes", npc = "269151",
            aliases = { "Sabella No-Eyes" },
            timers = {
                { key = "spell_1303286", spellNameID = 1303286, ids = { 1303286 }, noAuto = true, triggerOn = { 1303286 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "shaper", name = "The Shaper's Terrace", short = "The Shaper's Terrace", zone = 3001, map = 3001,
    aliases = { "The Shaper's Terrace", "Un'Goro Crater" },
    desc = "11 bosses in The Shaper's Terrace. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "shaper_Titanosaur", name = "Titanosaur", npc = "253201", encounterID = 3498,
            aliases = { "Titanosaur" },
            tip = "Approach the west end of the path to draw out the Titanosaur. Make room for Terrifying Roar.",
            timers = {
                { key = "spell_1294313", spellNameID = 1294313, ids = { 1294313 }, noAuto = true, triggerOn = { 1294313 }, first = 17.2, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1294312", spellNameID = 1294312, ids = { 1294312 }, noAuto = true, triggerOn = { 1294312 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Izha_Rel_and_Tor_Rel", name = "Izha'Rel and Tor'Rel", npc = "253218",
            aliases = { "Izha'Rel and Tor'Rel" },
            tip = "Focus one raptor at a time. The pair gets harder to manage the longer both survive.",
            timers = {
                { key = "spell_15089", spellNameID = 15089, ids = { 15089 }, noAuto = true, triggerOn = { 15089 }, cast = 1.5, kind = "warn" },
                { key = "spell_1287756", spellNameID = 1287756, ids = { 1287756 }, noAuto = true, triggerOn = { 1287756 }, cast = 1.5, kind = "warn" },
                { key = "spell_1287747", spellNameID = 1287747, ids = { 1287747 }, noAuto = true, triggerOn = { 1287747 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Thunderhoof", name = "Thunderhoof", npc = "261812", encounterID = 3500,
            aliases = { "Thunderhoof" },
            tip = "Spread out for Chain Lightning. Move Thunderhoof out of the cloud above the tank.",
            timers = {
                { key = "spell_1244981", spellNameID = 1244981, ids = { 1244981 }, noAuto = true, triggerOn = { 1244981 }, cast = 1.5, kind = "warn" },
                { key = "spell_12553", spellNameID = 12553, ids = { 12553 }, noAuto = true, triggerOn = { 12553 }, first = 6.3, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1310513", spellNameID = 1310513, ids = { 1310513 }, noAuto = true, triggerOn = { 1310513 }, first = 8.8, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_8078", spellNameID = 8078, ids = { 8078 }, noAuto = true, triggerOn = { 8078 }, first = 11.2, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_6535", spellNameID = 6535, ids = { 6535 }, noAuto = true, triggerOn = { 6535 }, first = 40.6, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Venomridge", name = "Venomridge", npc = "261813", encounterID = 3501,
            aliases = { "Venomridge" },
            tip = "Cleanse the poison from Poison Bolt Volley first. Tendon Rip slows the tank.",
            timers = {
                { key = "spell_1310365", spellNameID = 1310365, ids = { 1310365 }, noAuto = true, triggerOn = { 1310365 }, first = 6.7, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_3604", spellNameID = 3604, ids = { 3604 }, noAuto = true, triggerOn = { 3604 }, first = 14.7, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Direhorn_Matriarch", name = "Direhorn Matriarch", npc = "262127", encounterID = 3507,
            aliases = { "Direhorn Matriarch" },
            tip = "Stack at the flanks in melee range to avoid the charge and Tail Lash.",
            timers = {
                { key = "spell_1287886", spellNameID = 1287886, ids = { 1287886 }, noAuto = true, triggerOn = { 1287886 }, first = 11.6, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1287872", spellNameID = 1287872, ids = { 1287872 }, noAuto = true, triggerOn = { 1287872 }, first = 14.6, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1287876", spellNameID = 1287876, ids = { 1287876 }, noAuto = true, triggerOn = { 1287876 }, first = 16.7, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Cinder", name = "Cinder", npc = "261974", encounterID = 3503,
            aliases = { "Cinder" },
            tip = "Offer 15 Red Power Crystals at the console. Watch the next player on threat during Conflagration.",
            timers = {
                { key = "spell_1310512", spellNameID = 1310512, ids = { 1310512 }, noAuto = true, triggerOn = { 1310512 }, first = 14.6, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1289610", spellNameID = 1289610, ids = { 1289610 }, noAuto = true, triggerOn = { 1289610 }, cast = 1.5, kind = "warn" },
                { key = "spell_1310267", spellNameID = 1310267, ids = { 1310267 }, noAuto = true, triggerOn = { 1310267 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_King_Op", name = "King Op", npc = "261993", encounterID = 3504,
            aliases = { "King Op" },
            timers = {
                { key = "spell_12553", spellNameID = 12553, ids = { 12553 }, noAuto = true, triggerOn = { 12553 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Snowtalon", name = "Snowtalon", npc = "262297", encounterID = 3597,
            aliases = { "Snowtalon" },
            tip = "Offer 15 Blue Power Crystals at the console. Ranged players should stay clear of Frost Nova.",
            timers = {
                { key = "spell_1310354", spellNameID = 1310354, ids = { 1310354 }, noAuto = true, triggerOn = { 1310354 }, first = 8.1, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1310514", spellNameID = 1310514, ids = { 1310514 }, noAuto = true, triggerOn = { 1310514 }, first = 3.3, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Bolt", name = "Bolt", npc = "262081", encounterID = 3505,
            aliases = { "Bolt" },
            tip = "Offer 15 Yellow Power Crystals at the console. Spread out for Chain Lightning.",
            timers = {
                { key = "spell_1310513", spellNameID = 1310513, ids = { 1310513 }, noAuto = true, triggerOn = { 1310513 }, first = 4.9, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_15588", spellNameID = 15588, ids = { 15588 }, noAuto = true, triggerOn = { 15588 }, first = 7.3, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Vitrix", name = "Vitrix", npc = "272561", encounterID = 3600,
            aliases = { "Vitrix" },
            tip = "Offer 15 Green Power Crystals at the console. Cleanse Leech Poison quickly.",
            timers = {
                { key = "spell_1312870", spellNameID = 1312870, ids = { 1312870 }, noAuto = true, triggerOn = { 1312870 }, first = 6.2, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1312869", spellNameID = 1312869, ids = { 1312869 }, noAuto = true, triggerOn = { 1312869 }, first = 7.4, pw = 2, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "shaper_Nanaya", name = "Nanaya", npc = "261809", encounterID = 3502,
            aliases = { "Nanaya" },
            tip = "Defeat Cinder, Snowtalon, Bolt and Vitrix first. Move out of Blizzard and spread for Chain Lightning.",
            timers = {
                { key = "spell_1291301", spellNameID = 1291301, ids = { 1291301 }, noAuto = true, triggerOn = { 1291301 }, cast = 1.5, kind = "warn" },
                { key = "spell_1291176", spellNameID = 1291176, ids = { 1291176 }, noAuto = true, triggerOn = { 1291176 }, cast = 1.5, kind = "warn" },
                { key = "spell_1291380", spellNameID = 1291380, ids = { 1291380 }, noAuto = true, triggerOn = { 1291380 }, first = 22.2, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1291167", spellNameID = 1291167, ids = { 1291167 }, noAuto = true, triggerOn = { 1291167 }, first = 44.9, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1290464", spellNameID = 1290464, ids = { 1290464 }, noAuto = true, triggerOn = { 1290464 }, first = 6.9, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1290463", spellNameID = 1290463, ids = { 1290463 }, noAuto = true, triggerOn = { 1290463 }, first = 52.3, pw = 2, cast = 1.5, kind = "warn" },
                { key = "spell_1291274", spellNameID = 1291274, ids = { 1291274 }, noAuto = true, triggerOn = { 1291274 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "scholomance", name = "Scholomance", short = "Scholomance", zone = 289, map = 289,
    aliases = { "Scholomance", "Western Plaguelands" },
    desc = "15 bosses in Scholomance. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "scholomance_Blood_Steward_of_Kirtonos", name = "Blood Steward of Kirtonos", npc = "14861",
            aliases = { "Blood Steward of Kirtonos" },
            timers = {
                { key = "spell_22371", spellNameID = 22371, ids = { 22371 }, noAuto = true, triggerOn = { 22371 }, cast = 1.5, kind = "warn" },
                { key = "spell_12493", spellNameID = 12493, ids = { 12493 }, noAuto = true, triggerOn = { 12493 }, cast = 1.5, kind = "warn" },
                { key = "spell_3609", spellNameID = 3609, ids = { 3609 }, noAuto = true, triggerOn = { 3609 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Kirtonos_the_Herald", name = "Kirtonos the Herald", npc = "10506",
            aliases = { "Kirtonos the Herald" },
            tip = "Use Blood of Innocents at the brazier. Tank with your back to a wall to avoid being knocked off the balcony.",
            timers = {
                { key = "spell_18144", spellNameID = 18144, ids = { 18144 }, noAuto = true, triggerOn = { 18144 }, cast = 1.5, kind = "warn" },
                { key = "spell_12882", spellNameID = 12882, ids = { 12882 }, noAuto = true, triggerOn = { 12882 }, cast = 1.5, kind = "warn" },
                { key = "spell_6016", spellNameID = 6016, ids = { 6016 }, noAuto = true, triggerOn = { 6016 }, cast = 1.5, kind = "warn" },
                { key = "spell_8379", spellNameID = 8379, ids = { 8379 }, noAuto = true, triggerOn = { 8379 }, cast = 1.5, kind = "warn" },
                { key = "spell_17228", spellNameID = 17228, ids = { 17228 }, noAuto = true, triggerOn = { 17228 }, cast = 1.5, kind = "warn" },
                { key = "spell_12889", spellNameID = 12889, ids = { 12889 }, noAuto = true, triggerOn = { 12889 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Jandice_Barov", name = "Jandice Barov", npc = "10503",
            aliases = { "Jandice Barov" },
            tip = "Mark Jandice before she splits. Look for the real target among the copies.",
            timers = {
                { key = "spell_24673", spellNameID = 24673, ids = { 24673 }, noAuto = true, triggerOn = { 24673 }, cast = 1.5, kind = "warn" },
                { key = "spell_15584", spellNameID = 15584, ids = { 15584 }, noAuto = true, triggerOn = { 15584 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Rattlegore", name = "Rattlegore", npc = "11622",
            aliases = { "Rattlegore" },
            timers = {
                { key = "spell_16727", spellNameID = 16727, ids = { 16727 }, noAuto = true, triggerOn = { 16727 }, cast = 1.5, kind = "warn" },
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
                { key = "spell_18368", spellNameID = 18368, ids = { 18368 }, noAuto = true, triggerOn = { 18368 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Death_Knight_Darkreaver", name = "Death Knight Darkreaver", npc = "14516",
            aliases = { "Death Knight Darkreaver" },
            timers = {
                { key = "spell_22644", spellNameID = 22644, ids = { 22644 }, noAuto = true, triggerOn = { 22644 }, cast = 1.5, kind = "warn" },
                { key = "spell_15284", spellNameID = 15284, ids = { 15284 }, noAuto = true, triggerOn = { 15284 }, cast = 1.5, kind = "warn" },
                { key = "spell_7645", spellNameID = 7645, ids = { 7645 }, noAuto = true, triggerOn = { 7645 }, cast = 1.5, kind = "warn" },
                { key = "spell_17393", spellNameID = 17393, ids = { 17393 }, noAuto = true, triggerOn = { 17393 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Marduk_Blackpool", name = "Marduk Blackpool", npc = "10433",
            aliases = { "Marduk Blackpool" },
            timers = {
                { key = "spell_17695", spellNameID = 17695, ids = { 17695 }, noAuto = true, triggerOn = { 17695 }, cast = 1.5, kind = "warn" },
                { key = "spell_17228", spellNameID = 17228, ids = { 17228 }, noAuto = true, triggerOn = { 17228 }, cast = 1.5, kind = "warn" },
                { key = "spell_12040", spellNameID = 12040, ids = { 12040 }, noAuto = true, triggerOn = { 12040 }, cast = 1.5, kind = "warn" },
                { key = "spell_15284", spellNameID = 15284, ids = { 15284 }, noAuto = true, triggerOn = { 15284 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Vectus", name = "Vectus", npc = "10432",
            aliases = { "Vectus" },
            timers = {
                { key = "spell_18399", spellNameID = 18399, ids = { 18399 }, noAuto = true, triggerOn = { 18399 }, cast = 1.5, kind = "warn" },
                { key = "spell_16046", spellNameID = 16046, ids = { 16046 }, noAuto = true, triggerOn = { 16046 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Ras_Frostwhisper", name = "Ras Frostwhisper", npc = "10508",
            aliases = { "Ras Frostwhisper" },
            timers = {
                { key = "spell_8398", spellNameID = 8398, ids = { 8398 }, noAuto = true, triggerOn = { 8398 }, cast = 1.5, kind = "warn" },
                { key = "spell_18763", spellNameID = 18763, ids = { 18763 }, noAuto = true, triggerOn = { 18763 }, cast = 1.5, kind = "warn" },
                { key = "spell_18099", spellNameID = 18099, ids = { 18099 }, noAuto = true, triggerOn = { 18099 }, cast = 1.5, kind = "warn" },
                { key = "spell_12096", spellNameID = 12096, ids = { 12096 }, noAuto = true, triggerOn = { 12096 }, cast = 1.5, kind = "warn" },
                { key = "spell_11130", spellNameID = 11130, ids = { 11130 }, noAuto = true, triggerOn = { 11130 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Instructor_Malicia", name = "Instructor Malicia", npc = "10505",
            aliases = { "Instructor Malicia" },
            timers = {
                { key = "spell_15586", spellNameID = 15586, ids = { 15586 }, noAuto = true, triggerOn = { 15586 }, cast = 1.5, kind = "warn" },
                { key = "spell_17843", spellNameID = 17843, ids = { 17843 }, noAuto = true, triggerOn = { 17843 }, cast = 1.5, kind = "warn" },
                { key = "spell_8362", spellNameID = 8362, ids = { 8362 }, noAuto = true, triggerOn = { 8362 }, cast = 1.5, kind = "warn" },
                { key = "spell_18376", spellNameID = 18376, ids = { 18376 }, noAuto = true, triggerOn = { 18376 }, cast = 1.5, kind = "warn" },
                { key = "spell_13747", spellNameID = 13747, ids = { 13747 }, noAuto = true, triggerOn = { 13747 }, cast = 1.5, kind = "warn" },
                { key = "spell_17831", spellNameID = 17831, ids = { 17831 }, noAuto = true, triggerOn = { 17831 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Doctor_Theolen_Krastinov", name = "Doctor Theolen Krastinov", npc = "11261",
            aliases = { "Doctor Theolen Krastinov" },
            timers = {
                { key = "spell_18103", spellNameID = 18103, ids = { 18103 }, noAuto = true, triggerOn = { 18103 }, cast = 1.5, kind = "warn" },
                { key = "spell_16509", spellNameID = 16509, ids = { 16509 }, noAuto = true, triggerOn = { 16509 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Lorekeeper_Polkelt", name = "Lorekeeper Polkelt", npc = "10901",
            aliases = { "Lorekeeper Polkelt" },
            timers = {
                { key = "spell_18149", spellNameID = 18149, ids = { 18149 }, noAuto = true, triggerOn = { 18149 }, cast = 1.5, kind = "warn" },
                { key = "spell_18151", spellNameID = 18151, ids = { 18151 }, noAuto = true, triggerOn = { 18151 }, cast = 1.5, kind = "warn" },
                { key = "spell_8245", spellNameID = 8245, ids = { 8245 }, noAuto = true, triggerOn = { 8245 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_The_Ravenian", name = "The Ravenian", npc = "10507",
            aliases = { "The Ravenian" },
            timers = {
                { key = "spell_17963", spellNameID = 17963, ids = { 17963 }, noAuto = true, triggerOn = { 17963 }, cast = 1.5, kind = "warn" },
                { key = "spell_18670", spellNameID = 18670, ids = { 18670 }, noAuto = true, triggerOn = { 18670 }, cast = 1.5, kind = "warn" },
                { key = "spell_15550", spellNameID = 15550, ids = { 15550 }, noAuto = true, triggerOn = { 15550 }, cast = 1.5, kind = "warn" },
                { key = "spell_15584", spellNameID = 15584, ids = { 15584 }, noAuto = true, triggerOn = { 15584 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Lord_Alexei_Barov", name = "Lord Alexei Barov", npc = "10504",
            aliases = { "Lord Alexei Barov" },
            timers = {
                { key = "spell_17467", spellNameID = 17467, ids = { 17467 }, noAuto = true, triggerOn = { 17467 }, cast = 1.5, kind = "warn" },
                { key = "spell_17820", spellNameID = 17820, ids = { 17820 }, noAuto = true, triggerOn = { 17820 }, cast = 1.5, kind = "warn" },
                { key = "spell_11668", spellNameID = 11668, ids = { 11668 }, noAuto = true, triggerOn = { 11668 }, cast = 1.5, kind = "warn" },
                { key = "spell_11700", spellNameID = 11700, ids = { 11700 }, noAuto = true, triggerOn = { 11700 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Lady_Illucia_Barov", name = "Lady Illucia Barov", npc = "10502",
            aliases = { "Lady Illucia Barov" },
            timers = {
                { key = "spell_17289", spellNameID = 17289, ids = { 17289 }, noAuto = true, triggerOn = { 17289 }, cast = 1.5, kind = "warn" },
                { key = "spell_12528", spellNameID = 12528, ids = { 12528 }, noAuto = true, triggerOn = { 12528 }, cast = 1.5, kind = "warn" },
                { key = "spell_18671", spellNameID = 18671, ids = { 18671 }, noAuto = true, triggerOn = { 18671 }, cast = 1.5, kind = "warn" },
                { key = "spell_12542", spellNameID = 12542, ids = { 12542 }, noAuto = true, triggerOn = { 12542 }, cast = 1.5, kind = "warn" },
                { key = "spell_14515", spellNameID = 14515, ids = { 14515 }, noAuto = true, triggerOn = { 14515 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "scholomance_Darkmaster_Gandling", name = "Darkmaster Gandling", npc = "1853",
            aliases = { "Darkmaster Gandling" },
            tip = "If you get teleported, kill the skeletons in your room to open the door back to the group.",
            timers = {
                { key = "spell_17950", spellNameID = 17950, ids = { 17950 }, noAuto = true, triggerOn = { 17950 }, cast = 1.5, kind = "warn" },
                { key = "spell_18702", spellNameID = 18702, ids = { 18702 }, noAuto = true, triggerOn = { 18702 }, cast = 1.5, kind = "warn" },
                { key = "spell_10212", spellNameID = 10212, ids = { 10212 }, noAuto = true, triggerOn = { 10212 }, cast = 1.5, kind = "warn" },
                { key = "spell_12040", spellNameID = 12040, ids = { 12040 }, noAuto = true, triggerOn = { 12040 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "strat_live", name = "Living", short = "Living", zone = 329, map = 329,
    aliases = { "Living", "Stratholme" },
    desc = "12 bosses in Living. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "strat_live_Skul", name = "Skul", npc = "10393",
            aliases = { "Skul" },
            timers = {
                { key = "spell_16799", spellNameID = 16799, ids = { 16799 }, noAuto = true, triggerOn = { 16799 }, cast = 1.5, kind = "warn" },
                { key = "spell_15230", spellNameID = 15230, ids = { 15230 }, noAuto = true, triggerOn = { 15230 }, cast = 1.5, kind = "warn" },
                { key = "spell_15499", spellNameID = 15499, ids = { 15499 }, noAuto = true, triggerOn = { 15499 }, cast = 1.5, kind = "warn" },
                { key = "spell_12544", spellNameID = 12544, ids = { 12544 }, noAuto = true, triggerOn = { 12544 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_Stratholme_Courier", name = "Stratholme Courier", npc = "11082",
            aliases = { "Stratholme Courier" },
            tip = "Loot the postbox keys. Opening three postboxes brings out Postmaster Malown.",
            timers = {
                { key = "spell_15615", spellNameID = 15615, ids = { 15615 }, noAuto = true, triggerOn = { 15615 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_Hearthsinger_Forresten", name = "Hearthsinger Forresten", npc = "10558",
            aliases = { "Hearthsinger Forresten" },
            timers = {
                { key = "spell_16331", spellNameID = 16331, ids = { 16331 }, noAuto = true, triggerOn = { 16331 }, cast = 1.5, kind = "warn" },
                { key = "spell_16798", spellNameID = 16798, ids = { 16798 }, noAuto = true, triggerOn = { 16798 }, cast = 1.5, kind = "warn" },
                { key = "spell_14443", spellNameID = 14443, ids = { 14443 }, noAuto = true, triggerOn = { 14443 }, cast = 1.5, kind = "warn" },
                { key = "spell_16244", first = 8.0, spellNameID = 16244, ids = { 16244 }, triggerOn = { 16244 }, cast = 1.5, kind = "warn", cd = 11.0, pw = 2 },
                { key = "spell_16100", spellNameID = 16100, ids = { 16100 }, noAuto = true, triggerOn = { 16100 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_The_Unforgiven", name = "The Unforgiven", npc = "10516",
            aliases = { "The Unforgiven" },
            timers = {
                { key = "spell_14907", spellNameID = 14907, ids = { 14907 }, noAuto = true, triggerOn = { 14907 }, cast = 1.5, kind = "warn" },
                { key = "spell_8822", spellNameID = 8822, ids = { 8822 }, noAuto = true, triggerOn = { 8822 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_Postmaster_Malown", name = "Postmaster Malown", npc = "11143",
            aliases = { "Postmaster Malown" },
            timers = {
                { key = "spell_12741", first = 10.6, spellNameID = 12741, ids = { 12741 }, triggerOn = { 12741 }, cast = 1.5, kind = "warn", cd = 14.6, pw = 2 },
                { key = "spell_13338", spellNameID = 13338, ids = { 13338 }, noAuto = true, triggerOn = { 13338 }, cast = 1.5, kind = "warn" },
                { key = "spell_12542", spellNameID = 12542, ids = { 12542 }, noAuto = true, triggerOn = { 12542 }, cast = 1.5, kind = "warn" },
                { key = "spell_6253", first = 9.7, spellNameID = 6253, ids = { 6253 }, triggerOn = { 6253 }, cast = 1.5, kind = "warn", cd = 7.3, pw = 2 },
            },
        },
        {
            key = "strat_live_Timmy_the_Cruel", name = "Timmy the Cruel", npc = "10808",
            aliases = { "Timmy the Cruel" },
            timers = {
                { key = "spell_17470", spellNameID = 17470, ids = { 17470 }, noAuto = true, triggerOn = { 17470 }, cast = 1.5, kind = "warn", cd = 5.5, pw = 2 },
                { key = "spell_12787", spellNameID = 12787, ids = { 12787 }, noAuto = true, triggerOn = { 12787 }, cast = 1.5, kind = "warn" },
                { key = "spell_8599", spellNameID = 8599, ids = { 8599 }, noAuto = true, triggerOn = { 8599 }, cast = 1.5, kind = "warn" },
                { key = "spell_12021", spellNameID = 12021, ids = { 12021 }, noAuto = true, triggerOn = { 12021 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_Malor_the_Zealous", name = "Malor the Zealous", npc = "11032",
            aliases = { "Malor the Zealous" },
            timers = {
                { key = "spell_15493", spellNameID = 15493, ids = { 15493 }, noAuto = true, triggerOn = { 15493 }, cast = 1.5, kind = "warn" },
                { key = "spell_10310", spellNameID = 10310, ids = { 10310 }, noAuto = true, triggerOn = { 10310 }, cast = 1.5, kind = "warn" },
                { key = "spell_12734", spellNameID = 12734, ids = { 12734 }, noAuto = true, triggerOn = { 12734 }, cast = 1.5, kind = "warn" },
                { key = "spell_16172", first = 10.1, spellNameID = 16172, ids = { 16172 }, triggerOn = { 16172 }, cast = 1.5, kind = "warn", pw = 2 },
                { key = "spell_15245", spellNameID = 15245, ids = { 15245 }, noAuto = true, triggerOn = { 15245 }, cast = 1.5, kind = "warn" },
                { key = "spell_17228", spellNameID = 17228, ids = { 17228 }, noAuto = true, triggerOn = { 17228 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_Ezra_Grimm", name = "Ezra Grimm", npc = "11058",
            aliases = { "Ezra Grimm" },
            timers = {
                { key = "spell_7964", spellNameID = 7964, ids = { 7964 }, noAuto = true, triggerOn = { 7964 }, cast = 1.5, kind = "warn" },
                { key = "spell_17294", spellNameID = 17294, ids = { 17294 }, noAuto = true, triggerOn = { 17294 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_Crimson_Hammersmith", name = "Crimson Hammersmith", npc = "11120",
            aliases = { "Crimson Hammersmith" },
            timers = {
                { key = "spell_17445", spellNameID = 17445, ids = { 17445 }, noAuto = true, triggerOn = { 17445 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_Cannon_Master_Willey", name = "Cannon Master Willey", npc = "10997",
            aliases = { "Cannon Master Willey" },
            tip = "Use the cannonballs to fire the cannons at the riflemen.",
            timers = {
                { key = "spell_17279", spellNameID = 17279, ids = { 17279 }, noAuto = true, triggerOn = { 17279 }, cast = 1.5, kind = "warn" },
                { key = "spell_17278", spellNameID = 17278, ids = { 17278 }, noAuto = true, triggerOn = { 17278 }, cast = 1.5, kind = "warn" },
                { key = "spell_10101", first = 8.7, spellNameID = 10101, ids = { 10101 }, triggerOn = { 10101 }, cast = 1.5, kind = "warn", cd = 12.2, pw = 2 },
                { key = "spell_15615", spellNameID = 15615, ids = { 15615 }, noAuto = true, triggerOn = { 15615 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_live_Archivist_Galford", name = "Archivist Galford", npc = "10811",
            aliases = { "Archivist Galford" },
            tip = "Interrupt Pyroblast. Keep ranged players outside Fire Nova range.",
            timers = {
                { key = "spell_17274", first = 7.0, spellNameID = 17274, ids = { 17274 }, triggerOn = { 17274 }, cast = 1.5, kind = "warn", cd = 9.7, pw = 2 },
                { key = "spell_17293", spellNameID = 17293, ids = { 17293 }, noAuto = true, triggerOn = { 17293 }, cast = 1.5, kind = "warn" },
                { key = "spell_17366", first = 1.4, spellNameID = 17366, ids = { 17366 }, triggerOn = { 17366 }, cast = 1.5, kind = "warn", cd = 7.3, pw = 2 },
            },
        },
        {
            key = "strat_live_Balnazzar", name = "Balnazzar", npc = "10812",
            aliases = { "Balnazzar" },
            tip = "Prepare for fear after the transformation. Control the player hit by Domination.",
            timers = {
                { key = "spell_17281", spellNameID = 17281, ids = { 17281 }, noAuto = true, triggerOn = { 17281 }, cast = 1.5, kind = "warn" },
                { key = "spell_17286", spellNameID = 17286, ids = { 17286 }, noAuto = true, triggerOn = { 17286 }, cast = 1.5, kind = "warn" },
                { key = "spell_17284", spellNameID = 17284, ids = { 17284 }, noAuto = true, triggerOn = { 17284 }, cast = 1.5, kind = "warn" },
                { key = "spell_13704", spellNameID = 13704, ids = { 13704 }, noAuto = true, triggerOn = { 13704 }, cast = 1.5, kind = "warn" },
                { key = "spell_17287", spellNameID = 17287, ids = { 17287 }, noAuto = true, triggerOn = { 17287 }, cast = 1.5, kind = "warn" },
                { key = "spell_17399", spellNameID = 17399, ids = { 17399 }, noAuto = true, triggerOn = { 17399 }, cast = 1.5, kind = "warn" },
                { key = "spell_17405", spellNameID = 17405, ids = { 17405 }, noAuto = true, triggerOn = { 17405 }, cast = 1.5, kind = "warn" },
                { key = "spell_1326114", spellNameID = 1326114, ids = { 1326114 }, noAuto = true, triggerOn = { 1326114 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "strat_undead", name = "Undead", short = "Undead", zone = 329, map = 329,
    aliases = { "Undead", "Stratholme" },
    desc = "8 bosses in Undead. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "strat_undead_Magistrate_Barthilas", name = "Magistrate Barthilas", npc = "10435",
            aliases = { "Magistrate Barthilas" },
            timers = {
                { key = "spell_16791", spellNameID = 16791, ids = { 16791 }, noAuto = true, triggerOn = { 16791 }, cast = 1.5, kind = "warn" },
                { key = "spell_10887", spellNameID = 10887, ids = { 10887 }, noAuto = true, triggerOn = { 10887 }, cast = 1.5, kind = "warn" },
                { key = "spell_14099", first = 10.1, spellNameID = 14099, ids = { 14099 }, triggerOn = { 14099 }, cast = 1.5, kind = "warn", cd = 11.3, pw = 2 },
                { key = "spell_16793", spellNameID = 16793, ids = { 16793 }, noAuto = true, triggerOn = { 16793 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_undead_Stonespine", name = "Stonespine", npc = "10809",
            aliases = { "Stonespine" },
            timers = {
                { key = "spell_14331", spellNameID = 14331, ids = { 14331 }, noAuto = true, triggerOn = { 14331 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_undead_Baroness_Anastari", name = "Baroness Anastari", npc = "10436",
            aliases = { "Baroness Anastari" },
            tip = "When Anastari possesses an ally, damage the ally until she releases them. Stop as soon as she appears.",
            timers = {
                { key = "spell_17244", first = 7.3, spellNameID = 17244, ids = { 17244 }, triggerOn = { 17244 }, cast = 1.5, kind = "warn", cd = 32.4, pw = 2 },
                { key = "spell_18327", first = 7.3, spellNameID = 18327, ids = { 18327 }, triggerOn = { 18327 }, cast = 1.5, kind = "warn", cd = 15.8, pw = 2 },
                { key = "spell_16867", first = 4.9, spellNameID = 16867, ids = { 16867 }, triggerOn = { 16867 }, cast = 1.5, kind = "warn", cd = 8.5, pw = 2 },
                { key = "spell_16565", spellNameID = 16565, ids = { 16565 }, noAuto = true, triggerOn = { 16565 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_undead_Black_Guard_Swordsmith", name = "Black Guard Swordsmith", npc = "11121",
            aliases = { "Black Guard Swordsmith" },
            timers = {
                { key = "spell_5884", spellNameID = 5884, ids = { 5884 }, noAuto = true, triggerOn = { 5884 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_undead_Nerub_enkan", name = "Nerub'enkan", npc = "10437",
            aliases = { "Nerub'enkan" },
            timers = {
                { key = "spell_16418", spellNameID = 16418, ids = { 16418 }, noAuto = true, triggerOn = { 16418 }, cast = 1.5, kind = "warn" },
                { key = "spell_17235", spellNameID = 17235, ids = { 17235 }, noAuto = true, triggerOn = { 17235 }, cast = 1.5, kind = "warn" },
                { key = "spell_6016", first = 8.0, spellNameID = 6016, ids = { 6016 }, triggerOn = { 6016 }, cast = 1.5, kind = "warn", cd = 8.0, pw = 2 },
                { key = "spell_4962", spellNameID = 4962, ids = { 4962 }, noAuto = true, triggerOn = { 4962 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "strat_undead_Maleki_the_Pallid", name = "Maleki the Pallid", npc = "10438",
            aliases = { "Maleki the Pallid" },
            timers = {
                { key = "spell_16869", spellNameID = 16869, ids = { 16869 }, noAuto = true, triggerOn = { 16869 }, cast = 1.5, kind = "warn" },
                { key = "spell_17503", spellNameID = 17503, ids = { 17503 }, noAuto = true, triggerOn = { 17503 }, cast = 1.5, kind = "warn" },
                { key = "spell_17238", spellNameID = 17238, ids = { 17238 }, noAuto = true, triggerOn = { 17238 }, cast = 1.5, kind = "warn" },
                { key = "spell_17243", spellNameID = 17243, ids = { 17243 }, noAuto = true, triggerOn = { 17243 }, cast = 1.5, kind = "warn" },
                { key = "spell_17620", first = 12.4, spellNameID = 17620, ids = { 17620 }, triggerOn = { 17620 }, cast = 1.5, kind = "warn", cd = 17.0, pw = 2 },
            },
        },
        {
            key = "strat_undead_Ramstein_the_Gorger", name = "Ramstein the Gorger", npc = "10439",
            aliases = { "Ramstein the Gorger" },
            tip = "Keep the tank healthy for Knockout. Stay together for the wave that follows the kill.",
            timers = {
                { key = "spell_17307", spellNameID = 17307, ids = { 17307 }, noAuto = true, triggerOn = { 17307 }, cast = 1.5, kind = "warn" },
                { key = "spell_5568", first = 4.9, spellNameID = 5568, ids = { 5568 }, triggerOn = { 5568 }, cast = 1.5, kind = "warn", cd = 8.5, pw = 2 },
            },
        },
        {
            key = "strat_undead_Baron_Rivendare", name = "Baron Rivendare", npc = "10440",
            aliases = { "Baron Rivendare" },
            tip = "Gather the skeletons and kill them before Rivendare sacrifices them to heal.",
            timers = {
                { key = "spell_17467", spellNameID = 17467, ids = { 17467 }, noAuto = true, triggerOn = { 17467 }, cast = 1.5, kind = "warn" },
                { key = "spell_15708", spellNameID = 15708, ids = { 15708 }, noAuto = true, triggerOn = { 15708 }, cast = 1.5, kind = "warn" },
                { key = "spell_17473", spellNameID = 17473, ids = { 17473 }, noAuto = true, triggerOn = { 17473 }, cast = 1.5, kind = "warn" },
                { key = "spell_15284", spellNameID = 15284, ids = { 15284 }, noAuto = true, triggerOn = { 15284 }, cast = 1.5, kind = "warn" },
                { key = "spell_17393", spellNameID = 17393, ids = { 17393 }, noAuto = true, triggerOn = { 17393 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
addPack({
    key = "ubrs", name = "Upper Spire", short = "Upper Spire", zone = 229, map = 229,
    aliases = { "Upper Spire", "Blackrock Spire" },
    desc = "8 bosses in Upper Spire. Boss alerts come from the journal spell list and reference modules; reference modules give timings for some abilities; the rest alert on cast.",
    encounters = {
        {
            key = "ubrs_Pyroguard_Emberseer", name = "Pyroguard Emberseer", npc = "9816", encounterID = 3062,
            aliases = { "Pyroguard Emberseer" },
            timers = {
                { key = "spell_16079", spellNameID = 16079, ids = { 16079 }, noAuto = true, triggerOn = { 16079 }, cast = 1.5, kind = "warn" },
                { key = "spell_16536", spellNameID = 16536, ids = { 16536 }, noAuto = true, triggerOn = { 16536 }, cast = 1.5, kind = "warn" },
                { key = "spell_16045", spellNameID = 16045, ids = { 16045 }, noAuto = true, triggerOn = { 16045 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ubrs_Solakar_Flamewreath", name = "Solakar Flamewreath", npc = "10264",
            aliases = { "Solakar Flamewreath" },
            timers = {
                { key = "spell_16727", spellNameID = 16727, ids = { 16727 }, noAuto = true, triggerOn = { 16727 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ubrs_Jed_Runewatcher", name = "Jed Runewatcher", npc = "10509",
            aliases = { "Jed Runewatcher" },
            tip = "Check the forge for this rare spawn. Keep casters away from Shield Bash.",
            timers = {
                { key = "spell_11972", spellNameID = 11972, ids = { 11972 }, noAuto = true, triggerOn = { 11972 }, cast = 1.5, kind = "warn" },
                { key = "spell_15749", spellNameID = 15749, ids = { 15749 }, noAuto = true, triggerOn = { 15749 }, cast = 1.5, kind = "warn" },
                { key = "spell_14516", spellNameID = 14516, ids = { 14516 }, noAuto = true, triggerOn = { 14516 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ubrs_Goraluk_Anvilcrack", name = "Goraluk Anvilcrack", npc = "10899",
            aliases = { "Goraluk Anvilcrack" },
            timers = {
                { key = "spell_6253", spellNameID = 6253, ids = { 6253 }, noAuto = true, triggerOn = { 6253 }, cast = 1.5, kind = "warn" },
                { key = "spell_16172", spellNameID = 16172, ids = { 16172 }, noAuto = true, triggerOn = { 16172 }, cast = 1.5, kind = "warn" },
                { key = "spell_15580", spellNameID = 15580, ids = { 15580 }, noAuto = true, triggerOn = { 15580 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ubrs_Gyth", name = "Gyth", npc = "10339",
            aliases = { "Gyth" },
            tip = "Stand to the side of Gyth and keep the breath away from the group. Save cooldowns for Rend.",
            timers = {
                { key = "spell_20712", spellNameID = 20712, ids = { 20712 }, noAuto = true, triggerOn = { 20712 }, cast = 1.5, kind = "warn" },
                { key = "spell_20667", spellNameID = 20667, ids = { 20667 }, noAuto = true, triggerOn = { 20667 }, cast = 1.5, kind = "warn" },
                { key = "spell_18763", spellNameID = 18763, ids = { 18763 }, noAuto = true, triggerOn = { 18763 }, cast = 1.5, kind = "warn" },
                { key = "spell_10101", spellNameID = 10101, ids = { 10101 }, noAuto = true, triggerOn = { 10101 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ubrs_Warchief_Rend_Blackhand", name = "Warchief Rend Blackhand", npc = "10429", encounterID = 3063,
            aliases = { "Warchief Rend Blackhand" },
            tip = "Move out of Whirlwind. The tank may still have Gyth when Rend dismounts.",
            timers = {
                { key = "spell_13736", spellNameID = 13736, ids = { 13736 }, noAuto = true, triggerOn = { 13736 }, cast = 1.5, kind = "warn" },
                { key = "spell_15708", spellNameID = 15708, ids = { 15708 }, noAuto = true, triggerOn = { 15708 }, cast = 1.5, kind = "warn" },
                { key = "spell_15284", spellNameID = 15284, ids = { 15284 }, noAuto = true, triggerOn = { 15284 }, cast = 1.5, kind = "warn" },
                { key = "spell_8269", spellNameID = 8269, ids = { 8269 }, noAuto = true, triggerOn = { 8269 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ubrs_The_Beast", name = "The Beast", npc = "10430", encounterID = 3068,
            aliases = { "The Beast" },
            timers = {
                { key = "spell_14100", spellNameID = 14100, ids = { 14100 }, noAuto = true, triggerOn = { 14100 }, cast = 1.5, kind = "warn" },
                { key = "spell_16785", spellNameID = 16785, ids = { 16785 }, noAuto = true, triggerOn = { 16785 }, cast = 1.5, kind = "warn" },
                { key = "spell_16636", spellNameID = 16636, ids = { 16636 }, noAuto = true, triggerOn = { 16636 }, cast = 1.5, kind = "warn" },
                { key = "spell_16788", spellNameID = 16788, ids = { 16788 }, noAuto = true, triggerOn = { 16788 }, cast = 1.5, kind = "warn" },
                { key = "spell_15570", spellNameID = 15570, ids = { 15570 }, noAuto = true, triggerOn = { 15570 }, cast = 1.5, kind = "warn" },
                { key = "spell_20477", spellNameID = 20477, ids = { 20477 }, noAuto = true, triggerOn = { 20477 }, cast = 1.5, kind = "warn" },
            },
        },
        {
            key = "ubrs_General_Drakkisath", name = "General Drakkisath", npc = "10363", encounterID = 3069,
            aliases = { "General Drakkisath" },
            tip = "Pull one guard away from the general. Have a second player ready to take over during Conflagration.",
            timers = {
                { key = "spell_16805", spellNameID = 16805, ids = { 16805 }, noAuto = true, triggerOn = { 16805 }, cast = 1.5, kind = "warn" },
                { key = "spell_15548", spellNameID = 15548, ids = { 15548 }, noAuto = true, triggerOn = { 15548 }, cast = 1.5, kind = "warn" },
                { key = "spell_15284", spellNameID = 15284, ids = { 15284 }, noAuto = true, triggerOn = { 15284 }, cast = 1.5, kind = "warn" },
                { key = "spell_12097", spellNameID = 12097, ids = { 12097 }, noAuto = true, triggerOn = { 12097 }, cast = 1.5, kind = "warn" },
                { key = "spell_16419", spellNameID = 16419, ids = { 16419 }, noAuto = true, triggerOn = { 16419 }, cast = 1.5, kind = "warn" },
                { key = "spell_16789", spellNameID = 16789, ids = { 16789 }, noAuto = true, triggerOn = { 16789 }, cast = 1.5, kind = "warn" },
                { key = "spell_16790", spellNameID = 16790, ids = { 16790 }, noAuto = true, triggerOn = { 16790 }, cast = 1.5, kind = "warn" },
            },
        },
    },
})
