// The music in a browser: window.bakeMusic answers the game's ask, give and take (audio/music_player.gd) as the native player does.
// The same C (native/src) three times over: a worker renders (music-worker.js), a worklet plays (music-worklet.js), and a small one
// here on the page reads the songs and answers "where are we", told what is being heard.
(function () {
	const me = document.currentScript.src, base = me.replace(/\.js(\?.*)?$/, '');
	const OP = { PLAY: 1, CROSS: 2, STOP: 3, PAUSE: 4, WANT: 5, MISSED: 20, USED: 21, LOAD: 22, FORGET: 23, GAIN: 27, SEEK: 28 }, LEVELS = 3, MIDI = 4, FIND = 5, NEW_LEVELS = 2;
	const W = { song: 0, style: -1, epoch: 0, paused: false }, texts = [], songs = {};
	let X = null, ctx = null, gain = null, node = null, worker = null, meter = null, meterT = 0, mod = null, H = null, fresh = [], missed = 0, vol = 1;
	const bytes = (d, f) => { const p = X.malloc(d.length || 1); new Uint8Array(X.memory.buffer).set(d, p); const r = f(p, d.length); X.free(p); return r; };
	const heard = () => (H && H.s && H.e === W.epoch && W.song ? H : null);
	function tell() {
		const h = heard();
		if (!h) { X.tell(W.song, 0, W.style, W.style, 0, 0, 0, 0); return; }
		const p = h.s.pos + h.off + (h.run ? Math.min(Math.max(0, (ctx.currentTime - h.t) * 48000), 1500) : 0);
		X.tell(W.song, 1, h.s.style, W.style, p, h.s.loops, h.s.bar, h.s.layers);
	}
	function measure(style) {
		const id = W.song; if (!id || !songs[id]) return;
		if (!meter) {
			meter = new Worker(base + '-worker.js');
			meter.postMessage({ module: mod, give: texts });
			meter.onmessage = (e) => { if (!e.data.levels) return; fresh.push(e.data.levels); worker.postMessage({ levels: e.data.levels }); };
		}
		meter.postMessage({ midi: songs[id], id }); meter.postMessage({ measure: id, style }); meter.postMessage({ op: OP.FORGET, a: id });
		clearTimeout(meterT); meterT = setTimeout(() => { meter.terminate(); meter = null; }, 60000);
	}
	const api = window.bakeMusic = {
		works: false, why: '',
		ask(op, a, b) {
			if (!X) return 0;
			switch (op) {
			case OP.PLAY:
				if (!X.ask(OP.PLAY, a, b)) return 0;
				W.song = a; W.style = b; W.epoch++; W.paused = false; H = null;
				node.port.postMessage({ epoch: W.epoch }); worker.postMessage({ op, a, b, e: W.epoch }); return 1;
			case OP.CROSS: if (!W.song || !X.ask(op, a, b)) return 0; W.style = a; worker.postMessage({ op, a, b }); return 1;
			case OP.STOP: if (W.song) { W.song = 0; W.epoch++; W.paused = false; H = null; node.port.postMessage({ epoch: W.epoch }); worker.postMessage({ op, a, b, e: W.epoch }); } return 0;
			case OP.PAUSE: if (!!a !== W.paused) { W.paused = !!a; node.port.postMessage({ paused: W.paused }); } return 0;
			case OP.WANT: case OP.SEEK: worker.postMessage({ op, a, b }); return 0;
			case OP.FORGET: if (!songs[a] || a === W.song) return 0; tell(); X.ask(op, a, 0); delete songs[a]; worker.postMessage({ op, a }); return 1;
			case OP.MISSED: return missed;
			case OP.USED: return heard() ? H.s.used : 0;
			case OP.GAIN: return heard() ? H.s.g[a & 3] : 0;
			}
			tell(); return X.ask(op, a, b);
		},
		give(op, b64) {
			if (!X) return 0;
			const s = atob(b64), d = new Uint8Array(s.length); for (let i = 0; i < d.length; i++) d[i] = s.charCodeAt(i);
			const r = bytes(d, (p, n) => X.give(op, p, n));
			if (op === MIDI) { if (r > 0) { songs[r] = d; worker.postMessage({ midi: d, id: r }); } }
			else if (op !== FIND) { if (op !== LEVELS) texts.push([op, d]); worker.postMessage(op === LEVELS ? { levels: d } : { raw: op, d }); }
			return r;
		},
		take(op, a) {
			if (!X) return null;
			if (op === NEW_LEVELS) {
				if (!fresh.length) return null;
				const o = new Uint8Array(fresh.reduce((n, x) => n + x.length, 0)); let k = 0; for (const f of fresh) { o.set(f, k); k += f.length; }
				fresh = []; return o.buffer;
			}
			const p = X.malloc(4096), n = X.take(op, a, p, 4096), r = new Uint8Array(X.memory.buffer).slice(p, p + n); X.free(p); return r.buffer;
		},
		level(v) { if (gain && Math.abs(v - vol) > 1e-4) { vol = v; gain.gain.setTargetAtTime(v, ctx.currentTime, 0.008); } },
		get context() { return ctx; },
	};
	api.ready = (async () => {
		const get = async (u) => { const r = await fetch(u); if (!r.ok) throw new Error('HTTP ' + r.status + ' ' + u); return r.arrayBuffer(); };
		mod = await WebAssembly.compile(await get(base + '.wasm'));
		const im = { env: { now: () => performance.now() / 1000, breathe() {} } };
		for (const q of WebAssembly.Module.imports(mod)) if (q.module !== 'env') (im[q.module] ??= {})[q.name] = () => 0;
		const inst = await WebAssembly.instantiate(mod, im);
		ctx = new AudioContext({ sampleRate: 48000, latencyHint: 'interactive' });
		await ctx.audioWorklet.addModule(base + '-worklet.js');
		node = new AudioWorkletNode(ctx, 'bake-out', { numberOfInputs: 0, outputChannelCount: [2] });
		gain = ctx.createGain(); node.connect(gain).connect(ctx.destination);
		const ch = new MessageChannel();
		worker = new Worker(base + '-worker.js');
		await new Promise((ok, no) => {
			worker.onerror = (e) => no(new Error(e.message || 'the music worker did not start'));
			worker.onmessage = (e) => { if (e.data.up) ok(); if ('guess' in e.data && e.data.e === W.epoch) measure(e.data.guess); };
			worker.postMessage({ module: mod, out: ch.port1, give: [] }, [ch.port1]);
		});
		node.port.postMessage({ worker: ch.port2 }, [ch.port2]);
		node.port.onmessage = (e) => { if (e.data.missed > missed && missed < 6) worker.postMessage({ ahead: 9 + 3 * Math.min(4, e.data.missed) }); missed = e.data.missed; if (e.data.s || !H) H = e.data; else H.run = false; };
		X = inst.exports; X._initialize?.(); X.start(-1);
		api.works = true;
	})().catch((e) => { api.why = String(e && e.message || e); console.warn('no music: ' + api.why); });
}());
