"""Puts the sculpted pieces on Quaternius's skeleton, reshaped for each body, with the animations each one needs.
python rig.py PARTS_DIR UAL1.glb UAL2.glb OUT_DIR [who,...]"""
import bpy, sys, os, pickle, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import faces
from mathutils import Vector, Matrix
SRC, U1, U2, OUT = sys.argv[1:5]; WHO = sys.argv[5].split(",") if len(sys.argv) > 5 else sorted(os.listdir(SRC))
SEAT = ["Sitting_Idle_Loop", "Swim_Idle_Loop"]          # strapped in, and adrift
ANIMS = {"ares": ["Idle_Loop", "Walk_Loop", "Idle_Talking_Loop", "Dance_Loop", "Sitting_Talking_Loop"] + SEAT, "zebra": ["Idle_Loop", "Walk_Loop", "Idle_Lantern_Loop", "Idle_Talking_Loop"] + SEAT, "kepler": ["Idle_Loop", "Walk_Loop"] + SEAT,
	"buttons": ["Idle_Loop", "Walk_Loop"] + SEAT, "reg": ["Idle_Loop", "Walk_Loop", "Fixing_Kneeling", "Idle_FoldArms_Loop"] + SEAT, "nibs": ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Idle_No_Loop", "Idle_Talking_Loop"] + SEAT,
	"gary": ["Idle_Loop", "Walk_Loop", "Driving_Loop"] + SEAT, "spokes": ["Idle_Loop", "Idle_Talking_Loop"],
	"cub": ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Idle_Talking_Loop", "Sitting_Idle_Loop"], "ian": ["Idle_Loop", "Walk_Loop", "Idle_Talking_Loop", "Sitting_Idle_Loop", "Sitting_Talking_Loop"], "shelby": ["Idle_Loop", "Walk_Loop", "Idle_Talking_Loop", "Idle_FoldArms_Loop"], "human": ["Idle_Loop", "Walk_Loop", "Zombie_Walk_Fwd_Loop", "Zombie_Idle_Loop", "Zombie_Scratch"]}
B = lambda p: Vector((p[0], -p[2], p[1]))
def curves(a):
	for l in a.layers:
		for st in l.strips:
			for cb in st.channelbags: yield cb
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def weights(v, J, c, who):
	"""One row per vertex, one column per bone, from where it is on the body."""
	names = ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"] + [n + s for s in ("_l", "_r") for n in ("clavicle", "upperarm", "lowerarm", "hand", "thigh", "calf", "foot", "ball")]; W = {n: np.zeros(len(v)) for n in names}
	x, y, z = v.T; ax = np.abs(x); left = x > 0; sh, el, wr, hip, kn, an, nk, ch, wa = (np.array(J[k]) for k in ("sh", "elbow", "wrist", "hip", "knee", "ankle", "neck", "chest", "waist"))
	arm = sm(sh[0] - .035, sh[0] + .05, ax) * (y > ch[1] - .06) * (z > -.17) * (y < sh[1] + .16); leg = sm(hip[1] + .06, hip[1] - .09, y) * (ax < sh[0] + .1)
	if who == "cub": leg = leg * (1 - sm(-.13, -.19, z)); 
	rest = 1 - np.maximum(arm, leg); u, m = sm(el[0] - .055, el[0] + .055, ax), sm(wr[0] - .04, wr[0] + .02, ax); kk, aa, bb = sm(kn[1] + .06, kn[1] - .06, y), sm(an[1] + .09, an[1] + .0, y), sm(.07, .13, z)
	for sd, on in (("_l", left), ("_r", ~left)):
		W["upperarm" + sd] += arm * (1 - u) * on; W["lowerarm" + sd] += arm * u * (1 - m) * on; W["hand" + sd] += arm * m * on
		W["thigh" + sd] += leg * (1 - kk) * on; W["calf" + sd] += leg * kk * (1 - aa) * on; W["foot" + sd] += leg * aa * (1 - bb) * on; W["ball" + sd] += leg * aa * bb * on
	a = sm(hip[1] + .07, wa[1] - .02, y); b = sm(wa[1] - .02, wa[1] + .05, y); d = sm(ch[1] - .16 * c["torso"], ch[1] - .11 * c["torso"], y); d = np.where((z < -.15) & (who not in ("cub", "ian", "shelby")), 1, d)
	W["pelvis"] += rest * (1 - a) * (1 - d); W["spine_01"] += rest * a * (1 - b) * (1 - d); W["spine_02"] += rest * a * b * (1 - d)
	n = sm(nk[1] + .03, nk[1] + (.5 if who == "kepler" else .06), y) * (z > -.2); W["spine_03"] += rest * d * (1 - n) + rest * (1 - d) * 0; W["neck_01"] += rest * d * n
	M = np.stack([W[n] for n in names], 1); M /= np.maximum(M.sum(1, keepdims=True), 1e-6); return names, M
def mesh(name, v, f, uv, n, mat, swap=True):
	me = bpy.data.meshes.new(name); me.from_pydata([B(p) for p in v] if swap else [Vector(p) for p in v], [], f.tolist()); me.uv_layers.new(name="UVMap"); li = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li)
	u = uv[li].copy(); u[:, 1] = 1 - u[:, 1]; me.uv_layers[0].data.foreach_set("uv", u.reshape(-1)); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([B(q) for q in n]); me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
	o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
