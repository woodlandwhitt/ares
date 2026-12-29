extends SceneTree
## Flight markings in the suit's own UV space. From the repo root run
## godot --headless --path game --script ../tools/art/tailor.gd
## Red is dark binding, green is each crew member's dye, blue is ivory thread.
## Bake on the bind pose so the marks bend with the same bones as the cloth.
const CUTS := {
	# size, leg, spine, sleeve, shoulder, girth. See sculpt/crew.py.
	"ares":[1.0,.93,1.06,1.0,1.18,1.14],
	"zebra":[.97,.95,.95,.98,1.0,.92],
	"kepler":[1.12,1.18,.95,1.12,.98,.95],
	"buttons":[.62,.62,.92,.86,1.0,1.22],
	"reg":[.88,.78,.95,1.05,.95,1.0],
	"nibs":[.4,.7,1.15,.85,.85,.92],
	"gary":[.78,.66,1.0,1.28,1.0,1.1],
	"human":[1.03,1.0,1.0,1.0,1.0,.98]}
const N := 2048
const BASE := Color(0,0,0)
const INK := Color(.83,0,0)
const DYE := Color(.05,.9,0)
const LIGHT := Color(0,0,.94)
const SEAM := Color(.38,.03,0)
var g: float
var hip: float
var knee: float
var chest: float
var shoulder: float
var span_: float
var arm: float
var spine: float
var order: int

func _initialize() -> void:
	for id: String in CUTS:
		var args := OS.get_cmdline_user_args()
		if not args.is_empty() and not args.has(id):
			continue
		var data: Array = CUTS[id]
		g = data[5]
		hip = .104+.828*data[1]
		knee = .104+.428*data[1]
		spine = data[2]
		chest = hip+.383*spine
		shoulder = hip+.509*spine
		span_ = .2*data[4]
		arm = data[3]
		order = CUTS.keys().find(id)
		var actor := (load("res://models/crew/"+id+".glb") as PackedScene).instantiate()
		for m: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			if m.name.begins_with("suit"):
				bake(m.mesh,data[0],id)
		actor.free()
	quit()

func bake(mesh: Mesh, scale_: float, id: String) -> void:
	var a := mesh.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tex: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var tag: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var dest := Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	for j in range(0,f.size(),3):
		var x := f[j]
		var y := f[j+1]
		var z := f[j+2]
		var hat := tag[x].r>0.5
		var u := tex[x]*N-Vector2(.5,.5)
		var v := tex[y]*N-Vector2(.5,.5)
		var w := tex[z]*N-Vector2(.5,.5)
		var lo := (u.min(v).min(w)).ceil().max(Vector2.ZERO)
		var hi := (u.max(v).max(w)).floor().min(Vector2(N-1,N-1))
		var basis := Transform2D(v-u,w-u,u)
		if absf(basis.determinant())<.0001:
			continue
		var uv := basis.affine_inverse()
		var origin := p[x]/scale_
		var dx := (p[y]-p[x])/scale_
		var dy := (p[z]-p[x])/scale_
		for row in range(int(lo.y),int(hi.y)+1):
			for col in range(int(lo.x),int(hi.x)+1):
				var t := uv*Vector2(col,row)
				if t.x>=0.0 and t.y>=0.0 and t.x+t.y<=1.0:
					dest.set_pixel(col,row,paint(origin+dx*t.x+dy*t.y,hat))
	# Bleed one texel beyond each island before filtering the print.
	dest.fix_alpha_edges()
	dest.convert(Image.FORMAT_RGB8)
	dest.shrink_x2()
	var err := dest.save_png("res://textures/flight_"+id+".png")
	if err!=OK:
		printerr(error_string(err))
		quit(1)
	print("tailored ",id)

# A border, a circling orbit and a rising three-point star.
func badge(p: Vector2) -> Color:
	var r := p.length()
	if r>.99:
		return BASE
	if r>.89:
		return INK
	if r>.78:
		return LIGHT
	if absf(p.x+.18)<.11 and p.y>.25:
		return LIGHT
	if absf(p.x)<.38*(.73-p.y) and p.y>-.42 and (p.y>.16 or absf(p.x)>.05):
		return LIGHT
	if absf(p.y-.27*p.x+.08)<.09:
		return DYE
	return Color(.73,.19,0)

