// The music player (native/src, as WebAssembly) in a worker of its own: it renders ahead and sends the sound card's thread its pieces
// (music-worklet.js). A second worker of the same kind measures a song that is new to a theme (role: measure).
let X = null, out = null, sent = 0, back = 0, backAt = 0, epoch = 0, buf = 0, told = '', queued = false, ahead = 9;
const N = 1024, ids = {}, spare = [], CROSS = 2, STOP = 3, WANT = 5, PLAY = 1, BAR = 9, LOOPS = 8, STYLE = 16, LAYERS = 18, FORGET = 23, GAIN = 27, SEEK = 28, USED = 21, LEVELS = 3, MIDI = 4;
const mem = () => new Uint8Array(X.memory.buffer);
const bytes = (d, f) => { const p = X.malloc(d.length || 1); mem().set(d, p); const r = f(p, d.length); X.free(p); return r; };
const give = (op, d) => bytes(d, (p, n) => X.give(op, p, n));
const chan = new MessageChannel();
chan.port1.onmessage = () => { queued = false; turn(); };
function again() { if (!queued) { queued = true; chan.port2.postMessage(0); } }
// as much as keeps the other side about 0.2 s ahead; while a long piece of work runs, what it has eaten is reckoned from the clock
function pump() {
	if (!out) return;
	for (let k = 0; k < 16 && X.due(); k++) {
		const eaten = sent > back ? Math.min(sent - back, Math.max(0, (performance.now() - backAt) * 48 / N - 1)) : 0;
		if (sent - back - eaten >= ahead) break;
		X.mix(buf, N);
		const b = spare.pop() || new Float32Array(N * 2);
		b.set(new Float32Array(X.memory.buffer, buf, N * 2));
		const s = { pos: Math.max(0, X.at() - N), style: X.ask(STYLE, 0, 0), loops: X.ask(LOOPS, 0, 0), bar: X.ask(BAR, 0, 0), layers: X.ask(LAYERS, 0, 0), g: [0, 1, 2, 3].map((i) => X.ask(GAIN, i, 0)), used: X.ask(USED, 0, 0) };
		if (sent === back) backAt = performance.now();
		sent++;
		out.postMessage({ b, e: epoch, s }, [b.buffer]);
	}
}
function turn() {
	if (!X) return;
	pump();
	if (X.step()) { again(); return; }
	pump();
	const g = X.guessed(), k = epoch + ':' + g;
	if (g >= 0 && k !== told) { told = k; postMessage({ guess: g, e: epoch }); }
}
function fresh() { X.mix(buf, N); if (X.due()) X.mix(buf, N); }          // (the old song's last 10 ms: the other side has its own gate)
let line = Promise.resolve();
onmessage = (e) => { line = line.then(() => hear(e.data)).catch((x) => { console.error('music: ' + (x && x.stack || x)); }); };
async function hear(d) {
	if (d.module) {
		const im = { env: { now: () => performance.now() / 1000, breathe: () => pump() } };
		for (const q of WebAssembly.Module.imports(d.module)) if (q.module !== 'env') (im[q.module] ??= {})[q.name] = () => 0;
		const inst = await WebAssembly.instantiate(d.module, im);
		X = inst.exports; X._initialize?.(); X.start(0); buf = X.malloc(N * 8);
		if (d.out) { out = d.out; out.onmessage = (m) => { spare.push(m.data.back); back++; backAt = performance.now(); again(); }; }
		for (const [op, b] of d.give) give(op, b);
		postMessage({ up: true });
	} else if (!X) { setTimeout(() => onmessage(e), 5); return; }        // (not up yet; what follows waits its turn behind it)
	else if (d.midi) ids[d.id] = give(MIDI, d.midi);
	else if (d.raw) give(d.raw, d.d);
	else if (d.levels) give(LEVELS, d.levels);
	else if (d.measure) {
		const o = X.malloc(4096), n = X.measure(ids[d.measure], d.style, o);
		postMessage({ levels: n ? mem().slice(o, o + n) : null }); X.free(o);
	} else if (d.op === PLAY) { epoch = d.e; X.ask(PLAY, ids[d.a], d.b); fresh(); }
	else if (d.op === STOP) { epoch = d.e; X.ask(STOP, 0, 0); fresh(); }
	else if (d.op === FORGET) { X.ask(FORGET, ids[d.a], 0); delete ids[d.a]; }
	else if (d.op) X.ask(d.op, d.a, d.b);
	if (d.ahead) ahead = d.ahead;
	if (out) again();
}
