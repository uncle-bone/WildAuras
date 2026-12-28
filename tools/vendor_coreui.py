#!/usr/bin/env python3
"""Vendor the FojjiCore 4.1.39 core, Dungeon Journal, BiS and Codex into
WildAuras/UI as a rebranded, single-namespace interface layer.

Usage: python tools/vendor_coreui.py [path/to/FojjiCore-4.1.39.zip]
Source may also be an already extracted folder that contains FojjiCore/.
"""
import os, re, shutil, sys, tempfile, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DEST = os.path.join(ROOT, "WildAuras", "UI")

# Directories under FojjiCore/textures that none of the four vendored parts use.
SKIP_TEX = {
    "BTTV+FFZ", "GuildEmotes", "MemeArt", "Naxx Pack Icons", "Pepes",
    "TBC Icon", "Throne of Thunder",
}

# Root files of the core that the Forever (Camelot) TOC does not load.
SKIP_CORE_ROOT = {
    "SpeedrunBackend.lua", "Sync.lua", "Timers.lua", "Scripts.lua", "Bindings.xml",
}

CORE_CAMELOT = [
    "libs\\LibStub\\LibStub.lua",
    "libs\\CallbackHandler-1.0\\CallbackHandler-1.0.xml",
    "libs\\LibSharedMedia-3.0\\lib.xml",
    "libs\\LibDataBroker-1.1\\LibDataBroker-1.1.lua",
    "libs\\LibDBIcon-1.0\\LibDBIcon-1.0.lua",
    "Locale.lua", "Locale\\zhCN.lua", "Locale\\zhTW.lua", "Locale\\koKR.lua",
    "Locale\\ruRU.lua", "Locale\\frFR.lua", "Profile.lua",
    "Forever\\Backend.lua", "Media.lua", "Tooltips.lua", "Keys.lua", "Inflate.lua",
    "Movers.lua", "Perf.lua", "Forever\\Scripts.lua", "Items.lua", "Messages.lua",
    "Forever\\Spec.lua", "Forever\\Sync.lua", "Forever\\Linked.lua",
    "Forever\\Timers.lua", "VoicePacks.lua", "SoundFiles.lua", "OptionsMenu.lua",
    "UIKit.lua", "Search.lua", "Skin.lua", "VersionCheck.lua", "Options.lua",
    "WhatsNew.lua", "Vendor.lua", "Guild.lua", "GuildUI.lua", "QoL.lua",
    "Graphics.lua", "QoLPage.lua",
]
DJ_FILES = [
    "Init.lua", "Locale.lua", "Codec.lua", "Data\\Charts.lua", "Data\\Dungeons.lua",
    "Data\\Raids.lua", "Data\\Entrances.lua", "Data\\Themes.lua", "Data\\Quests.lua",
    "Data\\Chains.lua", "Data\\QuestInfo.lua", "Data\\Items.lua", "Data\\Givers.lua",
    "Data\\QuestStarts.lua", "Data\\Skyborne.lua", "Data\\Ferries.lua", "Data\\Guides.lua",
    "Data\\Tier05.lua", "Data\\BloodOfHeroes.lua", "Data\\Books.lua", "Store.lua",
    "Lookup.lua", "Comm.lua", "Quests.lua", "Party.lua", "Pins.lua", "Beam.lua",
    "Way.lua", "Routes.lua", "Runs.lua", "QuestTrack.lua", "Kit.lua", "Chart.lua",
    "QuestList.lua", "PartyGrid.lua", "BossList.lua", "RouteList.lua", "Clears.lua",
    "ClearBoard.lua", "Journal.lua", "WorldLayer.lua", "Waypoints.lua", "SkyPage.lua",
    "Ferry.lua", "Nodes.lua", "InstanceMap.lua", "Dock.lua", "Pocket.lua", "Guide.lua",
    "Tier05.lua", "Extras.lua", "Levelling.lua", "Characters.lua", "GoldRate.lua",
    "QuestItems.lua",
]
BIS_FILES = [
    "Gear.lua", "GearStats.lua", "EnchantData.lua", "Enchants.lua", "GearPreRaid.lua",
    "Vendors.lua", "VendorCosts.lua", "WorldDrops.lua", "SimsSets.lua",
    "GearSuggest.lua", "Upgrades.lua", "Stage.lua", "Board.lua",
]
CODEX_FILES = [
    "Codex.lua", "Words.lua", "Find.lua", "View.lua", "Data.lua", "Raids.lua",
    "Sources.lua", "Checked.lua",
]


