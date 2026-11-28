#!/bin/sh
# QP2R "window" probe. Runs once at boot in the background, writes what the
# hardware looks like to the player's storage, then gets out of the way.
# The stock player starts normally from hiby_player.sh right after this.
#
# Buzz cues: 1 long buzz = start pressing buttons,
# 2 short buzzes = finished.

VIB=/sys/class/timed_output/vibrator/enable
buzz() { echo "$1" > $VIB 2>/dev/null; sleep 1; }

sleep 25

OUT=""
for d in /mnt/sd_0 /mnt/sd_1; do
    if grep -q " $d " /proc/mounts; then OUT=$d/qp2r-window; break; fi
done
[ -z "$OUT" ] && exit 0
[ -f "$OUT/done.txt" ] && exit 0
mkdir -p "$OUT"

# 1. Everything readable about the system
{
    echo "### uname";      uname -a
    echo "### version";    cat /etc/version* /usr/resource/str/version* 2>/dev/null
    for f in cpuinfo meminfo cmdline mtd partitions mounts interrupts modules; do
        echo "### /proc/$f"; cat /proc/$f
    done
    echo "### asound";     cat /proc/asound/cards /proc/asound/pcm /proc/asound/devices
    for i in /proc/asound/card*/pcm*/info; do echo "### $i"; cat $i; done
    for c in 0 1 2 3; do
        [ -e /dev/snd/controlC$c ] || continue
        echo "### amixer -c $c contents"; amixer -c $c contents
    done
    echo "### aplay -l";   aplay -l; aplay -L
    echo "### dev";        ls -l /dev/input /dev/snd /dev/fb* /dev/mmcblk* /dev/sa* /dev/uac* 2>&1
    for i in /sys/class/input/input*; do
        echo "### $i"; cat $i/name $i/phys 2>/dev/null
        echo "ev=$(cat $i/capabilities/ev) key=$(cat $i/capabilities/key) abs=$(cat $i/capabilities/abs 2>/dev/null) rel=$(cat $i/capabilities/rel 2>/dev/null)"
        ls $i
    done
    echo "### fb0";        for f in /sys/class/graphics/fb0/*; do [ -f $f ] && echo "$f: $(cat $f 2>/dev/null)"; done
    echo "### backlight";  for f in /sys/class/backlight/*/*; do [ -f $f ] && echo "$f: $(cat $f 2>/dev/null)"; done
    echo "### switch";     for s in /sys/class/switch/*; do echo "$s name=$(cat $s/name) state=$(cat $s/state)"; done
    echo "### power";      for p in /sys/class/power_supply/*; do echo "## $p"; cat $p/uevent; done
    echo "### axppower";   ls -l /sys/class/axppower/ 2>&1; for f in /sys/class/axppower/*; do [ -f $f ] && echo "$f: $(cat $f 2>/dev/null)"; done
    echo "### platform qp2"; ls -l /sys/devices/platform/ingenic-qp2.0/ 2>&1
    for f in /sys/devices/platform/ingenic-qp2.0/*; do [ -f $f ] && echo "$f: $(cat $f 2>/dev/null)"; done
    echo "### sa_sound_setting"; ls -l /sys/devices/platform/sa_sound_setting/ 2>&1
    for f in /sys/devices/platform/sa_sound_setting/*; do [ -f $f ] && echo "$f: $(cat $f 2>/dev/null)"; done
    echo "### earpods";    ls -l /sys/bus/platform/devices/earpods_adc.0/earpods_adc/ 2>&1
    echo "### cap1188";    ls -l /sys/devices/platform/jz-i2c.2/i2c-2/2-002b/ 2>&1
    echo "### usb gadget"; cat /sys/class/android_usb/android0/functions /sys/class/android_usb/android0/idVendor /sys/class/android_usb/android0/idProduct 2>&1
    echo "### jz reset";   ls -l /proc/jz/ /proc/jz/reset/ 2>&1
    echo "### df";         df
    echo "### ps";         ps
    echo "### dmesg";      dmesg
} > "$OUT/info.txt" 2>&1
sync

# 2. Raw button, wheel and knob events for 120 seconds
buzz 800
PIDS=""
for e in /dev/input/event*; do
    n=$(basename $e)
    cat $e > "$OUT/$n.raw" &
    PIDS="$PIDS $!"
done
# also note what the audio output is doing every 10 s (play a hi-res track during this)
i=0
while [ $i -lt 12 ]; do
    for h in /proc/asound/card*/pcm*p/sub0/hw_params; do
        echo "### $(date) $h"; cat $h
    done >> "$OUT/hw_params.txt" 2>&1
    sleep 10; i=$((i+1))
done
kill $PIDS 2>/dev/null
date > "$OUT/done.txt"
sync
buzz 200; buzz 200
