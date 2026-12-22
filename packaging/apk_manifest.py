"""Teaches the exported APK to take .mid files from other apps (open with, share): intent filters that
Godot's export has no setting for. The ready-made export template is used (no Gradle), so the finished
APK's AndroidManifest.xml, which is binary there, is taken apart, given the filters beside the launcher's
and put together again.
    python3 packaging/apk_manifest.py IN.apk OUT.apk        # OUT is not aligned or signed yet: build_apk.sh does it
"""
import struct
import sys
import zipfile

ANDROID = "http://schemas.android.com/apk/res/android"
TYPES = ["audio/midi", "audio/mid", "audio/x-midi", "audio/x-mid", "audio/sp-midi", "application/x-midi", "application/midi"]
NAME, MIME = 0x01010003, 0x01010026
VIEW = ["android.intent.action.VIEW"], ["android.intent.category.DEFAULT", "android.intent.category.BROWSABLE"]
SEND = ["android.intent.action.SEND"], ["android.intent.category.DEFAULT"]
NONE = 0xFFFFFFFF


def pool_read(b):
    n, styles, flags, start, _ = struct.unpack_from("<5I", b, 8)
    assert styles == 0, "styled strings in a manifest?"
    out = []
    for o in struct.unpack_from("<%dI" % n, b, 28):
        p = start + o
        if flags & 0x100:
            for _ in range(2):                                   # (the length in characters, then in bytes)
                k = b[p]; p += 1
                if k & 0x80:
                    k = (k & 0x7F) << 8 | b[p]; p += 1
            out.append(b[p:p + k].decode("utf-8", "surrogatepass"))
        else:
            k, = struct.unpack_from("<H", b, p); p += 2
            if k & 0x8000:
                k = (k & 0x7FFF) << 16 | struct.unpack_from("<H", b, p)[0]; p += 2
            out.append(b[p:p + 2 * k].decode("utf-16-le", "surrogatepass"))
    return out


def pool_write(strings):
    data, at = b"", []
    for s in strings:
        e = s.encode("utf-16-le", "surrogatepass")
        assert len(e) // 2 < 0x8000
        at.append(len(data))
        data += struct.pack("<H", len(e) // 2) + e + b"\0\0"
    data += b"\0" * (-len(data) % 4)
    head = 28 + 4 * len(at)
    return struct.pack("<HHI5I", 1, 28, head + len(data), len(at), 0, 0, head, 0) + struct.pack("<%dI" % len(at), *at) + data


def patch(x):
    kind, head, size = struct.unpack_from("<HHI", x)
    assert (kind, size) == (3, len(x)), "not a binary manifest"
    chunks, p = [], head
    while p < size:
        _, _, n = struct.unpack_from("<HHI", x, p)
        chunks.append(bytearray(x[p:p + n])); p += n
    strings = ids = None
    for c in chunks:
        k, = struct.unpack_from("<H", c)
        if k == 1:
            strings = pool_read(bytes(c))
        elif k == 0x180:
            ids = list(struct.unpack_from("<%dI" % ((len(c) - 8) // 4), c, 8))
    # the attribute names with resource ids come first in the pool, in the ids' order: a new one goes at the end of
    # those, and every string after it moves up by one
    if MIME not in ids:
        at = len(ids)
        ids.append(MIME); strings.insert(at, "mimeType")
        up = lambda s: s + 1 if s != NONE and s >= at else s
    else:
        up = lambda s: s
    def move(c, off):
        struct.pack_into("<I", c, off, up(struct.unpack_from("<I", c, off)[0]))
    for c in chunks:
        k, = struct.unpack_from("<H", c)
        if k in (0x100, 0x101, 0x102, 0x103):
            move(c, 12); move(c, 16); move(c, 20)
        if k == 0x102:
            start, each, count = struct.unpack_from("<3H", c, 24)
            for i in range(count):
                a = 16 + start + i * each
                move(c, a); move(c, a + 4); move(c, a + 8)
                if c[a + 15] == 3:
                    move(c, a + 16)
        elif k == 0x104:
            move(c, 16)
            if c[27 - 4] == 3:
                move(c, 24)
    def sid(s):
        if s not in strings:
            strings.append(s)
        return strings.index(s)
    def word(id_):
        return ids.index(id_)
    ns = sid(ANDROID)
    def start(tag, attr=None, value=None):
        a = struct.pack("<3IHBBI", ns, word(attr), sid(value), 8, 0, 3, sid(value)) if attr else b""
        return bytearray(struct.pack("<HHIII", 0x102, 16, 36 + len(a), 0, NONE) + struct.pack("<II6H", NONE, sid(tag), 20, 20, 1 if attr else 0, 0, 0, 0) + a)
    def end(tag):
        return bytearray(struct.pack("<HHIII", 0x103, 16, 24, 0, NONE) + struct.pack("<II", NONE, sid(tag)))
    # beside the launcher's own filter
    where = None
    for i, c in enumerate(chunks):
        if struct.unpack_from("<H", c)[0] == 0x102:
            for j in range(struct.unpack_from("<H", c, 28)[0]):
                if strings[struct.unpack_from("<I", c, 36 + 20 * j + 16)[0]:][:1] == ["android.intent.category.LAUNCHER"] and c[36 + 20 * j + 15] == 3:
                    where = i
    assert where, "no launcher in the manifest"
    while not (struct.unpack_from("<H", chunks[where])[0] == 0x103 and strings[struct.unpack_from("<I", chunks[where], 20)[0]] == "intent-filter"):
        where += 1
    new = []
    for actions, cats in (VIEW, SEND):
        new.append(start("intent-filter"))
        for tag, attr, values in (("action", NAME, actions), ("category", NAME, cats), ("data", MIME, TYPES)):
            for v in values:
                new += [start(tag, attr, v), end(tag)]
        new.append(end("intent-filter"))
    chunks[where + 1:where + 1] = new
    out = b""
    for c in chunks:
        k, = struct.unpack_from("<H", c)
        if k == 1:
            c = pool_write(strings)
        elif k == 0x180:
            c = struct.pack("<HHI", 0x180, 8, 8 + 4 * len(ids)) + struct.pack("<%dI" % len(ids), *ids)
        out += bytes(c)
    return struct.pack("<HHI", 3, 8, 8 + len(out)) + out


def main(src, dst):
    with zipfile.ZipFile(src) as a, zipfile.ZipFile(dst, "w") as b:
        for i in a.infolist():
            if i.filename.startswith("META-INF/") and i.filename.rsplit(".", 1)[-1] in ("SF", "RSA", "DSA", "EC", "MF"):
                continue
            d = a.read(i)
            if i.filename == "AndroidManifest.xml":
                d = patch(d)
            o = zipfile.ZipInfo(i.filename, (1980, 1, 1, 0, 0, 0))
            o.compress_type, o.external_attr = i.compress_type, i.external_attr
            b.writestr(o, d, compresslevel=9 if i.compress_type else None)


if __name__ == "__main__":
    main(*sys.argv[1:3])
