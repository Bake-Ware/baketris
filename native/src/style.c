#include "style.h"
#include <stdio.h>

static const float VEL[] = {['x'] = 0.75f, ['X'] = 1.0f, ['o'] = 0.55f, ['g'] = 0.35f, ['m'] = 0.75f};
static float vel_of(char c) { return (c == 'x' || c == 'X' || c == 'o' || c == 'g' || c == 'm') ? VEL[(int)c] : 0.75f; }

// -- reading ------------------------------------------------------------------------------------------------------------------
typedef struct { char *w[64]; int n; } Words;
static void split(char *s, Words *w) { w->n = 0; char *p = s; while (*p) { while (*p == ' ' || *p == '\t') *p++ = 0; if (!*p || *p == '#') { *p = 0; break; } if (w->n < 64) w->w[w->n++] = p; while (*p && *p != ' ' && *p != '\t') p++; } }
static int nums(const char *s, float *o, int max) { int n = 0; while (n < max) { char *e; float f = strtof(s, &e); if (e == s) break; o[n++] = f; s = e; if (*s == ',') s++; else break; } return n; }
static int pats(const char *s, char (*o)[28], int max) { int n = 0; while (*s && n < max) { int k = 0; while (*s && *s != ',') { if (k < 27) o[n][k++] = *s; s++; } o[n][k] = 0; n++; if (*s == ',') s++; } return n; }

