# Drafts story missions from the owner's ChatGPT scripts (the Chapter 11+ layout: opening cinematic / objectives with
# sub-sections / boss encounter with phases / ending cinematic), one chapter per objective. Env: SRC (json
# {mission: [file, CONST]}), HULL0 (first boss hull index), OUT (json out). Prints a report.
import sys, re, json, os
sys.path.insert(0, "tools/campaign")
import script_parse as sp
SRC = {int(k): tuple(v) for k, v in json.loads(os.environ["SRC"]).items()}
HULLS = ["outer-seal-guardian", "relay-guardian", "archive-warden", "fracture-guardian", "ascendant-construct", "colossus",
         "watcher-sentinel", "research-guardian", "astravore", "lockdown-warden", "fracture-commander", "subject-zero", "fracture-executioner"]
TOPRE = re.compile(r"^(opening cinematic|objective|boss encounter|ending cinematic|final revelation|mission premise|mission overview|mission rewards|rewards|persistent consequences|next mission)", re.I)
SKIP = ("mission premise", "mission overview", "mission rewards", "rewards", "persistent consequences", "next mission")
TARGETS = ["vault-gate", "wl-crater", "sr-vault", "sr-spire", "sr-echo", "sr-fracture"]

def title_of(h):
    h = re.sub(r"^(opening cinematic|ending cinematic|final revelation|boss encounter|objective \d+)\s*[—–:-]\s*", "", h, flags=re.I).strip()
    h = re.sub(r"^boss encounter\s*[—–:-]\s*", "", h, flags=re.I).strip()
    return h.title().replace("'S", "'s").replace("’S", "’s") if h.isupper() else h

def slug(s):
    return re.sub(r"[^a-z0-9]+", "_", s.lower()).strip("_")[:28]

def stage_for(t):
    t = t.lower()
    for k, v in (("boss", "vault"), ("archive", "vault"), ("record", "vault"), ("memory", "memory"), ("testimony", "memory"), ("hear", "memory"),
                 ("observ", "observatory"), ("signal", "observatory"), ("council", "palace"), ("assembly", "palace"), ("settlement", "village"),
                 ("haven", "village"), ("city", "street"), ("habitat", "village"), ("gate", "void"), ("horizon", "void"), ("divide", "void"),
                 ("passage", "tubes"), ("corridor", "tubes"), ("descend", "shaft"), ("beneath", "shaft"), ("defend", "battlefield"),
                 ("survive", "battlefield"), ("stop", "battlefield"), ("combat", "battlefield"), ("enter", "shaft"), ("reach", "desert_road"),
                 ("cross", "desert_road"), ("road", "desert_road"), ("elder", "village"), ("speak", "village"), ("meet", "palace")):
        if k in t:
            return v
    return "memory"

