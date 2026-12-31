extends RefCounted
## Chapter 20, with something behind you. It copies the engines a moment after it hears them, and it can't hear brakes.
## Three times: get up speed, thread the hotel, let it come right up beside the window, and stop.
const Doors := preload("res://scripts/world/door_run.gd")
const ROUNDS := 3
const SHOWN := 0.28                       # how much of the distance the sky's allowed to notice
var l
var doors: Doors
var beat := "chase"                      # chase, beside, past, back, gone
var tail := 0.0                          # 0 a long way back, 1 beside the window
var t := 0.0
var side := 1.0
var threaded := 0
var knocks := 0
var _was := Vector3.ZERO
var _roll: Array = []
var _rel := Vector3(60, 14, 130)
var _slow := 0.0
var _hum: AudioStreamPlayer

func begin(level) -> void:
	l = level
	if is_instance_valid(doors):
		doors.queue_free()
	doors = Doors.new()
	l.orbit.sector.add_child(doors)
	doors.pitch = [560.0, 440.0, 380.0][int(Game.settings.difficulty)]
	doors.build(int(l.run.seed) + int(l.run.index), l.HOME - l.drive.pos, 2)
	doors.begin(l.drive.pos)
	_was = l.drive.pos
	side = 1.0 if int(l.run.index) % 2 else -1.0
	_chase(0.0)

func end() -> void:
	if l and is_instance_valid(l.hud):
		l.hud.touch.urgent = ""
	if is_instance_valid(doors):
		doors.queue_free()
	doors = null

func _chase(from: float) -> void:
	beat = "chase"
	t = 0.0
	tail = from

func need() -> float:
	return [6.4, 5.6, 4.9][clampi(int(l.run.index) - 1, 0, 2)] * [1.2, 1.0, 0.86][int(Game.settings.difficulty)]

func window() -> float:
	return [2.7, 1.75, 1.15][int(Game.settings.difficulty)] * (2.0 - Game.mercy())

func goal() -> Vector3:
	return doors.way(l.drive.pos) if doors else l.HOME

