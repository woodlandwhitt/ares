// A face is one piece. How far each corner of it goes with the jaw, the lips, the brows and the corners of the mouth is painted on it (vertex
// color, from tools/art/sculpt/faces.py), and this is what pulls on them.
uniform float head = 1.0;                          // how big it was made
uniform vec3 hinge = vec3(0.0, -0.016, 0.004);
uniform float ajar = 0.0;                          // it was sculpted this far open
uniform float gape = 0.40;                         // how far the jaw goes, in radians
instance uniform vec4 say = vec4(0.0);             // open, wide, round, smile
instance uniform vec4 brows = vec4(0.0);           // up, worried (inner ends up), cross (inner ends down), one up on its own
vec3 pull(vec3 v, vec4 c) {
	vec3 p = v / head; float side = clamp(p.x * 30.0, -1.0, 1.0), ax = abs(p.x);
	float a = (say.x * (1.0 - say.z * 0.35) - ajar) * gape * c.r; vec3 q = p - hinge; float s = sin(a), k = cos(a); q.yz = vec2(q.y * k - q.z * s, q.y * s + q.z * k); p = q + hinge;
	p.x *= 1.0 + c.g * (say.y * 0.20 - say.z * 0.34); p.z += c.g * (say.z * 0.010 - say.y * 0.003);
	p += c.a * say.w * vec3(side * 0.0055, 0.0085, -0.0025);
	float in_ = 1.0 - smoothstep(0.012, 0.055, ax);
	p.y += c.b * (brows.x * 0.010 + brows.y * (in_ * 0.012 - 0.003) - brows.z * (in_ * 0.012 - 0.002) + brows.w * step(0.0, p.x) * 0.012);
	p.x -= c.b * brows.z * in_ * side * 0.004;
	return p * head;
}
