extends Node
## Writes data/rim.json: the outline of the tunnel's end, for anywhere that wants to look at it from the ship.
func _ready() -> void:
	var t := Tube.new()
	add_child(t)
	var z := 83.6
	var x := t._mid(z)
	var r := Outside.rim_of(t).map(func(v): return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)])
	var f := FileAccess.open("res://data/rim.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"door": [x, t.height(x, z), z], "rim": r}))
	f.close()
	print("rim: %d points" % r.size())
	get_tree().quit()
