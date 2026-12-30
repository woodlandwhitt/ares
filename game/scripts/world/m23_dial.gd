class_name M23Dial
extends Node
## Off the Dial: the radio dial that the whole town's on. Three stations carry the same street: WMRD, where it's June 1923;
## Meridian Free Radio, where it's Ashfall and everybody's gone; and Mars. Turning it sends a ring out across town from
## wherever Buttons is standing. The shaders do the stone (shaders/m23_dial.gdshaderinc); this does the light, the air,
## how heavy you are, and which things are there to be bumped into.

signal turning(to: int, from: Vector3)
signal turned(to: int)

enum { THEN, AFTER, MARS }
const NAMES := ["WMRD    /    1923", "FREE RADIO    /    ASHFALL", "CHANNEL 8    /    MARS"]
const SHORT := ["1923", "ASHFALL", "MARS"]
const COLORS := [Color("ffc56e"), Color("c3d46a"), Color("ff7a4a")]
const PULL := [9.81, 9.81, 3.71]
const BIT := 1 << 9                       # everything that comes and goes is always on this layer too, so it can be looked for
## The light on each: sun's colour and strength, how much the shade gets, the fog's colour and thickness, exposure, saturation
const LIGHT := [
	{"sun": Color(1.0, 0.93, 0.80), "e": 2.55, "amb": 1.05, "fog": Color(0.74, 0.77, 0.78), "d": 0.0013, "ex": 1.04, "sat": 1.12, "con": 1.10, "glow": 0.42, "sh": 1.0, "up": 50.0, "way": -152.0},
	{"sun": Color(0.93, 0.86, 0.60), "e": 0.95, "amb": 1.35, "fog": Color(0.36, 0.345, 0.235), "d": 0.0075, "ex": 1.12, "sat": 0.80, "con": 1.12, "glow": 0.30, "sh": 0.55, "up": 40.0, "way": -140.0},
	{"sun": Color(1.0, 0.84, 0.66), "e": 3.1, "amb": 1.55, "fog": Color(0.70, 0.46, 0.30), "d": 0.0021, "ex": 1.14, "sat": 1.03, "con": 1.12, "glow": 0.45, "sh": 0.94, "up": 34.0, "way": -146.0}]
const REACH := 190.0                      # when the ring's gone past everything there is
const SPEED := 74.0                       # metres a second, once it's going

var at := MARS                            # the station you're on
var was := MARS
var ring := INF                           # how far out the ring's got
var middle := Vector3.ZERO
var look: Node3D                          # the town (MorphCity): env, sun, sky, and the things on each station
var player: Player
var fades: Array = []                     # [Node3D, stations]: things too fancy for the shader, shown as the ring gets to them
var meshes: Array = []                    # [MeshInstance3D, stations]: the shader shows these where they ought to be. Not drawn at all when they're nowhere
const LIFT := 1.6                         # as much sand as'll come up under you, and no more
var mounds: Array = []                    # the ones of those that are heaps
var solids: Array = []                    # [StaticBody3D, stations]: the walls that are only there on some of them

func _init() -> void:
	name = "Dial"

static func has(stations: int, s: int) -> bool:
	return (stations >> s) & 1 == 1

static func weights(s: int) -> Vector3:
	return [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)][s]

## Go straight there, with no ring.
func jump(to: int) -> void:
	was = to
	at = to
	ring = INF
	_shader(to, to, 100000.0)
	_solid(to)
	_settle()
	light(1.0)
	_pull()
	turned.emit(to)

func _shader(a: int, b: int, r: float) -> void:
	RenderingServer.global_shader_parameter_set("m23_from", weights(a))
	RenderingServer.global_shader_parameter_set("m23_to", weights(b))
	RenderingServer.global_shader_parameter_set("m23_wave", Vector4(middle.x, middle.y, middle.z, r))

func busy() -> bool:
	return ring < INF

## The ring's still going by things near enough to matter. After that it can be turned again, and what's a street away
## catches up in one go.
func sweeping() -> bool:
	return ring < 42.0

## Turn to a station. False if there's something standing where you are, over there.
func turn(to: int, from: Variant = null, force := false) -> bool:
	if to == at or (sweeping() and not force):
		return false
	if not force and player and not clear(to, player.global_position):
		return false
	if busy():
		was = at
		_settle()
	if player:                                 # what's blown in lifts you with it
		var up := rise(to, player.global_position)
		if up > 0.0 and up <= LIFT or force and up > 0.0:
			player.global_position.y += up + 0.04
			player.reset_physics_interpolation()
	was = at
	at = to
	middle = from if from is Vector3 else (player.global_position + Vector3.UP * 0.6 if player else Vector3.ZERO)
	ring = 0.0
	_shader(was, at, 0.0)
	_solid(to)
	_pull()
	for m: Array in meshes:
		if is_instance_valid(m[0]):
			(m[0] as Node3D).visible = has(m[1], at) or has(m[1], was)
	turning.emit(to, middle)
	return true

func _pull() -> void:
	if player:
		player.weight = PULL[at]

func _solid(to: int) -> void:
	for b: Array in solids:
		if is_instance_valid(b[0]):
			(b[0] as CollisionObject3D).collision_layer = BIT | (1 if has(b[1], to) else 0)

## Everything where it is on this station, and nothing where it isn't.
func _settle() -> void:
	for f: Array in fades + meshes:
		if is_instance_valid(f[0]):
			(f[0] as Node3D).visible = has(f[1], at)

