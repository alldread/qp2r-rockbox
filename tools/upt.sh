#!/bin/bash
# QP2R firmware (.upt) tool. Runs on the PC's Linux (WSL op1-dsp).
#   upt.sh unpack   <in.upt> <workdir>          ISO -> files + rootfs/
#   upt.sh pack     <workdir> <out.upt>         rootfs/ -> new SYSTEM.UBI, md5 fixed, new ISO
#   upt.sh roundtrip <in.upt> <out.upt>         unpack + pack with no changes, then verify
#   upt.sh window   <in.upt> <out.upt>          stock + the one-time hardware probe
#   upt.sh verify   <stock.upt> <new.upt>       compare a build against stock
#   upt.sh dualboot <in.upt> <bootloader.qp2r> <rockbox-info.txt> <out.upt>
#                                               stock + Rockbox's boot menu (the
#                                               hiby_patcher.pl qp2r steps, done
#                                               as root so nothing is dropped)
# UBIFS options match the stock image exactly (LEB 124 KiB, min I/O 2048,
# max 1024 LEBs, 8 MiB journal, LZO), the same ones Rockbox's hiby_patcher uses.
set -euo pipefail
UBIOPTS=(-e 124KiB -c 1024 -m 2048 -j 8192KiB -U -x lzo)
HERE=$(cd "$(dirname "$0")" && pwd)
export PATH="$HOME/.local/bin:$PATH"
UBIREADER=$(command -v ubireader_extract_files)

unpack() {
    local in=$1 w=$2
    sudo rm -rf "$w"; mkdir -p "$w/iso"
    7z x -y -o"$w/iso" "$in" >/dev/null
    chmod -R u+rw "$w/iso"
    sudo "$UBIREADER" -k -o "$w/rootfs" "$w/iso/SYSTEM.UBI" >/dev/null
}

pack() {
    local w=$1 out=$2
    sudo mkfs.ubifs "${UBIOPTS[@]}" -o "$w/SYSTEM.UBI.new" -r "$w/rootfs" >/dev/null
    sudo chown "$(id -u):$(id -g)" "$w/SYSTEM.UBI.new"
    mv "$w/SYSTEM.UBI.new" "$w/iso/SYSTEM.UBI"
    local md5; md5=$(md5sum "$w/iso/SYSTEM.UBI" | cut -d' ' -f1)
    # rootfs md5 is the second md5= line (after the rootfs block starts)
    awk -v m="$md5" '/rootfs/{r=1} r && /md5=/{sub(/md5=.*/,"md5=" m); r=0} {print}' \
        "$w/iso/UPDATE.TXT" > "$w/UPDATE.TXT.new"
    mv "$w/UPDATE.TXT.new" "$w/iso/UPDATE.TXT"
    rm -f "$out"
    genisoimage -quiet -volid CDROM -o "$out" "$w/iso"
}

verify() {
    local stock=$1 new=$2 t; t=$(mktemp -d /tmp/qp2r-verify.XXXX)
    unpack "$stock" "$t/a"; unpack "$new" "$t/b"
    echo "== ISO file list (stock vs new)"
    diff <(cd "$t/a/iso" && ls) <(cd "$t/b/iso" && ls) && echo "same files"
    echo "== untouched parts (bootloader, kernel, version)"
    for f in UBOOT.BIN UIMAGE.BIN VERSION.TXT; do
        cmp -s "$t/a/iso/$f" "$t/b/iso/$f" && echo "$f identical" || echo "$f DIFFERENT"
    done
    echo "== md5 lines in UPDATE.TXT match the files"
    local k r; k=$(md5sum "$t/b/iso/UIMAGE.BIN" | cut -d' ' -f1); r=$(md5sum "$t/b/iso/SYSTEM.UBI" | cut -d' ' -f1)
    grep -q "md5=$k" "$t/b/iso/UPDATE.TXT" && echo "kernel md5 OK" || echo "kernel md5 BAD"
    grep -q "md5=$r" "$t/b/iso/UPDATE.TXT" && echo "rootfs md5 OK" || echo "rootfs md5 BAD"
    echo "== rootfs differences (content, links, modes; owners ignored)"
    sudo diff -r --no-dereference "$t/a/rootfs" "$t/b/rootfs" && echo "rootfs content identical"
    sudo bash -c "cd '$t/a/rootfs' && find . -printf '%p %m %y\n' | sort" > "$t/ma"
    sudo bash -c "cd '$t/b/rootfs' && find . -printf '%p %m %y\n' | sort" > "$t/mb"
    diff "$t/ma" "$t/mb" && echo "modes and file types identical"
    sudo rm -rf "$t"
}

case ${1:-} in
    unpack) unpack "$2" "$3" ;;
    pack)   pack "$2" "$3" ;;
    roundtrip)
        w=$(mktemp -d /tmp/qp2r-rt.XXXX); unpack "$2" "$w"; pack "$w" "$3"; sudo rm -rf "$w"
        verify "$2" "$3" ;;
    window)
        w=$(mktemp -d /tmp/qp2r-win.XXXX); unpack "$2" "$w"
        sudo install -m 0755 "$HERE/window/qp2r-window.sh" "$w/rootfs/usr/bin/qp2r-window.sh"
        # start the probe in the background just before the stock player
        sudo sed -i 's|^/usr/bin/hiby_player$|/usr/bin/qp2r-window.sh \&\n/usr/bin/hiby_player|' "$w/rootfs/usr/bin/hiby_player.sh"
        grep -q qp2r-window "$w/rootfs/usr/bin/hiby_player.sh" || { echo "hook not inserted"; exit 1; }
        pack "$w" "$3"; sudo rm -rf "$w"
        verify "$2" "$3" ;;
    verify) verify "$2" "$3" ;;
    dualboot)
        w=$(mktemp -d /tmp/qp2r-db.XXXX); unpack "$2" "$w"
        bl=$(basename "$3")
        sudo install -m 0755 "$3" "$w/rootfs/usr/bin/$bl"
        grep Version "$4" | cut -f2 -d' ' | sudo tee "$w/rootfs/etc/rockbox-bl-info.txt" >/dev/null
        # the stock script, with the boot menu in place of hiby_player
        # (the menu runs /usr/bin/hiby_player itself when you pick it)
        sudo tee "$w/rootfs/usr/bin/hiby_player.sh" >/dev/null <<SH
#!/bin/sh

killall    hiby_player    &>/dev/null
killall -9 hiby_player    &>/dev/null

killall    $bl    &>/dev/null
killall -9 $bl    &>/dev/null

if [ -f "/usr/bin/batd" ]; then
killall    batd    &>/dev/null
killall -9 batd    &>/dev/null
/usr/bin/batd -v -s -t5 -o /mnt/sd_0/batlog.txt &
fi

# Rockbox boot menu: Rockbox / HiBy player / Tools
/usr/bin/$bl
sleep 1
reboot
SH
        sudo chmod 0755 "$w/rootfs/usr/bin/hiby_player.sh"
        pack "$w" "$5"; sudo rm -rf "$w"
        verify "$2" "$5" ;;
    *) sed -n 2,9p "$0"; exit 1 ;;
esac
