O=shots; mkdir -p $O; P=com.example.sicnorp
adb root; sleep 3; adb wait-for-device
adb install -r -g "$PROJECT_DIR/app/build/outputs/apk/debug/app-debug.apk"
adb shell cmd role add-role-holder android.app.role.DIALER $P; sleep 2
shot(){ adb exec-out screencap -p > $O/$1.png; }
vol(){ adb shell cmd media_session volume --stream 3 --get | grep -i "volume is"; }
top(){ adb shell dumpsys activity activities | grep -m1 topResumed; }
calls(){ adb shell dumpsys telecom | grep -oE "\[Call id=[^,]*, state=[A-Z_]*" | sort -u; }
tap(){ python3 test/tap.py "$@"; }
adb shell svc power stayon true; adb shell cmd media_session volume --stream 3 --set 5; adb logcat -c
echo "== PICK PICTURE"; adb push test/pattern.png /sdcard/Download/pattern.png >/dev/null; adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/pattern.png >/dev/null
adb shell am start -n $P/.SicnorpSettingsActivity >/dev/null; sleep 4; tap "Choose picture"; sleep 5; shot picker; tap pattern.png; sleep 3; shot picked; adb shell ls -l /data/data/$P/files
tap "Try it" 1; sleep 1; for i in 1 2 3; do shot flash$i; done; sleep 12; top
adb shell input keyevent HOME
echo "== RING"; adb emu gsm call 5551234; sleep 6; shot ring; adb shell input keyevent HOME; sleep 4; shot ringhome; adb emu gsm cancel 5551234; sleep 3
echo "== MANY"; for i in 1 2 3 4 5 6 7 8; do adb emu gsm call 5551234; sleep 5; tap sicnorp; sleep 1.5; top; vol; calls; adb shell input keyevent HOME; sleep 2; vol; adb emu gsm cancel 5551234 >/dev/null; sleep 2; done
echo "== LOCKED PIN"; adb shell locksettings set-pin 1234; adb shell svc power stayon false
for i in 1 2 3; do adb shell input keyevent 223; sleep 4; adb shell dumpsys window | grep -m1 -iE "isKeyguardShowing"; adb emu gsm call 5551234; sleep 6; shot lockring$i; tap sicnorp; sleep 2; shot lockevent$i; top; vol; adb emu gsm cancel 5551234 >/dev/null; sleep 16; vol; done
echo "-- reels locked"; adb shell am start -n $P/.SicnorpEventActivity --ei event 3 >/dev/null; sleep 4; shot lockreels; adb shell input text 1234; adb shell input keyevent 66; sleep 5; top
adb shell locksettings clear --old 1234; adb shell input keyevent 224; adb shell wm dismiss-keyguard; adb shell input keyevent HOME; sleep 2
echo "== SECOND CALL"; adb emu gsm call 5551111; sleep 5; tap Accept; sleep 3; calls; adb emu gsm call 5552222; sleep 6; calls; shot second; tap sicnorp; sleep 3; calls; shot second_after; top; adb emu gsm cancel 5551111; adb emu gsm cancel 5552222; sleep 3
echo "== SHEET"; sudo apt-get install -y -q imagemagick >/dev/null 2>&1
montage $(for n in picker picked flash1 flash2 ring ringhome lockring1 lockevent1 lockevent2 lockevent3 lockreels second second_after; do echo $O/$n.png; done) -resize 230x -tile 7x -geometry +4+4 -quality 65 sheet.jpg
base64 -w 3000 sheet.jpg | sed 's/^/B64:/'
echo "== CRASHES"; adb logcat -d -b crash | tail -40; echo "== END"
exit 0