hull_i = int(os.environ.get("HULL0", "0"))
out = ""; stages = {}; bosses = {}; report = []
for mid in sorted(SRC):
    f, const = SRC[mid]
    secs = sp.sections(sp.os.path.join(sp.DOCS, f), mid)
    mtitle = re.split(r"\s*[—:]\s*", secs[0]["title"], maxsplit=1)[1].strip()
    groups = []
    for i, s in enumerate(secs):
        if i == 0:
            continue
        if TOPRE.match(s["title"]) or not groups:
            groups.append([(i, s)])
        else:
            groups[-1].append((i, s))
    chs = []; ti = 0
    for g in groups:
        i0, s0 = g[0]; h = s0["title"]; hl = h.lower()
        if hl.startswith(SKIP) or re.match(r"mission \d+", hl) or hl.strip() == "world fracture" or re.match(r"chapter \d+", hl):
            continue
        t = title_of(h)
        if t.lower() == "opening cinematic":
            t = mtitle
        elif t.lower() in ("ending cinematic", "final revelation"):
            t = mtitle + ": Aftermath"
        inner = re.sub(r"^objective \d+\s*[—–:-]\s*", "", hl)
        is_boss = hl.startswith("boss encounter") or inner.startswith("boss encounter") or \
            any(re.match(r"(boss\s+)?phase\s*(one|two|three|\d)|boss\s*[—:-]", s["title"], re.I) for _, s in g[1:])
        combat_re = r"combat|enemies|encounter:|wave "
        main = [str(i) for i, s in g if s["lines"] and (i == i0 or not re.search(combat_re, s["title"], re.I))]
        combat = [str(i) for i, s in g[1:] if s["lines"] and re.search(combat_re, s["title"], re.I)]
        if hl.startswith(("opening cinematic", "ending cinematic", "final revelation")):
            if main:
                chs.append(dict(t=t, kind="cutscene", open=",".join(main)))
        elif is_boss:
            t = re.sub(r"^boss encounter\s*[—–:-]\s*", "", t, flags=re.I).strip()
            t = re.sub(r"^(defeat|confront|stop|face)\s+", "", t, flags=re.I).strip()
            t = t[:1].upper() + t[1:]
            phases = [str(i) for i, s in g[1:] if s["lines"]]
            hull = HULLS[hull_i % len(HULLS)]; hull_i += 1
            bid = "%d-%s" % (mid, slug(t).replace("_", "-"))
            bosses[bid] = hull
            chs.append(dict(t=t, kind="boss", boss=bid, boss_name=t, label="Defeat " + t, open=str(i0) if s0["lines"] else "",
                            radio=",".join(phases[:-1]), close=phases[-1] if phases else ""))
        else:
            tl = t.lower()
            if re.match(r"(meet|hear|speak|find |the truth|discover|witness|view|locate|enter the traveler)", tl) or re.search(r"testimony$|recording$", tl):
                if main or combat:
                    chs.append(dict(t=t, kind="cutscene", open=",".join(main + combat)))
                continue
            if re.match(r"(defend|survive|stop|confront|protect|secure)", tl):
                d = dict(kind="survive", amount=75)
            elif re.match(r"(reach|enter|cross|return|descend|follow|establish|travel)", tl):
                d = dict(kind="reach", to=TARGETS[ti % 6]); ti += 1
            elif re.match(r"(restore|stabilize|reconstruct|separate|acknowledge|repair)", tl):
                d = dict(kind="hack", amount=3)
            else:
                d = dict(kind="trace", to=TARGETS[ti % 6]); ti += 1
            d.update(t=t, label=t, close=",".join(main))
            if combat and d["kind"] != "survive":
                chs.append(d)
                chs.append(dict(t=t + " — Combat", kind="survive", amount=60, label="Survive the attack", radio=",".join(combat)))
            else:
                if combat:
                    d["radio"] = ",".join(combat)
                chs.append(d)
    out += "    # =========================================================================================== MISSION %d\n" % mid
    out += '    {"id": "%d", "title": %r, "region": %r, "world": "wastelands",\n     "beat": "Story mission (the owner\'s conversation scripts)", "chapters": [\n' % (mid, mtitle, mtitle)
    seen = set()
    for k, c in enumerate(chs):
        cid = "%d%s" % (mid, "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[k])
        mus = slug(c["t"]) or "cue"
        while mus in seen:
            mus += "_b"
        seen.add(mus)
        parts = ['"id": "%s"' % cid, '"title": %r' % c["t"], '"location": %r' % mtitle.upper(), '"kind": "%s"' % c["kind"]]
        if k == 0:
            parts.append('"start": "wl-old-highway"')
        for key in ("to", "amount", "label", "boss", "boss_name"):
            if key in c:
                parts.append('"%s": %r' % (key, c[key]))
        parts.append('"music": "%s_%d"' % (mus, mid))
        for key in ("open", "radio", "close"):
            v = c.get(key)
            parts.append('"%s": %s' % (key, ('R(%d, "%s", %s)' % (mid, v, const)) if v else "[]"))
        out += "        {" + ", ".join(parts) + "},\n"
        stages[cid] = stage_for(c["t"] + " " + c["kind"])
        report.append("%s %-9s %-50s open=%s radio=%s close=%s" % (cid, c["kind"], c["t"][:50], c.get("open", ""), c.get("radio", ""), c.get("close", "")))
    out += "    ]},\n"
print("\n".join(report))
json.dump({"out": out, "stages": stages, "bosses": bosses, "hull_next": hull_i}, open(os.environ["OUT"], "w"))