int styles_parse(Styles *st, const Voices *vs, const char *text, int len) {
	char *buf = malloc(len + 2); memcpy(buf, text, len); buf[len] = '\n'; buf[len + 1] = 0;
	int line = 0; Style *s = 0; char *p = buf; int bad = 0; float f[8];
	while (*p && !bad) {
		char *e = strchr(p, '\n'); *e = 0; line++; Words w; uint32_t h = hash_bytes(p, (int)strlen(p), 2166136261u); split(p, &w); p = e + 1;
		if (!w.n) continue;
#define BAD(...) { snprintf(st->err, 160, "line %d: ", line); snprintf(st->err + strlen(st->err), 100, __VA_ARGS__); bad = line; break; }
		if (!strcmp(w.w[0], "style")) {
			if (w.n < 2) BAD("a style needs a name");
			if (st->n == st->cap) { st->cap = st->cap ? st->cap * 2 : 70; st->s = realloc(st->s, sizeof(Style) * st->cap); }
			s = &st->s[st->n++]; memset(s, 0, sizeof *s); snprintf(s->name, 20, "%s", w.w[1]); s->hash = h; s->low = -3.2f; s->mel = -0.5f; s->balance = 1; s->crash = s->crash2 = -1;
			s->room[0] = 1; s->room[1] = 5000; s->room[2] = 160; s->room[3] = 0.015f;
			continue;
		}
		if (!s) BAD("before the first style");
		s->hash = hash_bytes(&h, 4, s->hash);
		if (!strcmp(w.w[0], "part")) {                       // part base bass synthbass r.rrr.rrr key=value ...
			if (w.n < 4 || s->nparts >= MAX_PARTS) BAD("part STEM ROLE INSTRUMENT [PATTERN] ...");
			Part *a = &s->part[s->nparts++]; memset(a, 0, sizeof *a);
			static const char *ST[] = {"base", "bass2", "gtr2", "lead"}, *RO[] = {"bass", "arp", "chord", "drone", "mel", "harm"}; a->stem = a->role = -1;
			for (int i = 0; i < 4; i++) if (!strcmp(w.w[1], ST[i])) a->stem = i;
			for (int i = 0; i < 6; i++) if (!strcmp(w.w[2], RO[i])) a->role = i;
			if (a->stem < 0 || a->role < 0) BAD("%s %s?", w.w[1], w.w[2]);
			a->tune = a->role == R_MEL; a->gate = a->role == R_MEL || a->role == R_HARM ? 0.92f : 0.9f; a->reg = 60; a->vel = 1; a->grid = 1; a->runs = 1; a->lo = 26; a->duck_s = 0.14f; a->del_lp = 4500; a->chorus_d = 0.0025f; a->mute = -1;
			char *in = w.w[3], *plus = strchr(in, '+'); if (plus) *plus = 0;
			a->inst[0] = voice_find(vs, in, 0); a->ninst = 1; if (a->inst[0] < 0) BAD("no voice %s", in);
			if (plus) { a->inst[1] = voice_find(vs, plus + 1, 0); a->ninst = 2; if (a->inst[1] < 0) BAD("no voice %s", plus + 1); }
			int i = 4; if (i < w.n && !strchr(w.w[i], '=')) a->npat = pats(w.w[i++], a->pat, 4);
			for (; i < w.n; i++) {
				char *k = w.w[i], *v = strchr(k, '='); float x = 0; if (v) { *v++ = 0; x = strtof(v, 0); }
#define K(n) else if (!strcmp(k, n))
				if (!v) { if (!strcmp(k, "grace")) a->grace = 1; K("still") a->runs = 0; K("strings") a->own = 1; else BAD("%s?", k); }
				K("gain") a->gain = x; K("pan") a->pan = x; K("gate") a->gate = x; K("strum") a->strum = x; K("vel") a->vel = x; K("oct") a->oct = (int)x; K("reg") a->reg = (int)x;
				K("rep") a->rep = (int)x; K("grid") a->grid = (int)x; K("lo") a->lo = (int)x; K("late") a->late = x; K("jit") a->jit = x;
				K("voice") a->kind = !strcmp(v, "power") ? K_POWER : !strcmp(v, "spread") ? K_SPREAD : !strcmp(v, "oct") ? K_OCT : !strcmp(v, "two") ? K_TWO : !strcmp(v, "riff") ? K_RIFF : K_TRIAD;
				K("when") { char *q = v; while (*q) { if (!strncmp(q, "verse", 5)) a->when |= W_VERSE; if (!strncmp(q, "chorus", 6)) a->when |= W_CHORUS; if (!strncmp(q, "late", 4)) a->when |= W_LATE; if (!strncmp(q, "68", 2)) a->when |= W_68; if (!strncmp(q, "44", 2)) a->when |= W_44; q = strchr(q, ','); if (!q) break; q++; } }
				K("mute") { a->mute = voice_find(vs, v, 0); if (a->mute < 0) BAD("no voice %s", v); }
				K("p68") a->np68 = pats(v, a->p68, 2); K("slow") a->nslow = pats(v, a->slow, 2);
				K("amp") a->amp = x; K("twang") { a->amp = x; a->cab = 1; } K("drive") a->drive = x; K("hp") a->hp = x; K("lp") a->lp = x; K("eq") { const char *c = v; a->neq = parse_curve(&c, a->eq, MAX_CURVE); }
				K("trem") { nums(v, f, 2); a->trem_d = f[0]; a->trem_r = f[1]; } K("duck") { int n = nums(v, f, 2); a->duck = f[0]; if (n > 1) a->duck_s = f[1]; }
				K("double") a->dbl = x; K("chorus") { int n = nums(v, f, 2); a->chorus = f[0]; if (n > 1) a->chorus_d = f[1]; }
				K("delay") { int n = nums(v, f, 4); if (n < 3) BAD("delay=steps,level,taps"); a->del = f[0]; a->del_a = f[1]; a->taps = (int)f[2]; if (a->taps > 5) a->taps = 5; a->del_b = n > 3 ? f[3] : f[1]; }
				K("delay_lp") a->del_lp = x; K("verb") a->verb = x; K("hall") a->hall = x;
				else BAD("%s?", k);
			}
			if (bad) break;
			if (a->role < R_MEL && !a->npat) BAD("a pattern?");
		} else if (!strcmp(w.w[0], "drum") || !strcmp(w.w[0], "fill") || !strcmp(w.w[0], "intro")) {      // drum kick x...x... GAIN PAN key ...
			if (w.n < 4 || s->ndrums >= 24) BAD("drum NAME PATTERN GAIN [PAN]");
			Drum *d = &s->drum[s->ndrums++]; memset(d, 0, sizeof *d); d->fill = w.w[0][0] == 'f'; d->intro = w.w[0][0] == 'i';
			d->v = voice_find(vs, w.w[1], 1); if (d->v < 0) BAD("no drum %s", w.w[1]);
			snprintf(d->pat, 28, "%s", w.w[2]); d->gain = strtof(w.w[3], 0);
			for (int i = 4; i < w.n; i++) {
				char *k = w.w[i], *v = strchr(k, '='); if (v) *v++ = 0;
				if (!strcmp(k, "thin")) d->thin = 1; K("ducks") d->ducks = 1; K("firm") d->firm = 1; K("kick") d->kind = 1; K("snare") d->kind = 2; else if (v && !strcmp(k, "p68")) snprintf(d->p68, 28, "%s", v); else if (v && !strcmp(k, "slow")) snprintf(d->slow, 28, "%s", v);
				else if (i == 4 && !v) d->pan = strtof(k, 0); else BAD("%s?", k);
			}
			if (bad) break;
		} else {
			const char *k = w.w[0], *v = w.n > 1 ? w.w[1] : ""; float x = strtof(v, 0);
			if (!strcmp(k, "room") || !strcmp(k, "hall")) { float *r = k[0] == 'r' ? s->room : s->hall; if (k[0] == 'h') s->has_hall = 1; for (int i = 0; i < 4 && i + 1 < w.n; i++) r[i] = strtof(w.w[i + 1], 0); if (w.n > 5) s->gshape = 1; if (r[0] > 6) r[0] = 6; if (r[0] < 0.05f) r[0] = 0.05f; }
			K("swing") s->swing = x; K("bus_drive") s->bus_drive = x; K("low") s->low = x; K("mel") s->mel = x; K("verb") s->dverb = x; K("drive") s->ddrive = x; K("balance") s->balance = strcmp(v, "off") != 0;
			K("bus_eq") { const char *c = v; s->nbus_eq = parse_curve(&c, s->bus_eq, MAX_CURVE); }
			K("crash") { s->crash = voice_find(vs, v, 1); s->crash2 = w.n > 2; if (s->crash < 0) BAD("no drum %s", v); }
			else BAD("%s?", k);
		}
	}
	for (int i = 0; i < st->n; i++) {                        // a style is also the voices it uses
		Style *q = &st->s[i]; for (int j = 0; j < q->nparts; j++) { for (int k = 0; k < q->part[j].ninst; k++) q->hash = hash_bytes(&vs->v[q->part[j].inst[k]].hash, 4, q->hash); if (q->part[j].mute >= 0) q->hash = hash_bytes(&vs->v[q->part[j].mute].hash, 4, q->hash); }
		for (int j = 0; j < q->ndrums; j++) q->hash = hash_bytes(&vs->v[q->drum[j].v].hash, 4, q->hash);
	}
	free(buf); return bad;
}
void styles_free(Styles *st) { free(st->s); memset(st, 0, sizeof *st); }