func step(dt: float) -> void:
	t += dt
	var d = l.drive
	var touch := Controls.on_phone()
	var hit: int = doors.cross(_was, d.pos)
	# the doors go by at full speed. The sky doesn't
	var slip: Vector3 = doors.axis * (d.pos - _was).dot(doors.axis) * (1.0 - SHOWN)
	d.pos -= slip
	doors.shift(-slip)
	_was = d.pos
	if hit > 0:
		threaded += 1
		Sfx.ui("ping", -11, 1.0 + 0.04 * mini(threaded, 9))
	elif hit < 0:
		knocks += 1
		_struck([7, 12, 18][int(Game.settings.difficulty)], Vector3.ZERO)
		d.velocity *= 0.45
		l.hud.tell("Closed   /   Hull %d" % d.hull, 1.2)
		if d.hull <= 0:
			return
	_roll.append(d.bank)
	if _roll.size() > 36:
		_roll.pop_front()
	var p = l.panel
	p.caption = "ROOM 08"
	p.target = l.orbit.sector.to_global(goal())
	p.range_m = goal().distance_to(d.pos)
	var want := _rel
	l.hud.touch.urgent = "jump" if beat == "beside" else ""
	match beat:
		"chase":
			p.aux = "IT'S COPYING OUR ENGINES    /    %d OF %d" % [l.run.index, ROUNDS]
			if d.brake and tail > 0.3 and p.speed > 40.0 and t > 0.6:
				t = 0.0
				tail = maxf(0.08, tail - 0.42)
				l.hud.tell("Too soon. It stopped when we did.", 2.2)
				if l.once("early%d" % l.run.index):
					l.chat(["hb15"])
			if p.speed > 84.0:
				tail += dt / need()
				_slow = 0.0
			else:
				tail = maxf(0.0, tail - dt * 0.07)
				_slow += dt
			p.note = ("Push forward or tap CRUISE" if touch else "W to fly   /   F to cruise") if p.speed < 84.0 else ("Steer for the open door" if tail < 0.62 else "Not yet. Let it come right up beside us.")
			p.bar = tail
			want = Vector3(side * lerpf(74.0, 47.0, tail), lerpf(18.0, 4.0, tail), lerpf(130.0, -58.0, smoothstep(0.1, 1.0, tail)))
			if tail >= 1.0:
				beat = "beside"
				t = 0.0
				l.hud.note_t = 0.0
				Sfx.ui("rumble", -6)
				Controls.buzz(160, 0.5)
				if l.once("beside"):
					l.chat(["hb04", "hb05"])
		"beside":
			p.caption = "BESIDE US"
			p.target = l.orbit.twin.global_position
			p.range_m = _rel.length()
			p.ok = fmod(t, 0.36) < 0.24 or bool(Game.settings.reduced_flash)
			p.aux = "BRAKE NOW"
			p.note = "Tap BRAKE" if touch else "SPACE to brake"
			p.bar = 1.0 - t / window()
			want = Vector3(side * 45.0, 4.0 + sin(t * 3.0) * 2.0, -60.0)
			if d.brake or p.speed < 60.0:
				_past()
			elif t > window():
				t = 0.0
				tail = 0.3
				beat = "chase"
				knocks += 1
				_struck([9, 15, 22][int(Game.settings.difficulty)], d.attitude.x * -side * 46.0)
				if d.hull <= 0:
					return
				l.hud.tell("It leaned on us. Brake while it's beside the window.", 3.0)
				if l.once("lean"):
					l.chat(["hb16"])
		"past":
			var f := t / 2.1
			_rel = Vector3(side * lerpf(45.0, 5.0, minf(1.0, f)), lerpf(4.0, 1.0, f), -60.0 - 900.0 * pow(f, 1.8))
			want = _rel
			p.aux = "IT CAN'T HEAR BRAKES"
			p.note = ""
			p.target = l.orbit.twin.global_position
			p.caption = "GONE PAST"
			p.range_m = _rel.length()
			if t > 0.62 and l.once("smash%d" % l.run.index):
				var r := doors.next(d.pos)
				for i in 3:
					if i != doors.opens[r]:
						doors.knock_down(r, i)
						break
				Sfx.ui("crash", -9, 0.72)
				d.impulse = 0.35
			if f >= 1.0:
				t = 0.0
				if int(l.run.index) >= ROUNDS:
					beat = "gone"
					l.chat(["hb11", "hb12", "hb13", "hb14"])
				else:
					beat = "back"
					if int(l.run.index) == 2:
						l.chat(["hb08", "hb09"])
		"back":                                        # it's turned round, and it's coming the other way
			var f := clampf(t / 2.5, 0.0, 1.0)
			_rel = Vector3(side * lerpf(-60.0, 3.0, sqrt(f)), lerpf(40.0, 21.0, f), lerpf(-960.0, 130.0, f * f))
			want = _rel
			p.aux = "IT'S TURNED ROUND"
			p.caption = "OTHER SHIP"
			p.target = l.orbit.twin.global_position
			p.range_m = _rel.length()
			if f > 0.90 and l.once("over%d" % l.run.index):
				Sfx.ui("burst", -4, 0.7)
				Sfx.ui("slam", -10, 0.5)
				d.impulse = 1.0
				Controls.buzz(240, 0.8)
			if f >= 1.0:
				l.run.index += 1
				side = -side
				l._next_mark("run", l.run.index)
				_chase(0.0)
				_rel = Vector3(side * 74.0, 18.0, 130.0)
				l.hud.tell("Again. Get up speed, and keep to the open doors.", 2.6)
				if int(l.run.index) == ROUNDS:
					l.chat(["hb10"])
		"gone":
			_rel = Vector3(side * 5.0, 1.0, -960.0 - t * 420.0)
			want = _rel
			p.aux = "STILL COPYING"
			p.caption = "OTHER SHIP"
			p.target = l.orbit.twin.global_position
			p.range_m = _rel.length()
			if t > 2.0 and l.quiet() or t > 14.0:
				_won()
				return
	_rel = _rel.lerp(want, 1.0 - exp(-dt * 5.0))
	var twin: Node3D = l.orbit.twin
	twin.visible = true
	twin.position = d.pos + d.attitude * _rel
	twin.basis = d.attitude * Basis(Vector3.BACK, float(_roll[0]) * 1.5 + sin(t * 1.3) * 0.05)
	twin.power(0.0 if beat == "gone" and fmod(t, 0.4) > 0.3 else 1.0)

func _past() -> void:
	beat = "past"
	t = 0.0
	Sfx.ui("burst", -5, 0.85)
	Controls.buzz(120, 0.7)
	l.drive.stop()
	match int(l.run.index):
		1: l.chat(["hb06", "hb07"])

func _struck(cost: int, push: Vector3) -> void:
	var d = l.drive
	d.hull = maxi(0, d.hull - cost)
	d.velocity += push
	d.impulse = 0.9
	l.run.hits += 1
	Sfx.ui("crash", -5, 0.8)
	Controls.buzz(130, 0.8)
	if d.hull <= 0:
		l._grace = 0.0
		l.caught(null)

func _won() -> void:
	l.orbit.twin.hide()
	if knocks == 0:
		Patches.give("checkout")
	end()
	l.drive.pos = Vector3(35, -23, -2110)
	l._fork()
