# In the first picture of a GIF, makes the magenta corners see-through. Prints the GIF's structure.
import sys
p = sys.argv[1]; d = bytearray(open(p, 'rb').read())
w, h = d[6] | d[7] << 8, d[8] | d[9] << 8
size = 2 << (d[10] & 7); table = d[13:13 + 3 * size]; i = 13 + 3 * size
key = next((k for k in range(size) if table[3 * k:3 * k + 3] == b'\xff\x00\xff'), None)
delays, loop, first, local = [], None, None, 0
def skip(i):
    while d[i]: i += d[i] + 1
    return i + 1
while d[i] != 0x3B:
    if d[i] == 0x21:
        if d[i + 1] == 0xF9:
            if first is None: first = i
            delays.append(d[i + 4] | d[i + 5] << 8)
        if d[i + 1] == 0xFF and d[i + 3:i + 14] == b'NETSCAPE2.0': loop = d[i + 16] | d[i + 17] << 8
        i = skip(i + 2)
    else:
        packed = d[i + 9]; i += 10
        if packed & 0x80: i += 3 * (2 << (packed & 7)); local += 1
        i = skip(i + 1)
if key is not None and '--clear' in sys.argv:
    d[first + 3] |= 1; d[first + 6] = key; open(p, 'wb').write(d)
print(f"{p}: {w}x{h}, {len(delays)} pictures, delays {sorted(set(delays))} hundredths, {sum(delays) / 100} s, {len(delays) * 100 / sum(delays):.3f} per second, loops {'forever' if loop == 0 else loop}, own color tables {local}")