for who in WHO:
	bpy.ops.wm.read_factory_settings(use_empty=True); info, P = pickle.load(open("%s/%s/parts.pkl" % (SRC, who), "rb")); c, J = info["c"], info["J"]; S, HS = c["S"], c["S"] * c["HS"]
	bpy.ops.import_scene.gltf(filepath=U1); arm = next(o for o in bpy.data.objects if o.type == "ARMATURE"); keep = set(ANIMS[who])
	for o in list(bpy.data.objects):
		if o != arm: bpy.data.objects.remove(o)
	have = {a.name for a in bpy.data.actions}
	if keep - have:
		before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=U2)
		for o in set(bpy.data.objects) - before: bpy.data.objects.remove(o)
	for a in list(bpy.data.actions):
		if a.name not in keep: bpy.data.actions.remove(a)
	arm.animation_data_clear(); old = {b.name: (b.head_local.copy(), b.tail_local.copy(), b.parent.name if b.parent else None) for b in arm.data.bones}
	T = {"pelvis": J["pelvis"], "spine_02": J["waist"], "spine_03": J["chest"], "neck_01": J["neck"], "Head": J["head"]}
	for s, q in (("_l", 1), ("_r", -1)):
		for n, k in (("upperarm", "sh"), ("lowerarm", "elbow"), ("hand", "wrist"), ("thigh", "hip"), ("calf", "knee"), ("foot", "ankle"), ("ball", "toe")): p = J[k]; T[n + s] = (p[0] * q, p[1], p[2])
	new = {}
	def place(n):
		if n in new: return new[n]
		h, t, p = old[n]; new[n] = B(T[n]) * S if n in T else (place(p) + (h - old[p][0]) * S if p else h * S); return new[n]
	hip_scale = (J["hip"][1] * S) / .932
	bpy.context.view_layer.objects.active = arm; arm.select_set(True); bpy.ops.object.mode_set(mode="EDIT"); eb = arm.data.edit_bones
	for n in list(old): place(n)
	gone = [n for n in old if any(k in n for k in ("thumb", "index", "middle", "ring", "pinky", "leaf"))]
	for n in old:
		if n not in gone: b = eb[n]; b.use_connect = False
	for n in old:
		if n not in gone: b = eb[n]; r = b.roll; d = old[n][1] - old[n][0]; m = b.matrix.copy(); b.head = new[n]; b.tail = new[n] + d; b.roll = r
	for n in gone: eb.remove(eb[n])
	bpy.ops.object.mode_set(mode="OBJECT")
	for a in bpy.data.actions:
		for cb in curves(a):
			for fc in list(cb.fcurves):
				bone = fc.data_path.split('"')[1] if '"' in fc.data_path else ""
				if bone in gone or fc.data_path.endswith("scale") or (fc.data_path.endswith("location") and bone != "pelvis"): cb.fcurves.remove(fc)
				elif fc.data_path.endswith("location"):
					for k in fc.keyframe_points: k.co.y *= hip_scale; k.handle_left.y *= hip_scale; k.handle_right.y *= hip_scale
		a.use_fake_user = True; tr = (arm.animation_data or arm.animation_data_create()).nla_tracks.new(); tr.name = a.name; st = tr.strips.new(a.name, 0, a)
		if a.slots: st.action_slot = a.slots[0]
	# the body and its helmet are one skin; the helmet's corners are marked in red so the game can take it off
	v, f, uv, n, _ = P["body"]; names, W = weights(v, J, c, who); head = np.array(J["head"]); v = v * S; red = np.zeros(len(v))
	if "helmet" in P:
		hv, hf, huv, hn, _ = P["helmet"]; hw = np.zeros((len(hv), len(names))); hw[:, names.index("neck_01")] = 1; f = np.concatenate([f, hf + len(v)]); v = np.concatenate([v, hv * HS + head * S]); uv, n, W, red = np.concatenate([uv, huv]), np.concatenate([n, hn]), np.concatenate([W, hw]), np.concatenate([red, np.ones(len(hv))])
	o = mesh("suit", v, f, uv, n, who + "_suit")
	if "helmet" in P:
		ca = o.data.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); cc = np.zeros((len(v), 4), np.float32); cc[:, 0] = red; cc[:, 3] = 1; ca.data.foreach_set("color", cc.reshape(-1)); o.data.color_attributes.active_color_name = "Color"; o.data.color_attributes.render_color_index = 0
	for i, nm in enumerate(names):
		q = np.flatnonzero(W[:, i] > .004)
		if len(q): g = o.vertex_groups.new(name=nm); [g.add([int(k)], float(W[k, i]), "REPLACE") for k in q]
	o.parent = arm; md = o.modifiers.new("Armature", "ARMATURE"); md.object = arm
	def pin(nm, part, at, yaw=0.0, k=1.0):
		v, f, uv, n, _ = P[part]; o = mesh(nm, v * HS, f, uv, n, who + "_head"); o.parent = arm; o.parent_type = "BONE"; o.parent_bone = "Head"
		if nm == "skull" and who in faces.F:          # how far each corner goes with the jaw, the lips, the brows and the smile; and how long the fur is
			cc, L = faces.weights(who, v); ca = o.data.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); ca.data.foreach_set("color", cc.reshape(-1)); o.data.color_attributes.active_color_name = "Color"; o.data.color_attributes.render_color_index = 0
			li = np.zeros(len(o.data.loops), np.int32); o.data.loops.foreach_get("vertex_index", li); u2 = o.data.uv_layers.new(name="Fur"); q = np.zeros((len(li), 2), np.float32); q[:, 0] = L[li] * 20.0; q[:, 1] = 1.0; u2.data.foreach_set("uv", q.reshape(-1))
		o.matrix_world = Matrix.Translation(B(head * S + np.array(at) * HS)) @ Matrix.Rotation(yaw, 4, "Z"); return o
	if "skull" in P:
		pin("skull", "skull", (0, 0, 0)); h = info["hinge"]; e = info.get("eye"); t = np.radians(info.get("turn", 0))
		if "jaw" in P: P["jaw"] = (P["jaw"][0] - np.array(h, np.float32),) + tuple(P["jaw"][1:]); pin("jaw", "jaw", h)
		for sd, q in () if e is None else (("l", 1), ("r", -1)): p = (e[0] * q, e[1], e[2]); pin("eye_" + sd, "eye", p, t * q); pin("lid_" + sd, "lid", p, t * q)
	os.makedirs(OUT, exist_ok=True)
	bpy.ops.export_scene.gltf(filepath="%s/%s.glb" % (OUT, who), export_format="GLB", export_yup=True, export_animations=True, export_animation_mode="NLA_TRACKS", export_materials="EXPORT", export_image_format="NONE", export_tangents=True, export_def_bones=False, export_optimize_animation_size=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_force_sampling=True)
	print("rigged", who, round(J["head"][1] * S, 2), os.path.getsize("%s/%s.glb" % (OUT, who)) // 1024, "KB")
