#!/usr/bin/env python3
"""Build GearBonuses.lua: the random bonuses ("of the Eagle", "of the Monkey") an item can roll.

The client tables mark items that roll a random bonus (ItemSparse RandomSelect), but which
bonuses a given item can roll, and how often, is decided by the server. classic.warcraftdb.com
lists them per item (its Random Enchantments tab: the bonus's ItemRandomProperties id, name,
stats and chance). Forever's site has no such tab and Forever's own tables no RandomSelect, so
Forever uses Classic's lists for Classic items (the planner marks them Unconfirmed there).

Responses are cached in tools/.cache/warcraftdb/classic-random (ignored), one JSON file per
item, so a rerun only fetches what is missing. Delete the folder to refresh.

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
    (r"^Healing Spells$", "H"), (r"^Healing$", "H"),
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
    print("wrote %s: %d items, %d bonuses" % (os.path.relpath(OUT, ROOT), len(lines), len(bonuses)))
    if unknown:
        print("shown, not ranked: " + "; ".join(sorted(unknown)[:40]))


if __name__ == "__main__":
    ids = random_items()
    if "--offline" not in sys.argv:
        fetch_all(ids)
    write(ids)
