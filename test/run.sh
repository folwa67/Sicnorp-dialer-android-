O=shots; mkdir -p $O; P=com.example.sicnorp
adb root; sleep 3; adb wait-for-device
adb shell settings put global hide_error_dialogs 1; sleep 20
adb install -r -g "$PROJECT_DIR/app/build/outputs/apk/debug/app-debug.apk"
shot(){ adb exec-out screencap -p > $O/$1.png; }
tap(){ python3 test/tap.py "$@"; }
echo "== PICK"; adb push test/pattern.png /sdcard/Download/pattern.png >/dev/null; echo junk > broken.png; adb push broken.png /sdcard/Download/broken.png >/dev/null
for f in pattern broken; do adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/$f.png >/dev/null; done; sleep 3
tap Wait
adb shell am start -n $P/.SicnorpSettingsActivity; sleep 5; tap Wait
tap "Choose picture"; sleep 6; shot picker; adb shell input tap 535 720; sleep 4; shot picked; adb shell ls -l /data/data/$P/files
adb shell am start -n $P/.SicnorpEventActivity --ei event 1; sleep 1; for i in 1 2 3; do shot flash$i; done; sleep 12
tap "Choose picture"; sleep 5; adb shell input tap 213 720; sleep 2; shot broken; sleep 2; adb shell ls -l /data/data/$P/files
sudo apt-get install -y -q imagemagick >/dev/null 2>&1
montage $(for n in picker picked flash1 flash2 flash3 broken; do echo $O/$n.png; done) -resize 230x -tile 6x -geometry +4+4 -quality 65 sheet.jpg
base64 -w 3000 sheet.jpg | sed 's/^/B64:/'
echo "== CRASHES"; adb logcat -d -b crash | tail -30; echo "== END"
exit 0
