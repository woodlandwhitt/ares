// floats IN.bin [tolerance]: which pieces of a scene aren't touching anything that's touching the ground?
// Input: int32 count of meshes, then for each: int32 name length, name, int32 flags (1 = ground), int32 vertex count (3 per triangle), float32 xyz...
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <stdint.h>
typedef struct { float a[3], b[3], c[3]; int isl; } Tri;
typedef struct { char *name; int ground; } Mesh;
static int *par; static int find(int x) { while (par[x] != x) { par[x] = par[par[x]]; x = par[x]; } return x; }
static void join(int a, int b) { a = find(a); b = find(b); if (a != b) par[a > b ? a : b] = a < b ? a : b; }
static uint64_t key(int x, int y, int z) { return ((uint64_t)(x + 1048576) << 42) | ((uint64_t)(y + 1048576) << 21) | (uint64_t)(z + 1048576); }
static uint64_t mix(uint64_t h) { h ^= h >> 31; h *= 0x7fb5d329728ea185ULL; h ^= h >> 27; h *= 0x81dadef4bc2dd44dULL; return h ^ (h >> 33); }
typedef struct { uint64_t k; int v; } Slot;
typedef struct { Slot *s; size_t n, cap; } Map;
static void mnew(Map *m, size_t c) { m->cap = 1; while (m->cap < c) m->cap <<= 1; m->n = 0; m->s = malloc(m->cap * sizeof(Slot)); for (size_t i = 0; i < m->cap; i++) m->s[i].v = -1; }
static int *mget(Map *m, uint64_t k, int make) {
	if (make && m->n * 2 > m->cap) { Map q; mnew(&q, m->cap * 2); for (size_t i = 0; i < m->cap; i++) if (m->s[i].v != -1) { int *p = mget(&q, m->s[i].k, 1); *p = m->s[i].v; q.n++; } free(m->s); *m = q; }
	size_t i = mix(k) & (m->cap - 1); while (m->s[i].v != -1 && m->s[i].k != k) i = (i + 1) & (m->cap - 1);
	if (m->s[i].v == -1) { if (!make) return NULL; m->s[i].k = k; } return &m->s[i].v; }
