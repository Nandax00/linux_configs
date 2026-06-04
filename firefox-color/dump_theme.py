"""Firefox Color téma kiolvasása az IDB storage.local-ból JSON-ba (snappy + structured clone)."""
import json, sqlite3, struct, sys


def snappy_raw(buf):
	pos, shift, n = 0, 0, 0
	while True:
		b = buf[pos]; pos += 1
		n |= (b & 0x7f) << shift; shift += 7
		if not b & 0x80:
			break
	out = bytearray()
	while pos < len(buf):
		tag = buf[pos]; pos += 1
		t = tag & 3
		if t == 0:
			ln = tag >> 2
			if ln >= 60:
				nb = ln - 59
				ln = int.from_bytes(buf[pos:pos + nb], "little"); pos += nb
			ln += 1
			out += buf[pos:pos + ln]; pos += ln
			continue
		if t == 1:
			ln = ((tag >> 2) & 7) + 4
			off = ((tag >> 5) << 8) | buf[pos]; pos += 1
		elif t == 2:
			ln = (tag >> 2) + 1
			off = int.from_bytes(buf[pos:pos + 2], "little"); pos += 2
		else:
			ln = (tag >> 2) + 1
			off = int.from_bytes(buf[pos:pos + 4], "little"); pos += 4
		for _ in range(ln):
			out.append(out[-off])
	assert len(out) == n
	return bytes(out)


class SC:
	NULL, UNDEF, BOOL, INT, STRING = 0xFFFF0000, 0xFFFF0001, 0xFFFF0002, 0xFFFF0003, 0xFFFF0004
	ARRAY, OBJECT, END = 0xFFFF0007, 0xFFFF0008, 0xFFFF0013
	HEADER = 0xFFF10000

	def __init__(self, b):
		self.b, self.p = b, 0

	def pair(self):
		data, tag = struct.unpack_from("<II", self.b, self.p); self.p += 8
		return tag, data

	def string(self, data):
		ln, latin1 = data & 0x7FFFFFFF, data >> 31
		nbytes = ln if latin1 else ln * 2
		raw = self.b[self.p:self.p + nbytes]
		self.p += (nbytes + 7) & ~7
		return raw.decode("latin-1" if latin1 else "utf-16-le")

	def value(self):
		tag, data = self.pair()
		if tag == self.HEADER:
			tag, data = self.pair()
		if tag == self.NULL: return None
		if tag == self.UNDEF: return None
		if tag == self.BOOL: return bool(data)
		if tag == self.INT: return struct.unpack("<i", struct.pack("<I", data))[0]
		if tag == self.STRING: return self.string(data)
		if tag < 0xFFF00000:  # double: a két szó maga a szám
			return struct.unpack("<d", struct.pack("<II", data, tag))[0]
		if tag in (self.OBJECT, self.ARRAY):
			out = {} if tag == self.OBJECT else []
			while True:
				kt, kd = self.pair()
				if kt == self.END:
					return out
				self.p -= 8
				k = self.value()
				v = self.value()
				if tag == self.OBJECT: out[k] = v
				else: out.append(v)
		raise ValueError(hex(tag))


con = sqlite3.connect(f"file:{sys.argv[1]}?immutable=1", uri=True)
res = {}
for key, data in con.execute("select key, data from object_data"):
	name = "".join(chr(c - 1) for c in key[1:])
	raw = snappy_raw(data)
	res[name] = SC(raw).value()
json.dump(res, sys.stdout, indent=2, ensure_ascii=False)
print()
