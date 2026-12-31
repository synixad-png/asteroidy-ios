#!/usr/bin/env python3
"""Build a test-only stage92 paired simulator workflow from pinned stage91.
Requires caller-supplied verified delta SHA & archive SHA.
"""
from pathlib import Path
import re,sys
if len(sys.argv)!=4:raise SystemExit("usage: BuildStage92Workflow.py stage91.yml delta_sha archive_sha")
src=Path(sys.argv[1]).read_text()
delta,archive=sys.argv[2:]
assert all(re.fullmatch(r"[a-f0-9]{64}",v) for v in (delta,archive))
def sub(old,new):
 global src
 assert src.count(old)==1,(old,src.count(old))
 src=src.replace(old,new,1)
sub("NP1160 stage91 MORPH exact bind BVH reuse native A/B","NP1160 stage92 AETHER exact ground reuse native A/B")
sub(".github/workflows/np1160-morph-bind-ab.yml",".github/workflows/np1160-aether-ground-ab.yml")
sub("timeout-minutes: 75","timeout-minutes: 120")
sub("kind: [iPhone]","kind: [iPhone, iPad]")
sub("python3 Reports/Stage89MorphProfile.py","python3 Reports/Stage92AetherProfile.py")
sub("and add diagnostic phase markers","and localize relay native preparation")
# Same runner and simulator selection, same Swift renderer/test path.
start=src.index("      - name: Build and link the actual iOS simulator app")
end=src.index("      - uses: actions/upload-artifact@v4",start)
src=src[:start]+r'''      - name: Build exact stage91 baseline and stage92 candidate
        run: |
          set -euo pipefail
          UDID=$(python3 -c 'import json,os; d=json.load(open("sim-screens/devices.json"))["devices"]; a=[x for k,rows in d.items() for x in rows if x.get("isAvailable",False) and x["name"].startswith(os.environ["TEST_KIND"]) and x["udid"] in open("sim-screens/destinations.txt").read()]; assert a; a.sort(key=lambda x:("Pro Max" not in x["name"],"Pro" not in x["name"],x["name"])); print(a[0]["udid"])')
          echo "$UDID" > sim-screens/udid.txt
          for V in baseline candidate; do
            if [ "$V" = candidate ]; then
              cat NativeNP1160/stage92-sim/part-* > NativeNP1160/sim92-from91.zst
              echo 'DELTA_SHA  NativeNP1160/sim92-from91.zst' | shasum -a 256 -c
              mv NativeNP1160/libNP1160Core.a NativeNP1160/sim91.a
              zstd -d --long=28 --patch-from=NativeNP1160/sim91.a NativeNP1160/sim92-from91.zst -o NativeNP1160/libNP1160Core.a
              echo 'ARCHIVE_SHA  NativeNP1160/libNP1160Core.a' | shasum -a 256 -c
            fi
            xcodebuild -project NP1160NativeLinkCandidate.xcodeproj -scheme ASTEROIDYiOS -configuration Release -sdk iphonesimulator -destination "id=$UDID" ARCHS=x86_64 SUPPORTED_PLATFORMS=iphonesimulator ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO CURRENT_PROJECT_VERSION=92 COMPILER_INDEX_STORE_ENABLE=NO SWIFT_OPTIMIZATION_LEVEL=-O ENABLE_DEBUG_DYLIB=NO -derivedDataPath "$RUNNER_TEMP/np1160-$V" build
          done
      - name: Compare paired actual AETHER combat and relay preparation
        timeout-minutes: 75
        run: |
          set -euo pipefail
          UDID=$(cat sim-screens/udid.txt)
          xcrun simctl boot "$UDID" || true
          xcrun simctl bootstatus "$UDID" -b
          xcrun simctl spawn "$UDID" log stream --style compact --level info --predicate 'subsystem == "com.synixad.nebulance"' > sim-screens/mission-live.log 2>&1 &
          LOGPID=$!
          trap "kill $LOGPID 2>/dev/null || true" EXIT
          sleep 3
          FAILED=0
          for M in 21 22 23 24; do
            if [ $((M%2)) = 1 ]; then ORDER="baseline candidate"; else ORDER="candidate baseline"; fi
            for V in $ORDER; do
              APP="$RUNNER_TEMP/np1160-$V/Build/Products/Release-iphonesimulator/ASTEROIDY iOS.app"
              test -d "$APP"
              BID=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$APP/Info.plist")
              xcrun simctl terminate "$UDID" "$BID" || true
              xcrun simctl uninstall "$UDID" "$BID" || true
              xcrun simctl install "$UDID" "$APP"
              START=$(wc -l < sim-screens/mission-live.log)
              LAUNCH=$(SIMCTL_CHILD_NP1160_TEST_TOUCH_LAYOUT=1 SIMCTL_CHILD_NP1160_TEST_COMBAT_STRESS=1 SIMCTL_CHILD_NP1160_TEST_GPU_PROFILE=1 SIMCTL_CHILD_NP1160_SCREENSHOT_MISSION="$M" xcrun simctl launch "$UDID" "$BID" | tee "sim-screens/launch-$M-$V.txt")
              PID=$(echo "$LAUNCH" | awk -F': ' 'END {print $NF}')
              [[ "$PID" =~ ^[0-9]+$ ]]
              OK=0
              for I in $(seq 1 84); do
                sleep 5
                tail -n +$((START+1)) sim-screens/mission-live.log > "sim-screens/stress-$M-$V.log"
                if ! ps -p "$PID" -o pid,etime,%cpu,rss,state,comm >> "sim-screens/process-$M-$V.txt"; then break; fi
                if python3 Reports/Stage92AetherGate.py "sim-screens/stress-$M-$V.log" "$M"; then OK=1;break;fi
                if grep -q 'NP1160_MODEL_FAILED\|NP1160_DRAW_FAILED\|NP1160_FIRST_GPU_COMPLETE status=5\|NP1160_SUMMARY_REAL_READY' "sim-screens/stress-$M-$V.log"; then break;fi
              done
              echo "$TEST_KIND mission $M $V ACTIVE_AETHER_RELAY_PROFILE=$OK" | tee -a sim-screens/results.txt
              if [ "$OK" -ne 1 ]; then FAILED=1;fi
              xcrun simctl terminate "$UDID" "$BID" || true
            done
          done
          python3 Reports/Stage92AetherGate.py --summary sim-screens | tee sim-screens/paired-summary.txt
          exit "$FAILED"
'''.replace("DELTA_SHA",delta).replace("ARCHIVE_SHA",archive)+src[end:]
sub("NP1160-stage91-morph-bind-","NP1160-stage92-aether-ground-")
print(src,end="")
