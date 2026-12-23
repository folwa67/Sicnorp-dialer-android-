set -x
O=shots; mkdir -p $O; P=com.example.sicnorp
adb root; sleep 3; adb wait-for-device
adb install -r -g "$PROJECT_DIR/app/build/outputs/apk/debug/app-debug.apk"
adb shell cmd role add-role-holder android.app.role.DIALER $P; sleep 2
adb shell cmd role get-role-holders android.app.role.DIALER
shot(){ adb exec-out screencap -p > $O/$1.png; }
vol(){ adb shell cmd media_session volume --stream 3 --get | grep -i "volume is"; }
adb shell svc power stayon true; adb shell wm dismiss-keyguard
adb shell cmd media_session volume --stream 3 --set 5
adb logcat -c
adb shell am start -n $P/.SicnorpSettingsActivity; sleep 4; shot settings1
adb shell input swipe 500 1500 500 300; sleep 1; shot settings2
echo "== HAVA"; vol; adb shell am start -n $P/.SicnorpEventActivity --ei event 0; sleep 5; vol; shot hava
adb shell dumpsys media.audio_flinger | grep -i "standby" | head -3
adb shell dumpsys activity activities | grep -m1 topResumed
sleep 10; echo "after 15.7+s"; sleep 2; adb shell dumpsys activity activities | grep -m1 topResumed; vol
echo "== HAVA tap to stop"; adb shell am start -n $P/.SicnorpEventActivity --ei event 0; sleep 4; vol; adb shell input tap 500 800; sleep 1; vol
echo "== BOMBO"; adb shell am start -n $P/.SicnorpEventActivity --ei event 2; sleep 2; vol; sleep 3; adb shell dumpsys activity activities | grep -m1 topResumed
echo "== FLASH"
adb push test/pattern.png /data/data/$P/files/sicnorp_flash 
adb shell "chown \$(stat -c %u:%g /data/data/$P) /data/data/$P/files/sicnorp_flash; restorecon /data/data/$P/files/sicnorp_flash; ls -lZ /data/data/$P/files"
(adb shell screenrecord --time-limit 16 --size 540x960 /sdcard/f.mp4 || adb shell screenrecord --time-limit 16 /sdcard/f.mp4) & sleep 2
adb shell am start -n $P/.SicnorpEventActivity --ei event 1; wait; adb pull /sdcard/f.mp4 $O/flash.mp4
echo "== REELS"; adb shell am start -n $P/.SicnorpEventActivity --ei event 3; sleep 6; adb shell dumpsys activity activities | grep -m1 topResumed; adb logcat -d | grep "instagram.com" | head -5; shot reels
adb shell input keyevent HOME
echo "== REAL CALLS"
for i in 1 2; do
 adb emu gsm call 5551234; sleep 6; shot ring$i
 adb shell uiautomator dump /sdcard/u.xml >/dev/null; adb pull /sdcard/u.xml u.xml >/dev/null
 XY=$(python3 -c "
import re;s=open('u.xml').read()
m=[re.findall(r'\d+',b) for b in re.findall(r'content-desc=\"sicnorp\"[^>]*bounds=\"([^\"]*)\"',s)]
print((int(m[0][0])+int(m[0][2]))//2,(int(m[0][1])+int(m[0][3]))//2) if m else print('none')")
 echo "call $i sicnorp at $XY"; adb shell input tap $XY; sleep 1.6; adb emu gsm list; vol
 adb shell dumpsys activity activities | grep -m1 topResumed; shot event$i; sleep 1; adb emu gsm cancel 5551234; sleep 16; vol
 adb shell input keyevent HOME; sleep 1
done
tapS(){ adb shell uiautomator dump /sdcard/u.xml >/dev/null; adb pull /sdcard/u.xml u.xml >/dev/null
 adb shell input tap $(python3 -c "
import re;s=open('u.xml').read()
m=[re.findall(r'\d+',b) for b in re.findall(r'content-desc=\"sicnorp\"[^>]*bounds=\"([^\"]*)\"',s)]
print((int(m[0][0])+int(m[0][2]))//2,(int(m[0][1])+int(m[0][3]))//2)"); }
echo "== LOCKED"; adb shell svc power stayon false; adb shell input keyevent 223; sleep 3
adb shell dumpsys window | grep -m2 -iE "isKeyguardShowing|mAwake"
adb emu gsm call 5551234; sleep 6; shot lockring; tapS; sleep 2; shot lockevent; adb emu gsm list
adb shell dumpsys activity activities | grep -m1 topResumed; adb shell dumpsys window | grep -m1 isKeyguardShowing; vol; adb emu gsm cancel 5551234; sleep 16; vol
adb shell input keyevent 224; adb shell wm dismiss-keyguard; adb shell input keyevent HOME
echo "== SECOND CALL"; adb emu gsm call 5551111; sleep 5; adb shell input keyevent 5; sleep 3; adb emu gsm call 5552222; sleep 5; shot second; adb emu gsm list; tapS; sleep 3; adb emu gsm list; shot second_after
adb shell dumpsys activity activities | grep -m1 topResumed; adb emu gsm cancel 5551111; adb emu gsm cancel 5552222; sleep 3
echo "== CALL DURING EVENT"; adb shell am start -n $P/.SicnorpEventActivity --ei event 0; sleep 3; vol; adb emu gsm call 5553333; sleep 4; vol; adb shell dumpsys activity activities | grep -m1 topResumed; adb emu gsm cancel 5553333
echo "== CZECH"; adb shell settings put system system_locales cs-CZ; adb shell cmd locale set-app-locales $P --locales cs-CZ; adb shell am start -S -n $P/.SicnorpSettingsActivity; sleep 3; shot czech
echo "== SHEET"; sudo apt-get install -y -q ffmpeg imagemagick >/dev/null 2>&1
ffprobe -v error -count_frames -show_entries stream=nb_read_frames,duration $O/flash.mp4
ffmpeg -v error -y -i $O/flash.mp4 -vf "fps=20,scale=1:1,format=rgb24" -f rawvideo - | od -An -v -tu1 -w3 | tr -s ' ' | uniq -c | tr '\n' '|'; echo
montage $O/settings1.png $O/settings2.png $O/hava.png $O/ring1.png $O/lockring.png $O/lockevent.png $O/second.png $O/second_after.png $O/czech.png -resize 270x -tile 5x -geometry +4+4 -quality 70 sheet.jpg
echo B64START; base64 -w 3000 sheet.jpg | sed 's/^/B64:/'; echo B64END
echo "== CRASHES"; adb logcat -d -b crash | tail -40; adb logcat -d | grep -E "MediaPlayer.*(rror|fail)" | tail
exit 0
