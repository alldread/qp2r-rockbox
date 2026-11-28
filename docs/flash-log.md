# Flash log

| Date | Build | sha256 (first 12) | Result |
|---|---|---|---|
| 2026-10-29 | `qp2r_1.0.4_window.upt` (stock 1.0.4 + one-time probe), from 1.0.3 | c7e2b1ced606 | installed and booted; probe ran start to finish (info.txt, 4 event captures) |
| — | `qp2r_rockbox_dualboot.upt` (stock 1.0.4 + Rockbox boot menu `bootloader.qp2r`, Rockbox f3ffe789ef + QP2R patch) | 677d90981910 | built, verified against stock (3 intended changes), waiting for Ryan |

## Procedure A: the window flash (Phase 1)
1. Note the current firmware: Settings, About; write down "Firmware version".
2. Copied to the root of the PiPedal card's FAT boot partition as `DAP003GL.upt` (sha256 verified, AppleDouble file removed). Delete it after the update.
3. Card in the player, charger connected, Settings, Update firmware, Begin. Wait for "Update is finished".
4. Let it boot. Headphones off. About 25 s after the home screen: one long buzz. Then, slowly, about 1 s apart, 3 times each: Power (short taps), OK, Previous, Next, the ≡ touch key, the ↩ touch key; the steering wheel a few clicks each way slow then fast; the volume knob 5 up slow, 5 down slow, then fast; headphones in, out, in; then play a 24-bit track.
5. Two short buzzes = done. Plug in USB; the probe output is read from `qp2r-window/` on the player storage.
Undo: flash stock `QP2R_1.0.4_DAP003GL.upt` (renamed `DAP003GL.upt`) the same way.