## How far over your head the sand comes there (or the rubble): a dune hasn't got an inside, so nobody can be left in one.
func rise(to: int, p: Vector3) -> float:
	if mounds.is_empty() or player == null:
		return 0.0
	var space := player.get_world_3d().direct_space_state
	var not_these: Array[RID] = []
	for i in 6:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 9.0, p + Vector3.UP * 0.02, BIT, not_these)
		var h := space.intersect_ray(q)
		if h.is_empty():
			return 0.0
		for b: Array in mounds:
			if b[0] == h.collider and has(b[1], to) and not has(b[1], at):
				return (h.position as Vector3).y - p.y
		not_these.append(h.rid)
	return 0.0

## Is there room for you there? The walls on that station that aren't on this one, against somebody your size.
func clear(to: int, p: Vector3) -> bool:
	if player == null or solids.is_empty():
		return true
	var up := rise(to, p)
	if up > LIFT:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = float(player.who.radius) * 0.8
	s.height = float(player.who.eye) * 0.92
	q.shape = s
	q.transform = Transform3D(Basis(), p + Vector3.UP * (s.height * 0.5 + 0.18 + up))
	q.collision_mask = BIT
	for hit in player.get_world_3d().direct_space_state.intersect_shape(q, 12):
		for b: Array in solids:
			if b[0] == hit.collider and has(b[1], to) and not has(b[1], at) and not mounds.has(b):
				return false
	return true

## Something solid that's only there on some stations.
func add_solid(b: CollisionObject3D, stations: int, heap := false) -> void:
	var e := [b, stations]
	solids.append(e)
	if heap:
		mounds.append(e)
	b.collision_layer = BIT | (1 if has(stations, at) else 0)

## A mesh the shader already shows and hides.
func add_only(m: MeshInstance3D, stations: int) -> void:
	meshes.append([m, stations])
	m.visible = has(stations, at)

## Anything else: it's there once the ring's gone by.
func add_fade(n: Node3D, stations: int) -> void:
	fades.append([n, stations])
	n.visible = has(stations, at)

func _process(dt: float) -> void:
	if ring == INF:
		return
	ring += dt * (SPEED * clampf(0.16 + ring / 26.0, 0.0, 1.0))
	RenderingServer.global_shader_parameter_set("m23_wave", Vector4(middle.x, middle.y, middle.z, ring))
	for f: Array in fades:
		var n: Node3D = f[0]
		if is_instance_valid(n):
			var want := has(f[1], at)
			if n.visible != want and n.global_position.distance_to(middle) < ring:
				n.visible = want
	light(smoothstep(0.0, 1.0, clampf(ring / 95.0, 0.0, 1.0)))
	if ring > REACH:
		ring = INF
		was = at
		_shader(at, at, 100000.0)
		_settle()
		light(1.0)
		turned.emit(at)

## The light, k of the way from the last station to this one.
func light(k: float) -> void:
	if look == null:
		return
	var a: Dictionary = LIGHT[was]
	var b: Dictionary = LIGHT[at]
	var dusk: float = look.dusk
	var env: Environment = look.env
	var sun: DirectionalLight3D = look.sun
	var late := smoothstep(0.35, 1.0, dusk)
	var then_ := lerpf(float(was == THEN), float(at == THEN), k)             # 1923 gets a gold evening, then a moon
	var gold := then_ * smoothstep(0.25, 0.6, dusk) * (1.0 - smoothstep(0.72, 0.95, dusk))
	sun.light_color = (a.sun as Color).lerp(b.sun, k).lerp(Color(0.80, 0.88, 1.0), late * 0.8).lerp(Color(1.0, 0.60, 0.30), gold)
	sun.light_energy = lerpf(a.e, b.e, k) * lerpf(1.0, 0.42, late) * lerpf(1.0, 0.45, then_ * smoothstep(0.75, 1.0, dusk))
	sun.shadow_opacity = lerpf(a.sh, b.sh, k)
	env.ambient_light_energy = lerpf(a.amb, b.amb, k) * lerpf(1.0, 1.35, late)
	env.fog_light_color = (a.fog as Color).lerp(b.fog, k).lerp(Color(0.20, 0.125, 0.10).lerp(Color(0.10, 0.10, 0.15), then_), late * 0.75).lerp(Color(0.62, 0.38, 0.26), gold * 0.7)
	env.fog_density = lerpf(a.d, b.d, k)
	env.tonemap_exposure = lerpf(a.ex, b.ex, k)
	env.adjustment_saturation = lerpf(a.sat, b.sat, k)
	env.adjustment_contrast = lerpf(a.con, b.con, k)
	env.glow_intensity = lerpf(a.glow, b.glow, k)
	(look.sky as ShaderMaterial).set_shader_parameter("turn", k)
	RenderingServer.global_shader_parameter_set("m23_eve", smoothstep(0.3, 1.0, dusk))
	# it isn't the same time of day in all three, either: the shadows swing round as it turns
	var el := deg_to_rad(lerpf(lerpf(a.up, b.up, k), 3.2, pow(dusk, 0.8)))
	var az := deg_to_rad(lerpf(lerpf(a.way, b.way, k), -38.0, dusk))
	var d := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(d * 10.0, Vector3.ZERO)
	(look.sky as ShaderMaterial).set_shader_parameter("sun", d)
