#!/usr/bin/env python3
"""Recolor an xfwm4 theme's palette to a target mauve (active) + dark (inactive).

Copies the source theme's xfwm4/ directory (PNG geometry, button glyphs,
corner shapes) and rewrites palette entries / opaque RGBA pixels so the window
frame matches a Catppuccin Mocha/Mauve palette. Deterministic, stdlib only.
"""
import glob
import os
import struct
import sys
import zlib

# Active titlebar/border: user-chosen mauve #E0B0FF + slightly darker shade
# for the subtle 2-tone gradient inherited from the source theme.
ACTIVE_BASE = (0xE0, 0xB0, 0xFF)
ACTIVE_SHADE = (0xC7, 0x9A, 0xE8)
# Dark Mocha base/inactive frame.
DARK_BASE = (0x1E, 0x1E, 0x2E)
DARK_SHADE = (0x2A, 0x2A, 0x3E)
# Button/title glyph colors (active titlebar is light -> dark glyphs; inactive
# titlebar is dark -> light glyphs).
GLYPH_ACTIVE_DIM = (0x5B, 0x4A, 0x6E)
GLYPH_ACTIVE = (0x11, 0x11, 0x1B)
GLYPH_INACTIVE_DIM = (0x5C, 0x5E, 0x78)
GLYPH_INACTIVE = (0xA6, 0xAD, 0xC8)


def lerp(a, b, t):
    return tuple(int(round(x + (y - x) * t)) for x, y in zip(a, b))


def clamp(x, lo=0.0, hi=1.0):
    return max(lo, min(hi, x))


def luminance(rgb):
    r, g, b = rgb[:3]
    return 0.299 * r + 0.587 * g + 0.114 * b


def recolor_rgb(rgb, is_active, prelight=False, pressed=False):
    """Map one source RGB triple onto the target theme."""
    lum = luminance(rgb)
    if is_active:
        base, shade = ACTIVE_BASE, ACTIVE_SHADE
        if prelight:
            base = lerp(ACTIVE_BASE, (0xFF, 0xFF, 0xFF), 0.22)
        elif pressed:
            base = lerp(ACTIVE_BASE, (0x11, 0x11, 0x1B), 0.28)
        glyph_dim, glyph = GLYPH_ACTIVE_DIM, GLYPH_ACTIVE
    else:
        base, shade = DARK_BASE, DARK_SHADE
        glyph_dim, glyph = GLYPH_INACTIVE_DIM, GLYPH_INACTIVE

    # Source background greys sit at luminance ~34..70; glyphs are >75.
    if lum <= 75:
        t = clamp((lum - 34.0) / 36.0)
        return lerp(base, shade, t)
    t = clamp((lum - 75.0) / 180.0)
    return lerp(glyph_dim, glyph, t)


def variant_of(name):
    base = os.path.basename(name).lower()
    return ('prelight' in base, 'pressed' in base)


def rewrite_plte(path, is_active):
    prelight, pressed = variant_of(path)
    data = open(path, 'rb').read()
    pos = 8
    fixed = bytearray(data[:8])
    while pos < len(data):
        ln = struct.unpack('>I', data[pos:pos + 4])[0]
        typ = data[pos + 4:pos + 8]
        payload = data[pos + 8:pos + 8 + ln]
        if typ == b'PLTE':
            new = bytearray()
            for i in range(0, len(payload), 3):
                new += bytes(recolor_rgb(payload[i:i + 3], is_active, prelight, pressed))
            payload = bytes(new)
        crc = zlib.crc32(typ + payload) & 0xFFFFFFFF
        fixed += struct.pack('>I', len(payload)) + typ + payload + struct.pack('>I', crc)
        pos += 12 + ln
    with open(path, 'wb') as f:
        f.write(fixed)


def paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    return a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)