// -- a pattern of sixteen steps in another metre --------------------------------------------------------------------------------
static int fit(const char *pat, const char *p68, const Bar *b, char *o) {
	int L = (int)strlen(pat), n = b->steps > 48 ? 48 : b->steps; char t[28];
	if (b->kind == M_COMPOUND) {                             // six-eight: twelve steps, and round again for nine and twelve
		if (p68 && *p68) snprintf(t, 28, "%s", p68);
		else {
			int hits = 0, on4 = 0, back = 0; char c4 = 'x', c0 = 'x'; for (int i = 0; i < L; i++) if (pat[i] != '.' && pat[i] != '-') { hits++; if (i == 4 || i == 12) { back++; if (c4 == 'x') c4 = pat[i]; } if (i % 4 == 0) on4++; if (i == 0) c0 = pat[i]; }
			memset(t, '.', 12); t[12] = 0;
			if (hits && hits == back) t[6] = c4;
			else if (hits == 4 && on4 == 4) { t[0] = t[6] = c0; }
			else for (int i = 0; i < 12; i++) { int j = i < 6 ? i : i + 2; t[i] = j < L ? pat[j] : '.'; }
		}
		int T = (int)strlen(t); if (!T) T = 1;
		for (int i = 0; i < n; i++) o[i] = t[i % T];
	} else if (n == 12) for (int i = 0; i < 12; i++) { int j = i < 8 ? i : i + 4; o[i] = j < L ? pat[j] : '.'; }
	else if (n <= 16) for (int i = 0; i < n; i++) o[i] = i < L ? pat[i] : '.';
	else for (int i = 0; i < n; i++) { int j = i < 16 ? i : 8 + (i - 16) % 8; o[i] = j < L ? pat[j] : '.'; }
	if (o[0] == '-') o[0] = '.';
	o[n] = 0; return n;
}

