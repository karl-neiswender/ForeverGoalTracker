"""Where creatures live, for the Gear Planner's drop steps ("Loot Plans: Martyr's Legplates from
Gordok Brute in Dire Maul"). warcraftdb names the creatures that drop an item but not where they
are; QuestieDB (the database the Questie addon reads) has every creature's zone. Its "baked"
.toc stores each creature as base64 CBOR in metadata lines: "## X-Npc-<id>-S" holds the scalar
fields (9 is zoneID, an AreaTable id) and "-7" the spawns, keyed by zone.

Read from the QuestieDB installed beside this checkout (_classic_era_ for Classic Era, _forever_
for Forever). The zones found are kept in tools/npc-zones.csv (committed), so a machine without
Questie still rebuilds the same sources. Zone names come from each client's AreaTable
(wago.tools, as tools/geardb.py reads its tables).
"""
import base64, csv, os, re, struct, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
WOW = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(ROOT))))
CACHE = os.path.join(HERE, ".cache")
KEPT = os.path.join(HERE, "npc-zones.csv")
TOCS = {"classic": os.path.join(WOW, "_classic_era_", "Interface", "AddOns", "QuestieDB", "QuestieDB_Vanilla.toc"),
        "forever": os.path.join(WOW, "_forever_", "Interface", "AddOns", "QuestieDB", "QuestieDB_Forever.toc")}
AREAS = {"classic": "era", "forever": "forever"}
BUILDS = {"era": "1.15.9.70003", "forever": "1.60.1.70532"}


def cbor(data, i=0):
    """A small CBOR reader: what QuestieDB writes (integers, strings, arrays, maps, floats)."""
    head = data[i]; major, info = head >> 5, head & 31; i += 1
    if info < 24:
        val = info
    elif info == 24:
        val = data[i]; i += 1
    elif info == 25:
        val = struct.unpack(">H", data[i:i + 2])[0]; i += 2
    elif info == 26:
        if major == 7:
            return struct.unpack(">f", data[i:i + 4])[0], i + 4
        val = struct.unpack(">I", data[i:i + 4])[0]; i += 4
    elif info == 27:
        if major == 7:
            return struct.unpack(">d", data[i:i + 8])[0], i + 8
        val = struct.unpack(">Q", data[i:i + 8])[0]; i += 8
    else:
        raise ValueError("unsupported CBOR head %d" % head)
    if major == 0:
        return val, i
    if major == 1:
        return -1 - val, i
    if major in (2, 3):
        raw = data[i:i + val]
        return (raw.decode("utf-8", "replace") if major == 3 else raw), i + val
    if major == 4:
        out = []
        for _ in range(val):
            item, i = cbor(data, i); out.append(item)
        return out, i
    if major == 5:
        out = {}
        for _ in range(val):
            k, i = cbor(data, i); v, i = cbor(data, i); out[k] = v
        return out, i
    if major == 7:
        return {20: False, 21: True, 22: None}.get(val), i
    raise ValueError("unsupported CBOR major %d" % major)


def read_toc(path):
    """creature id -> AreaTable zone id, from a QuestieDB baked .toc."""
    meta = {}
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            m = re.match(r"^## X-Npc-(\d+)-(S|7)(?:-(\d+))?: (.*)$", line.rstrip("\n"))
            if m:
                meta[(int(m.group(1)), m.group(2), m.group(3))] = m.group(4)

    def stored(npc, field):
        value = meta.get((npc, field, None))
        chunks = value and re.match(r"^~(\d+)~$", value)
        if chunks:
            value = "".join(meta.get((npc, field, str(n)), "") for n in range(1, int(chunks.group(1)) + 1))
        return value and cbor(base64.b64decode(value))[0]

    zones = {}
    for npc in sorted({k[0] for k in meta}):
        row = stored(npc, "S") or {}
        zone = row.get(9) if isinstance(row, dict) else None
        if not zone:  # no zone of its own: where it spawns
            spawns = stored(npc, "7")
            if isinstance(spawns, dict) and len(spawns) == 1:
                zone = next(iter(spawns))
        if isinstance(zone, int) and zone > 0:
            zones[npc] = zone
    return zones


def area_names(client):
    """AreaTable id -> name, plus Questie's own zone list (l10n.zoneLookup), which names the
    dungeon and subzone ids it uses that the client table leaves out (1585 Blackrock Depths,
    Forever's 16554 Blackmaw Hold)."""
    path = os.path.join(CACHE, "%s-AreaTable.csv" % client)
    if not os.path.exists(path):
        url = "https://wago.tools/db2/AreaTable/csv?build=%s" % BUILDS[client]
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (ForeverGoalTracker npczones)"})
        with urllib.request.urlopen(req, timeout=120) as r, open(path, "wb") as f:
            f.write(r.read())
    names = {}
    flavor = "_classic_era_" if client == "era" else "_forever_"
    lookup = os.path.join(WOW, flavor, "Interface", "AddOns", "Questie", "Localization", "lookups", "lookupZones.lua")
    if os.path.exists(lookup):
        with open(lookup, encoding="utf-8", errors="replace") as f:
            text = f.read()
        text = text[text.find("l10n.zoneLookup"):]  # (not the continents before it)
        for zone_id, name in re.findall(r'\[(\d+)\]\s*=\s*"([^"]+)"', text):
            names.setdefault(int(zone_id), name)
    with open(path, newline="", encoding="utf-8") as f:
        names.update({int(r["ID"]): r["AreaName_lang"] for r in csv.DictReader(f) if r["AreaName_lang"]})
    return names


def load():
    """site -> {creature id: zone name}. From the installed QuestieDB when there is one
    (refreshing tools/npc-zones.csv), else from that file."""
    kept = {"classic": {}, "forever": {}}
    if os.path.exists(KEPT):
        with open(KEPT, newline="", encoding="utf-8") as f:
            for r in csv.reader(f):
                if r and r[0] in kept:
                    kept[r[0]][int(r[1])] = r[2]
    fresh = False
    for site, toc in TOCS.items():
        if os.path.exists(toc):
            names = area_names(AREAS[site])
            kept[site] = {npc: names[z] for npc, z in read_toc(toc).items() if names.get(z)}
            fresh = True
            print("%s: %d creature zones from QuestieDB" % (site, len(kept[site])), flush=True)
    return kept, fresh


def save(kept, used):
    """Keep only the creatures the sources name, so the file stays small."""
    with open(KEPT, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        for site in ("classic", "forever"):
            for npc in sorted(used.get(site, ())):
                if npc in kept[site]:
                    w.writerow([site, npc, kept[site][npc]])
