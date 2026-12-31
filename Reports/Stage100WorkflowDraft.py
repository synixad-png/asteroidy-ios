#!/usr/bin/env python3
"""Build a SHA-pinned final test workflow from verified build84 and chosen
native chain. No changes to GitHub actions until approved evidence gates.
Run with native stage 91/92/96/99 only after its real tests passed. Stage93
graphics integration is optional and requires separate exact Metal evidence.
"""
from pathlib import Path
import argparse,yaml,subprocess
parser=argparse.ArgumentParser()
parser.add_argument("--native",type=int,required=True,choices=(91,92,96,99))
parser.add_argument("--eclipse",action="store_true")
parser.add_argument("--out",type=Path,default=Path("."))
a=parser.parse_args()
stages=[(91,70,"730fda0ae889d768338948f8329c57e3edf48ef9255904ee7aaad5307fa1a360","339c890491a3350a3e98dce65c4317209c3c965f613eb9df0b647eb66befb34a","c610668f9dd36b3d982a6badc4fa660714bebbc1a5fed8edb2a26c96c2fc2055","bd2f3915ff4da63127c11c07c01fb85ecb1b47b3b0fa89385e8556eebc6f0d0d"),
(92,91,"bf8247b03a69cc765549f5428bedb10b4b1d73a72790155d2f82256d711d80d1","2c50b122c269afd3b2005726021c95eae2229830eb69e79ceff2591655717ef0","903c1cb96b28f560e324bccdd2438ff0bfe6c352a799462fae94672cae3a06cf","326d2718ab628695548b49319bc6d209502e878bec0535fd6b5cdbb68f2d95d2"),
(96,92,"418c02995d2b84f6eb8fc21cc63d27532f642d03899be33163e1cd7bb556a5e1","b0b18f3ebcb8f82f7da349e21e0620cb1bb81e15548f51d6d61c69099012417f","d330957c1603cd8c8cc28f962bfebd8382765ea5fa77f0a322869009dcb10afe","005843abc521b526bb4e5714fa7ed7d0032e57274510eb8e31f9c7fab0b930e5"),
(99,96,"ed5e4379045f83fc428778f1d902684601794124ccbfec9b0ac0b803379bb237","a2767d23e712025c10af5146061cc33173c9ba713378c51c4b2f737bb678c754","753a9ddf6dec3f1643ee1e6704678a959fd5816ee473ab7ca6efdf6193d4983d","eb3e8a6bea1b050590b0661bd0d4e84a873dea4a788e92b739ef7fb7388ef16f")]
def one(s,x,y):
    assert s.count(x)==1,(x[:100],s.count(x));return s.replace(x,y,1)
def chain(s,kind):
    base="a1263fd50e342c147cd5cc68db792a38ec8e9598eb8d050362bf827186e1d929" if kind=="arm" else "e71a507da497019e607e3aaa61245087e09b1a899ea34d69d4cc9b03cd4dd079"
    mark="          echo '"+base+"  NativeNP1160/libNP1160Core.a' | shasum -a 256 -c"
    rows=[]
    for now,before,arm_z,arm_a,sim_z,sim_a in stages:
        if now>a.native:break
        z,a_sha=(arm_z,arm_a) if kind=="arm" else (sim_z,sim_a)
        delta=f"NativeNP1160/{kind}{now}-from{before}.zst";prior=f"NativeNP1160/{kind}{before}.a"
        rows += [f"          cat NativeNP1160/stage{now}-{kind}/part-* > {delta}",
                 f"          echo '{z}  {delta}' | shasum -a 256 -c",
                 f"          mv NativeNP1160/libNP1160Core.a {prior}",
                 f"          zstd -d --long=28 --patch-from={prior} {delta} -o NativeNP1160/libNP1160Core.a",
                 f"          echo '{a_sha}  NativeNP1160/libNP1160Core.a' | shasum -a 256 -c"]
    return one(s,mark,mark+"\n"+"\n".join(rows))
