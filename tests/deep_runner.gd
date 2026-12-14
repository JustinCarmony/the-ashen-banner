extends Node
## Headless runner for DeepPlaythroughTest.
## Run: godot --headless --path . res://tests/DeepRunner.tscn

const DeepPlaythroughTestScript := preload("res://tests/DeepPlaythroughTest.gd")


func _ready() -> void:
	call_deferred("_execute")


func _execute() -> void:
	print("========================================================================")
	print("  THE ASHEN BANNER — DEEP END-TO-END AUTOMATED PLAYTHROUGH QA SUITE")
	print("========================================================================")

	var tester: RefCounted = DeepPlaythroughTestScript.new()
	var res: Dictionary = tester.call("run_all")

	print("\n========================================================================")
	print("  PER-SUITE BREAKDOWN")
	print("========================================================================")
	var stats: Dictionary = res.get("suite_stats", {})
	var skeys: Array = stats.keys()
	skeys.sort()
	for k_var in skeys:
		var k: String = str(k_var)
		var st: Dictionary = stats[k]
		print("  %-28s : %4d passed | %3d failed" % [k, int(st.get("passed", 0)), int(st.get("failed", 0))])

	var bugs: Array = res.get("engine_bugs", [])
	if bugs.size() > 0:
		print("\n========================================================================")
		print("  ENGINE / DATA BUGS UNCOVERED (%d)" % bugs.size())
		print("========================================================================")
		for b_var in bugs:
			print("  * " + str(b_var))

	var total_passed: int = int(res.get("passed", 0))
	var total_failed: int = int(res.get("failed", 0))
	print("\n========================================================================")
	print("  GRAND TOTAL: %d passed, %d failed, %d engine bugs reported" % [total_passed, total_failed, bugs.size()])
	print("========================================================================")

	get_tree().quit(1 if total_failed > 0 else 0)
