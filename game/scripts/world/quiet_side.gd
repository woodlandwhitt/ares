extends RefCounted
## Metres. The same field drives the globe shader, chart, thrusters and boots.
const R := 128000.
const EDGE := 18000.
const CLOUD := 2580.
const TIDE := Vector3(0,0,-146700.)
const ENTRY := Vector3(0,0,-1100)
const COPY := Vector3(-146680.,0,-146700.)
const AXES := [Vector3.BACK,Vector3(.94,.23,-.34),Vector3(-.64,.25,-.73),Vector3.LEFT,
	Vector3(.22,-.58,.79),Vector3(.18,.98,.068),Vector3(-.21,-.72,-.54),Vector3(-.18,-.98,-.068)]
const BIOME := ["Wild meadow","Pack ice","Dusk forest","Highlands","Glass sea"]

static func axis(i: int) -> Vector3:
	return (AXES[i] as Vector3).normalized()

static func basis_at(n: Vector3,f: Vector3) -> Basis:
	var z := f.slide(n)
	if z.length_squared()<.000001: z = (Vector3.RIGHT if absf(n.x)<.91 else Vector3.BACK).slide(n)
	return Basis.looking_at(z.normalized(),n)

static func height(n: Vector3) -> float:
	var p := n*R
	var shelf := sin(9.3*n.x+3.8*n.z)+.82*cos(11.6*n.y-4.7*n.x)+.63*sin(16.7*n.z-7.2*n.y)
	var ridges := sin(.0011*p.x-.0008*p.z)*cos(.0014*p.y+.00065*p.z)
	var h := shelf*147.+69.*ridges+23.*sin(.003*p.y+.002*p.x-.0023*p.z)
	h += 4.8*sin(.018*p.x+.014*p.y)*sin(.021*p.z-.015*p.y)
	h += .66*cos(.108*p.y+.096*p.z)*sin(.125*p.x-.082*p.z)
	for i in 8:
		if i==3: continue
		var d := n.distance_to(axis(i))*R
		if d<3500.:
			var base := -16. if i<3 else 6.
			return lerpf(base,h,smoothstep(125.,3500.,d))
	return h

static func point(n: Vector3) -> Vector3:
	return n*(R+maxf(0.,height(n)))

static func climate(n: Vector3,h: float) -> int:
	if h<0.: return 4
	if absf(n.y)>.78: return 1
	if h>230.: return 3
	return 2 if n.dot(Vector3(.71,.37,.58))<-.08 else 0

static func coords(n: Vector3) -> String:
	return "%.3f°%s  %.3f°%s"%[absf(rad_to_deg(asin(clampf(n.y,-1.,1.)))), "S" if n.y<0. else "N",absf(rad_to_deg(atan2(n.x,n.z))),"W" if n.x<0. else "E"]