def unfilter(raw, w, h, ch):
    stride = w * ch
    rows = []
    prev = bytearray(stride)
    i = 0
    for _ in range(h):
        ft = raw[i]
        i += 1
        row = bytearray(raw[i:i + stride])
        i += stride
        for x in range(stride):
            a = row[x - ch] if x >= ch else 0
            b = prev[x]
            c = prev[x - ch] if x >= ch else 0
            if ft == 1:
                row[x] = (row[x] + a) & 255
            elif ft == 2:
                row[x] = (row[x] + b) & 255
            elif ft == 3:
                row[x] = (row[x] + ((a + b) // 2)) & 255
            elif ft == 4:
                row[x] = (row[x] + paeth(a, b, c)) & 255
        rows.append(bytes(row))
        prev = row
    return rows


def rewrite_rgba(path, is_active):
    prelight, pressed = variant_of(path)
    data = open(path, 'rb').read()
    pos = 8
    parts = []
    w = h = bd = ct = 0
    while pos < len(data):
        ln = struct.unpack('>I', data[pos:pos + 4])[0]
        typ = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + ln]
        if typ == b'IHDR':
            w, h, bd, ct, *_ = struct.unpack('>IIBBBBB', chunk)
        elif typ == b'IDAT':
            parts.append(chunk)
        pos += 12 + ln
    assert bd == 8 and ct == 6, f'unexpected RGBA format in {path}'
    raw = zlib.decompress(b''.join(parts))
    rows = unfilter(raw, w, h, 4)
    out = bytearray()
    for row in rows:
        out.append(0)  # filter type None
        for x in range(0, len(row), 4):
            r, g, b, a = row[x:x + 4]
            if a > 0:
                r, g, b = recolor_rgb((r, g, b), is_active, prelight, pressed)
            out += bytes((r, g, b, a))
    new_idat = zlib.compress(bytes(out), 9)

    # Rebuild the PNG with the new IDAT.
    pos = 8
    fixed = bytearray(data[:8])
    while pos < len(data):
        ln = struct.unpack('>I', data[pos:pos + 4])[0]
        typ = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + ln]
        if typ == b'IDAT':
            pos += 12 + ln
            continue
        fixed += struct.pack('>I', ln) + typ + chunk
        fixed += struct.pack('>I', zlib.crc32(typ + chunk) & 0xFFFFFFFF)
        pos += 12 + ln
    # Insert IDAT before IEND.
    iend = struct.pack('>I', 0) + b'IEND' + struct.pack('>I', zlib.crc32(b'IEND') & 0xFFFFFFFF)
    assert fixed.endswith(iend)
    fixed = fixed[:-len(iend)]
    fixed += struct.pack('>I', len(new_idat)) + b'IDAT' + new_idat
    fixed += struct.pack('>I', zlib.crc32(b'IDAT' + new_idat) & 0xFFFFFFFF)
    fixed += iend
    with open(path, 'wb') as f:
        f.write(fixed)


def main():
    src_xfwm4, out_dir = sys.argv[1], sys.argv[2]
    xfwm4 = os.path.join(out_dir, 'xfwm4')
    os.makedirs(xfwm4, exist_ok=True)
    import shutil
    for src in glob.glob(os.path.join(src_xfwm4, '*')):
        dst = os.path.join(xfwm4, os.path.basename(src))
        if os.path.isfile(src):
            open(dst, 'wb').write(open(src, 'rb').read())
            os.chmod(dst, 0o644)
        else:
            shutil.copytree(src, dst, dirs_exist_ok=True)

    for path in glob.glob(os.path.join(xfwm4, '*.png')):
        name = os.path.basename(path).lower()
        is_active = '-active' in name and '-inactive' not in name
        data = open(path, 'rb').read()
        # Color type is byte 25 in IHDR (offset 8 + 4 + 4 + 4 + 4 + 4 + 1 + ... )
        pos = 8
        ct = None
        while pos < len(data):
            ln = struct.unpack('>I', data[pos:pos + 4])[0]
            typ = data[pos + 4:pos + 8]
            if typ == b'IHDR':
                ct = data[pos + 8 + 9]
                break
            pos += 12 + ln
        if ct == 3:
            rewrite_plte(path, is_active)
        elif ct == 6:
            rewrite_rgba(path, is_active)

    # Text colors for themerc (dark title text on mauve, light on dark).
    themerc = os.path.join(xfwm4, 'themerc')
    lines = open(themerc).read().splitlines()
    overrides = {
        'active_text_color': '#11111b',
        'active_text_shadow_color': '#11111b',
        'inactive_text_color': '#a6adc8',
        'inactive_text_shadow_color': '#a6adc8',
    }
    out_lines = []
    seen = set()
    for line in lines:
        if '=' in line and not line.strip().startswith('#'):
            key = line.split('=', 1)[0].strip()
            if key in overrides:
                out_lines.append(f'{key}={overrides[key]}')
                seen.add(key)
                continue
        out_lines.append(line)
    for key, val in overrides.items():
        if key not in seen:
            out_lines.append(f'{key}={val}')
    with open(themerc, 'w') as f:
        f.write('\n'.join(out_lines) + '\n')

    theme_name = os.path.basename(out_dir)
    with open(os.path.join(out_dir, 'index.theme'), 'w') as f:
        f.write(f'[Desktop Entry]\nType=X-GNOME-Metatheme\nName={theme_name}\n')
        f.write(f'[X-GNOME-Metatheme]\nGtkTheme={theme_name}\n')
        f.write(f'MetacityTheme={theme_name}\nIconTheme=Papirus-Dark\n')


if __name__ == '__main__':
    main()
