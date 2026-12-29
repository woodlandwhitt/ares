extends "res://tests/basin_run.gd"
## Inspect the bent mesh, not just the ankle bones. A boot can penetrate a
## cushion even with the knee and ankle both clear of it.
const Strap := preload("res://scripts/world/flight_harness.gd")
const Film := preload("res://scripts/world/flight_reel.gd")

func _ready() -> void:
	Game.testing = true
	Game.settings.quality = 2
	Game.settings.fur = true
	Game.progress = {"chapter":"launch","checkpoint":0,"done":{},"heard":[],"said":[],"ends":[],"bones":0,"back":{}}
	Game.checkpoint = 0
	L = load("res://scenes/launch.tscn").instantiate()
	add_child(L)
	await tick(.14)
	check(L.belts.size()==7,"seven restraints in the launch cabin")
	var f := get_viewport().get_camera_3d().get_parent() as Film
	check(f!=null and f.section=="check","buckle insert owns the camera")
	if f:
		f._next()
		check(f.line=="rig01","Nibs leads off")
		Voice.shush(f.line)
		f._next()
		check(L.crew.nibs.aims.size()==2,"both hands up before the skip")
		var skip := InputEventAction.new()
		skip.action = "use"
		skip.pressed = true
		f._input(skip)
	await tick(.12)
	check(L.player.cam.current and L.hud.playing and L.hud.draw_.visible,"skip returns to the seat")
	check(L.crew.nibs.aims.is_empty(),"skipping restores the actors")
	verify_seats(false)
	L.player.face(0.,-1.35)
	check(L.player.eye().z<L.belts.zebra.eye_position().z-.10,"lean over the suit collar to see the latch")
	L.player.face(0.,0.)
	for reply in ["o08","o09","o10"]:
		Game.progress.done.press_reply = reply
		f = Film.new()
		f.play_in(L,"climb",L.crew,L.belts)
		check(f.shots[2][5]=={"o08":"rig07","o09":"rig09","o10":"rig11"}[reply],"P2 callback "+reply)
		f.finish()
		await tick(.04)
	L._float("nibs",Vector3(0,1.75,-.2),2.)
	L.belts.zebra.release()
	await tick(.45)
	check(L.belts.nibs._resting and not L.crew.nibs.perched and L.crew.nibs.adrift>0,"Nibs leaves the straps behind")
	check(L.belts.zebra._resting and not is_instance_valid(L.seated_self),"the player leaves no double")
	var full_suit: Mesh = L.crew.gary.find_children("suit*","MeshInstance3D",true,false)[0].mesh
	L._gary()
	await tick(.05)
	var pilot_suit: Mesh = L.seated_self.find_children("suit*","MeshInstance3D",true,false)[0].mesh
	check(L.belts.gary.locked and pilot_suit.surface_get_array_index_len(0)<full_suit.surface_get_array_index_len(0),"pilot glove replaces the driving sleeve")
	var rest: Vector3 = L.arm.position
	L.player.face(-.48,-.24)
	L._pilot_arm()
	check(rest.is_equal_approx(L.arm.position),"looking around leaves the hand on the yoke")
	L.reach = 1.
	for amount in [0.,.5,1.]:
		L.cabin.pull_lever(amount)
		L._pilot_arm()
		var grip: Vector3 = L.arm.to_global(Vector3(0,-.039,-.177))
		check(grip.distance_to(L.cabin.grip())<.003,"Gary holds the lever at "+str(amount))
	L.queue_free()
	await tick(.05)
	Radio.clear()
	Game.progress.chapter = "aboard"
	Game.checkpoint = 0
	L = load("res://scenes/aboard.tscn").instantiate()
	add_child(L)
	await tick(.15)
	check(L.belts.size()==6 and not L.belts.has("gary"),"six seats and a standing pilot")
	verify_seats(true)
	await L._unstrap()
	check(L.belts.ares._resting and L.player.free,"Ares unclips to reach the controls")
	L._strap()
	await tick(.05)
	check(L.belts.ares.locked and is_instance_valid(L.belts.ares.wearer) and L.player.seated,"Ares straps in for ascent")
	L.queue_free()
	await tick(.04)
	check_low_seats()
	check_land_seats()
	print("   FAILED %d" % bad if bad else "   all good")
	get_tree().quit(1 if bad else 0)

