class_name TestLib
extends RefCounted
## A few asserts for the headless tests.
static var fails := 0
static var checks := 0

static func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + what)

static func eq(a: Variant, b: Variant, what: String) -> void:
	ok(a == b, "%s: got %s, want %s" % [what, a, b])

static func done(name: String) -> int:
	print("%s: %d checks, %d failed" % [name, checks, fails])
	return 1 if fails else 0