typedef struct { const Song *s; const Style *st; const Voices *vs; Arr *a; uint32_t rng; int total; } Cx;
static void push(Evs *v, Ev e) { if (v->n == v->cap) { v->cap = v->cap ? v->cap * 2 : 256; v->e = realloc(v->e, sizeof(Ev) * v->cap); } v->e[v->n++] = e; }
static double warp(const Cx *c, double pos) {                // swing
	float sw = c->st->swing; if (sw <= 0) return pos;
	const Bar *b = &c->s->bar[song_bar_at(c->s, pos)]; if (b->kind == M_COMPOUND) return pos;
	double r = pos - b->at, q = floor(r / 4) * 4, x = r - q; return b->at + q + (x < 2 ? x * (2 + sw) / 2 : (2 + sw) + (x - 2) * (2 - sw) / 2);
}
static double frame(const Cx *c, double pos) { return song_frame(c->s, warp(c, pos)); }
static float rnd(Cx *c) { return rng_next(&c->rng) / 4294967296.0f; }

static int bass_note(int pc) { return pc < 11 ? 36 + pc : 35; }
static int in(uint16_t set, int m) { return set >> ((m % 12 + 12) % 12) & 1; }
static int nbits(uint16_t x) { int n = 0; while (x) { n += x & 1; x >>= 1; } return n; }
static int near_pc(int pc, int ref, int span) { int best = ref, bd = 99; for (int m = ref - span; m <= ref + span; m++) if ((m % 12 + 12) % 12 == pc) { int d = abs(m - ref); if (d < bd) { bd = d; best = m; } } return best; }
static int up_pc(int pc, int from) { int m = from; while ((m % 12 + 12) % 12 != pc) m++; return m; }
static int root_note(const Harm *h) { return h->bass ? h->bass : bass_note(h->root); }

