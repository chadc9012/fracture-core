"""HEISTS (review step 4b, Dec 25): multi-stage jobs against the Grand Casino in Neon City — case it, take the security
nodes, crack the vault, hold the getaway. They carry no spoken lines (the fixer's brief, the approach choice — GHOST /
NETRUN / LOUD — the bonuses, the rank and the chest all come from the ops layer, scripts/mission/ops.gd, over each
chapter); the stages are the heist. Three tiers, each opened by a later main mission and harder than the last."""
CATEGORY = "heist"

def _ch(mid, letter, title, kind, label, **kw):
    c = {"id": "%s%s" % (mid, letter), "title": title, "location": kw.pop("location", "NEON CITY — THE GRAND CASINO"),
         "kind": kind, "label": label, "open": [], "close": []}
    c.update(kw)
    return c

MISSIONS = [
    {"id": "H01", "title": "Glass Ceiling", "giver": "ROOK", "region": "Neon City", "world": "neon-city", "after": "18",
     "beat": "A first job on the Grand Casino: in through the service door, out with the night's float", "chapters": [
        _ch("H01", "A", "Case the Joint", "reach", "Reach the casino's service entrance", start="neon-mods", to="neon-underground"),
        _ch("H01", "B", "Blind the Floor", "hack", "Tap the three floor security nodes", amount=3),
        _ch("H01", "C", "The Vault", "hack", "Crack the count-room vault", amount=1, location="NEON CITY — THE GRAND CASINO VAULT"),
        _ch("H01", "D", "The Getaway", "survive", "Hold the loading dock until the van arrives", amount=45)]},
    {"id": "H02", "title": "The Penthouse Ledger", "giver": "ROOK", "region": "Neon City", "world": "neon-city", "after": "40",
     "beat": "The house keeps two sets of books; the real one is in the penthouse safe", "chapters": [
        _ch("H02", "A", "Dress Code", "reach", "Get inside through the staff entrance", start="neon-mods", to="neon-dealer"),
        _ch("H02", "B", "Kill the Cameras", "hack", "Take the two camera hubs", amount=2),
        _ch("H02", "C", "Up the Service Lift", "kills", "Clear the guards on the way up", amount=10),
        _ch("H02", "D", "The Safe", "hack", "Crack the penthouse safe", amount=1, location="NEON CITY — THE PENTHOUSE"),
        _ch("H02", "E", "Rooftop Pad", "survive", "Hold the roof pad until the lift-out", amount=60)]},
    {"id": "H03", "title": "Last Chip on the Table", "giver": "ROOK", "region": "Neon City", "world": "neon-city", "after": "66",
     "beat": "The whole house at once: every floor, the vault and the clock", "chapters": [
        _ch("H03", "A", "The Long Con", "reach", "Walk in through the front doors", start="neon-mods", to="neon-underground"),
        _ch("H03", "B", "Cut the Power", "hack", "Take the three power relays", amount=3),
        _ch("H03", "C", "House Security", "kills", "Clear the floor security", amount=14),
        _ch("H03", "D", "Open the Vault", "hack", "Crack the main vault", amount=1, location="NEON CITY — THE GRAND CASINO VAULT"),
        _ch("H03", "E", "Out the Back", "trace", "Carry the take to the service tunnel", to="neon-dealer"),
        _ch("H03", "F", "Last Stand", "survive", "Hold the tunnel mouth until the van is clear", amount=75)]},
]
