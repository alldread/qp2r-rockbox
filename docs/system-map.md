# QP2R system map

Source: stock firmware 1.0.4 (`DAP003GL.upt`, built 2018-05-14), read on the Mac.
Rows marked (live) wait for the Phase 1 probe.

## Firmware files
The test player shipped/ran **1.0.3** (About screen, 2026-10-29), so 1.0.3 restores it exactly; 1.0.4 is a plain upgrade.

| Version | Status | sha256 (first 12) |
|---|---|---|
| QP2R 1.0.3 (2017-11-14) | live on Questyle's storage | 5b11bcd5d315 |
| QP2R 1.0.4 (2018-05-14) | live, **our base and undo** | 1744dea41105 |
| QP2R 1.0.5 | never found online | — |
| QPM 2019-08-28, QPM 1.1.5 (2020-08-07) | reference only, never flash | a928ad62e233, fa1ebd62a978 |
Download base: `https://questyle-en.oss-us-west-1.aliyuncs.com/Driver/` (`QP2R-FW-V1.0.4-20180517.zip`, `QP2R-Firmware-Update-V1.0.3.rar`, `DAP003GL.upt`, `DAP003GL%281.1.5%29.upt`).

## Update container
- ISO9660 level 1, genisoimage, volid `CDROM`, no Joliet/Rock Ridge.
- `UPDATE.TXT`: kernel (`autoupdate/uimage.bin`, md5) + rootfs (`autoupdate/system.ubi`, `full_upgrade=yes`, md5). UBOOT.BIN is carried but not listed, so it is not flashed.
- `SYSTEM.UBI` is a bare UBIFS image: LEB 126976, min I/O 2048, max_leb_cnt 1024, 383 LEBs used, journal 8 MiB, LZO, files owned 1004:1004, no device nodes.
- `mkfs.ubifs -e 124KiB -c 1024 -m 2048 -j 8192KiB -U -x lzo` rebuilds it; the round trip is file-for-file identical (owners become root, as with Rockbox's patcher).

## Boot
- BusyBox init → `/etc/init.d/rcS` → S10mdev … S30_mount_userdata (UBI vol `data` at /data) → S39_recovery (`/data/recovery_all` triggers a factory reset) → S40bt_init → S45_internal_mmcQP2R (partitions+formats mmcblk0 if it has no p1) → S50sys_server → S91_early_mount.sh (`early_mount`: mounts vfat/exfat) → S92_03_start_music_player → `/usr/bin/hiby_player.sh` (or `/ui_data/player` if that file exists).
- `hiby_player.sh` restarts `batd`, runs `/usr/bin/hiby_player`, then reboots when it exits.
- `/proc/jz/reset/reset` takes `recovery` / `clear` (reboot into the recovery kernel).
- `K90adb` exists: android gadget 18d1:d002, functions `mass_storage,adb`, `/sbin/adbserver.sh`.

## Hardware (kernel 3.10.14 `ingenic-qp2`, gcc 4.7.2 Ingenic 2015.02, fkp@HiBy-Linux)
- Audio: ALSA machine `qp2-ak4490-i2s` / `qp2-ak4490-pcm`, codec `ak4490-hifi`; controls seen: `Left Playback Volume`, `AK4490 Digital Filter`, `AK4490 Soft Mute` (rest live). Outputs: headset, balance (2.5 mm), lineout, S/PDIF over USB-C (`/sys/devices/platform/ingenic-qp2.0/typec_spdif`), QLINK (`/sys/devices/platform/jz-dwc2/qlink_state`). Amp power: `/sys/devices/platform/sa_sound_setting/amp_pwr`; `/dev/sa-config` (live). DoP supported by stock (`ot_set_dop_mode`); `libdsd2pcm.so` present.
- Controls (manual p.4 and p.6): (1) stepping volume knob, top; (2) Favorites/Loop/Add to/Delete key = the touch key bottom left; (3) Back key = touch key bottom right, hold = main menu; (4) steering wheel (ring) scrolls up/down/left/right; (5) OK/Play/Pause in the wheel's center, wakes the screen, hold = disconnect USB; (6) Previous, hold = rewind; (7) Next, hold = fast forward; Power: tap = screen on/off, hold = power on/off, hold 10 s = forced shutdown. Settings has a Volume lock (knob inactive with screen off).
- Inputs: `gpio-keys`, `adc_key`, `cap1188-ts` (CAP1188 touch keys, i2c-2 0x2b, sysfs `threhold`), `earpods_adc` (headphone remote). Key codes and the volume knob type (live).
- Screen: jzfb, 320x240 (all full-screen stock images are 320x240; orientation live). Backlight `/sys/class/backlight/pwm-backlight.0/brightness`.
- Power: AXP PMIC; `/sys/class/power_supply/{battery,usb,ac}`, battery `capacity`, `voltage_now`, `status`.
- Storage: SPI NAND (UBI); mmcblk0 = internal 64 GB FAT "QP2R" → /mnt/sd_0; mmcblk1 = microSD → /mnt/sd_1 (assumed, live).
- Other: vibrator `/sys/class/timed_output/vibrator/enable`, Bluetooth (bt-* tools, brcm_patchram_plus), USB DAC gadget `f_uac_sa` with `dsd_native_enable`.

## Live probe (2026-10-29, stock 1.0.4 + probe, The test player, `probe/2026-10-29/`)
- Kernel cmdline: `mem=32M ... ubi.mtd=4 root=ubi0:rootfs ubi.mtd=5 hw_version=2`. MTD: uboot 512K, logo 2.5M, kernel 6M, recovery 7M, rootfs 64M, data 48M.
- Storage confirmed: mmcblk0p1 (internal) -> /mnt/sd_0, mmcblk1p1 (microSD) -> /mnt/sd_1. A Raspberry Pi card's FAT boot partition works for updates.
- Screen: jzfb 320x240, 32 bpp, stride 1280, rotate 0. Backlight 0-255 (stock sits at 50).
- ALSA card 0 `qp2`: dev 0 `qp2-ak4490-i2s`, dev 1 `qp2-ak4490-pcm`; card 1 `saspdif` (dummy S/PDIF dump). Mixer (same names as the xDuoo X3ii): `Left/Right Playback Volume` 0-255, `AK4490 Digital Filter` 0-4, `AK4490 Soft Mute`, `Output Port Switch` 0-4. `/proc/asound/card*/pcm*` has no info/hw_params files (verbose procfs off).
- Jack switches: `/sys/class/switch/{headset,balance,spdif}/state` (no lineout switch). No earpods_adc device on this unit.
- Battery: `/sys/class/power_supply/battery/{capacity,voltage_now,status}` (94%, 4.07 V); also `axp_battery` (3300 mAh design). Charger: `usb`, `ac`.
- sa_sound_setting has `hbc2500_gpo` and `led` (write only); no amp_pwr on 1.0.4.

### Inputs (decoded with `tools/decode_events.py`)
| Device | Control | Codes |
|---|---|---|
| event0 `sa-ring-keys` | steering wheel | KEY_LEFT / KEY_RIGHT per click, press+release in the same instant |
| event1 `adc_key` | side buttons | KEY_PREVIOUSSONG, KEY_PLAYPAUSE, KEY_NEXTSONG |
| event2 `touch-keys-cap1188` | touch keys | KEY_MENU (left), KEY_BACK (right); one stray KEY_LEFT seen |
| event3 `gpio-keys` | power, OK, volume knob | KEY_POWER, KEY_ENTER (OK), knob = KEY_UP (up) / KEY_DOWN (down) |

- **Volume knob bug found:** each detent is a key press of 30-150 ms, but twice the knob stayed "pressed" (DOWN held 1.97 s, UP held 0.6 s): it was resting between detents with the contact closed, and the stock player's hold-to-repeat turned that into several steps. Fix in Rockbox: one step per press edge, never repeat on hold.
- **Wheel jitter:** the ring often emits the opposite direction within 1-10 ms of a click (e.g. RIGHT, LEFT, RIGHT within 3 ms). Fix: drop a reversal that comes within ~40 ms of the previous click.
