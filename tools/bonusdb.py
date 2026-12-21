#!/usr/bin/env python3
"""Build GearBonuses.lua: the random bonuses ("of the Eagle", "of the Monkey") an item can roll.

The client tables mark items that roll a random bonus (ItemSparse RandomSelect), but which
bonuses a given item can roll, and how often, is decided by the server. classic.warcraftdb.com
lists them per item (its Random Enchantments tab: the bonus's ItemRandomProperties id, name,
stats and chance). Forever's site has no such tab and Forever's own tables no RandomSelect, so
Forever uses Classic's lists for Classic items (the planner marks them Unconfirmed there).

Forever replaced Classic's random bonuses with the modern game's bonus lists, and its client
tables hold them all (Karl, 2026-12-08: "Twilight Cape of the Prophet" was missing from the
planner). ItemXBonusTree gives an item its pool (a bonus tree), ItemBonusTreeNode the tree's
lists, ItemBonus a list's name (type 5, an ItemNameDescription "of the Prophet") and stats
(type 2: stat id, share of the item's budget in 1/10000), the way geardb.py reads Forever's
item stats. Forever's links carry the list id. The server keeps the odds, and Forever's site
has no Random Enchantments tab, so Forever's pools have none. Checked against Classic's lists
on the items both have: 95% of the stats land in Classic's range for that bonus.

Responses are cached in tools/.cache/warcraftdb/classic-random (ignored), one JSON file per
item, so a rerun only fetches what is missing. Delete the folder to refresh. Forever's client
tables are cached in tools/.cache as forever-<table>.csv (geardb.py clears them on a new build).

    python3 tools/bonusdb.py            fetch what is missing, then write GearBonuses.lua
    python3 tools/bonusdb.py --offline  write GearBonuses.lua from the cache only
"""
import csv
import json
import os
import re
import sys
import threading
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sourcedb  # noqa: E402  (its get(), the planner's item list and the site's address)

ROOT = sourcedb.ROOT
OUT = os.path.join(ROOT, "GearBonuses.lua")
API = sourcedb.SITES["classic"][0]
CACHE = os.path.join(ROOT, "tools", ".cache", "warcraftdb", "classic-random")
SPARSE = os.path.join(ROOT, "tools", ".cache", "era-ItemSparse.csv")
WORKERS, SPACING = 4, 0.25

# Rolls rarer than this are left out: a set should not plan around a 0.1% bonus.
MIN_CHANCE = 1.0

# The site's stat words, as GearData's stat codes (the planner ranks and totals by these).
# Anything else (resistances, a school's spell damage, Beast Slaying) is shown, not ranked.
CODES = [
    (r"^Agility$", "a"), (r"^Strength$", "s"), (r"^Stamina$", "t"), (r"^Intellect$", "i"),
    (r"^Spirit$", "p"), (r"^Attack Power$", "A"), (r"^Defense$", "d"),
    (r"^Damage and Healing Spells$", "SH"), (r"^Spell Damage and Healing$", "SH"),
    (r"^Healing Spells$", "H"), (r"^Healing$", "H"), (r"^mana every 5 sec\.$", "m"),
]


