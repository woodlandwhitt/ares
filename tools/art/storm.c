// The front of a dust storm, ray by ray: lobes on lobes on lobes, leaning over at the top. gcc -O3 -march=native -ffast-math -fopenmp storm.c -lm -o storm; ./storm W H out.raw
// out: which way it faces (r, g), how lit it'd be with the sun behind it and the sky above (b), how much of it there is (a). It joins up with itself left to right.
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <stdint.h>
#define PER 8.0f
static inline uint32_t h3(int x, int y, int z) { uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)z * 2147483647u; h = (h ^ (h >> 13)) * 1274126177u; return h ^ (h >> 16); }
static inline float u(uint32_t h) { return (h & 0xffffff) / 16777216.0f; }
static inline int wrap(int x, int n) { x %= n; return x < 0 ? x + n : x; }
// value noise that repeats every n cells in x
static float vn(float x, float y, float z, int n, int s) { int i = (int)floorf(x), j = (int)floorf(y), k = (int)floorf(z); float a = x - i, b = y - j, c = z - k; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b); c = c * c * (3 - 2 * c); float r = 0;
	for (int q = 0; q < 8; q++) { int dx = q & 1, dy = q >> 1 & 1, dz = q >> 2; r += u(h3(wrap(i + dx, n), j + dy, k + dz + s * 57)) * (dx ? a : 1 - a) * (dy ? b : 1 - b) * (dz ? c : 1 - c); } return r; }
// round things, packed together
static float puff(float x, float y, float z, int n, int s) { int i = (int)floorf(x), j = (int)floorf(y), k = (int)floorf(z); float m = 9;
	for (int c = -1; c <= 1; c++) for (int b = -1; b <= 1; b++) for (int a = -1; a <= 1; a++) { uint32_t h = h3(wrap(i + a, n), j + b, k + c + s * 131); float dx = i + a + .15f + .7f * u(h) - x, dy = j + b + .15f + .7f * u(h * 2654435761u) - y, dz = k + c + .15f + .7f * u(h * 40503u + 77u) - z, w = .75f + .5f * u(h * 97u + 5u), d = (dx * dx + dy * dy + dz * dz) * w; if (d < m) m = d; }
	return 1.0f - m; }
static float D(float x, float y, float z) {          // more than 0: inside it
	float wx = vn(x * 1.0f, y * 1.0f, z * 1.0f, 8, 1) - .5f, wy = vn(x * 1.0f, y * 1.0f, z, 8, 2) - .5f;
	float tall = 1.78f + .75f * (vn(x * .5f, 0, 0, 4, 3) - .5f) * 2 + .34f * (vn(x * 1.5f, 0, 0, 12, 4) - .5f) * 2;
	float lean = z + .34f * sinf(fminf(y / tall, 1.2f) * 2.4f) - .20f, top = (tall - y) * .85f, s = fminf(lean, top); s = s - .12f * expf(-fabsf(lean - top) * 4);
	if (s < -1.0f) return s;
	x += wx * .55f; y += wy * .55f; float r = y * .22f;
	s += .62f * puff(x, y * .82f - r * .2f, z, 8, 5) - .40f;
	if (s < -.5f) return s;
	s += .30f * puff(x * 2 + wy * .5f, y * 1.8f, z * 2, 16, 6) - .20f; s += .145f * puff(x * 4 + wy, y * 3.8f, z * 4, 32, 7) - .095f; 
	s += .070f * puff(x * 8, y * 8, z * 8, 64, 8) - .045f; s += .030f * (vn(x * 20, y * 20, z * 20, 160, 9) - .5f) + .018f * (vn(x * 40, y * 40, z * 40, 320, 10) - .5f); return s; }
int main(int c, char** v) { int W = atoi(v[1]), H = atoi(v[2]); uint8_t* o = malloc(W * H * 4); float TOP = 3.0f;
#pragma omp parallel for schedule(dynamic, 4)
	for (int q = 0; q < H; q++) for (int p = 0; p < W; p++) { float x = (p + .5f) / W * PER, y = TOP * (1 - (q + .5f) / H), a = 0, li = 0, nx = 0, ny = 0; float z = -1.5f;
		while (z < 1.6f && a < .985f) { float d = D(x, y, z);
			if (d < -.03f) { z += fmaxf(.02f, -d * .42f); continue; }
			float st = .022f, k = fminf(1, (d + .03f) * 9) * 9.0f * st; k = 1 - expf(-k * 1.6f);
			float e = .035f, gx = D(x + e, y, z) - D(x - e, y, z), gy = D(x, y + e, z) - D(x, y - e, z), gz = D(x, y, z + e) - D(x, y, z - e), l = sqrtf(gx * gx + gy * gy + gz * gz) + 1e-5f;
			float up = 0; for (int i = 1; i <= 5; i++) { float t = .055f * i * i * .6f; up += fmaxf(0, D(x, y + t * .86f, z - t * .5f)) * (i < 3 ? 1.0f : .8f); }
			float w = (1 - a) * k; nx -= gx / l * w; ny -= gy / l * w; li += expf(-up * 1.9f) * w; a += w; z += st; }
		if (a > 1e-3f) { nx /= a; ny /= a; li /= a; } uint8_t* t = o + (q * W + p) * 4; t[0] = (uint8_t)(127.5f + 127 * nx); t[1] = (uint8_t)(127.5f + 127 * ny); t[2] = (uint8_t)(255 * fminf(1, li)); t[3] = (uint8_t)(255 * fminf(1, a / .985f)); }
	FILE* f = fopen(v[3], "wb"); fwrite(o, 4, W * H, f); fclose(f); return 0; }
