extends MarsLook
## Three playable stretches of a thousand-mile journey. Level turnouts for repairs.
const LEG := 470.0
var pattern := 0

func lane(d: float) -> float:
	var u := fposmod(d, LEG)
	var bend := smoothstep(34,80,u)*smoothstep(LEG-34,LEG-80,u)
	return bend*(6.6*sin(d*0.034+pattern)+2.7*sin(d*0.071))

func height(x: float,z: float) -> float:
	var d := -z
	var u := fposmod(d,LEG)
	var slope := smoothstep(39,91,u)*smoothstep(LEG-39,LEG-91,u)
	var edge := smoothstep(19,49,absf(x))
	return slope*(1.4*sin(d*0.052)+0.65*cos(d*0.097))+edge*(10+6*sin(d*0.067+x*0.27)+4*cos(x*0.51+d*0.18))

func build(seed_: int) -> void:
	pattern = seed_
	_light()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	for k in ["dust","ripple","gravel","strata"]:
		mat.set_shader_parameter(k,load("res://textures/g_%s.png" % k))
	mat.set_shader_parameter("macro",load("res://textures/macro.png"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1700+seed_
	for part in 13:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in 61:
			var d := part*120.0 + row*2.0 - 60
			var turn := lane(d)
			for col in 55:
				var x := (col-27)*2.0
				var off := absf(x-turn)
				var side := smoothstep(5.8,9.0,off)
				st.set_color(Color(smoothstep(20,36,off),0.15+side*0.69,1,0))
				st.set_normal(normal(x,-d))
				st.add_vertex(on_ground(x,-d))
				if row > 0 and col > 0:
					var i := row*55+col
					for j: int in [i-56,i-1,i,i-56,i,i-55]:
						st.add_index(j)
		var floor_ := MeshInstance3D.new()
		add_child(floor_)
		floor_.mesh = st.commit()
		floor_.material_override = mat
		floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		floor_.visibility_range_end = 260
		var stones: Array[Transform3D] = []
		for i in 78:
			var d := part*120.0+rng.randf_range(-60,60)
			var x := rng.randf_range(22,44)*(-1 if i%2 else 1)
			var k := rng.randf_range(0.65,4.3)
			var scale_ := Vector3(k,k*rng.randf_range(0.65,2.75),k)
			stones.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(scale_),on_ground(x,-d,-0.3*k)))
		var rock_id := "boulder_a" if part%2 else "boulder_c"
		Props.many(self,Props.mesh(rock_id),Props.rock_material(rock_id),stones,184,false)
	# Batch the tyre ruts and reflectors in short stretches so distant sections can be culled.
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Game.ORANGE
	glow.emission_energy_multiplier = 2.2
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("713f2d")
	for j in 9:
		var ruts: Array[Transform3D] = []
		var marks: Array[Transform3D] = []
		for i in range(j*85,(j+1)*85):
			var d := i*2.0
			var x := lane(d)
			var delta := Vector3(lane(d+2)-x,height(0,-d-2)-height(0,-d),-2)
			for side: int in [-1,1]:
				var t := on_ground(x+side*1.26,-d,0.04)
				ruts.append(Transform3D(Basis.looking_at(delta)*Basis.from_scale(Vector3(0.27,0.018,delta.length()+0.04)),t+delta*0.5))
				if i%7 == 0 and absf(d-snappedf(d,LEG))>25:
					marks.append(Transform3D(Basis.from_scale(Vector3(0.13,0.86,0.13)),on_ground(x+side*6.4,-d,0.43)))
		Props.many(self,BoxMesh.new(),glow,marks,160,false)
		Props.many(self,BoxMesh.new(),rubber,ruts,150,false)
	for i in range(1,4):
		var block := StaticBody3D.new()
		add_child(block)
		block.position = Vector3(0,-0.5,-LEG*i)
		var box := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(42,1,68)
		box.shape = s
		block.add_child(box)