def random_items():
    """Classic items in the planner (GearData statuses 0 and 1) that roll a random bonus."""
    rolls = set()
    with open(SPARSE, encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if row.get("RandomSelect", "0") not in ("0", ""):
                rolls.add(int(row["ID"]))
    return sorted(i for i, status in sourcedb.items() if status in (0, 1) and i in rolls)


def fetch(item_id):
    path = os.path.join(CACHE, "%d.json" % item_id)
    if os.path.exists(path):
        return
    rows, page = [], 1
    while True:
        data = sourcedb.get("%s%d/tab/random-enchantments?page=%d" % (API, item_id, page))
        time.sleep(SPACING)
        rows += (data or {}).get("rows") or []
        if not data or page >= (data.get("pages") or 1):
            break
        page += 1
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump({"id": item_id, "rows": rows}, f, ensure_ascii=False)
    os.replace(tmp, path)


def fetch_all(ids):
    os.makedirs(CACHE, exist_ok=True)
    todo = [i for i in ids if not os.path.exists(os.path.join(CACHE, "%d.json" % i))]
    print("random bonuses: %d items, %d to fetch" % (len(ids), len(todo)), flush=True)
    done, lock, start = [0], threading.Lock(), time.time()

    def work(i):
        fetch(i)
        with lock:
            done[0] += 1
            if done[0] % 250 == 0:
                print("  %d/%d (%.0fs)" % (done[0], len(todo), time.time() - start), flush=True)

    with ThreadPoolExecutor(WORKERS) as pool:
        for _ in pool.map(work, todo):
            pass


def codes(stats):
    """'+3 Agility, +3 Stamina' -> 'a3t3' (only the stats the planner ranks by)."""
    out = []
    for part in re.split(r",\s*| and (?=\+)", stats):
        m = re.match(r"^\+(\d+)%?\s+(.+?)\s*$", part.strip())
        if not m:
            continue
        for pattern, code in CODES:
            if re.match(pattern, m.group(2)):
                out += [c + m.group(1) for c in code]
                break
    return "".join(out)


def clean(text):
    return text.replace("|", "/").replace("\n", " ").strip()


# ---- Forever: its own bonus lists, from the client tables ----
TABLES = os.path.join(ROOT, "tools", ".cache")
# Forever's stat ids, as the game words them on a bonus and as GearData's stat codes ("" shown, not ranked)
FOREVER_STATS = {
    3: ("Agility", "a"), 4: ("Strength", "s"), 5: ("Intellect", "i"), 6: ("Spirit", "p"), 7: ("Stamina", "t"),
    12: ("Defense", "d"), 38: ("Attack Power", "A"), 41: ("Healing Spells", "H"), 42: ("Spell Damage", "S"),
    45: ("Damage and Healing Spells", "SH"), 43: ("mana every 5 sec.", "m"), 46: ("health every 5 sec.", ""),
    51: ("Fire Resistance", ""), 52: ("Frost Resistance", ""), 54: ("Shadow Resistance", ""),
    55: ("Nature Resistance", ""), 56: ("Arcane Resistance", ""),
    84: ("Holy Spell Damage", ""), 85: ("Fire Spell Damage", ""), 86: ("Nature Spell Damage", ""),
    87: ("Frost Spell Damage", ""), 88: ("Shadow Spell Damage", ""), 89: ("Arcane Spell Damage", ""),
}
# as geardb.py: the budget column by quality, and by the item's InventoryType
BUDGET_SLOT = {1: 0, 5: 0, 7: 0, 17: 0, 20: 0, 3: 1, 6: 1, 8: 1, 10: 1, 12: 1,
               2: 2, 9: 2, 11: 2, 14: 2, 16: 2, 23: 2, 13: 3, 21: 3, 22: 3, 15: 4, 25: 4, 26: 4, 28: 4}


def table(client, name):
    """A client table as a list of rows, downloaded once per build like geardb.py's."""
    path = os.path.join(TABLES, "%s-%s.csv" % (client, name))
    if not os.path.exists(path):
        with open(os.path.join(TABLES, "%s-build.txt" % client)) as f:
            build = f.read().strip()
        url = "https://wago.tools/db2/%s/csv?build=%s" % (name, build)
        print("downloading", url, file=sys.stderr)
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (ForeverGoalTracker bonusdb)"})
        with urllib.request.urlopen(req, timeout=120) as r:
            data = r.read()
        if data.startswith(b"{"):
            raise SystemExit("wago.tools has no %s for build %s: %s" % (name, build, data[:200]))
        with open(path, "wb") as f:
            f.write(data)
        time.sleep(1.5)
    with open(path, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def forever_pools():
    """{list id: (name, [(stat id, share)])}, {tree id: [list ids]}, {item id: (budget, tree id)}."""
    names = {r["ID"]: r["Description_lang"] for r in table("forever", "ItemNameDescription")}
    rows = {}
    for r in table("forever", "ItemBonus"):
        rows.setdefault(int(r["ParentItemBonusListID"]), []).append(r)
    lists = {}
    for lid, parts in rows.items():
        name = [names.get(p["Value_0"], "") for p in parts if p["Type"] == "5"]
        stats = [(int(p["Value_0"]), int(p["Value_1"])) for p in parts if p["Type"] == "2"]
        if name and name[0].startswith("of ") and stats:
            lists[lid] = (clean(name[0]), stats)
    trees = {}
    for r in table("forever", "ItemBonusTreeNode"):
        lid = int(r["ChildItemBonusListID"])
        if lid in lists:
            trees.setdefault(int(r["ParentItemBonusTreeID"]), []).append(lid)
    sparse = {r["ID"]: r for r in table("era", "ItemSparse")}
    sparse.update({r["ID"]: r for r in table("forever", "ItemSparse")})  # Forever's own version first
    budgets = {r["ID"]: r for r in table("forever", "RandPropPoints")}
    planner = {i for i, status in sourcedb.items() if status in (1, 2, 3)}
    items = {}
    for r in table("forever", "ItemXBonusTree"):
        item, tree = int(r["ItemID"]), int(r["ItemBonusTreeID"])
        row = sparse.get(r["ItemID"])
        if item not in planner or tree not in trees or not row:
            continue
        column = {4: "Epic", 5: "Epic", 3: "Superior"}.get(int(row["OverallQualityID"]), "Good")
        slot, level = BUDGET_SLOT.get(int(row["InventoryType"])), budgets.get(row["ItemLevel"])
        if slot is None or not level:
            continue
        items[item] = (float(level["%sF_%d" % (column, slot)]), tree)
    used = {t for _, t in items.values()}
    trees = {t: sorted(set(ls)) for t, ls in trees.items() if t in used}
    lists = {lid: v for lid, v in lists.items() if any(lid in ls for ls in trees.values())}
    return lists, trees, items


def write_forever(f):
    lists, trees, items = forever_pools()
    unknown = set()
    f.write("-- WoW Forever's own bonuses, from its client tables (no odds: the server keeps them).\n")
    f.write("-- GEARBONUSES_FOREVER line: bonus list id|name|share:stat:codes,... (share of the item's\n")
    f.write("-- budget in 1/10000; the stat as the game words it; GearData's stat codes, empty when shown only).\n")
    f.write("-- GEARBONUSPOOLS_FOREVER line: pool (bonus tree) id|bonus list ids.\n")
    f.write("-- GEARBONUSITEMS_FOREVER line: item id|budget (its level, quality and slot)|pool id.\n")
    f.write("FGT.GEARBONUSES_FOREVER = [==[\n")
    for lid in sorted(lists):
        name, stats = lists[lid]
        parts = []
        for stat, share in stats:
            if stat not in FOREVER_STATS:
                unknown.add(stat)
                continue
            label, code = FOREVER_STATS[stat]
            parts.append("%d:%s:%s" % (share, label, code))
        f.write("%d|%s|%s\n" % (lid, name, ",".join(parts)))
    f.write("]==]\n")
    f.write("FGT.GEARBONUSPOOLS_FOREVER = [==[\n")
    for t in sorted(trees):
        f.write("%d|%s\n" % (t, ",".join(str(lid) for lid in trees[t])))
    f.write("]==]\n")
    f.write("FGT.GEARBONUSITEMS_FOREVER = [==[\n")
    for item in sorted(items):
        f.write("%d|%s|%d\n" % (item, ("%.4f" % items[item][0]).rstrip("0").rstrip("."), items[item][1]))
    f.write("]==]\n")
    print("Forever: %d items, %d pools, %d bonuses" % (len(items), len(trees), len(lists)))
    if unknown:
        print("Forever stat ids left out (add them to FOREVER_STATS): %s" % sorted(unknown))


def write(ids):
    bonuses, lines, unknown = {}, [], set()
    for item_id in ids:
        path = os.path.join(CACHE, "%d.json" % item_id)
        if not os.path.exists(path):
            continue
        with open(path, encoding="utf-8") as f:
            rows = json.load(f)["rows"]
        kept = []
        for row in rows:
            if row.get("type", 0) != 0 or (row.get("chance") or 0) < MIN_CHANCE or not row.get("enchant_id"):
                continue
            bid = int(row["enchant_id"])
            stats = clean(row.get("stats") or "")
            bonuses[bid] = (clean(row.get("name") or ""), stats, codes(stats))
            if stats and not bonuses[bid][2]:
                unknown.add(stats)
            kept.append((bid, row["chance"]))
        if kept:
            kept.sort(key=lambda r: (-r[1], r[0]))
            lines.append("%d|%s" % (item_id, ",".join("%d:%s" % (b, ("%.1f" % c).rstrip("0").rstrip(".")) for b, c in kept)))
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("-- Generated by tools/bonusdb.py from classic.warcraftdb.com; do not edit by hand.\n")
        f.write("-- The random bonuses Classic items roll (\"of the Eagle\"), %.0f%% or likelier.\n" % MIN_CHANCE)
        f.write("-- GEARBONUSES line: bonus id|name|stats as the game shows them|stat codes (GearData's).\n")
        f.write("-- GEARBONUSITEMS line: item id|bonus id:chance %, likeliest first.\n")
        f.write("local _, FGT = ...\n")
        f.write("FGT.GEARBONUSES = [==[\n")
        for bid in sorted(bonuses):
            f.write("%d|%s|%s|%s\n" % ((bid,) + bonuses[bid]))
        f.write("]==]\n")
        f.write("FGT.GEARBONUSITEMS = [==[\n")
        f.write("\n".join(lines) + "\n")
        f.write("]==]\n")
        write_forever(f)
    print("wrote %s: %d items, %d bonuses" % (os.path.relpath(OUT, ROOT), len(lines), len(bonuses)))
    if unknown:
        print("shown, not ranked: " + "; ".join(sorted(unknown)[:40]))


if __name__ == "__main__":
    ids = random_items()
    if "--offline" not in sys.argv:
        fetch_all(ids)
    write(ids)
