#!/bin/zsh
# Telefondaki localhost:8080'i Mac'teki Spring'e bağlar (adb tüneli; uygulamada sunucu: http://localhost:8080).
# Böylece Mac'in IP'si değişse de uygulamadaki adres hiç değişmez.
#
# Tünel adb BAĞLANTISINA ait: kablosuz adb yeniden bağlanınca kaybolur.
#   ./tools/adb_reverse.sh          bir kez kur
#   ./tools/adb_reverse.sh --watch  açık kaldığı sürece 5 sn'de bir kontrol et, kopunca yeniden kur (Ctrl+C ile dur)
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb"

apply() {
  local devices device
  devices=$("$ADB" devices | awk 'NR>1 && $2=="device" {print $1}')
  for device in ${(f)devices}; do
    # Tünel zaten varsa dokunma (log'u doldurmasın); yoksa kur
    if ! "$ADB" -s "$device" reverse --list 2>/dev/null | grep -q "tcp:8080 tcp:8080"; then
      "$ADB" -s "$device" reverse tcp:8080 tcp:8080 >/dev/null &&
        echo "$(date +%T) adb reverse OK: $device -> localhost:8080"
    fi
  done
  [[ -n "$devices" ]]
}

if [[ "$1" == "--watch" ]]; then
  echo "Watching adb devices (Ctrl+C to stop)…"
  while true; do
    apply
    sleep 5
  done
fi

apply || { echo "No device connected over adb (check: $ADB devices)"; exit 1; }
