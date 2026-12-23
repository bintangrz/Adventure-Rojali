#!/bin/bash
# Pasang APK di emulator, buka menu, tekan MAIN, pastikan game tetap hidup.
set -eu
PKG=com.boss.rojaliopenworld
mkdir -p build/smoke
adb install -r build/test-x86_64.apk
adb logcat -c
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null

wait_for() {
  for _ in $(seq 1 60); do
    if adb logcat -d | grep -q "$1"; then return 0; fi
    sleep 3
  done
  return 1
}

# Cetak tangkapan layar kecil ke log (base64).
show() {
  python3 -c "import sys,io,base64; from PIL import Image; im=Image.open(sys.argv[1]).convert('RGB'); im.thumbnail((480,480)); b=io.BytesIO(); im.save(b,'JPEG',quality=55); print(base64.b64encode(b.getvalue()).decode())" "$1" | fold -w 200 | sed "s/^/IMG $2 /"
}

fail() {
  echo "GAGAL: $1"
  adb exec-out screencap -p > build/smoke/gagal.png || true
  show build/smoke/gagal.png gagal || true
  adb logcat -d > build/smoke/logcat.txt
  grep -E "godot|FATAL|AndroidRuntime|DEBUG|lowmemory|ANR" build/smoke/logcat.txt | tail -80
  exit 1
}

wait_for "ROJALI: menu tampil" || fail "menu tidak tampil"
sleep 8
adb exec-out screencap -p > build/smoke/menu.png
# Ukuran layar landscape diambil dari tangkapan layar; tombol MAIN di dekat tengah.
read -r W H < <(python3 -c "import struct;d=open('build/smoke/menu.png','rb').read(24);print(*struct.unpack('>II',d[16:24]))")
show build/smoke/menu.png menu
for _ in 1 2 3; do
  # Tahan sebentar supaya sentuhan terbaca walau emulator lambat.
  adb shell input swipe $((W / 2)) $((H * 42 / 100)) $((W / 2)) $((H * 42 / 100)) 250
  sleep 15
  adb logcat -d | grep -q "ROJALI: memuat kota" && break
done
wait_for "ROJALI: kota siap" || fail "kota tidak selesai dimuat"
sleep 40
adb shell pidof $PKG >/dev/null || fail "game tertutup sendiri"
adb exec-out screencap -p > build/smoke/game.png
show build/smoke/game.png game
for step in A B C D E; do
  wait_for "ROJALI: diag $step" || break
  sleep 3
  adb exec-out screencap -p > build/smoke/diag$step.png
  show build/smoke/diag$step.png diag$step
done
adb logcat -d > build/smoke/logcat.txt
if grep -q "FATAL EXCEPTION\|Fatal signal" build/smoke/logcat.txt; then fail "ada crash di log"; fi
grep -c "Program linking failed" build/smoke/logcat.txt | sed "s/^/JUMLAH SHADER GAGAL: /" || true
grep "SHADER\|#define\|MAX_FRAGMENT" build/smoke/logcat.txt | cut -c60-200 | sort | uniq -c | sort -rn | head -60 | sed "s/^/SHADERLOG /" || true
echo "LOLOS: game terbuka dan tetap berjalan ($W x $H)"
grep -E " godot " build/smoke/logcat.txt | grep -E "ERROR|WARNING|ROJALI" | head -30
adb shell dumpsys meminfo $PKG | grep -E "TOTAL" | head -3
