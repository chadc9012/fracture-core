"""A three-beat side mission in one call (Jan 1 2027, the nine small maps): the giver asks (talk), the work (any one kind),
the giver is told (talk). Each part is a tuple so a map's whole list reads as a table:
  A = (chapter title, location, label, open lines, close lines, start POI)      the giver's ask, played where the giver stands
  M = (kind, chapter title, location, label, open lines, close lines, {kwargs})  kills / survive / trace / reach / hack / drive
  T = (chapter title, location, label, close lines, end POI)                     the giver is told; the mission ends there"""
from regional_common import *


def Q(R, W, mid, title, cat, giver, after, beat, A, M, T):
    kind, mt, ml, mlab, mo, mc, mk = M
    return mission(mid, title, cat, giver, R, W, after, beat, [
        ch("talk", A[0], A[1], A[2], A[3], A[4], who=giver, start=A[5]),
        ch(kind, mt, ml, mlab, mo, mc, **mk),
        ch("talk", T[0], T[1], T[2], [], T[3], who=giver, to=T[4]),
    ])
