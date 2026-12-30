"""Builders for the regional side missions (Dec 30, owner: "spread out side missions and other quest" - 12 a map at
least for the thin maps). Dialogue is written as "SPEAKER| text" strings: N = NOVA, P = the operator (PLAYER)."""
N_, P_ = "NOVA", "PLAYER"
CATEGORY = "event"      # only a default: every regional mission names its own


def lines(*raw):
    out = []
    for r in raw:
        sp, text = r.split("| ", 1)
        out.append((N_ if sp == "N" else P_ if sp == "P" else sp, text))
    return out


def ch(kind, title, loc, label, open_=(), close=(), **kw):
    c = {"kind": kind, "title": title, "location": loc, "label": label, "open": lines(*open_), "close": lines(*close)}
    c.update(kw)
    return c


def mission(mid, title, category, giver, region, world, after, beat, chapters):
    for i, c in enumerate(chapters):
        c["id"] = "%s%s" % (mid, "ABCDEF"[i])
    return {"id": mid, "title": title, "category": category, "giver": giver, "region": region, "world": world,
            "after": after, "beat": beat, "chapters": chapters}