def replace_all(text, pairs, counts):
    for old, new in pairs:
        if old in text:
            counts[old] = counts.get(old, 0) + text.count(old)
            text = text.replace(old, new)
    return text


def main():
    src_arg = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "FojjiCore-4.1.39.zip")
    tmp = None
    if os.path.isdir(src_arg):
        src = src_arg
    else:
        tmp = tempfile.mkdtemp(prefix="wa_vendor_")
        with zipfile.ZipFile(src_arg) as zf:
            zf.extractall(tmp)
        src = tmp
        inner = os.path.join(tmp, "FojjiCore-4.1.39")
        if not os.path.isdir(os.path.join(src, "FojjiCore")) and os.path.isdir(inner):
            src = inner
    if not os.path.isdir(os.path.join(src, "FojjiCore")):
        sys.exit("FojjiCore source not found under " + src)

    if os.path.isdir(DEST):
        shutil.rmtree(DEST)
    os.makedirs(DEST)
    ui = DEST

    # --- copy core ---------------------------------------------------------
    core_src = os.path.join(src, "FojjiCore")
    core_dst = os.path.join(ui, "core")
    shutil.copytree(core_src, core_dst, ignore=shutil.ignore_patterns("*.toc", "LICENSE.txt"))
    for name in SKIP_CORE_ROOT:
        p = os.path.join(core_dst, name)
        if os.path.isfile(p):
            os.remove(p)
    tex_dst = os.path.join(core_dst, "textures")
    for d in os.listdir(tex_dst):
        if d in SKIP_TEX and os.path.isdir(os.path.join(tex_dst, d)):
            shutil.rmtree(os.path.join(tex_dst, d))

    for folder, files in (("FojjiCore_DungeonJournal", DJ_FILES), ("FojjiCore_BiS", BIS_FILES), ("FojjiCore_Codex", CODEX_FILES)):
        short = {"FojjiCore_DungeonJournal": "dj", "FojjiCore_BiS": "bis", "FojjiCore_Codex": "codex"}[folder]
        s = os.path.join(src, folder)
        d = os.path.join(ui, short)
        shutil.copytree(s, d, ignore=shutil.ignore_patterns("*.toc"))
        for rel in files:
            if not os.path.isfile(os.path.join(d, rel)):
                sys.exit("missing vendored file: %s/%s" % (short, rel))

    # --- notices -----------------------------------------------------------
    lic = os.path.join(core_src, "LICENSE.txt")
    if os.path.isfile(lic):
        with open(lic, "r", encoding="utf-8", errors="replace") as f:
            lic_text = f.read()
    else:
        lic_text = ""
    notice = (
        "WildAuras UI layer - third-party notices\n"
        "=========================================\n\n"
        "The files under WildAuras/UI/ are adapted from the FojjiCore 4.1.39 suite\n"
        "(core interface, Dungeon Journal, BiS Manager and Codex), renamed and\n"
        "restyled for WildAuras. They are used under the MIT licence below.\n\n"
        + lic_text.strip() + "\n\n"
        "Additional credits carried from the upstream Dungeon Journal manifest:\n"
        "  - City of Dalaran boss positions from Naowh Forever: Dungeon Journal, by Naowh.\n"
        "  - Minimap herb and ore icons inspired by NodeSight's discovery, by Krelock.\n"
        "  - Dungeon maps drawn by Santiago Reyes (@SR433_20 on X).\n"
        "  - Quest starters, drop sources, quest XP and boss loot from QuestieDB, by the Questie team.\n"
        "  - Skyborne leyline and convergence locations from Skyborne Leyline & Convergence Marker,\n"
        "    by tr0tsky (MIT licence).\n"
    )
    with open(os.path.join(ui, "THIRD_PARTY_NOTICES.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write(notice)

    # --- rename files / dirs containing the old brand ----------------------
    for dirpath, dirnames, filenames in os.walk(ui, topdown=False):
        for name in filenames + dirnames:
            new = name.replace("FojjiIcons", "WildIcons").replace("Fojji", "Wild").replace("fojji", "wild")
            if new != name:
                os.rename(os.path.join(dirpath, name), os.path.join(dirpath, new))

    # --- text replacements -------------------------------------------------
    pairs = [
        ("Interface\\\\AddOns\\\\FojjiCore\\\\", "Interface\\\\AddOns\\\\WildAuras\\\\UI\\\\core\\\\"),
        ("Interface\\AddOns\\FojjiCore\\", "Interface\\AddOns\\WildAuras\\UI\\core\\"),
        ("Interface/AddOns/FojjiCore/", "Interface/AddOns/WildAuras/UI/core/"),
        ("FojjiIcons", "WildIcons"),
        ("FojjiCore_DungeonJournal", "WildAurasDJ"),
        ("FojjiCore_BiS", "WildAurasBiS"),
        ("FojjiCore_Codex", "WildAurasCodex"),
        ("FojjiCore_SpellRanks", "WildAurasSpellRanks"),
        ("FojjiCore_Games", "WildAurasGames"),
        ("FojjiCore_Professions", "WildAurasProfessions"),
        ("FojjiCore_Battlegrounds", "WildAurasBattlegrounds"),
        ("FojjiCore_RaidTools", "WildAurasRaidTools"),
        ("FojjiCore_VoicePacks", "WildAurasVoicePacks"),
        ("FojjiCoreNS", "WildAurasNS"),
        ("FojjiCoreDB", "WildAurasUIDB"),
        ("FojjiCore_Version", "WildAurasUI_Version"),
        ("FojjiCore", "WildAuras"),
        ("FOJJI", "WILD"),
        ("Fojji", "Wild"),
        ("fojji", "wild"),
    ]
    counts = {}
    changed = 0
    for dirpath, _, filenames in os.walk(ui):
        for name in filenames:
            if not name.lower().endswith((".lua", ".xml")):
                continue
            p = os.path.join(dirpath, name)
            with open(p, "rb") as f:
                raw = f.read()
            text = raw.decode("utf-8", errors="surrogateescape")
            new = replace_all(text, pairs, counts)
            if new != text:
                changed += 1
                with open(p, "wb") as f:
                    f.write(new.encode("utf-8", errors="surrogateescape"))
    print("text files rewritten:", changed)
    for k, v in counts.items():
        print("  %-34s %d" % (k, v))
    leftover = []
    for dirpath, _, filenames in os.walk(ui):
        for name in filenames:
            if name.lower().endswith((".lua", ".xml")):
                p = os.path.join(dirpath, name)
                with open(p, "rb") as f:
                    if re.search(rb"fojji", f.read(), re.I):
                        leftover.append(p)
    if leftover:
        sys.exit("brand leftovers: " + ", ".join(leftover))

    # --- write the toc include list ---------------------------------------
    lines = ["# --- WildAuras UI layer: themed interface, Dungeon Journal, BiS Manager and Codex ---"]
    for prefix, files in (("UI\\core\\", CORE_CAMELOT), ("UI\\dj\\", DJ_FILES), ("UI\\bis\\", BIS_FILES), ("UI\\codex\\", CODEX_FILES)):
        for rel in files:
            p = os.path.join(ui, *([prefix.strip("\\").split("\\")[1]] + rel.split("\\")))
            if not os.path.isfile(p):
                sys.exit("toc entry missing on disk: " + p)
            lines.append(prefix + rel)
    with open(os.path.join(HERE, "ui_toc_entries.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("toc entries:", len(lines) - 1)
    if tmp:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