arm=Path("device84.yml").read_text()
arm=one(arm,"name: NP1160 build84 service input and source-world rebind IPA","name: NP1160 build100 combined measured iOS performance candidate")
arm=chain(arm,"arm").replace("CURRENT_PROJECT_VERSION=84","CURRENT_PROJECT_VERSION=100").replace("Stage84-","Stage100-").replace("BUILD84_TEST","BUILD100_TEST").replace("build84-service-touch-unsigned","build100-performance-unsigned").replace("build84-native-symbols","build100-native-symbols")
arm=one(arm,"          swiftc -O -D NP1160_NATIVE_CORE ASTEROIDYiOS/NP1160SummaryTouch.swift",
"""          swiftc -O -D NP1160_HUD_LABEL_POLICY_TEST ASTEROIDYiOS/NP1160HUDLabelPolicy.swift Tools/NP1160HUDLabelPolicyTests.swift -o "$RUNNER_TEMP/np1160-hud-label-policy"
          "$RUNNER_TEMP/np1160-hud-label-policy"
          swiftc -O -D NP1160_NATIVE_CORE ASTEROIDYiOS/NP1160SummaryTouch.swift""")
arm=one(arm,"          test -f \"$APP/$EXE\"","""          test -f "$APP/$EXE"
          test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$APP/Info.plist")" = 100
          test "$(/usr/libexec/PlistBuddy -c 'Print MinimumOSVersion' "$APP/Info.plist")" = 17.0""")
sim=Path("sim84.yml").read_text()
coord=Path("sim84-coordinate.yml").read_text()
start="      - name: Complete actual campaign DEV boss and tap Polish tunnel (XCTest)"
end="      - name: Validate real game GPU completion and native physics"
u=coord.index(start);v=coord.index("      - uses: actions/upload-artifact@v4",u)
sim=sim[:sim.index(start)]+coord[u:v]+sim[sim.index(end):]
sim=one(sim,"name: NP1160 build84 real campaign DEV service and combat regression","name: NP1160 build100 combined real service touch and combat regression")
sim=one(sim,"['.github/workflows/np1160-screens.yml']","['.github/workflows/np1160-final-performance.yml']")
sim=chain(sim,"sim").replace("CURRENT_PROJECT_VERSION=84","CURRENT_PROJECT_VERSION=100").replace("build84-service-regression","build100-performance-regression").replace("# Stage82 deliberately restores the validated exact native core70.","# Final candidate uses the exact verified native delta chain.")
sim=one(sim,"          swiftc -O -D NP1160_NATIVE_CORE ASTEROIDYiOS/NP1160SummaryTouch.swift",
"""          swiftc -O -D NP1160_HUD_LABEL_POLICY_TEST ASTEROIDYiOS/NP1160HUDLabelPolicy.swift Tools/NP1160HUDLabelPolicyTests.swift -o "$RUNNER_TEMP/np1160-hud-label-policy"
          "$RUNNER_TEMP/np1160-hud-label-policy"
          swiftc -O -D NP1160_NATIVE_CORE ASTEROIDYiOS/NP1160SummaryTouch.swift""")
if a.eclipse:
    sim=one(sim,'MISSIONS="1 5 9 13 17 21"','MISSIONS="1 5 9 13 14 15 16 17 21"')
    mark='                if [ "$M" = 9 ] && ! grep -q'
    sim=one(sim,mark,'''                if [ "$M" -ge 13 ] && [ "$M" -le 16 ] && ! grep -q "NP1160_ECLIPSE_RELEASE_MAIN mission=$M draws=5" "sim-screens/mission-$M.log"; then continue; fi
'''+mark)
for name,s in (("Stage100DeviceWorkflow.yml",arm),("Stage100RealSimulatorWorkflow.yml",sim)):
    d=yaml.safe_load(s)
    for job in d["jobs"].values():
        for step in job["steps"]:
            if "run" in step:subprocess.run(["bash","-n"],input=step["run"],text=True,check=True)
    a.out.mkdir(parents=True,exist_ok=True)
    (a.out/name).write_text(s)
    print(name, "YAML / shell syntax PASS",f"native={a.native}, eclipse={a.eclipse}")