static int voicing(const Harm *h, const Part *p, int *o) {
	int reg = p->reg, n = 0;
	if (p->kind == K_RIFF) { int r = root_note(h); o[0] = r; o[1] = r + 7; o[2] = r + 12; return 3; }
	if (p->kind == K_POWER) { int r = near_pc(h->root, reg, 6); o[0] = r; o[1] = up_pc(h->fifth, r); o[2] = r + 12; return 3; }
	if (p->kind == K_OCT) { o[0] = near_pc(h->root, reg, 6); o[1] = o[0] + 12; return 2; }
	int pcs[3] = {h->root, h->third, h->fifth};
	for (int i = 0; i < 3; i++) { int m = near_pc(pcs[i], reg, 6), dup = 0; for (int j = 0; j < n; j++) if (o[j] == m) dup = 1; if (!dup) o[n++] = m; }
	for (int i = 1; i < n; i++) for (int j = i; j > 0 && o[j] < o[j - 1]; j--) { int t = o[j]; o[j] = o[j - 1]; o[j - 1] = t; }
	if (n < 3) o[n] = o[0] + 12, n++;
	if (p->kind == K_SPREAD) o[0] -= 12;
	if (p->kind == K_TWO && n > 2) n = 2;
	return n;
}
static int bass_of(const Cx *c, const Part *p, char ch, int bar, const Harm *h) {
	int oct = 12 * p->oct, root = root_note(h) + oct, lo = p->lo; if (!c->st->balance) ; else root = bass_note(h->root) + oct;
	while (root < lo) root += 12;
	if (ch == 'o') return root + 12;
	if (ch == 'f') return up_pc(h->fifth, root);
	if (ch == 't') return up_pc(h->third, root);
	if (ch == 'd') { for (int m = root; m > root - 12 && m >= lo; m--) if ((m % 12 + 12) % 12 == h->fifth) return m; return root; }
	if (ch == 'a') {
		const Harm *nx = song_harm(c->s, bar + 1, 0); int nr = (c->st->balance ? bass_note(nx->root) : root_note(nx)) + oct, best = root, bd = 99; while (nr < lo) nr += 12;
		if (nbits(h->scale) >= 5) for (int q = nr - 2; q <= nr + 2; q++) if (q != nr && in(h->scale, q) && q >= lo && abs(q - root) < bd) { bd = abs(q - root); best = q; }
		return best;
	}
	return root;
}
static int wants(const Cx *c, const Part *p, int i) {
	int w = p->when, S = c->s->sections; const Bar *b = &c->s->bar[i]; if (!w) return 1;
	if ((w & W_68) && b->kind != M_COMPOUND) return 0;
	if ((w & W_44) && b->kind == M_COMPOUND) return 0;
	if ((w & W_LATE) && !S && i < c->total / 4) return 0;
	if ((w & W_VERSE) && !(S && b->sec == 0)) return 0;
	if ((w & W_CHORUS) && b->sec == 0 && (S || !(w & W_LATE))) return 0;       // "chorus,late": a song without verses has it from a quarter on
	return 1;
}

static void put(Cx *c, const Part *p, Evs *o, double a, double b, float m, float v, int bar, int lane, int inst) {
	double fa = frame(c, a), fb = frame(c, b); int len = (int)((fb - fa) * p->gate); if (len < 300) len = 300; if (len > 8 * SR) len = 8 * SR;
	float vv = v * p->vel * c->s->bar[bar].dyn; vv = roundf((vv < 0.1f ? 0.1f : vv > 1 ? 1 : vv) * 8) / 8;
	int at = (int)(fa + 0.5) + (int)(p->late * SR / 1000) + (p->jit > 0 ? (int)(rnd(c) * p->jit) : 0);
	while (m > 108) m -= 12;
	while (m < 21) m += 12;
	if (inst >= 0) { push(o, (Ev){at, len, m, vv, (int16_t)inst, (uint8_t)lane, 0, 1}); return; }
	for (int k = 0; k < p->ninst; k++) push(o, (Ev){at, len, m, vv, (int16_t)p->inst[k], (uint8_t)(p->own ? lane : k), 0, 1});
}

