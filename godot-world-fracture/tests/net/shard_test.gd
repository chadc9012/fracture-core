extends SceneTree
const S := preload("res://scripts/net/shard_rules.gd")
var ok := true
func _c(n: String, c: bool) -> void:
	ok = ok and c
	print(("ok   " if c else "FAIL ") + n)
func _init() -> void:
	_c("topic", S.topic("neon", 3) == "world:neon:3")
	_c("number back out of the topic", S.number_of("world:neon:3") == 3 and S.number_of("world:neon") == 0)
	_c("98 others: room for us (99th)", not S.is_full(98))
	_c("99 others: we are the 100th, fits", not S.is_full(99))
	_c("100 others: full", S.is_full(100))
	_c("next shard", S.next_shard(1) == 2 and S.next_shard(S.MAX_SHARDS) == S.MAX_SHARDS)
	_c("a squad leader's shard is taken first", S.first_shard(4) == 4 and S.first_shard(0) == 1)
	print("shard: %s" % ("0 failed" if ok else "FAILED"))
	quit(0 if ok else 1)