int main(int n, char **v) {
	FILE *f = fopen(v[1], "rb"); float tol = n > 2 ? atof(v[2]) : 0.02f; int mc; if (!f || fread(&mc, 4, 1, f) != 1) return 1;
	Mesh *M = calloc(mc, sizeof(Mesh)); size_t tn = 0, tc = 1 << 20; Tri *T = malloc(tc * sizeof(Tri)); int *own = malloc(4 * 1); int in = 0, ic = 1 << 16; par = malloc(ic * 4); int *imesh = malloc(ic * 4);
	for (int m = 0; m < mc; m++) {
		int l, vc; if (fread(&l, 4, 1, f) != 1) return 1; M[m].name = calloc(l + 1, 1); if (fread(M[m].name, 1, l, f) != (size_t)l) return 1; if (fread(&M[m].ground, 4, 1, f) != 1 || fread(&vc, 4, 1, f) != 1) return 1;
		float *P = malloc(vc * 12 + 4); if (fread(P, 12, vc, f) != (size_t)vc) return 1;
		// pieces of the mesh that share corners are one thing
		Map w; mnew(&w, vc * 2 + 16); int *id = malloc(vc * 4), vn = 0; int *up = malloc(vc * 4);
		for (int i = 0; i < vc; i++) { int *q = mget(&w, key(lroundf(P[i * 3] * 1500), lroundf(P[i * 3 + 1] * 1500), lroundf(P[i * 3 + 2] * 1500)), 1); if (*q == -1) { *q = vn; up[vn] = vn; vn++; w.n++; } id[i] = *q; }
		#define F(x) ({ int _x = (x); while (up[_x] != _x) { up[_x] = up[up[_x]]; _x = up[_x]; } _x; })
		for (int i = 0; i < vc; i += 3) { int a = F(id[i]), b = F(id[i + 1]); if (a != b) up[b] = a; int c = F(id[i + 2]); a = F(id[i]); if (a != c) up[c] = a; }
		int *isl = malloc(vn * 4 + 4); for (int i = 0; i < vn; i++) isl[i] = -1;
		for (int i = 0; i < vc; i += 3) {
			int r = M[m].ground ? 0 : F(id[i]); if (isl[r] < 0) { if (in + 1 >= ic) { ic *= 2; par = realloc(par, ic * 4); imesh = realloc(imesh, ic * 4); } isl[r] = in; par[in] = in; imesh[in] = m; in++; }
			if (tn + 1 >= tc) { tc *= 2; T = realloc(T, tc * sizeof(Tri)); } memcpy(T[tn].a, P + i * 3, 36); T[tn].isl = isl[r]; tn++; }
		free(P); free(w.s); free(id); free(up); free(isl); }
	fclose(f);
	float *lo = malloc(in * 12), *hi = malloc(in * 12); for (int i = 0; i < in * 3; i++) { lo[i] = 1e9; hi[i] = -1e9; }
	for (size_t t = 0; t < tn; t++) for (int c = 0; c < 3; c++) for (int k = 0; k < 3; k++) { float q = T[t].a[c * 3 + k]; int j = T[t].isl * 3 + k; if (q < lo[j]) lo[j] = q; if (q > hi[j]) hi[j] = q; }
	// 1: mark where the small things are. 2: go over everything and see who shares a place
	Map cell, coarse; mnew(&cell, 1 << 22); mnew(&coarse, 1 << 16); float s = tol;
	for (int pass = 0; pass < 2; pass++) for (size_t t = 0; t < tn; t++) {
		int is = T[t].isl; float *a = T[t].a, *b = T[t].b, *c = T[t].c; int big = 0; for (int k = 0; k < 3; k++) if (hi[is * 3 + k] - lo[is * 3 + k] > 6.0f) big = 1; if (pass == 0 && big) continue;
		float e = 0; for (int q = 0; q < 3; q++) { float *u = T[t].a + q * 3, *w = T[t].a + ((q + 1) % 3) * 3; float d = 0; for (int k = 0; k < 3; k++) d += (u[k] - w[k]) * (u[k] - w[k]); if (d > e) e = d; } e = sqrtf(e);
		int N = (int)ceilf(e / (s * 0.7f)); if (N < 1) N = 1; int step = 1, B = 1; if (N > 64) { B = (N + 31) / 32; }
		(void)step;
		for (int bi = 0; bi < B; bi++) for (int bj = 0; bj < B - bi; bj++) {
			int i0 = N * bi / B, i1 = N * (bi + 1) / B, j0 = N * bj / B, j1 = N * (bj + 1) / B;
			if (pass == 1 && B > 1) { // is there anything small near this patch at all?
				float m0[3], m1[3]; for (int k = 0; k < 3; k++) { m0[k] = 1e9; m1[k] = -1e9; } for (int q = 0; q < 4; q++) { float x = (float)(q & 1 ? i1 : i0) / N, y = (float)(q & 2 ? j1 : j0) / N; for (int k = 0; k < 3; k++) { float p = a[k] + (b[k] - a[k]) * x + (c[k] - a[k]) * y; if (p < m0[k]) m0[k] = p; if (p > m1[k]) m1[k] = p; } }
				int any = 0; for (int x = floorf(m0[0] - .05f); x <= floorf(m1[0] + .05f) && !any; x++) for (int y = floorf(m0[1] - .05f); y <= floorf(m1[1] + .05f) && !any; y++) for (int z = floorf(m0[2] - .05f); z <= floorf(m1[2] + .05f); z++) if (mget(&coarse, key(x, y, z), 0)) { any = 1; break; } if (!any) continue; }
			for (int i = i0; i <= i1; i++) for (int j = j0; j <= j1 && i + j <= N; j++) {
				float x = (float)i / N, y = (float)j / N, p[3]; for (int k = 0; k < 3; k++) p[k] = a[k] + (b[k] - a[k]) * x + (c[k] - a[k]) * y;
				int g[3] = { floorf(p[0] / s), floorf(p[1] / s), floorf(p[2] / s) };
				if (pass == 0) { int *q = mget(&cell, key(g[0], g[1], g[2]), 1); if (*q == -1) { *q = is; cell.n++; } else join(*q, is); q = mget(&coarse, key(floorf(p[0]), floorf(p[1]), floorf(p[2])), 1); if (*q == -1) { *q = 1; coarse.n++; } }
				else for (int k = 0; k < 7; k++) { static const int D[7][3] = {{0,0,0},{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}}; int *q = mget(&cell, key(g[0] + D[k][0], g[1] + D[k][1], g[2] + D[k][2]), 0); if (q) join(*q, is); } } } }
	// what's held up by the ground?
	char *ok = calloc(in, 1); for (int i = 0; i < in; i++) if (M[imesh[i]].ground) ok[find(i)] = 1;
	int bad = 0; float *L = malloc(in * 12), *H = malloc(in * 12); int *cnt = calloc(in, 4), *bigm = malloc(in * 4); float *bs = calloc(in, 4); for (int i = 0; i < in * 3; i++) { L[i] = 1e9; H[i] = -1e9; }
	for (int i = 0; i < in; i++) { int r = find(i); float d = 0; for (int k = 0; k < 3; k++) { if (lo[i * 3 + k] < L[r * 3 + k]) L[r * 3 + k] = lo[i * 3 + k]; if (hi[i * 3 + k] > H[r * 3 + k]) H[r * 3 + k] = hi[i * 3 + k]; d += hi[i * 3 + k] - lo[i * 3 + k]; } cnt[r]++; if (d >= bs[r]) { bs[r] = d; bigm[r] = imesh[i]; } }
	for (int i = 0; i < in; i++) if (find(i) == i && !ok[i]) { float d = 0; for (int k = 0; k < 3; k++) d = fmaxf(d, H[i * 3 + k] - L[i * 3 + k]); if (d < 0.03f) continue; bad++; printf("%-44.44s mid (%.2f, %.2f, %.2f) size (%.2f, %.2f, %.2f) low %.3f pieces %d\n", M[bigm[i]].name, (L[i*3]+H[i*3])/2, (L[i*3+1]+H[i*3+1])/2, (L[i*3+2]+H[i*3+2])/2, H[i*3]-L[i*3], H[i*3+1]-L[i*3+1], H[i*3+2]-L[i*3+2], L[i*3+1], cnt[i]); }
	printf("= %d meshes, %d pieces, %zu triangles, %d floating\n", mc, in, tn, bad); return 0; }
