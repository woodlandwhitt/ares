class_name Thing
extends Node3D
## Something the player can use: near the middle of the view, within reach, one tap.

var label := "Use"
var reach := 2.4
var on := true
var used: Callable
var hold := false

static func put(parent: Node, at: Vector3, text: String, fn: Callable, how_far := 2.4) -> Thing:
	var t := Thing.new()
	t.label = text
	t.used = fn
	t.reach = how_far
	parent.add_child(t)
	t.global_position = at
	t.add_to_group("things")
	return t
