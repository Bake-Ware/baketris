// The browser's sound thread: it plays the pieces the worker sends (music-worker.js), and only copies. A piece carries where in the
// song it is; when it starts, the page is told. A change of song or a pause closes a 10 ms gate first, so nothing clicks.
class BakeOut extends AudioWorkletProcessor {
	constructor() {
		super();
		this.q = []; this.at = 0; this.gate = 0; this.paused = false; this.epoch = 0; this.play = 0; this.missed = 0; this.last = [0, 0]; this.dry = true; this.run = false; this.worker = null;
		this.port.onmessage = (e) => {
			const d = e.data;
			if (d.worker) { this.worker = d.worker; this.worker.onmessage = (m) => { if (m.data.e >= this.epoch) this.q.push(m.data); else this.back(m.data); }; }
			if ('epoch' in d) { this.epoch = d.epoch; this.paused = false; }
			if ('paused' in d) this.paused = d.paused;
		};
	}
	back(c) { this.worker.postMessage({ back: c.b }, [c.b.buffer]); }
	tell(run) { const c = this.q[0]; this.run = run; this.port.postMessage({ s: c ? c.s : null, e: c ? c.e : -1, off: this.at, t: currentTime, run, missed: this.missed }); }
	process(_i, outs) {
		const o = outs[0], L = o[0], R = o[1] || o[0], n = L.length, st = 1 / 480;
		let i = 0;
		while (i < n) {
			let c = this.q[0];
			const old = c && c.e < this.epoch;
			if (old && this.gate <= 0) { this.back(this.q.shift()); this.at = 0; continue; }
			if (!c) {                          // nothing to play: what was last heard dies away
				if (!this.dry && this.play === this.epoch) this.missed++;
				this.dry = true; this.gate = 0;
				if (this.run) this.tell(false);
				for (; i < n; i++) { this.last[0] *= 0.98; this.last[1] *= 0.98; L[i] = this.last[0]; R[i] = this.last[1]; }
				break;
			}
			const to = old || this.paused ? 0 : 1;
			if (!to && this.gate <= 0) { if (this.run) this.tell(false); for (; i < n; i++) L[i] = R[i] = 0; this.last[0] = this.last[1] = 0; break; }
			if (this.at === 0 || !this.run) { this.play = c.e; this.dry = !!c.end; this.tell(true); }
			const b = c.b, m = Math.min(n - i, b.length / 2 - this.at);
			let g = this.gate, k = this.at * 2, j = 0;
			for (; j < m; j++, i++, k += 2) {
				if (g !== to) { g = g < to ? Math.min(to, g + st) : Math.max(to, g - st); if (g <= 0) { g = 0; j++; L[i] = R[i] = 0; i++; break; } }
				L[i] = b[k] * g; R[i] = b[k + 1] * g;
			}
			this.last[0] = L[i - 1]; this.last[1] = R[i - 1]; this.gate = g; this.at += j;
			if (this.at >= b.length / 2) { this.back(this.q.shift()); this.at = 0; }
		}
		return true;
	}
}
registerProcessor('bake-out', BakeOut);