func paint(p: Vector3, hat: bool) -> Color:
	var x := absf(p.x)
	var y := p.y
	var z := p.z
	if hat:
		# Twin coloured tracks over the crown. Keep the visor surround clean.
		if z<.055 and y>shoulder+.09:
			if x<.021: return DYE
			if absf(x-.035)<.004: return INK
		return BASE
	if x>span_+.022 and y>shoulder-.15:
		var a := (x-span_)/arm
		var h := (y-shoulder)/g
		# Contrast bellows, elastic gussets, ribbed cuff and a flight patch.
		if a>.585:
			return Color(.38,0,0) if h<-.004 and z<-.035 else BASE
		if a>.427 and a<.514:
			var d := absf(a-.471)
			if d>.034: return INK
			if d>.026: return LIGHT
			if p.x<0 and absf(h)<.028 and z>-.026:
				return LIGHT if fposmod(a,.019)<.008 else INK
			return DYE
		if absf(a-.39)<.005 or absf(a-.345)<.005:
			return SEAM
		if absf(a-.275)<.05 and h<-.02:
			return Color(.59,.06,0)
		if absf(a-.19)<.063 and z>-.031:
			var mark := badge(Vector2((a-.19)/.061,h/.061))
			if mark!=BASE: return mark
		if absf(a-.198)<.073:
			return Color(.12,.21,0)
		if a<.11:
			return DYE if absf(a-.105)<.01 else Color(.21,.10,0)
		return SEAM if absf(h+.032)<.004 else BASE
	var dy := (y-chest)/spine
	if z<-.205*g and dy>-.28:
		if z<-.33*g:
			if absf(dy+.102)<.014 or absf(dy-.08)<.014: return INK
			if absf(dy-.046)<.01: return LIGHT
			if absf(dy+.055)<.009: return DYE
		if absf(dy)<.029:
			return Color(.41,.14,0)
		return BASE
	if dy>-.13:
		# Keep the glass, hose fittings and control panel visible.
		if z>.127*g and dy<.014 and x<.095:
			if p.x<.002 and absf(y-chest+.022)<.015 and z>.193*g:
				if p.x>-.066 and p.x<-.01 and fposmod(p.x,.010)<.006 and y-chest<-.014+sin(p.x*500)*.009:
					return DYE
			return BASE
		if dy>.149:
			return INK if absf(dy-.176)<.016 and x>.09 else BASE
		if z>0.05 and x>.054*g and dy<.102 and dy>-.064:
			var q := Vector2((x/g-.128)/.049,(dy-.022)/.052)
			if p.x>0:
				var ring := badge(q)
				if ring!=BASE: return ring
			elif absf(q.x)<.94 and absf(q.y)<.41:
				if absf(q.y)>.29 or absf(q.x)>.81: return INK
				if q.x<-.48: return LIGHT
				var segment := floori((q.x+.35)*4)
				if segment>=0 and segment<3 and fposmod(q.x+.35,.25)<.14:
					return LIGHT if ((order+1)&(1<<segment))!=0 else DYE
				return INK
		if dy>.085 and dy<.127: return Color(.09,.63,0)
		if absf(dy-.075)<.005: return INK
		if x>.167*g and dy<.074: return Color(.27,.04,0)
		if absf(x/g-.115)<.007 and dy<.075: return SEAM
		return BASE
	if y>hip+.115:
		var pleat := absf(fposmod(y-hip,.03)-.015)
		if pleat<.004: return Color(.31,0,0)
		if x>.122*g: return Color(.49,.07,0)
		return BASE
	if y>hip+.037:
		if z>.125*g and x<.06: return INK if absf(y-hip-.073)<.012 else DYE
		return Color(.36,.09,0)
	if y<.18:
		if y<.043: return Color(.66,0,0)
		if absf(y-.13)<.008: return DYE
		if z>.073 and y<.099: return Color(.45,.05,0)
		return SEAM if absf(y-.107)<.006 else BASE
	if absf(y-knee)<.096 and z>.044*g:
		var r := Vector2((x-.119*g)/(.072*g),(y-knee)/.086).length()
		if absf(r-.95)<.084: return INK
		if r<.82: return SEAM if fposmod(y-knee,.024)<.006 else Color(.06,.35,0)
	if x>.157*g:
		if x>.178*g: return Color(.36,.14,0)
		if x>.169*g: return DYE
		if fposmod(y,.019)<.011: return SEAM
	if y<knee-.102 and absf(y-.226)<.013: return DYE
	if y<knee-.102 and absf(y-.202)<.005: return INK
	return BASE