func verify_seats(pod: bool) -> void:
	for k: String in L.belts:
		var belt: Strap = L.belts[k]
		var b: CrewBody = belt.wearer
		check(belt.locked and b.perched and belt.mesh.get_surface_count()==1,"one fastened harness for "+k)
		if k==L.player.who.id:
			var ok := true
			for part: VisualInstance3D in b.find_children("*","VisualInstance3D",true,false):
				if not part.name.begins_with("suit") and part!=b.patch and (part.layers&L.player.cam.cull_mask)!=0:
					ok = false
			check(ok and (belt.layers&L.player.cam.cull_mask)!=0,"only suit and belt in first person")
		var size_: float = L.pod.seat(k).size_ if pod else L.cabin.data.seats[k][2]
		var edge := size_*.28+(.02 if pod else .05)
		verify_pose(b,belt.global_transform,edge,size_,"pod" if pod else "cabin")

func check_low_seats() -> void:
	var map: Dictionary = Game.read_json("res://data/den.json")
	for k: String in map.ring:
		var size_: float = map.ring[k][2]
		var b := CrewBody.make(k,true)
		add_child(b)
		var top := Vector3(0,.4*size_-.02,0)
		var yaw := deg_to_rad(float(map.ring[k][3]))
		b.fit_seat(top,yaw,.28*size_+.05,top.y,size_)
		b._process(.02)
		verify_pose(b,Transform3D(Basis(Vector3.UP,yaw),top),.28*size_+.05,size_,"den")
		b.free()

func check_land_seats() -> void:
	var after := preload("res://scripts/levels/after.gd").new()
	for row in [["ian",.45,.215,1.,"Sitting_Talking"],["human",.42,.21,.95,"Sitting_Idle"],["gary",.475,.25,1.,"Sitting_Idle"],["nibs",.288,.18,.58,"Sitting_Idle"]]:
		var actor := CrewBody.make(row[0],row[0]!="human")
		add_child(actor)
		if row[0]=="human": after._borrow(actor)
		var top := Vector3.UP*float(row[1])
		actor.fit_seat(top,0.,row[2],row[1],row[3],row[4],false)
		actor._process(.02)
		verify_pose(actor,Transform3D(Basis.IDENTITY,top),row[2],row[3],"yard / crate")
		actor.free()
	after.free()

func verify_pose(b: CrewBody, seat: Transform3D, edge: float, size_: float, label: String) -> void:
	for i in 3:
		if i>0: b._process(.31)
		check_surface(b,seat,edge,size_,label+" "+str(i))

func check_surface(b: CrewBody, seat: Transform3D, edge: float, size_: float, label: String) -> void:
	var m: MeshInstance3D = b.find_children("suit*","MeshInstance3D",true,false)[0]
	var skin := m.skin
	var rel := seat.affine_inverse()*b.skel.global_transform
	var bones: Array[Transform3D] = []
	for j in skin.get_bind_count():
		var bone := skin.get_bind_bone(j)
		if bone<0: bone = b.skel.find_bone(skin.get_bind_name(j))
		bones.append(rel*b.skel.get_bone_global_pose(bone)*skin.get_bind_pose(j))
	var a := m.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var stride := int(weights.size()/pos.size())
	var overlap := 0
	var deck := INF
	var contact := INF
	for i in pos.size():
		var v := Vector3.ZERO
		for j in range(i*stride,(i+1)*stride):
			if weights[j]>0: v += weights[j]*(bones[ids[j]]*pos[i])
		deck = minf(deck,v.y+seat.origin.y)
		if absf(v.x)<.22*size_ and v.z>=-edge and v.z<.20*size_:
			contact = minf(contact,v.y)
			if v.y<-.009: overlap+=1
		elif absf(v.x)<.25*size_ and v.z>=-edge-.019*size_ and v.z<.19*size_ and v.y<-.064:
			overlap+=1
	check(overlap==0 and contact<.026 and deck>=-.009,"%s %s   inside %d   gap %.3f   deck %.3f"%[label,b.who,overlap,contact,deck])
