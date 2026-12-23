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

fail() {
  echo "GAGAL: $1"
  adb exec-out screencap -p > build/smoke/gagal.png || true
  adb logcat -d > build/smoke/logcat.txt
  grep -E "godot|FATAL|AndroidRuntime|DEBUG|lowmemory|ANR" build/smoke/logcat.txt | tail -80
  exit 1
}

wait_for "ROJALI: menu tampil" || fail "menu tidak tampil"
sleep 8
adb exec-out screencap -p > build/smoke/menu.png
# Ukuran layar landscape diambil dari tangkapan layar; tombol MAIN di dekat tengah.
read -r W H < <(python3 -c "import struct;d=open('build/smoke/menu.png','rb').read(24);print(*struct.unpack('>II',d[16:24]))")
for Y in 45 50; do
  adb shell input tap $((W / 2)) $((H * Y / 100))
  sleep 4
  adb logcat -d | grep -q "ROJALI: memuat kota" && break
done
wait_for "ROJALI: kota siap" || fail "kota tidak selesai dimuat"
sleep 40
adb shell pidof $PKG >/dev/null || fail "game tertutup sendiri"
adb exec-out screencap -p > build/smoke/game.png
adb logcat -d > build/smoke/logcat.txt
if grep -q "FATAL EXCEPTION\|Fatal signal" build/smoke/logcat.txt; then fail "ada crash di log"; fi
echo "LOLOS: game terbuka dan tetap berjalan ($W x $H)"
grep -E " godot " build/smoke/logcat.txt | grep -E "ERROR|WARNING|ROJALI" | head -30
adb shell dumpsys meminfo $PKG | grep -E "TOTAL" | head -3
