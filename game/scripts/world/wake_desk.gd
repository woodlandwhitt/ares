extends "res://scripts/world/intercept.gd"
## Delayed cutaway. Nothing said on Earth can give the crew away.
func _ready() -> void:
	booth()
	header = "EARTH    /    DELAYED RETURN"
	order.text = "FAMILY LINE\nCOLLECT"
	counter.text = "DELIVERY    /    07"
	shots = [
		[Vector3(-1.9,2.41,7.6),Vector3(-1.08,2.26,6.83),Vector3(0,1.9,.17),47,0,"bell53",""],
		[Vector3(-2.96,1.52,4.33),Vector3(-2.58,1.51,4.04),Vector3(-2.25,1.43,2.99),39,0,"bell54",""],
		[Vector3(.32,1.52,4.19),Vector3(.04,1.42,3.98),Vector3(0,1.37,2.97),37,0,"bell55",""],
		[Vector3(.04,1.42,3.98),Vector3(.04,1.41,3.91),Vector3(0,1.37,2.97),37,1.68,"",""]]
	roll()

func cut() -> void:
	match shot:
		0: cue("click_on",-7)
		1: cue("printer",-16)
		2:
			order.text = "RESIDENCE\nDIRECTOR"
			counter.modulate = RED
			leak.light_color = RED
			cue("click",-4)
		3:
			for screen in screens:
				screen.set_shader_parameter("redacted",true)
			cue("knock",-8,.74)
