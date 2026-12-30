extends "res://scripts/world/intercept.gd"
## Mission Control can hear both crews. Neither can hear the other.
func _ready() -> void:
	booth()
	header = "EARTH    /    LANDING REPORT"
	order.text = "CREW COUNT\n07  +  07"
	counter.text = "RECEIPTS    /    02"
	shots = [
		[Vector3(-1.9,2.41,7.6),Vector3(-1.08,2.26,6.83),Vector3(0,1.9,.17),47,0,"arc110",""],
		[Vector3(-2.96,1.52,4.33),Vector3(-2.58,1.51,4.04),Vector3(-2.25,1.43,2.99),39,0,"arc111",""],
		[Vector3(.32,1.52,4.19),Vector3(.04,1.42,3.98),Vector3(0,1.37,2.97),37,0,"arc112",""],
		[Vector3(.04,1.42,3.98),Vector3(.04,1.41,3.91),Vector3(0,1.37,2.97),37,1.68,"",""]]
	roll()

func cut() -> void:
	match shot:
		0: cue("click_on",-7)
		1: cue("printer",-16)
		2:
			order.text = "KEEP BOTH\nON THE LINE"
			counter.modulate = RED
			leak.light_color = RED
			cue("click",-4)
		3:
			for screen in screens:
				screen.set_shader_parameter("redacted",true)
			cue("knock",-8,.74)
