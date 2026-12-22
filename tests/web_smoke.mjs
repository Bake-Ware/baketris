// The browser build in headless Chromium, over DevTools: the page served as the site serves it
// (tests/web_serve.py), opened with ?smoke (web/smoke.gd: every theme, a bot game with a blast, a
// table of CPUs, the stems, the frames' times). Fails on a "[smoke] FAIL", on any error on the
// console, or if it never says DONE. Says what was fetched and how long things took.
//   node tests/web_smoke.mjs DIST_WEB [--part=game] [--gpu] [--size=1280x800] [--phone] [--ios]
//        [--worklet-fails=N] [--offline-at=SECONDS] [--shots=PREFIX@s1,s2] [--timeout=600] [--then=PART] [--json=FILE]
// --worklet-fails=N: each of the engine's two sound worklets fails to load N times first (web/shell.html tries again).
// --cpu=N: the page's processor held down N times (DevTools). --net=KB/S[,MS]: a slow line, so many ms away.
// --ms=N: --part=late with frames of N ms.
// --packs=slow:MS, cut:N or hang:N: each pack that late; the first N of them broken off half way, or half sent and then nothing more.
// --then=PART loads the page again (the same browser profile) with ?smoke=PART after the first is done.
// Needs Node 22 (fetch, WebSocket) and Chrome or Chromium (CHROME=path, else found on the PATH).
import { spawn, execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const argv = process.argv.slice(2);
const dist = argv.find((a) => !a.startsWith("--"));
const opt = Object.fromEntries(argv.filter((a) => a.startsWith("--")).map((a) => { const [k, v] = a.slice(2).split("="); return [k, v ?? true]; }));
if (!dist || !fs.existsSync(path.join(dist, "index.html"))) { console.error("web_smoke: a built dist/web wanted"); process.exit(2); }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const here = path.dirname(new URL(import.meta.url).pathname);
const port = 20000 + Math.floor(Math.random() * 20000), cdp = port + 1;
const [W, H] = String(opt.size || (opt.phone ? "412x915" : "1280x800")).split("x").map(Number);
const IOS_UA = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1";
const ANDROID_UA = "Mozilla/5.0 (Linux; Android 15; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.0.0 Mobile Safari/537.36";

function chrome() {
	if (process.env.CHROME) return process.env.CHROME;
	for (const c of ["google-chrome-stable", "google-chrome", "chromium", "chromium-browser"]) {
		try { return execFileSync("which", [c]).toString().trim(); } catch { /* next */ }
	}
	throw new Error("no Chrome or Chromium");
}

const profile = fs.mkdtempSync(path.join(os.tmpdir(), "bk-web-"));
const server = spawn("python3", [path.join(here, "web_serve.py"), dist, String(port), "/play"], { stdio: "inherit", env: { ...process.env, COI: opt.coi ? "1" : "" } });
const gpu = opt.gpu ? ["--enable-gpu", "--ignore-gpu-blocklist", "--use-angle=vulkan", "--enable-features=Vulkan"] : ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"];
const browser = spawn(chrome(), ["--headless=new", "--no-first-run", "--no-default-browser-check", `--user-data-dir=${profile}`, ...gpu,
	"--autoplay-policy=no-user-gesture-required", "--mute-audio", `--remote-debugging-port=${cdp}`, "--window-size=" + W + "," + H, "about:blank"], { stdio: ["ignore", "ignore", "pipe"] });
let failed = 0;
const done = (code) => {
	try { browser.kill("SIGKILL"); } catch { /* gone */ }
	try { server.kill(); } catch { /* gone */ }
	setTimeout(() => {
		try { fs.rmSync(profile, { recursive: true, force: true }); } catch { /* still held: the OS will */ }
		process.exit(code);
	}, 500);
};
process.on("SIGINT", () => done(130));

let targets;
for (let i = 0; i < 150 && !targets; i++) { try { targets = await (await fetch(`http://127.0.0.1:${cdp}/json`)).json(); } catch { await sleep(200); } }
const page = targets.find((t) => t.type === "page");
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener("open", r));
let id = 0;
const wait = {}, log = [], errors = [], net = { urls: {}, bytes: {}, asked: {} };
if (opt.live) log.push = (l) => { console.log(l); return Array.prototype.push.call(log, l); };        // --live: each line as it comes
let t0 = Date.now();
const packsBad = opt.packs && !String(opt.packs).startsWith("slow");
let outage = false;                       // the smoke has the packs' server failing on purpose
const ts = () => ((Date.now() - t0) / 1000).toFixed(1);
ws.addEventListener("message", (m) => {
	const d = JSON.parse(m.data);
	if (d.id && wait[d.id]) { wait[d.id](d); delete wait[d.id]; return; }
	const p = d.params;
	if (d.method === "Runtime.consoleAPICalled") {
		const s = p.args.map((a) => a.value ?? a.description ?? "").join(" ");
		log.push(`${ts()} [${p.type}] ${s}`);
		if (s.includes("[smoke] outage on")) outage = true;
		if (s.includes("[smoke] outage off")) outage = false;
		if ((p.type === "error" || p.type === "assert") && !((outage || packsBad) && /WARNING: pack |at: push_warning/.test(s))) errors.push(s);
	} else if (d.method === "Runtime.exceptionThrown") {
		const s = p.exceptionDetails.exception?.description || p.exceptionDetails.text;
		log.push(`${ts()} [EXCEPTION] ${s}`);
		errors.push(s);
	} else if (d.method === "Log.entryAdded") {
		log.push(`${ts()} [log ${p.entry.level}] ${p.entry.text} ${p.entry.url || ""}`);
		if (p.entry.level === "error" && !((outage || packsBad || opt["offline-at"]) && /\/packs\//.test(p.entry.url || ""))) errors.push(p.entry.text + " " + (p.entry.url || ""));
	} else if (d.method === "Network.responseReceived") {
		net.urls[p.requestId] = p.response.url;
	} else if (d.method === "Network.requestWillBeSent") {
		if (/\/packs\//.test(p.request.url)) { net.asked[p.requestId] = p.request.url.split("/").pop(); log.push(`${ts()} [net] ${net.asked[p.requestId]} asked for`); }
	} else if (d.method === "Network.loadingFailed") {
		if (net.asked[p.requestId]) log.push(`${ts()} [net] ${net.asked[p.requestId]} failed: ${p.errorText}`);
	} else if (d.method === "Network.loadingFinished") {
		net.bytes[p.requestId] = p.encodedDataLength;
		if (net.asked[p.requestId]) log.push(`${ts()} [net] ${net.asked[p.requestId]} here`);
	}
});
const send = (method, params = {}) => new Promise((r) => { const i = ++id; wait[i] = r; ws.send(JSON.stringify({ id: i, method, params })); });
const ev = async (expr) => (await send("Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise: true })).result?.result?.value;
for (const m of ["Runtime.enable", "Log.enable", "Page.enable", "Network.enable"]) await send(m);
await send("Emulation.setDeviceMetricsOverride", { width: W, height: H, deviceScaleFactor: opt.phone ? 2.625 : 1, mobile: !!opt.phone });
if (opt.phone) await send("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
if (opt.cpu) await send("Emulation.setCPUThrottlingRate", { rate: +opt.cpu });
const [kbs, away] = String(opt.net || "0,0").split(",").map(Number);
const wire = (offline) => send("Network.emulateNetworkConditions", { offline, latency: away || 0, downloadThroughput: kbs ? kbs * 1000 : -1, uploadThroughput: kbs ? kbs * 1000 : -1 });
if (opt.net) await wire(false);
if (opt.packs) { const [k, v] = opt.packs.split(":"); for (let i = 0; i < 50; i++) { try { await fetch(`http://127.0.0.1:${port}/__packs?${k}=${v}`); break; } catch { await sleep(100); } } }
if (opt.ios || opt.phone) await send("Emulation.setUserAgentOverride", { userAgent: opt.ios ? IOS_UA : ANDROID_UA, platform: opt.ios ? "iPhone" : "Linux armv8l" });
if (opt["worklet-fails"]) await send("Page.addScriptToEvaluateOnNewDocument", { source: `(() => {
	const add = AudioWorklet.prototype.addModule, seen = {};
	AudioWorklet.prototype.addModule = function (url) {
		const k = String(url).startsWith("blob:") ? "blob" : String(url).split("?")[0];
		seen[k] = (seen[k] || 0) + 1;
		return seen[k] <= ${+opt["worklet-fails"]} ? Promise.reject(new DOMException("made to fail", "AbortError")) : add.call(this, url);
	};
})()` });

// What the smoke asks for with "[smoke] do ...": real input through the browser, at shares of the page.
const KEYS = { ArrowLeft: 37, ArrowUp: 38, ArrowRight: 39, ArrowDown: 40, Enter: 13, Escape: 27, Space: 32, KeyX: 88, KeyZ: 90, KeyP: 80 };
let vw = W, vh = H;
async function act(line) {
	const a = line.replace(/^.*\[smoke\] do /, "").trim().split(/\s+/);
	const x = +a[1] * vw, y = +a[2] * vh;
	if (a[0] === "move") {
		for (let k = 1; k <= 4; k++) await send("Input.dispatchMouseEvent", { type: "mouseMoved", x: x - 8 + 2 * k, y });
	} else if (a[0] === "click") {
		await send("Input.dispatchMouseEvent", { type: "mouseMoved", x, y });
		await send("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button: "left", clickCount: 1 });
		await sleep(60);
		await send("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button: "left", clickCount: 1 });
	} else if (a[0] === "tap") {
		await send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] });
		await sleep(70);
		await send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
	} else if (a[0] === "fdown" || a[0] === "fmove") {     // a finger put down, or moved, and kept there
		await send("Input.dispatchTouchEvent", { type: a[0] === "fdown" ? "touchStart" : "touchMove", touchPoints: [{ x, y, id: 1 }] });
	} else if (a[0] === "fup") {
		await send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
	} else if (a[0] === "key") {
		const code = a[1], kc = KEYS[code] || 0, key = code.startsWith("Key") ? code.slice(3).toLowerCase() : code === "Space" ? " " : code;
		await send("Input.dispatchKeyEvent", { type: "rawKeyDown", key, code, windowsVirtualKeyCode: kc, nativeVirtualKeyCode: kc });
		await sleep(90);
		await send("Input.dispatchKeyEvent", { type: "keyUp", key, code, windowsVirtualKeyCode: kc, nativeVirtualKeyCode: kc });
	} else if (a[0] === "offline") {
		const off = a[1] === "1";
		await wire(off);
	} else if (a[0] === "insets") {          // the notch's and the home bar's, in CSS px: top right bottom left
		const [top, right, bottom, left] = a.slice(1).map(Number);
		await send("Emulation.setSafeAreaInsetsOverride", { insets: { top, right, bottom, left } });
	} else if (a[0] === "restore") {
		vw = W; vh = H;
		await send("Emulation.setDeviceMetricsOverride", { width: W, height: H, deviceScaleFactor: opt.phone ? 2.625 : 1, mobile: !!opt.phone });
	} else if (a[0] === "resize") {
		vw = +a[1]; vh = +a[2];
		await send("Emulation.setDeviceMetricsOverride", { width: vw, height: vh, deviceScaleFactor: opt.phone ? 2.625 : 1, mobile: !!opt.phone });
	}
	log.push(`${ts()} [driver] did ${a.join(" ")}`);
}

const shotAt = opt.shots ? opt.shots.split("@")[1].split(",").map(Number) : [];
const shotTo = opt.shots ? opt.shots.split("@")[0] : "";
const summary = { runs: [] };

async function run(part) {
	t0 = Date.now();
	const from = log.length;
	const url = `http://127.0.0.1:${port}/play/?smoke${part && part !== true ? "=" + part : ""}${opt.ms ? "&ms=" + opt.ms : ""}`;
	await send("Page.navigate", { url });
	const limit = +(opt.timeout || 900);
	let offline = false;
	const marks = {};
	let seen = from;
	for (let s = 0; s <= limit * 4; s++) {
		while (seen < log.length) {
			const l = log[seen++];
			if (/\[smoke\] do /.test(l)) await act(l);
		}
		const sec = s / 4;
		if (shotAt.includes(sec)) {
			const r = await send("Page.captureScreenshot", { format: "png" });
			fs.writeFileSync(`${shotTo}_${part || "all"}_${sec}.png`, Buffer.from(r.result.data, "base64"));
		}
		if (opt["offline-at"] && !offline && sec >= +opt["offline-at"]) {
			offline = true;
			await fetch(`http://127.0.0.1:${port}/__packs?fail=1`);
			log.push(`${ts()} [driver] the packs' server goes down`);
		}
		const mine = log.slice(from);
		for (const [k, re] of [["engine", /\[smoke\] start/], ["menu", /\[smoke\] ok {3}the menu/]]) {
			if (!marks[k] && mine.some((l) => re.test(l))) marks[k] = +ts();
		}
		if (mine.some((l) => l.includes("[smoke] DONE"))) break;
		await sleep(250);
	}
	const mine = log.slice(from);
	if (opt.gc) {
		const m0 = await ev("JSON.stringify({js: Math.round(performance.memory.usedJSHeapSize / 1e6)})");
		await send("HeapProfiler.enable");
		await send("HeapProfiler.collectGarbage");
		await sleep(500);
		const m1 = await ev("JSON.stringify({js: Math.round(performance.memory.usedJSHeapSize / 1e6)})");
		console.log(`web_smoke: JS heap ${m0} before a forced garbage collection, ${m1} after`);
	}
	const mem = await ev("JSON.stringify({js: performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1e6) : -1, wasm: (typeof engine !== 'undefined' && engine.rtenv && engine.rtenv.HEAP8) ? Math.round(engine.rtenv.HEAP8.length / 1e6) : -1})");
	const groups = { engine: 0, packs: 0, page: 0 };
	const counts = { engine: 0, packs: 0, page: 0 };
	for (const k in net.bytes) {
		const u = net.urls[k] || "";
		const g = /\/packs\//.test(u) ? "packs" : /baketris-[0-9a-f]+\./.test(u) ? "engine" : "page";
		groups[g] += net.bytes[k]; counts[g]++;
	}
	net.bytes = {};
	const r = { part: part || "all", marks, memoryMB: JSON.parse(mem || "{}"), fetched: Object.fromEntries(Object.keys(groups).map((g) => [g, { files: counts[g], MB: +(groups[g] / 1e6).toFixed(2) }])),
		done: mine.some((l) => l.includes("[smoke] DONE")), fails: mine.filter((l) => l.includes("[smoke] FAIL")), frames: mine.filter((l) => l.includes("frame time")).map((l) => l.replace(/^.*\[smoke\] /, "")) };
	summary.runs.push(r);
	if (!opt.live) for (const l of mine) if (/\[smoke\]|sound worklet|EXCEPTION|\[error\]|\[log error\]|\[driver\]|\[net\]/.test(l)) console.log(l);
	console.log(`web_smoke ${r.part}: engine started ${marks.engine ?? "?"} s, menu ${marks.menu ?? "?"} s; fetched ${JSON.stringify(r.fetched)}; memory ${mem}`);
	if (opt["worklet-fails"]) {
		const back = mine.filter((l) => /sound worklet: loaded at try/.test(l)).length;
		console.log(`${back === 2 ? "ok  " : "FAIL"} the sound worklets came back after ${opt["worklet-fails"]} failed tries (${back} of 2)`);
		if (back !== 2) failed++;
	}
	if (!r.done) { console.log(`FAIL web_smoke ${r.part}: never DONE`); failed++; }
	failed += r.fails.length;
}

await run(opt.part);
if (opt.then) await run(opt.then);
const known = [/requestFullscreen/];
const bad = errors.filter((e) => !known.some((k) => k.test(e)));
summary.errors = bad;
if (bad.length) { console.log("FAIL console errors:\n  " + bad.slice(0, 20).join("\n  ")); failed += bad.length; }
if (opt.json) fs.writeFileSync(opt.json, JSON.stringify(summary, null, 1));
console.log(failed ? `web_smoke: ${failed} failed` : "web_smoke: all passed");
done(failed ? 1 : 0);
