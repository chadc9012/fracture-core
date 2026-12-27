extends RefCounted
## SHARDS: a city's open world holds at most 100 players per room (owner, Dec 26: "open world multi-player needs servers
## that fit 100 people each"). Every city room is "world:<city>:<n>"; a client joins shard 1, waits for the room's presence
## list, and when 100 are already in there steps to shard 2, then 3 ... A squad follows its leader's shard (join_with).
## The cap is enforced here, on the client, because the wire is Supabase Realtime (no server of our own); a hard cap and
## real 100-player simulation need a game server (see TASKBOARD). Races between joins can overshoot by a few players.
const CAP := 100                  # players per shard, counting yourself
const SETTLE := 1.5               # seconds to wait for the presence list before judging a shard
const MAX_SHARDS := 50

static func topic(city: String, n: int) -> String:
	return "world:%s:%d" % [city, n]

## is a shard with `others` already in it (not counting us) full for us?
static func is_full(others: int) -> bool:
	return others + 1 > CAP

## the next shard to try after one that was full
static func next_shard(n: int) -> int:
	return mini(n + 1, MAX_SHARDS)

## the shard number in a topic ("world:neon:3" -> 3), 0 when it has none
static func number_of(room_name: String) -> int:
	var p := room_name.split(":")
	return int(p[p.size() - 1]) if p.size() >= 3 and String(p[p.size() - 1]).is_valid_int() else 0

## which shard to start in: the squad leader's when we know it and it has room, else 1
static func first_shard(leader_shard: int) -> int:
	return clampi(leader_shard, 1, MAX_SHARDS) if leader_shard > 0 else 1
