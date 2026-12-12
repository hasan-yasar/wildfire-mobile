#!/bin/zsh
# Telefondaki localhost:8080'i Mac'teki Spring'e bağlar (adb tüneli; uygulamada sunucu: http://localhost:8080).
# Tünel adb BAĞLANTISINA ait: telefon yeniden bağlanınca (Wi-Fi değişti, Android Studio yeniden bağlandı)
# kaybolur. O zaman bunu tekrar çalıştır:  ./tools/adb_reverse.sh
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb"
devices=$("$ADB" devices | awk 'NR>1 && $2=="device" {print $1}')
if [[ -z "$devices" ]]; then
  echo "No device connected over adb (check: $ADB devices)"
  exit 1
fi
for device in ${(f)devices}; do
  "$ADB" -s "$device" reverse tcp:8080 tcp:8080 && echo "adb reverse OK: $device -> localhost:8080"
done
