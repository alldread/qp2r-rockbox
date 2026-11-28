#!/usr/bin/env python3
"""Decode raw /dev/input/event* captures from the QP2R (32-bit MIPS little-endian:
struct input_event = tv_sec, tv_usec (int32), type, code (uint16), value (int32))."""
import struct, sys
KEYS = {1:'ESC',28:'ENTER',59:'F1',60:'F2',63:'F5',64:'F6',103:'UP',105:'LEFT',106:'RIGHT',108:'DOWN',
        113:'MUTE',114:'VOLUMEDOWN',115:'VOLUMEUP',116:'POWER',139:'MENU',158:'BACK',
        163:'NEXTSONG',164:'PLAYPAUSE',165:'PREVIOUSSONG',168:'REWIND',208:'FASTFORWARD',
        352:'OK',353:'SELECT',407:'NEXT',412:'PREVIOUS'}
for path in sys.argv[1:]:
    data = open(path, 'rb').read()
    print(f'== {path} ({len(data)//16} events)')
    t0 = None
    for i in range(0, len(data) - 15, 16):
        s, us, typ, code, val = struct.unpack('<iiHHi', data[i:i+16])
        t = s + us / 1e6
        t0 = t if t0 is None else t0
        if typ == 0: continue  # sync
        name = KEYS.get(code, str(code)) if typ == 1 else str(code)
        print(f'{t - t0:8.3f}  type={typ} code={code:<4} {name:<12} value={val}')
