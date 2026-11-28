# Rockbox on the Questyle QP2R

A Rockbox target for the Questyle QP2R audio player, with dual boot. The stock player stays intact: a boot menu lets you pick Rockbox, the original player or the tools on every start.

Rockbox has no Questyle target upstream. This adds one on top of Rockbox's hosted HiBy Linux port, since the QP2R runs the same family of system. Rockbox runs as an app on the stock kernel. The bootloader and kernel are not touched.

## What is here

| Path | What it is |
|---|---|
| `patches/0001-questyle-qp2r-hosted-target.patch` | The port: 23 files against Rockbox `f3ffe789ef`. Buttons and touch keys, the codec with software volume, power, the display, the simulator skin and the build target |
| `tools/upt.sh` | Unpacks and repacks the player's `.upt` update file, verifies a build against stock, and builds the dual boot image |
| `tools/window/` | A one time hardware probe that runs on the stock system and records input events, audio hardware parameters and system details |
| `tools/decode_events.py` | Turns the probe's raw input captures into a key map |
| `docs/system-map.md` | What the stock system looks like inside: partitions, the update format, the player process, what the probe found |
| `docs/flash-log.md` | Each flash, its checksum and the result, with the procedure and how to undo it |
| `probe/` | The probe's output from a real player |

## Status

Working on the device as of 29 October 2026: dual boot, playback, the wheel and keys.

Not done:
- The balanced output is untested.
- Output is 16 bit only.
- It has not been sent upstream to Rockbox.

## Building

You need a Rockbox checkout at `f3ffe789ef`, the cross toolchain Rockbox uses for its HiBy players, and the stock `QP2R_1.0.4_DAP003GL.upt` update file from Questyle. The stock firmware is not included here and is not mine to share.

```sh
cd /path/to/rockbox
git checkout f3ffe789ef
git am /path/to/qp2r-rockbox/patches/0001-questyle-qp2r-hosted-target.patch
```

Then build Rockbox and its bootloader the way Rockbox documents for its hosted players, choosing the Questyle QP2R target in `tools/configure`, and make the dual boot image:

```sh
tools/upt.sh dualboot QP2R_1.0.4_DAP003GL.upt bootloader.qp2r rockbox-info.txt out.upt
tools/upt.sh verify QP2R_1.0.4_DAP003GL.upt out.upt
```

To go back, flash the stock update file the same way. `docs/flash-log.md` has the steps.

## How it was made

I direct AI coding agents and check their work on the real device. The key map came from the probe's captures, the codec settings from the hardware parameters it read, and every flash is logged with its checksum.

## Licence

GPL 2.0 or later, the same as Rockbox. The patch contains code derived from Rockbox's HiBy and xDuoo targets.
