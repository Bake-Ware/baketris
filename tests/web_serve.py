#!/usr/bin/env python3
"""Serves the browser build as the site does (.agent/WEB_READY's nginx block, as near as a test needs):
the .br/.gz made ahead of time with Content-Encoding, wasm's MIME type, long caching for names with a
hash in them and none for index.html, under a prefix (/play/). For tests: GET /__packs?fail=1 makes
every pack answer 503 from then on (a lost connection), ?fail=0 puts them back; ?slow=MS delays each;
?cut=N breaks the next N off half way, ?hang=N sends half of the next N and then nothing more.
    tests/web_serve.py DIR PORT [PREFIX]"""
import http.server, os, re, sys, time, urllib.parse

DIR, PORT = os.path.abspath(sys.argv[1]), int(sys.argv[2])
MIDI = os.environ.get("MIDI") or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "dist/midi")
PREFIX = (sys.argv[3] if len(sys.argv) > 3 else "/play").rstrip("/")
TYPES = {".html": "text/html; charset=utf-8", ".js": "text/javascript", ".wasm": "application/wasm",
         ".pck": "application/octet-stream", ".png": "image/png", ".json": "application/json"}
HASHED = re.compile(r"[.-][0-9a-f]{10}\.")
state = {"fail": False, "slow": 0, "cut": 0, "hang": 0}
COI = os.environ.get("COI") == "1"             # the threads build: cross-origin isolation


class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *a):
        pass

    def do_GET(self):
        u = urllib.parse.urlparse(self.path)
        q = urllib.parse.parse_qs(u.query)
        if u.path == "/__packs":
            if "fail" in q:
                state["fail"] = q["fail"][0] == "1"
            for k in ("slow", "cut", "hang"):
                if k in q:
                    state[k] = int(q[k][0])
            return self.send(200, b"ok", "text/plain")
        if u.path == "/favicon.ico":                 # (the site's own, outside the game's folder)
            return self.send(204, b"", "image/x-icon")
        if u.path == PREFIX:
            self.send_response(301)
            self.send_header("Location", PREFIX + "/")
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        if u.path.startswith("/midi/") and re.fullmatch(r"index\.json|[0-9a-f]{16}\.mid", u.path[6:]) and os.path.isfile(os.path.join(MIDI, u.path[6:])):
            with open(os.path.join(MIDI, u.path[6:]), "rb") as f:      # (the library of songs, beside the game on the site)
                return self.send(200, f.read(), "application/json" if u.path.endswith("json") else "audio/midi")
        if not u.path.startswith(PREFIX + "/"):
            return self.send(404, b"not here", "text/plain")
        rel = urllib.parse.unquote(u.path[len(PREFIX) + 1:]) or "index.html"
        path = os.path.normpath(os.path.join(DIR, rel))
        if not path.startswith(os.path.abspath(DIR)) or not os.path.isfile(path):
            return self.send(404, b"not found", "text/plain")
        if rel.startswith("packs/"):
            if state["slow"]:
                time.sleep(state["slow"] / 1000.0)
            if state["fail"]:
                return self.send(503, b"down", "text/plain")
        ext = os.path.splitext(path)[1]
        enc = None
        acc = self.headers.get("Accept-Encoding", "")
        for e, suf in (("br", ".br"), ("gzip", ".gz")):
            if e in acc and os.path.isfile(path + suf):
                enc, path = e, path + suf
                break
        with open(path, "rb") as f:
            body = f.read()
        for k in ("cut", "hang"):
            if rel.startswith("packs/") and state[k]:
                state[k] -= 1
                self.send_response(200)
                self.send_header("Content-Type", "application/octet-stream")
                self.send_header("Content-Length", str(len(body)))
                if enc:
                    self.send_header("Content-Encoding", enc)
                self.end_headers()
                self.wfile.write(body[:len(body) // 2])
                self.wfile.flush()
                if k == "hang":
                    time.sleep(100000)
                self.close_connection = True
                return
        cache = "public, max-age=31536000, immutable" if HASHED.search(os.path.basename(rel)) else "no-cache"
        self.send(200, body, TYPES.get(ext, "application/octet-stream"), enc, cache)

    def send(self, code, body, ctype, enc=None, cache="no-store"):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", cache)
        if COI:
            self.send_header("Cross-Origin-Opener-Policy", "same-origin")
            self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        if enc:
            self.send_header("Content-Encoding", enc)
            self.send_header("Vary", "Accept-Encoding")
        self.end_headers()
        self.wfile.write(body)


http.server.ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