static void play_pattern(Cx *c, const Part *p, Evs *o) {
	const Song *s = c->s; int slow = s->bpm < 100;
	for (int i = 0; i < s->nbars; i++) {
		const Bar *b = &s->bar[i]; if (!wants(c, p, i) || b->quiet) continue;
		const char *pt = slow && p->nslow && b->kind == M_SIMPLE ? p->slow[i % p->nslow] : p->pat[i % p->npat]; char t[52];
		int n = fit(pt, p->np68 ? p->p68[i % p->np68] : 0, b, t);
		for (int j = 0; j < n;) {
			char ch = t[j]; if (ch == '.' || ch == '-') { j++; continue; }
			int k = j + 1; while (k < n && t[k] == '-') k++;
			const Harm *h = song_harm(s, i, (double)j / n); int ms[4], nm = 0; float v = vel_of(ch); int inst = -1;
			if (p->role == R_BASS) { ms[nm++] = bass_of(c, p, ch, i, h); v = j % 8 == 0 ? 0.95f : 0.8f; }
			else if (p->role == R_ARP) {
				int want = ch - '0', m = p->reg, q = -1; if (want < 0 || want > 9) want = 0;
				uint16_t pcs = 1u << h->root | 1u << h->third | 1u << h->fifth;
				for (; m < 127; m++) if (in(pcs, m) && ++q == want) break;
				ms[nm++] = m; v = j % 4 == 0 ? 0.9f : 0.7f;
			} else if (p->role == R_CHORD) {
				if (ch == 'm' && p->mute >= 0) inst = p->mute;
				if (ch == 'm' && p->mute >= 0 && p->kind != K_RIFF) { ms[0] = near_pc(h->root, p->reg - 8, 6); ms[1] = ms[0] + 12; nm = 2; }
				else nm = voicing(h, p, ms);
			} else if (p->role == R_DRONE) { ms[nm++] = bass_note(s->bar[0].h[0].root) + 12 * p->oct; }
			int k2 = k; if (p->own && ch == 'x' && k == j + 1 && (k >= n || t[k] == '.')) k2 = j + 2;         // a stab rings into the gap
			for (int q = 0; q < nm; q++) {
				int before = o->n; put(c, p, o, b->at + j, b->at + k2, ms[q], v, i, p->own ? q : 0, inst);
				for (int e = before; e < o->n; e++) { o->e[e].at += (int)(p->strum * SR * q); if (p->kind == K_RIFF) o->e[e].g = q == 0 ? 1 : q == 1 ? 0.8f : 0.55f; }
			}
			j = k;
		}
	}
}

static void play_tune(Cx *c, const Part *p, Evs *o) {
	const Song *s = c->s;
	for (int k = 0; k < s->nmel; k++) {
		const SNote *n = &s->mel[k]; int i = song_bar_at(s, n->pos); if (!wants(c, p, i)) continue;
		const Bar *b = &s->bar[i]; double frac = (n->pos - b->at) / b->steps; int m = n->m + 12 * p->oct; float v = frac < 0.001 ? 0.95f : 0.82f;
		int half = frac < 0.001 || fabs(frac - 0.5) < 0.001;
		if (p->rep && n->len >= 4) { int q = (int)(n->len / p->rep); for (int r = 0; r < q; r++) put(c, p, o, n->pos + r * p->rep, n->pos + (r + 1) * p->rep, m, v * (r % 2 ? 0.8f : 1), i, 0, -1); }
		else if (p->grace && n->len >= 4 && half) {
			const Harm *h = song_harm(s, i, frac); int up = m + 1; while (up < m + 3 && !in(h->scale, up)) up++;
			put(c, p, o, n->pos, n->pos + 0.5, up, v * 0.6f, i, 0, -1); put(c, p, o, n->pos + 0.5, n->pos + n->len, m, v, i, 0, -1);
		} else put(c, p, o, n->pos, n->pos + n->len, m, v, i, 0, -1);
	}
}

// Over the tune: a third to a sixth up, in the bar's harmony on its long notes and its scale on the short; and runs
// through the chord where the tune rests or holds.
static void play_harmony(Cx *c, const Part *p, Evs *o) {
	const Song *s = c->s; double at = 0;
	for (int k = 0; k <= s->nmel; k++) {
		const SNote *n = k < s->nmel ? &s->mel[k] : 0; double to = n ? n->pos : s->nsteps;
		for (int rest = 1; rest >= 0; rest--) {
			double pos = rest ? at : n ? n->pos : 0, len = rest ? to - at : n ? n->len : 0; if (rest ? len < 1.5 : !n) continue;
			int m = rest ? 0 : n->m, i = song_bar_at(s, pos); const Bar *b = &s->bar[i]; double frac = (pos - b->at) / b->steps;
			const Harm *h = song_harm(s, i, frac); double hold = len, run = 0;
			if (p->runs && (rest || len >= 8)) { run = rest ? len : len - 4; hold = rest ? 0 : 4; }
			if (m && !rest && wants(c, p, i)) {
				uint16_t pool = len >= 4 || nbits(h->scale) < 5 || !in(h->scale, m) ? h->chord : h->scale; int q = m + 3; while (q < m + 10 && !in(pool, q)) q++;
				if (q >= m + 10) { q = m + 1; while (q < m + 13 && !in(pool, q)) q++; }
				while (q > 86) q -= 12;
				put(c, p, o, pos, pos + hold, q + 12 * p->oct, 0.85f, i, 0, -1);
			}
			int seq[24], ns, nt = 0; double g = p->grid;
			for (int r = 0; r < (int)(run / g + 1e-6); r++) {
				double x = pos + hold + r * g; int j = song_bar_at(s, x); const Bar *B = &s->bar[j]; if (B->quiet) continue;
				if (!wants(c, p, j)) continue;
				const Harm *h2 = song_harm(s, j, (x - B->at) / B->steps); nt = 0; for (int q = 71; q < 88; q++) if (in(h2->chord, q) && nt < 12) seq[nt++] = q;
				if (!nt) continue;
				ns = nt; for (int q = nt - 2; q > 0; q--) seq[ns++] = seq[q];
				put(c, p, o, x, x + g, seq[r % ns] + 12 * p->oct, 0.75f, j, 0, -1);
			}
		}
		if (n) at = n->pos + n->len;
	}
}

static int by_at(const void *a, const void *b) { const Ev *x = a, *y = b; return x->at != y->at ? (x->at < y->at ? -1 : 1) : x->inst - y->inst; }
static int by_int(const void *a, const void *b) { return *(const int *)a - *(const int *)b; }

static void hit(Cx *c, Evs *o, const Drum *d, double pos, float v, int bar, int *cap) {
	int at = (int)(frame(c, pos) + 0.5); Voice *w = &c->vs->v[d->v]; (void)w;
	push(o, (Ev){at, 0, d->pan, 1, (int16_t)d->v, (uint8_t)(d->kind == 1), (uint8_t)(rng_next(&c->rng) % 3), dbg(d->gain) * v * (d->firm ? 0.75f + 0.25f * c->s->bar[bar].dyn : c->s->bar[bar].dyn) * (0.94f + 0.06f * rnd(c))});
	if (d->ducks) { if (c->a->nkick == *cap) { *cap = *cap ? *cap * 2 : 256; c->a->kick = realloc(c->a->kick, sizeof(int) * *cap); } c->a->kick[c->a->nkick++] = at; }
}
static void play_kit(Cx *c, Evs *o) {
	const Song *s = c->s; const Style *st = c->st; int cap = 0, tot = s->nbars, slow = s->bpm < 100, anyintro = 0, hk = 0;
	for (int k = 0; k < st->ndrums; k++) anyintro |= st->drum[k].intro;
	for (int i = 0; i < tot; i++) {
		const Bar *b = &s->bar[i]; char t[52]; if (b->quiet) { continue; }
		int verse = s->sections && b->sec == 0, thin = verse || (!s->sections && tot >= 12 && i < tot / 8 + 1), last = (i + 1) % 4 == 0;
		int intro = anyintro && !s->sections && tot >= 12 && i < tot / 4;
		while (hk < s->nhits && s->hits[hk].pos < b->at) hk++;
		int own[3] = {0, 0, 0}; for (int q = hk; q < s->nhits && s->hits[q].pos < b->at + b->steps; q++) own[s->hits[q].m + 1]++;      // the file's own kick and snare here
		for (int k = 0; k < st->ndrums; k++) {
			const Drum *d = &st->drum[k]; if (d->intro ? !intro : intro) continue;
			if ((d->fill && !last) || (thin && d->thin && !intro)) continue;
			if (d->intro && d->fill == 0 && d->thin && i != tot / 4 - 1) continue;
			if (d->kind && s->own_drums && own[d->kind] && !d->fill && !d->intro) {
				for (int q = hk; q < s->nhits && s->hits[q].pos < b->at + b->steps; q++) if (s->hits[q].m + 1 == d->kind) hit(c, o, d, s->hits[q].pos, s->hits[q].v, i, &cap);
				continue;
			}
			int n = fit(slow && *d->slow && b->kind == M_SIMPLE ? d->slow : d->pat, d->p68, b, t);
			for (int j = 0; j < n; j++) if (t[j] != '.' && t[j] != '-') hit(c, o, d, b->at + j, vel_of(t[j]), i, &cap);
		}
		int into = s->sections && b->sec == 1 && s->bar[(i + tot - 1) % tot].sec == 0;
		int cr = s->sections ? into : tot >= 4 ? (st->crash2 ? i && i % (tot / 4) == 0 : i == 0 || i == tot / 2) : i == 0;
		if (st->crash >= 0 && cr) { Drum d = {.v = st->crash, .pan = st->crash2 ? 0 : 0.3f, .gain = st->crash2 ? -18.4f : -15}; hit(c, o, &d, b->at, 1, i, &cap); }
	}
	qsort(c->a->kick, c->a->nkick, sizeof(int), by_int);
}

// What the file itself plays under its tune, on the theme's instruments.
static void play_own(Cx *c, const Part *p, Evs *o, const SNote *x, int n, int reg) {
	for (int k = 0; k < n; k++) {
		int i = song_bar_at(c->s, x[k].pos); if (!wants(c, p, i)) continue;
		int m = x[k].m; if (p->role == R_BASS) { m += 12 * p->oct; while (m > 57 + 12 * p->oct) m -= 12; while (m < p->lo) m += 12; } else { int q = p->reg + 7; (void)reg; while (m < q - 14) m += 12; while (m > q + 14) m -= 12; }
		put(c, p, o, x[k].pos, x[k].pos + x[k].len, m, x[k].v, i, 0, -1);
	}
}

Arr *arrange(const Song *s, const Style *st, const Voices *vs) {
	Arr *a = calloc(1, sizeof *a); Cx c = {s, st, vs, a, 1861, s->nbars}; a->len = (int)(s->time[s->nsteps] + 0.5);
	int figs = 0, basses = 0;
	for (int k = 0; k < st->nparts; k++) {
		const Part *p = &st->part[k]; Evs *o = &a->part[k];
		if (p->role == R_MEL) play_tune(&c, p, o);
		else if (p->role == R_HARM) play_harmony(&c, p, o);
		else if (p->role == R_BASS && p->stem == 0 && s->nbass && !(p->when & W_VERSE)) { play_own(&c, p, o, s->bass, s->nbass, 0); basses++; }
		else if (p->role == R_ARP && p->stem == 0 && s->nfig && !figs) { play_own(&c, p, o, s->fig, s->nfig, p->reg); figs++; }
		else play_pattern(&c, p, o);
	}
	(void)basses;
	play_kit(&c, &a->part[MAX_PARTS]);
	for (int k = 0; k <= MAX_PARTS; k++) {
		Evs *o = &a->part[k]; for (int i = 0; i < o->n; i++) { while (o->e[i].at >= a->len) o->e[i].at -= a->len; if (o->e[i].at < 0) o->e[i].at = 0; }
		qsort(o->e, o->n, sizeof(Ev), by_at);
	}
	return a;
}
void arr_free(Arr *a, int n) { (void)n; if (!a) return; for (int k = 0; k <= MAX_PARTS; k++) free(a->part[k].e); free(a->kick); free(a); }
